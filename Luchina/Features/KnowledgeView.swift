import AVFoundation
import SwiftUI

/// A guide in one language, ready to show, search and read aloud.
struct Guide: Identifiable {
    struct Choice {
        let label: String
        let step: Int?
        let guide: String?
    }

    struct Continuation {
        let label: String
        let guide: String
        let step: Int
        let content: String
    }

    struct Step {
        let text: String
        var speech: String?
        var illustration: (name: String, label: String)?
        var timer: TimeInterval?
        var rhythm: Double?
        var continuations: [Continuation] = []
        var choices: [Choice] = []
        var links: [String] = []
        var end = false

        var spoken: String { speech ?? text }
        var hasNext: Bool { !end && choices.isEmpty }
    }

    struct Source: Identifiable {
        let title: String
        let publisher: String
        let region: String
        let checked: String
        let url: URL
        var id: URL { url }
    }

    let id: String
    let title: String
    let icon: String
    let keywords: String
    let steps: [Step]
    var actionFirst = false
    var scope: String?
    var urgency = GuideDocument.Urgency.immediate
    var medical = false
    var discreet = false
    var sources: [Source] = []
    var license = "GPL-3.0-or-later"
    var updated: String?
    var version = 0
    var bundledContent: String?

    static func catalog(_ preferences: AppLocale, library: GuideLibrary = .bundled) -> [Guide] {
        let app = preferences.guides
        let guides = library.guides.map { Guide($0, app.language) }
        let order = GuideLibrary.urgentOrder
        let sorted = GuideDocument.Urgency.allCases.flatMap { urgency in
            guides.filter { $0.urgency == urgency }.sorted {
                let left = order.firstIndex(of: $0.id) ?? order.count, right = order.firstIndex(of: $1.id) ?? order.count
                return left == right ? $0.title.localizedStandardCompare($1.title) == .orderedAscending : left < right
            }
        }
        return [emergencyGuide(app)].compactMap(\.self) + sorted
    }

    /// The regional catalog keeps this text next to the numbers that it contains.
    private static func emergencyGuide(_ app: AppLocale) -> Guide? {
        let resources = app.resources
        guard let source = resources.emergencySource, let checked = RegionalCatalog.bundled?.checked,
              let steps = resources.instructions?[app.language.rawValue] else { return nil }
        let contacts = resources.contacts.map { "\($0.number) \($0.service.title(app))" }
        let terms = app.text("fire accident police ambulance rescue help injury bleeding breathing gas")
        return Guide(id: "emergency-call", title: app.text("Emergency call · \(app.regionName(app.region))"), icon: "phone.fill",
                     keywords: (contacts + [terms]).joined(separator: " "), steps: steps.map { Step(text: $0) },
                     sources: [Source(title: source.host ?? "", publisher: "", region: app.region, checked: checked, url: source)])
    }

    /// The best guide first. Without a text, the complete catalog.
    static func matching(_ text: String, in app: AppLocale, library: GuideLibrary = .bundled) -> [Guide] {
        text.trimmed.isEmpty ? catalog(app, library: library) : GuideSearch(app, library: library).find(text)
    }
}

extension Guide {
    init(_ guide: GuideDocument, _ language: AppLanguage) {
        id = guide.id
        title = guide.render(guide.title, language)
        icon = guide.symbol
        keywords = guide.render(guide.terms, language)
        actionFirst = guide.format == 2 && guide.urgency == .immediate
        scope = guide.scope.map { guide.render($0, language) }
        urgency = guide.urgency
        medical = guide.medical
        discreet = guide.discreet ?? false
        license = guide.license
        updated = guide.updated
        version = guide.version
        bundledContent = guide.bundledContent
        sources = guide.sources.values.sorted { $0.title < $1.title }.map {
            Source(title: $0.title, publisher: $0.publisher, region: $0.region, checked: $0.checked, url: $0.url)
        }
        let readActionFirst = actionFirst
        let firstScope = guide.format == 2 ? scope : nil
        steps = guide.steps.enumerated().map { index, step in
            let text = guide.render(step.text, language)
            var speech = step.speech.map { guide.render($0, language) }
            if index == 0, let firstScope {
                speech = readActionFirst ? (speech ?? text) + " " + firstScope : firstScope + " " + (speech ?? text)
            }
            return Step(text: text,
                 speech: speech,
                 illustration: step.illustration.map { ($0.name, guide.render($0.label, language)) },
                 timer: step.timer.flatMap(guide.seconds),
                 rhythm: step.rhythm.flatMap { guide.values[$0]?.amount },
                 continuations: (step.continuations ?? []).map {
                     Continuation(label: guide.render($0.label, language), guide: $0.guide, step: $0.step - 1, content: $0.content)
                 },
                 choices: (step.choices ?? []).map {
                     Choice(label: guide.render($0.label, language), step: $0.step.map { $0 - 1 }, guide: $0.guide)
                 }, links: step.links ?? [], end: step.end == true)
        }
    }
}

/// The guides, and one search field for the guides, the unlocked plan, the saved maps and the books. `docs/SEARCH.md` describes the order.
struct KnowledgeView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    var store = PackageStore.shared
    @State private var query = ""
    @State private var cache = GuideSearchCache()
    @State private var sources = SearchSources()
    @State private var opened: SearchTarget?
    @State private var speech = SpeechInput()
    // Setup has no session.
    @Environment(Session.self) private var session: Session?

    private var words: String { String(query.trimmed.prefix(BookReader.queryLimit)) }

    var body: some View {
        ScrollViewReader { proxy in
            // The best result of a changed query is at the start, and the list keeps its position without this.
            list.onChange(of: words) { proxy.scrollTo(Self.start, anchor: .top) }
        }
    }

    private static let start = "knowledge.start"

    @ViewBuilder private var list: some View {
        // A signed update can withdraw a guide while this list is open.
        let revision = PackageStore.shared.guideRevision
        let packages = store.installed.values.filter { [.map, .book].contains($0.manifest.type) }.sorted { $0.id < $1.id }
        List {
            EmergencyCall().id(Self.start)
            if AnswerRelease.hasLink(app.language, isUrgent: session?.urgent) {
                Section {
                    NavigationLink(value: SearchTarget.question(words)) {
                        DetailLabel(title: app.text("Ask a question", table: "Answers"), detail: app.text("Passages from guides and books", table: "Answers"), symbol: "questionmark.bubble")
                    }
                    .accessibilityIdentifier("answers.open")
                }
            }
            // The urgent screen shows only what helps at once.
            if session?.urgent == false, SpeechModels.package(for: app.language.rawValue, in: store.installed.values) != nil {
                Section { SpeechRows(store: store, input: speech, language: app.language.rawValue) { query = $0 } }
            }
            let cards = words.isEmpty ? Guide.catalog(app) : cache.search(app, revision: revision).find(words)
            if words.isEmpty, session?.urgent == false, cards.contains(where: { $0.id != SearchTerms.call }) {
                Section {
                    NavigationLink(value: GuideBrowser.Page.index) {
                        let title = app.text("Browse guides", table: "GuideBrowser")
                        let detail = app.text("By topic, place, person, stage or missing resources", table: "GuideBrowser")
                        if textSize.isAccessibilitySize {
                            Text(title).fixedSize(horizontal: false, vertical: true).accessibilityHint(detail)
                        } else {
                            DetailLabel(title: title, detail: detail, symbol: "square.grid.2x2")
                        }
                    }
                    .accessibilityIdentifier("guides.browse")
                }
            }
            if words.isEmpty, session?.urgent != false,
               cards.contains(where: { GuideTopics.membership[$0.id]?.contains(.waterSafety) == true }) {
                Section {
                    NavigationLink(value: GuideBrowser.Page.collection(.waterSafety)) {
                        let label = GuideGroup.waterSafety.label(app)
                        Label(label.title, systemImage: label.symbol).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guides.waterSafety")
                }
            }
            Section {
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                }
                if cards.isEmpty {
                    // One row, because the next sections can have results.
                    DetailLabel(title: app.text("No results"),
                                detail: Guide.catalog(app).contains(where: \.medical)
                                    ? app.text("Try another word.", table: "Guides")
                                    : app.text("Try another word. This set has no medical instructions."),
                                symbol: "magnifyingglass", color: .secondary)
                }
                ForEach(cards) { GuideLink(guide: $0) }
            } header: {
                Text(app.text("Offline guides"))
            }
            if !words.isEmpty { SearchResults(words: words, sources: sources) { opened = $0 } }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(app.text("Guides, places, books", table: "Search")))
        .speechInput(speech, language: app.language.rawValue)
        // The cover hides the stop button.
        .onChange(of: opened != nil) { if $1 { speech.cancel() } }
        // A correction can replace the name of a place or a person.
        .autocorrectionDisabled()
        .task(id: SearchSources.Query(words: words, packages: packages, app: app)) {
            await sources.search(.init(words: words, packages: packages, app: app))
        }
        // The first letter must not wait for the index. If Return arrives during that wait, iOS leaves the keyboard open above the guide.
        .onChange(of: revision, initial: true) { _ = cache.search(app, revision: revision) }
        .onChange(of: app) { _ = cache.search(app, revision: revision) }
        // A link with a value keeps its screen open when a lock or a withdrawal removes the row.
        .navigationDestination(for: GuideBrowser.Page.self) { GuideBrowser(page: $0) }
        .navigationDestination(for: SearchTarget.self) { SearchTargetView(target: $0) }
        .fullScreenCover(item: $opened) { SearchCover(target: $0) }
    }
}

struct EmergencyCall: View {
    /// The identity of the row without a number, for a scroll. The other rows have the number.
    static let noNumber = "call.none"
    @Environment(\.appLocale) private var app
    var body: some View {
        let contacts = app.resources.contacts
        if contacts.isEmpty {
            DetailLabel(title: app.regionName(app.region), detail: app.text("No verified emergency number for this region. Only general guides are available."), symbol: "info.circle", color: .secondary).id(Self.noNumber)
        }
        ForEach(contacts) { contact in
            if let url = URL(string: "tel:\(contact.number)") {
                Link(destination: url) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: "phone.fill").foregroundStyle(.red)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.text("Call \(contact.number)")).font(.headline).foregroundStyle(Color.primary)
                            Text("\(contact.service.title(app)) · \(app.regionName(app.region))")
                                .font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.callTitle(contact))
            }
        }
    }
}

private extension AppLocale {
    func callTitle(_ contact: EmergencyContact) -> String {
        text("Call \(contact.number) · \(contact.service.title(self)) · \(regionName(region))")
    }
}

/// Keeps the call on the screen in all steps. Rows above the instruction push it off a short screen.
private struct CallItem: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        let contacts = app.resources.contacts
        if contacts.count == 1, let contact = contacts.first, let url = URL(string: "tel:\(contact.number)") {
            Link(destination: url) { Label(contact.number, systemImage: "phone.fill").labelStyle(.titleAndIcon) }
                .tint(.red).accessibilityLabel(app.callTitle(contact)).accessibilityIdentifier("guide.call")
        } else if !contacts.isEmpty {
            Menu(app.text("Emergency services"), systemImage: "phone.fill") {
                ForEach(contacts) { contact in
                    if let url = URL(string: "tel:\(contact.number)") { Link(app.callTitle(contact), destination: url) }
                }
            }.tint(.red).accessibilityIdentifier("guide.call")
        }
    }
}

/// The place of the reader in a guide. A call sends the app to the background, which rebuilds all screens.
/// It keeps the content, because a signed update can change the guide while it is open.
struct OpenGuide: Identifiable, Equatable {
    let guide: Guide
    var step = 0
    var timers: [Int: Date] = [:]
    var history: [Int] = []
    /// A reviewed continuation must not lead back into an action already completed.
    var entryStep = 0
    var canGoBack: Bool { step > entryStep }

    var canAdvance: Bool { guide.steps[step].hasNext && step + 1 < guide.steps.count }

    mutating func advance(to target: Int) {
        let current = guide.steps[step]
        guard guide.steps.indices.contains(target),
              (canAdvance && target == step + 1) || current.choices.contains(where: { $0.step == target }) else { return }
        history.append(step)
        step = target
    }

    mutating func back() {
        guard canGoBack else { return }
        // A search result can open a step without a previous choice.
        step = history.popLast() ?? (guide.steps.contains(where: { !$0.choices.isEmpty }) ? entryStep : max(entryStep, step - 1))
    }
    var id: String { guide.id }

    static func == (one: Self, other: Self) -> Bool { one.id == other.id && one.step == other.step && one.timers == other.timers && one.history == other.history && one.entryStep == other.entryStep }
}

extension Notification.Name {
    /// Closes each screen above the start screen. A discreet guide can be open in the tabs, in a sheet, in a tool or in the setup.
    static let quickClose = Notification.Name("luchina.quickClose")
}

/// Keep the guide in silent mode. A late voice lookup must not read a previous instruction.
@MainActor @Observable
private final class GuideReader: NSObject, AVSpeechSynthesizerDelegate {
    @ObservationIgnored private let speaker = AVSpeechSynthesizer()
    private var lookup: Task<Void, Never>?
    private var current: ObjectIdentifier?
    var active: Bool { lookup != nil || current != nil }

    func read(_ text: String, language: String) {
        stop()
        lookup = Task { [weak self] in
            let voice = await Task.detached { AVSpeechSynthesisVoice(language: language) }.value
            guard let self, !Task.isCancelled else { return }
            lookup = nil
            let speech = AVSpeechUtterance(string: text)
            speech.voice = voice
            current = ObjectIdentifier(speech)
            speaker.delegate = self
            speaker.speak(speech)
        }
    }

    func stop() {
        lookup?.cancel()
        lookup = nil
        current = nil
        speaker.stopSpeaking(at: .immediate)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        finished(ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        finished(ObjectIdentifier(utterance))
    }

    private nonisolated func finished(_ id: ObjectIdentifier) {
        Task { @MainActor in
            if current == id { current = nil }
        }
    }
}

struct GuideView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSize
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    @State private var place: OpenGuide
    @State private var reader = GuideReader()
    @State private var rhythm = Rhythm()
    @State private var asksToRead = false
    @AccessibilityFocusState private var reading: Bool
    private var guide: Guide { place.guide }
    private var step: Int { place.step }
    private var isWithdrawn: Bool {
        _ = PackageStore.shared.guideRevision
        return GuideLibrary.bundled.withdrawals.contains(guide.id, guide.version)
    }

    init(guide: Guide) { self.init(place: OpenGuide(guide: guide)) }

    init(place: OpenGuide) {
        _place = State(initialValue: place)
    }

    var body: some View {
        VStack(spacing: 0) {
            // The call button in the bar above is on the screen in each step, so the note is there too.
            if guide.discreet {
                callNote.font(.footnote).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal).padding(.vertical, 4)
                    .accessibilityIdentifier("guide.callNote")
            }
            if isWithdrawn {
                List {
                    EmergencyCall()
                    DetailLabel(title: app.text("This guide was withdrawn", table: "Packages"),
                                detail: app.text("It contains an error. Do not follow its steps.", table: "Packages"),
                                symbol: "exclamationmark.octagon.fill", color: .red)
                        .accessibilityIdentifier("guide.withdrawn")
                }
                if guide.discreet { quickClose.padding(.horizontal).padding(.vertical, 8) }
            } else {
                instructions
                stepControls
            }
        }
        .id(step)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(isWithdrawn ? guide.title : app.text("Step \(step + 1) of \(guide.steps.count)"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { CallItem() } }
        .onChange(of: step) {
            reader.stop()
            if guide.steps[step].rhythm == nil { rhythm.stop() }
            reading = true
        }
        .onChange(of: isWithdrawn) {
            reader.stop()
            rhythm.stop()
            AccessibilityNotification.Announcement(app.text("This guide was withdrawn", table: "Packages")).post()
        }
        // The rhythm turns off Auto-Lock. A lock could close this screen during CPR, so hide the plan first.
        .onChange(of: rhythm.started) { if rhythm.started != nil { session?.hide() } }
        .onAppear { session?.guide = place }
        .onChange(of: place) { session?.guide = place }
        .onDisappear {
            reader.stop()
            rhythm.stop()
            if session?.guide?.id == guide.id || session?.guide == nil {
                session?.guide = nil
                session?.leaveGuide()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            rhythm.stop()
            reader.stop()
            // The lock keeps Settings and the tour open, and the setup has no lock.
            if guide.discreet { closeQuickly() }
        }
    }

    private var callNote: Text { Text(app.text("The call stays in the call history of the phone.", table: "DiscreetGuides")) }

    private var quickClose: some View {
        Button(action: closeQuickly) {
            Label(app.text("Quick close", table: "DiscreetGuides"), systemImage: "xmark").lineLimit(1).minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent).tint(.red).controlSize(.large)
        .accessibilityIdentifier("guide.quickClose")
    }

    private func closeQuickly() {
        reader.stop()
        rhythm.stop()
        // An animation would show the guide for a moment longer.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { NotificationCenter.default.post(name: .quickClose, object: nil) }
    }

    private func readAloud() {
        reader.read(guide.steps[step].spoken, language: app.guides.language.voice)
    }

    private var instructions: some View {
        List {
            Section {
                // Large text must not push the rhythm off the first screen. A landscape screen is too short for both.
                if verticalSize != .compact { rhythmControl }
                VStack(alignment: .leading, spacing: 16) {
                    // The size limit keeps the first action near the top with the largest text.
                    Text(guide.title).font(.headline).foregroundStyle(.secondary).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    // The first step shows who the card is for. Later the action comes first.
                    if step == 0 && !guide.actionFirst { scope.dynamicTypeSize(...DynamicTypeSize.accessibility1) }
                    ProgressView(value: Double(step + 1), total: Double(guide.steps.count))
                        .accessibilityHidden(true)
                    Text(guide.steps[step].text).font(.title2.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(app.text("Step \(step + 1) of \(guide.steps.count). \(guide.steps[step].spoken)"))
                        .accessibilityFocused($reading)
                        .accessibilityIdentifier("guide.instruction")
                    if let image = guide.steps[step].illustration {
                        Image(image.name).resizable().scaledToFit().accessibilityLabel(image.label)
                    }
                    if step > 0 && !guide.actionFirst { scope }
                }
                .padding(.vertical, 8)
                destinations
                if guide.actionFirst { scope }
                if verticalSize == .compact { rhythmControl }
                if let length = guide.steps[step].timer {
                    StepTimer(length: length, end: Binding { place.timers[step] } set: { place.timers[step] = $0 })
                }
                Group {
                    if !guide.actionFirst || guide.discreet {
                        Button(app.text("Read aloud"), systemImage: "speaker.wave.2.fill") {
                            if guide.discreet { asksToRead = true } else { readAloud() }
                        }
                        .accessibilityIdentifier("guide.read")
                    }
                }
                // A dialog at the row is too small for large text.
                .alert(app.text("Read aloud? People nearby can hear it.", table: "DiscreetGuides"), isPresented: $asksToRead) {
                    Button(app.text("Read aloud"), action: readAloud)
                    // The question covers the button at the bottom.
                    Button(app.text("Quick close", table: "DiscreetGuides"), role: .destructive, action: closeQuickly)
                    Button(app.text("Cancel"), role: .cancel) {}
                }
                if let scene = VisualScene.guideScene(for: guide, step: step, in: .bundled) {
                    VisualizationDisclosure(scene: scene, guideLanguage: true)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if guide.medical {
                        Text(app.text("Not reviewed by a medical professional.", table: "Guides")).font(.subheadline.bold())
                            .accessibilityIdentifier("guide.disclaimer")
                    }
                    if guide.discreet {
                        Text(app.text("Not reviewed by a specialist in support for victims of violence.", table: "DiscreetGuides")).font(.subheadline.bold())
                            .accessibilityIdentifier("guide.supportDisclaimer")
                    }
                    ForEach(guide.sources) { source in
                        if source.publisher.isEmpty {
                            Link(app.text("Source · \(app.regionName(source.region)) (online)"), destination: source.url).frame(minHeight: 44)
                            Text(app.text("Checked on \(source.checked). Luchina summary · GPL-3.0-or-later."))
                        } else {
                            Link("\(source.publisher) · \(source.title)", destination: source.url).frame(minHeight: 44)
                            Text(app.text("\(app.regionName(source.region)) · Checked on \(source.checked)", table: "Guides"))
                        }
                    }
                    if let updated = guide.updated {
                        Text(app.text("Luchina guide · \(guide.license) · \(updated)", table: "Guides"))
                    }
                }
            }
            // The note at the top has a size limit. This one has the full text size and covers each call below.
            if guide.discreet { callNote }
            EmergencyCall()
            HelplineSection(guide: guide.id)
        }
    }

    @ViewBuilder private var rhythmControl: some View {
        if let rate = guide.steps[step].rhythm { RhythmControl(rhythm: rhythm, rate: rate) }
    }

    @ViewBuilder private var scope: some View {
        if let scope = guide.scope { Text(scope).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
    }

    /// Links have no independent content. A withdrawal removes the related button.
    @ViewBuilder private var destinations: some View {
        let current = guide.steps[step]
        ForEach(current.choices.indices, id: \.self) { index in
            let choice = current.choices[index]
            if let target = choice.step {
                Button { place.advance(to: target) } label: {
                    Label(choice.label, systemImage: "arrow.turn.down.right")
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .accessibilityIdentifier("guide.choice.\(target + 1)")
            } else if let id = choice.guide {
                related(id, label: choice.label)
            }
        }
        ForEach(current.continuations.indices, id: \.self) { index in
            let link = current.continuations[index]
            related(link.guide, label: link.label, step: link.step, content: link.content)
        }
        ForEach(current.links, id: \.self) { id in related(id) }
    }

    @ViewBuilder private func related(_ id: String, label: String? = nil, step: Int = 0, content: String? = nil) -> some View {
        if !guide.discreet, let document = GuideLibrary.bundled.destination(id, step: step, content: content) {
            let target = Guide(document, app.guides.language)
            NavigationLink {
                GuideView(place: OpenGuide(guide: target, step: step, entryStep: step))
            } label: {
                Label(label ?? target.title, systemImage: target.icon)
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
            }
            .accessibilityIdentifier("guide.link.\(id)" + (content == nil ? "" : ".\(step + 1)"))
        }
    }

    private var stepControls: some View {
        // A landscape screen is too short for two rows.
        let layout = verticalSize == .compact ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout(spacing: 8))
        return GlassEffectContainer {
            layout {
                if guide.discreet { quickClose }
                HStack {
                    if place.canGoBack {
                        Button(app.text("Back"), systemImage: "chevron.backward") { place.back() }
                            .labelStyle(.iconOnly).buttonStyle(.glass)
                            .accessibilityLabel(app.text("Previous step")).accessibilityIdentifier("guide.previous")
                    }
                    if guide.actionFirst && !guide.discreet {
                        Button(reader.active ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"),
                               systemImage: reader.active ? "stop.fill" : "speaker.wave.2.fill") {
                            if reader.active { reader.stop() } else { readAloud() }
                        }
                        .labelStyle(.iconOnly).buttonStyle(.glass)
                        .accessibilityIdentifier(reader.active ? "guide.stopReading" : "guide.read")
                    }
                    Spacer()
                    if guide.steps[step].choices.isEmpty {
                        Button(place.canAdvance ? app.text("Next") : app.text("Done")) {
                            if place.canAdvance { place.advance(to: step + 1) } else { dismiss() }
                        }.buttonStyle(.glassProminent).accessibilityIdentifier("guide.next")
                    }
                }
            }
        }
        .controlSize(.large)
        .padding(.horizontal).padding(.vertical, 8)
    }
}

/// Counts down by the clock, so the time stays correct if the screen turns off or the user makes a call.
private struct StepTimer: View {
    @Environment(\.appLocale) private var app
    let length: TimeInterval
    @Binding var end: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let end {
                TimelineView(.explicit([.now, end])) { tick in
                    if tick.date < end {
                        Text(timerInterval: end.addingTimeInterval(-length) ... end).font(.largeTitle).monospacedDigit()
                    } else {
                        Label(app.text("Time is up", table: "Guides"), systemImage: "bell.fill").font(.title2.bold())
                            .onAppear { AccessibilityNotification.Announcement(app.text("Time is up", table: "Guides")).post() }
                    }
                }
                Text(app.text("The timer has no sound.", table: "Guides")).font(.subheadline).foregroundStyle(.secondary)
            }
            Button {
                end = end == nil ? Date(timeIntervalSinceNow: length) : nil
            } label: {
                Label(end == nil ? app.text("Start the timer · \(Duration.seconds(length).formatted(.time(pattern: .minuteSecond)))", table: "Guides")
                    : app.text("Stop the timer", table: "Guides"), systemImage: end == nil ? "timer" : "stop.fill")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("guide.timer")
        }
    }
}
