import AVFoundation
import SwiftUI

/// A guide in one language, ready to show, search and read aloud.
struct Guide: Identifiable {
    struct Choice: Hashable {
        let label: String
        let step: Int?
        let guide: String?
    }

    struct Continuation: Hashable {
        let label: String
        let guide: String
        let step: Int
        let content: String
    }

    struct Step {
        let text: String
        var speech: String?
        var illustration: (name: String, label: String)?
        struct Destination {
            let label: String
            let id: String
            let version: Int
            let index: Int
        }

        var destinations: [Destination] = []
        var timerAction: String?
        var timer: TimeInterval?
        var timerEnd: String?
        var rhythm: Double?
        var shortcuts: [(step: Int, label: String)] = []
        var isRegional = false
        /// From the English text, because the languages use different names.
        var mentionsCPR = false
        var anchor: String?
        var links: [String] = []
        var choice: String?
        var continuations: [Continuation] = []
        var choices: [Choice] = []
        var end = false
        var category: String?

        var spoken: String { speech ?? text }
        var hasNext: Bool { !end && choices.isEmpty }
        var entries: [GuideDocument.Link] = []
        var next: Int?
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
    var format = 1
    var hasSpeechControl: Bool {
        !discreet && (actionFirst && urgency == .immediate || GuideTopics.membership[id]?.contains(.waterSafety) == true)
    }
    var scope: String?
    var actionWarning: String?
    var actionFirst = false
    var localHelp: String?
    var urgency = GuideDocument.Urgency.immediate
    var medical = false
    var discreet = false
    var digitalSection: DigitalSection?
    var openedFromOutdoors = false
    var showsOutdoorSheet: Bool { openedFromOutdoors && !discreet && OutdoorTopic.allIDs.contains(id) }
    // Crisis guides also use Quick close and the speech prompt.
    var showsViolenceNotice: Bool {
        discreet && !["suicidal-thoughts", "suicide-concern", "self-harm-risk", "suicide-risk"].contains(id)
    }
    var callWarning: GuideText?
    /// English if the requested language has no translation of this edition.
    var language = AppLanguage.english
    var sources: [Source] = []
    var license = "GPL-3.0-or-later"
    var updated: String?
    var version = 0
    var bundledContent: String?

    // These guides must lead with the exit or the safety condition, also after a direct search hit.
    static let heatingGuides: Set<String> = [
        "gas-smell", "gas-cylinder", "carbon-monoxide", "carbon-monoxide-prevention", "wood-stove",
        "generator-safety", "camping-carbon-monoxide", "chimney-fire", "stove-smoke", "gas-cylinder-fire",
        "gas-leak-outside", "gas-alarm", "gas-appliance-fault", "gas-cylinder-safety", "stove-season-preparation",
    ]

    var actionBeforeScope: Bool { isInjury || Self.heatingGuides.contains(id) }

    var gasWarning: Bool {
        actionWarning == nil && ["gas-smell", "gas-cylinder", "gas-cylinder-fire", "gas-leak-outside", "gas-alarm",
         "gas-appliance-fault", "gas-cylinder-safety"].contains(id)
    }

    /// Do not jump over a warning or a required action between two sets of choices.
    func categories(at step: Int) -> Range<Int> {
        guard steps.indices.contains(step), steps[step].category != nil else { return 0 ..< 0 }
        var start = step, end = step + 1
        while start > 0, steps[start - 1].category != nil { start -= 1 }
        while end < steps.count, steps[end].category != nil { end += 1 }
        return start ..< end
    }

    var isFamily: Bool { GuideTopics.membership[id]?.contains(.family) == true }
    var familyActionFirst: Bool { isFamily && urgency != .plan }
    var isAnimal: Bool { id == "pets" || id.hasPrefix("pet-") }

    func showsEmergencyCall(at index: Int) -> Bool {
        // In a building fire the first instruction is to get out and call the fire service.
        !isAnimal || (index == 0 && (id == "pets" || id == "pet-evacuate"))
    }

    func spokenStep(_ index: Int) -> String {
        let instruction = steps[index].speech ?? steps[index].text
        guard let scope, isFamily else { return instruction }
        return familyActionFirst ? instruction + " " + scope : scope + " " + instruction
    }

    var isInjury: Bool { GuideTopics.membership[id]?.contains(.injuries) == true }

    private func injuryRoutes(at index: Int) -> [String] {
        guard isInjury else { return [] }
        var ids: [String] = []
        if index == 0 {
            switch id {
            case "severe-bleeding": ids = ["tourniquet", "open-chest", "abdominal-injury", "embedded-object"]
            case "amputation", "crush-injury", "embedded-object": ids = ["severe-bleeding", "tourniquet"]
            case "internal-bleeding", "open-chest", "abdominal-injury": ids = ["severe-bleeding", "spine-injury"]
            case "burns": ids = ["eye-injury", "electric-shock", "sunburn"]
            case "frostbite": ids = ["hypothermia"]
            case "older-fall", "face-injury": ids = ["head-injury", "broken-bone"]
            case "snake-bite", "tick-bite", "insect-sting": ids = ["allergic-reaction"]
            case "minor-wound", "puncture-wound": ids = ["severe-bleeding", "wound-infection"]
            case "animal-bite": ids = ["severe-bleeding", "amputation"]
            case "sprain", "dislocation", "finger-injury": ids = ["broken-bone"]
            case "rib-injury": ids = ["open-chest"]
            default: break
            }
        }
        if steps[index].mentionsCPR { ids.insert(contentsOf: ["cpr-adult", "cpr-child"], at: 0) }
        return ids
    }

    private static let prepared = PreparedGuides<[Guide]>()

    static func catalog(_ preferences: AppLocale, library: GuideLibrary = .bundled) -> [Guide] {
        let app = preferences.guides
        return prepared.value(app, library.revision) { make(app, library) }
    }

    /// The catalog of the shared library, or nothing while it is not ready. A screen with the emergency numbers must not wait for the guides.
    static func ready(_ app: AppLocale) -> [Guide]? {
        GuideLibrary.loaded?.revision.flatMap { prepared.ready(app.guides, $0) }
    }

    @concurrent static func prepare(_ app: AppLocale) async { _ = catalog(app) }

    private static func make(_ app: AppLocale, _ library: GuideLibrary) -> [Guide] {
        let guides = library.guides.map { document in
            var guide = Guide(document, app.language, region: app.region)
            if document.id == "silent-help", let help = app.resources.silentHelp,
               let text = help.text[app.language.rawValue] {
                guide.localHelp = text
                guide.sources.removeAll { $0.url == help.source }
                guide.sources.append(Source(title: "112Georgia", publisher: "112.gov.ge", region: app.region, checked: help.checked, url: help.source))
            }
            return guide
        }
        let order = GuideLibrary.urgentOrder
        let sorted = GuideDocument.Urgency.allCases.flatMap { urgency in
            guides.filter { $0.urgency == urgency }.sorted {
                let left = order.firstIndex(of: $0.id) ?? order.count, right = order.firstIndex(of: $1.id) ?? order.count
                return left == right ? $0.title.localizedStandardCompare($1.title) == .orderedAscending : left < right
            }
        }
        return [emergencyGuide(app)].compactMap(\.self) + sorted
    }

    /// Resolve references in the language of the steps. Only the current library can supply a destination.
    /// A caller that asks for many steps gives the complete catalog, because it takes time to make.
    func related(at step: Int, in app: AppLocale, library: GuideLibrary = .bundled, catalog: [Guide]? = nil) -> [Guide] {
        guard steps.indices.contains(step), !discreet || GuideTopics.routes[id] != nil else { return [] }
        if WeatherGuides.ids.contains(id) {
            return WeatherGuides.links(from: self, step: step, in: catalog ?? Guide.catalog(app, library: library))
                .filter { other in
                    !steps[step].links.contains(other.id) && !steps[step].destinations.contains { $0.id == other.id }
                }
        }
        let text = (step == 0 ? scope ?? "" : "") + " " + steps[step].text
        // The step numbers below belong to version one. New packages can reorder the steps.
        let routes: [String] = switch (version == 1 ? id : "", step) {
        case ("fall-alone", 0): ["older-fall"]
        case ("evacuate-or-shelter", 0): ["home-fire", "trapped-by-fire", "leave-now", "cannot-evacuate"]
        case ("evacuate-or-shelter", 1): ["earthquake"]
        case ("evacuate-or-shelter", 2...3): ["tsunami"]
        case ("evacuate-or-shelter", 4): ["flood-at-home", "car-in-flood"]
        case ("evacuate-or-shelter", 5): ["leave-now", "cannot-evacuate"]
        case ("evacuate-or-shelter", 6): ["chemical-release", "chemical-indoors", "chemical-exposure"]
        case ("evacuate-or-shelter", 7): ["radiation-emergency"]
        case ("evacuation", 2): ["gas-smell"]
        case ("evacuation", 0): ["leave-now", "cannot-evacuate", "evacuation-route-blocked"]
        case ("evacuation", 9): ["return-home"]
        case ("evacuation-shelter", 0): ["family-separated", "evacuation-with-infant"]
        case ("evacuation-by-car", 0), ("evacuation-no-car", 0): ["evacuation-route-blocked"]
        case ("evacuation-plan", 0): ["assisted-evacuation", "pets", "family-drill"]
        case ("family-separated", 0): ["missing-child", "school-reunification", "family-tracing"]
        case ("overloaded-networks", 2): ["share-status", "safe-location-sharing", "short-message"]
        case ("offline-library", 0), ("local-network", 0): ["shared-offline-library"]
        case ("offline-communication", 0): ["short-message", "verify-alert", "offline-phone"]
        case ("backup-communication", 0): ["communication-kit", "communication-schedule"]
        case ("walkie-talkies", 0): ["radio-procedure"]
        case ("radio-news", 0): ["verify-alert", "alert-updates"]
        case ("phone-unavailable", 0): ["borrowed-phone", "spare-phone"]
        case ("contact-plan", 0): ["communication-schedule", "neighbourhood-communication"]
        case ("chemical-release", 0): ["chemical-indoors", "chemical-exposure", "chemical-decontamination", "industrial-incident"]
        case ("chemical-indoors", 0): ["chemical-exposure", "gas-smell"]
        case ("missing-relative", 0): ["missing-child", "missing-vulnerable-adult"]
        case ("missed-check-in", 0): ["missing-child", "missing-vulnerable-adult", "missing-relative"]
        case ("no-communication", 0): ["offline-communication", "overloaded-networks", "phone-unavailable", "meeting-point"]
        case ("leave-now", 0): ["cannot-evacuate", "evacuation-no-car", "evacuation-by-car"]
        default: []
        }
        if isInjury && !library.guides.contains(where: { $0.id == id && $0.version == version }) { return [] }
        var ids = discreet ? GuideTopics.routes[id] ?? [] : routes + injuryRoutes(at: step)
        guard !ids.isEmpty || text.contains(where: "“«„”".contains) else { return [] }
        let language = app.guides.language
        if text.contains(where: "“«„”".contains) {
            for other in library.guides where !ids.contains(other.id) && other.id != id {
                guard let title = other.title[language.rawValue] ?? other.title["en"], Self.names(title, in: text) else { continue }
                ids.append(other.id)
            }
        }
        // A direct link can open a specific step. Do not add a second link to the start.
        let linked = Set(steps[step].links.map { $0.prefix { $0 != "#" } })
        return ids.compactMap { target in
            guard !linked.contains(target[...]), !steps[step].destinations.contains(where: { $0.id == target }),
                  !steps[step].entries.contains(where: { $0.guide == target }),
                  !steps[step].continuations.contains(where: { $0.guide == target }) else { return nil }
            guard let document = library.guides.first(where: { $0.id == target && (!isInjury || $0.discreet != true) }) else { return nil }
            var next = Guide(document, language, region: app.region)
            // Keep a linked first aid screen discreet while a sensitive guide is below it.
            if discreet { next.discreet = true }
            return next
        }
    }

    /// The regional catalog keeps this text next to the numbers that it contains.
    private static func emergencyGuide(_ app: AppLocale) -> Guide? {
        let resources = app.resources
        guard let source = resources.emergencySource, let checked = RegionalCatalog.bundled?.checked,
              let steps = resources.instructions?[app.language.rawValue] else { return nil }
        let contacts = resources.contacts.map { "\($0.number) \($0.service.title(app))" }
        let terms = app.text("fire accident police ambulance rescue help injury bleeding breathing gas")
        var call = Guide(id: "emergency-call", title: app.text("Emergency call · \(app.regionName(app.region))"), icon: "phone.fill",
                     keywords: (contacts + [terms]).joined(separator: " "), steps: steps.map { Step(text: $0) },
                     sources: [Source(title: source.host ?? "", publisher: "", region: app.region, checked: checked, url: source)])
        call.language = app.language
        return call
    }

    /// Older cards refer to other guides by their translated titles. New links use stable IDs.
    func destinations(at index: Int, in catalog: [Guide]) -> [OpenGuide] {
        let step = steps[index]
        let text = (index == 0 ? scope ?? "" : "") + " " + step.text
        var links = step.links
        for other in catalog where other.id != id && !links.contains(where: { $0 == other.id || $0.hasPrefix(other.id + "#") }) {
            if Self.names(other.title, in: text) {
                links.append(other.id)
            }
        }
        return links.compactMap { Guide.destination($0, in: catalog, allowDiscreet: true) }
    }

    /// The best guide first. Without a text, the complete catalog.
    static func matching(_ text: String, in app: AppLocale, library: GuideLibrary = .bundled) -> [Guide] {
        text.trimmed.isEmpty ? catalog(app, library: library) : GuideSearch.shared(app, library: library).find(text)
    }
}

extension Guide {
    func needsOutageScope(at index: Int) -> Bool {
        !actionFirst && (index == 0 || !steps[index].links.isEmpty) && Mode.blackout.guides.contains(id)
    }

    func instruction(at index: Int) -> String {
        let action = steps[index].spoken
        if needsOutageScope(at: index), let scope { return action + " " + scope }
        if discreet, !(actionFirst && index == 0), let scope { return action + " " + scope }
        guard !actionFirst, index == 0, let scope else { return action }
        return actionBeforeScope ? action + " " + scope : scope + " " + action
    }

    /// Finds an exact card title in the quotation marks of the guide languages.
    static func names(_ title: String, in text: String) -> Bool {
        // Most steps do not have the title, and one search is faster than five.
        text.contains(title) && ["“\(title)”", "«\(title)»", "„\(title)“", "„\(title)”", "”\(title)”"].contains { text.contains($0) }
    }

    init(_ guide: GuideDocument, _ requested: AppLanguage, region: String = AppLocale.worldwide) {
        let language = guide.language(requested)
        self.language = language
        id = guide.id
        title = guide.render(guide.title, language)
        icon = guide.symbol
        keywords = guide.render(guide.terms, language)
        actionFirst = guide.format == 2
        actionWarning = guide.format == 2 ? guide.callWarning.map { guide.render($0, language) } : nil
        format = guide.format
        scope = guide.scope.map { guide.render($0, language) }
        urgency = guide.urgency
        medical = guide.medical
        discreet = guide.discreet ?? false
        digitalSection = guide.digitalSection
        callWarning = discreet ? guide.callWarning : nil
        license = guide.license
        updated = guide.updated
        version = guide.version
        bundledContent = guide.bundledContent
        let regional = guide.steps.contains { $0.regional != nil }
        let cited = Set(guide.steps.flatMap { $0.regional?[region]?.support ?? $0.support ?? [] }.map(\.source))
        sources = guide.sources.filter { !regional || cited.contains($0.key) }.values.sorted { $0.title < $1.title }.map {
            Source(title: $0.title, publisher: $0.publisher, region: $0.region, checked: $0.checked, url: $0.url)
        }
        let firstScope = guide.format == 2 ? scope : nil
        let warning = actionWarning
        steps = guide.steps.enumerated().map { index, step in
            let regional = step.regional?[region]
            let text = guide.render(regional?.text ?? step.text, language)
            var speech = regional == nil ? step.speech.map { guide.render($0, language) } : nil
            if index == 0, let firstScope { speech = (speech ?? text) + " " + firstScope }
            if let warning { speech = warning + " " + (speech ?? text) }
            let continuations = (step.continuations ?? []).map {
                Continuation(label: guide.render($0.label, language), guide: $0.guide, step: $0.step - 1, content: $0.content)
            }
            return Step(text: text, speech: speech,
                        illustration: regional == nil ? step.illustration.map { ($0.name, guide.render($0.label, language)) } : nil,
                        destinations: (step.links?.destinations ?? []).map {
                            Step.Destination(label: guide.render($0.label, language), id: $0.guide, version: $0.version, index: $0.step - 1)
                        },
                        timerAction: step.timerAction.map { guide.render($0, language) },
                        timer: step.timer.flatMap(guide.seconds),
                        timerEnd: step.timerEnd.map { guide.render($0, language) },
                        rhythm: step.rhythm.flatMap { guide.values[$0]?.amount },
                        shortcuts: (step.shortcuts ?? []).map { ($0.step - 1, guide.render($0.label, language)) },
                        isRegional: regional != nil,
                        mentionsCPR: (regional?.text ?? step.text)["en"]?.contains("CPR") == true, anchor: step.anchor, links: step.links?.names ?? [],
                        choice: step.choice.map { guide.render($0, language) },
                        continuations: continuations,
                        choices: (step.choices ?? []).map {
                            Choice(label: guide.render($0.label, language), step: $0.step.map { $0 - 1 }, guide: $0.guide)
                        }, end: step.end == true, category: step.category.map { guide.render($0, language) },
                           entries: step.entries ?? [], next: step.next)
        }
    }
}

/// The guides, and one search field for the guides, the unlocked plan, the saved maps and the books. `docs/SEARCH.md` describes the order.
struct KnowledgeView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    var store = PackageStore.shared
    @State private var query = ""
    @State private var prepared: GuideSelection?
    @State private var indexed: GuideSelection?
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

    @ViewBuilder private func outdoorLink(in catalog: [Guide]) -> some View {
        if catalog.contains(where: { OutdoorTopic.allIDs.contains($0.id) }) {
            NavigationLink(value: GuideBrowser.Page.collection(.outdoors)) {
                let label = GuideGroup.outdoors.label(app)
                Label(label.title, systemImage: label.symbol)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("guides.outdoors")
        }
    }

    @ViewBuilder private var list: some View {
        // A signed update can withdraw a guide while this list is open.
        let revision = PackageStore.shared.guideRevision
        let packages = store.installed.values.filter { [.map, .book].contains($0.manifest.type) }.sorted { $0.id < $1.id }
        let selection = GuideSelection(app: app, revision: revision)
        // The emergency numbers must respond while the guides or the index are not ready.
        let search = indexed == selection ? GuideSearch.shared(app) : GuideSearch.ready(app)
        let found = words.isEmpty ? (prepared == selection ? Guide.catalog(app) : Guide.ready(app)) : search?.find(words)
        let cards = found ?? []
        List {
            EmergencyCall(compact: textSize.isAccessibilitySize && !words.isEmpty).id(Self.start)
            if words.isEmpty, session?.urgent != false, cards.contains(where: { GuideTopics.fireIDs.contains($0.id) }) {
                NavigationLink(value: GuideBrowser.Page.collection(.fire)) {
                    let label = GuideGroup.fire.label(app)
                    Label(label.title, systemImage: label.symbol)
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .accessibilityIdentifier("guide.fire-section")
            }
            if session?.urgent == false {
                Section {
                    NavigationLink(value: SearchTarget.question(words)) {
                        DetailLabel(title: app.text("Ask a question", table: "Answers"), detail: app.text("Passages from guides and books", table: "Answers"), symbol: "questionmark.bubble")
                    }
                    .accessibilityIdentifier("answers.open")
                }
            }
            if words.isEmpty, FirstAidSection.hasGuides(in: cards) {
                NavigationLink(value: GuideBrowser.Page.collection(.health)) {
                    Label(app.text("First aid", table: "GuideBrowser"), systemImage: "cross.case.fill")
                        .font(.headline).fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .accessibilityIdentifier("guides.firstAid")
            }
            // The offer of the download must not push the results down.
            if session?.urgent == false, words.isEmpty ? SpeechModels.hasRows(for: app.language.rawValue, in: store) : SpeechModels.package(for: app.language.rawValue, in: store.installed.values) != nil {
                Section { SpeechRows(store: store, input: speech, language: app.language.rawValue) { query = $0 } }
            }
            if words.isEmpty, session?.urgent != false, CoercionGuides.hasGuides(in: cards) {
                Section { CoercionLink() }
            }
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
                    outdoorLink(in: cards)
                }
            }
            if words.isEmpty, session?.urgent != false,
               cards.contains(where: { GuideTopics.membership[$0.id]?.contains(.waterSafety) == true }) {
                Section {
                    NavigationLink(value: GuideBrowser.Page.collection(.waterSafety)) {
                        let label = GuideGroup.waterSafety.label(app)
                        Label(label.title, systemImage: label.symbol)
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guides.waterSafety")
                }
            }
            Section {
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                }
                if words.isEmpty, session?.urgent != false, cards.contains(where: { WeatherGuides.ids.contains($0.id) }) {
                    WeatherLink()
                }
                if words.isEmpty, session?.urgent != false { outdoorLink(in: cards) }
                if found == nil {
                    GuidesLoading()
                } else if !words.isEmpty, search?.isUnavailable(words) == true {
                    Label(app.text("This guide is unavailable", table: "GuideBrowser"), systemImage: "info.circle")
                        .accessibilityIdentifier("guide.unavailable")
                } else if cards.isEmpty {
                    // One row, because the next sections can have results.
                    if search?.isUnavailableEmergency(words) == true {
                        Label(app.text("No matching guide available", table: "GuideBrowser"), systemImage: "exclamationmark.triangle")
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        DetailLabel(title: app.text("No results"),
                                    detail: search?.hasMedical == true
                                        ? app.text("Try another word.", table: "Guides")
                                        : app.text("Try another word. This set has no medical instructions."),
                                    symbol: "magnifyingglass", color: .secondary)
                    }
                }
                ForEach(cards) { GuideLink(guide: $0) }
            } header: {
                if words.isEmpty || !textSize.isAccessibilitySize { Text(app.text("Offline guides")) }
            }
            if !words.isEmpty { SearchResults(words: words, sources: sources) { opened = $0 } }
        }
        .discreetExit(!query.isEmpty, identifier: "search.quickClose") {
            speech.cancel()
            query = ""
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(app.text("Guides, places, books", table: "Search")))
        .scrollDismissesKeyboard(textSize.isAccessibilitySize ? .immediately : .automatic)
        .speechInput(speech, language: app.language.rawValue)
        // The cover hides the stop button.
        .onChange(of: opened != nil) { if $1 { speech.cancel() } }
        // A correction can replace the name of a place or a person.
        .autocorrectionDisabled()
        .task(id: SearchSources.Query(words: words, packages: packages, app: app)) {
            await sources.search(.init(words: words, packages: packages, app: app))
        }
        // The list makes only the visible rows, so the row for the wait cannot do this work.
        .task(id: selection) {
            await Guide.prepare(app)
            guard !Task.isCancelled else { return }
            prepared = selection
            await GuideSearch.prepare(app)
            if !Task.isCancelled { indexed = selection }
        }
        // A link with a value keeps its screen open when a lock or a withdrawal removes the row.
        .navigationDestination(for: WeatherLink.Route.self) { _ in WeatherGuideList() }
        .navigationDestination(for: CoercionLink.Route.self) { _ in CoercionGuides() }
        .navigationDestination(for: GuideBrowser.Page.self) { GuideBrowser(page: $0) }
        .navigationDestination(for: SearchTarget.self) { SearchTargetView(target: $0) }
        .fullScreenCover(item: $opened) { SearchCover(target: $0) }
    }
}

/// The guides on a screen depend on these settings and on the installed updates.
struct GuideSelection: Hashable {
    let app: AppLocale
    let revision: Int
}

/// A row for the short time before the guides are ready. The other rows of the screen stay usable.
struct GuidesLoading: View {
    @Environment(\.appLocale) private var app
    var done: () -> Void = {}

    var body: some View {
        ProgressView().frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityIdentifier("guides.loading")
            .task {
                await Guide.prepare(app)
                done()
            }
    }
}

struct CoercionLink: View {
    struct Route: Hashable {}
    @Environment(\.appLocale) private var app

    var body: some View {
        NavigationLink(value: Route()) {
            Label(app.text("Abduction, hostages and coercion", table: "Search"), systemImage: "hand.raised.fill")
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("guides.coercion")
    }
}

struct CoercionGuides: View {
    @Environment(\.appLocale) private var app

    nonisolated static let groups = CoercionTopics.groups

    nonisolated static func hasGuides(in cards: [Guide]) -> Bool {
        cards.contains { CoercionTopics.ids.contains($0.id) }
    }

    private var headings: [String] {
        [app.text("In danger now", table: "Search"), app.text("Family and witnesses", table: "Search"),
         app.text("Coercion and exploitation", table: "Search"), app.text("After release", table: "Search"),
         app.text("Prevention", table: "Search")]
    }

    // A different package version can have a different last step.
    nonisolated static func helperStep(for guide: Guide) -> Int? {
        let versions = ["forced-marriage": 2, "forced-labour": 3, "sexual-exploitation": 1, "forced-crime": 1]
        guard versions[guide.id] == guide.version, guide.discreet else { return nil }
        return guide.steps.indices.last
    }

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        let cards = Dictionary(uniqueKeysWithValues: Guide.catalog(app).map { ($0.id, $0) })
        List {
            EmergencyCall()
            if app.guides.language != app.language {
                LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
            }
            ForEach(Self.groups.indices, id: \.self) { index in
                let group = Self.groups[index].compactMap { cards[$0] }
                if !group.isEmpty {
                    Section(headings[index]) {
                        ForEach(group) { guide in
                            GuideLink(guide: guide)
                            if let step = Self.helperStep(for: guide) {
                                NavigationLink(value: SearchTarget.step(guide, step)) {
                                    Label(app.text("Helping someone else", table: "Search"), systemImage: "person.2")
                                        .accessibilityHint(guide.title)
                                }
                                .accessibilityIdentifier("helper.\(guide.id)")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(app.text("Guides"))
        .navigationBarTitleDisplayMode(.inline)
        .discreetExit(true, identifier: "coercion.quickClose")
    }
}

extension View {
    /// A search can reveal a risk before the reader opens a guide.
    func discreetExit(_ active: Bool, identifier: String, clear: @escaping () -> Void = {}) -> some View {
        modifier(DiscreetExit(active: active, identifier: identifier, clear: clear))
    }
}

private struct DiscreetExit: ViewModifier {
    @Environment(\.appLocale) private var app
    let active: Bool
    let identifier: String
    let clear: () -> Void

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if active {
                Button {
                    clear()
                    Notification.Name.closeDiscreetScreens()
                } label: {
                    Label(app.text("Quick close", table: "DiscreetGuides"), systemImage: "xmark")
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.borderedProminent).tint(.red).controlSize(.large)
                .accessibilityIdentifier(identifier)
                .padding(.horizontal)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    clear()
                    Notification.Name.closeDiscreetScreens()
                }
            }
        }
    }
}

struct EmergencyCall: View {
    var compact = false
    /// The identity of the row without a number, for a scroll. The other rows have the number.
    static let noNumber = "call.none"
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.appLocale) private var app
    var body: some View {
        let contacts = app.resources.contacts
        if contacts.isEmpty {
            DetailLabel(title: app.regionName(app.region), detail: app.text("No verified emergency number for this region. Only general guides are available."), symbol: "info.circle", color: .secondary).id(Self.noNumber)
        }
        if textSize.isAccessibilitySize && !contacts.isEmpty {
            Text(app.regionName(app.region)).font(.subheadline).foregroundStyle(.secondary)
        }
        ForEach(contacts) { contact in
            if let url = URL(string: "tel:\(contact.number)") {
                Link(destination: url) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: "phone.fill").foregroundStyle(.red)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.text("Call \(contact.number)")).font(.headline).foregroundStyle(Color.primary)
                            Text(textSize.isAccessibilitySize ? contact.service.title(app) : "\(contact.service.title(app)) · \(app.regionName(app.region))")
                                .font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    }
                    .dynamicTypeSize(...(compact ? DynamicTypeSize.xxxLarge : .accessibility5))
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
struct CallItem: View {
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
    struct Countdown: Equatable, Identifiable {
        let id: String
        let guide: String
        let version: Int
        let title: String
        let action: String?
        let length: TimeInterval
        let end: Date
    }

    var guide: Guide
    var step = 0
    var timers: [String: Countdown] = [:]
    /// A restored guide can open in a new sheet after the lock cleared the urgent session.
    var fromUrgentGuides = false
    /// A reviewed continuation must not lead back into an action already completed.
    var entryStep = 0
    private(set) var history: [(Guide, Int, [Int: Int], Int)] = []
    var position: String { "\(guide.id).\(guide.version).\(step)" }

    mutating func follow(_ destination: Guide, step index: Int) {
        guard destination.steps.indices.contains(index) else { return }
        remember()
        jumps = [:]
        guide = destination
        entryStep = index
        step = index
    }

    private mutating func remember() {
        history.append((guide, step, jumps, entryStep))
        if history.count > 64 { history.removeFirst() }
    }

    mutating func back() {
        if let previous = history.popLast() {
            (guide, step, jumps, entryStep) = previous
        } else {
            goBack()
        }
    }

    func destinations(in library: GuideLibrary, language: AppLanguage, region: String = AppLocale.worldwide) -> [(label: String, guide: Guide, index: Int)] {
        guard !guide.discreet,
              !library.withdrawals.contains(guide.id, guide.version) else { return [] }
        let current = guide.steps[step]
        var results: [(label: String, guide: Guide, index: Int)] = []
        for link in current.destinations {
            guard let document = library.guides.first(where: { $0.id == link.id && $0.version == link.version }),
                  document.steps.indices.contains(link.index), document.discreet != true else { continue }
            results.append((link.label, Guide(document, language, region: region), link.index))
        }
        return results
    }

    var jumps: [Int: Int] = [:]
    var canGoBack: Bool { !history.isEmpty || previous != nil }

    var canAdvance: Bool { next != nil }

    mutating func advance(to target: Int) {
        let current = guide.steps[step]
        guard guide.steps.indices.contains(target),
              target == next || (selecting && choices.contains(target)) || current.choices.contains(where: { $0.step == target }) else { return }
        // After a jump to another guide, Back must return through these steps before it leaves the guide.
        if !history.isEmpty { remember() }
        if guide.actionFirst || target != next || target != step + 1 { jumps[target] = step }
        step = target
    }

    mutating func jump(to destination: Int) {
        guard guide.steps[step].shortcuts.contains(where: { $0.step == destination }),
              destination > step, path.contains(destination) else { return }
        if !history.isEmpty { remember() }
        jumps[destination] = step
        step = destination
    }

    mutating func goBack() {
        guard let previous else { return }
        jumps.removeValue(forKey: step)
        step = previous
    }

    var id: String { guide.id }
    var routeID: String { "\(id)#\(step)" }

    /// A choice replaces the linear sequence with the selected branch. Never continue into a different notice.
    var choices: [Int] { guide.steps.indices.filter { guide.steps[$0].choice != nil } }
    var selecting: Bool { step == 0 && !choices.isEmpty }
    var previous: Int? {
        guard step > entryStep else { return nil }
        if let last = jumps[step] { return last }
        if guide.steps[step].choice != nil || guide.steps.contains(where: { !$0.choices.isEmpty }) { return entryStep }
        return step - 1
    }
    var next: Int? {
        guard guide.steps[step].hasNext, step + 1 < guide.steps.count, guide.steps[step + 1].choice == nil else { return nil }
        return guide.steps[step].next.map { $0 - 1 } ?? (step + 1)
    }

    var path: Range<Int> {
        let start = choices.last { $0 <= step } ?? 0
        return start ..< (choices.first { $0 > step } ?? guide.steps.count)
    }

    var spoken: String {
        let current = guide.steps[step]
        let text = current.spoken
        if guide.isFamily && !guide.hasChoices { return guide.spokenStep(step) }
        guard guide.readScopeAtEachStep, !guide.needsOutageScope(at: step) else { return guide.instruction(at: step) }
        return [guide.scope, guide.steps[path.lowerBound].choice, text].compactMap { $0 }.joined(separator: " ")
    }

    static func == (one: Self, other: Self) -> Bool {
        one.id == other.id && one.step == other.step && one.timers == other.timers && one.jumps == other.jumps && one.entryStep == other.entryStep
            && one.fromUrgentGuides == other.fromUrgentGuides
    }
}

extension GuideDocument.Link {
    func destination(in library: GuideLibrary, language: AppLanguage, region: String = AppLocale.worldwide) -> OpenGuide? {
        guard step > 1, let document = library.destination(guide, step: step - 1, content: content) else { return nil }
        return OpenGuide(guide: Guide(document, language, region: region), step: step - 1, entryStep: step - 1)
    }
}

extension Notification.Name {
    /// Closes each screen above the start screen. A discreet guide can be open in the tabs, in a sheet, in a tool or in the setup.
    static let quickClose = Notification.Name("luchina.quickClose")
    /// Closes only the urgent guides, for example before a function that the system asked for.
    static let closeUrgentGuides = Notification.Name("luchina.closeUrgentGuides")

    static func closeDiscreetScreens() {
        // An animation would show the guide for a moment longer.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { NotificationCenter.default.post(name: .quickClose, object: nil) }
    }
}

/// Keep the guide in silent mode. A late voice lookup must not read a previous instruction.
@MainActor @Observable
final class GuideReader: NSObject, AVSpeechSynthesizerDelegate {
    @ObservationIgnored private let speaker = AVSpeechSynthesizer()
    private var lookup: Task<Void, Never>?
    private var current: ObjectIdentifier?
    var active: Bool { lookup != nil || current != nil }
    private(set) var voiceUnavailable = false

    /// The task ends when voice selection finishes, before any speech has to finish.
    @discardableResult
    func read(_ text: String, language: String) -> Task<Void, Never> {
        stop()
        let selection = Task { [weak self] in
            let voice = await Task.detached { PhraseSpeaker.voice(for: language) }.value
            guard let self, !Task.isCancelled else { return }
            lookup = nil
            guard let voice else {
                voiceUnavailable = true
                return
            }
            let speech = AVSpeechUtterance(string: text)
            speech.voice = voice
            current = ObjectIdentifier(speech)
            speaker.delegate = self
            speaker.speak(speech)
        }
        lookup = selection
        return selection
    }

    func stop() {
        lookup?.cancel()
        lookup = nil
        voiceUnavailable = false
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
    @Environment(\.dynamicTypeSize) private var textSize
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    @State private var place: OpenGuide
    @State private var trail: [OpenGuide] = []
    private var sensitive: Bool { guide.discreet || trail.contains { $0.guide.discreet } }
    @State private var reader = GuideReader()
    @State private var rhythm = Rhythm()
    @State private var asksToRead = false
    @State private var showsHomePlan = false
    @State private var showsQuakeCheck = false
    @Environment(\.inUrgentGuides) private var inUrgentGuides
    @AccessibilityFocusState private var reading: Bool
    @AccessibilityFocusState private var focusedChoice: Int?
    private var guide: Guide { place.guide }
    @State private var showTimer = false
    private var activeTimers: [OpenGuide.Countdown] {
        let library = GuideLibrary.bundled
        return place.timers.values.filter {
            !library.withdrawals.contains($0.guide, $0.version)
        }.sorted { $0.end < $1.end }
    }
    private var activeCountdown: OpenGuide.Countdown? { activeTimers.first }

    private var step: Int { place.step }
    private var weather: Bool { WeatherGuides.ids.contains(guide.id) }

    private var position: Int { step - place.path.lowerBound + 1 }
    private var count: Int { place.path.count }
    private var isWithdrawn: Bool {
        _ = PackageStore.shared.guideRevision
        let library = GuideLibrary.bundled
        return library.withdrawals.contains(guide.id, guide.version)
    }

    init(guide: Guide) { self.init(place: OpenGuide(guide: guide)) }

    init(place: OpenGuide) {
        _place = State(initialValue: place)
    }

    var body: some View {
        VStack(spacing: 0) {
            // The call button in the bar above is on the screen in each step, so the note is there too.
            if guide.gasWarning && !isWithdrawn {
                Text(app.guides.text("Call only away from gas", table: "GuideBrowser"))
                    .font(.subheadline.bold()).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide.safeCall")
            }
            if sensitive {
                callNote.font(.footnote).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal).padding(.vertical, 4)
                    .accessibilityIdentifier("guide.callNote")
            }
            if !isWithdrawn, let warning = guide.actionWarning {
                Text(warning).font(.footnote.bold()).foregroundStyle(.red)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal).padding(.vertical, 4)
                    .accessibilityIdentifier("guide.callWarning")
            }
            if reader.voiceUnavailable && !isWithdrawn {
                Label(app.text("This iPhone has no voice for this language, so the app cannot read the text aloud.", table: "Notice"), systemImage: "speaker.slash")
                    .font(.footnote).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal).padding(.vertical, 4)
                    .accessibilityIdentifier("guide.voiceUnavailable")
            }
            if isWithdrawn {
                List {
                    EmergencyCall()
                    DetailLabel(title: app.text("This guide was withdrawn", table: "Packages"),
                                detail: app.text("It contains an error. Do not follow its steps.", table: "Packages"),
                                symbol: "exclamationmark.octagon.fill", color: .red)
                        .accessibilityIdentifier("guide.withdrawn")
                }
                if sensitive { quickClose.padding(.horizontal).padding(.vertical, 8) }
            } else {
                if let countdown = activeCountdown {
                    Button {
                        showTimer = true
                    } label: {
                        CountdownLabel(countdown: countdown)
                    }
                    .accessibilityIdentifier("guide.countdown")
                    .sheet(isPresented: $showTimer) {
                        List {
                            ForEach(activeTimers) { timer in
                                Section(timer.title) {
                                    CountdownLabel(countdown: timer)
                                    if let action = timer.action { Text(action) }
                                    Button(app.text("Stop the timer", table: "Guides")) {
                                        place.timers[timer.id] = nil
                                        if activeTimers.isEmpty { showTimer = false }
                                    }
                                }
                            }
                        }
                    }
                }
                ScrollViewReader { proxy in
                    instructions
                    if !place.selecting { stepControls(proxy) } else if sensitive { quickClose }
                }
            }
        }
        .id(place.position)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(isWithdrawn || place.selecting ? guide.title : app.text("Step \(position) of \(count)"))
        .fullScreenCover(isPresented: $showsHomePlan) { SearchCover(target: .record(.home)) }
        .fullScreenCover(isPresented: $showsQuakeCheck) { SearchCover(target: .record(.quake)) }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { if guide.showsEmergencyCall(at: step) { CallItem() } } }
        .onChange(of: place.position) {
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
        // The reset can come in a step without a rhythm.
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.mediaServicesWereResetNotification).receive(on: RunLoop.main)) { _ in
            rhythm.renewSound()
        }
        .onChange(of: place, initial: true) { _, current in
            var resume = current
            resume.fromUrgentGuides = inUrgentGuides || current.fromUrgentGuides
            session?.guide = sensitive ? nil : resume
        }
        .onDisappear {
            reader.stop()
            rhythm.stop()
            // A related guide can already be open when its parent disappears.
            if session?.guide?.id == guide.id || session?.guide == nil || sensitive {
                session?.guide = nil
                session?.leaveGuide()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            rhythm.stop()
            reader.stop()
            // The lock keeps Settings and the tour open, and the setup has no lock.
            if sensitive { closeQuickly() }
        }
    }

    private var digital: Bool { guide.digitalSection != nil }

    private var readWarning: String {
        digital ? app.text("Read aloud? People nearby or a microphone may pick up the sound.", table: "DigitalSafety")
            : app.text("Read aloud? People nearby can hear it.", table: "DiscreetGuides")
    }

    private var callNote: Text {
        if digital { return Text(guide.callWarning?[app.language.rawValue] ?? app.text("Calls can appear in the call history.", table: "DigitalSafety")) }
        if GuideTopics.membership[guide.id]?.contains(.violence) == true {
            return Text(app.text("Calls may stay in the call history of the phone.", table: "GuideBrowser"))
        }
        return Text(guide.callWarning?[app.language.rawValue] ?? app.text("The call stays in the call history of the phone.", table: "DiscreetGuides"))
    }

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
        Notification.Name.closeDiscreetScreens()
    }

    private func readAloud() {
        let text = [place.spoken, step == 0 ? guide.localHelp : nil].compactMap { $0 }.joined(separator: " ")
        reader.read(text, language: guide.language.rawValue)
    }

    private func open(_ next: OpenGuide) {
        reader.stop()
        rhythm.stop()
        if let earlier = trail.firstIndex(where: { $0.guide.id == next.guide.id && $0.step == next.step }) {
            place = trail[earlier]
            trail.removeSubrange(earlier...)
        } else {
            trail.append(place)
            place = next
        }
    }

    private func finish() {
        if let previous = trail.popLast() { place = previous } else { dismiss() }
    }

    private var usesSafetyRoutes: Bool {
        GuideTopics.routes[guide.id] == nil && (sensitive || GuideTopics.membership[guide.id]?.contains(.safety) == true)
    }

    @ViewBuilder private var routes: some View {
        let links = usesSafetyRoutes ? guide.destinations(at: step, in: Guide.catalog(app)) : []
        ForEach(links, id: \.routeID) { target in
            Button { open(target) } label: {
                Label(target.guide.title, systemImage: "arrow.right.circle").frame(minHeight: 44)
            }.accessibilityIdentifier("guide.link.\(target.id)")
        }
        if let previous = trail.last, !GuideLibrary.bundled.withdrawals.contains(previous.id, previous.guide.version) {
            Button { finish() } label: {
                Label(previous.guide.title, systemImage: "arrow.uturn.backward").frame(minHeight: 44)
            }.accessibilityIdentifier("guide.return")
        }
    }

    private var instructions: some View {
        List {
            Section {
                // Large text must not push the rhythm off the first screen. A landscape screen is too short for both.
                if verticalSize != .compact { rhythmControl }
                VStack(alignment: .leading, spacing: 16) {
                    if !guide.discreet { heading }
                    if let category = guide.steps[step].category {
                        Text(category).font(.headline).accessibilityAddTraits(.isHeader)
                    }
                    Text(guide.steps[step].text)
                        .font(guide.discreet && textSize.isAccessibilitySize ? .body.weight(.medium) : .title2.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(place.selecting ? place.spoken : app.text("Step \(position) of \(count). \(place.spoken)"))
                        .accessibilityFocused($reading)
                        .accessibilityIdentifier("guide.instruction")
                    if step == 0, let help = guide.localHelp {
                        Text(help).fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("guide.localHelp")
                    }
                    if let image = guide.steps[step].illustration {
                        Image(image.name).resizable().scaledToFit().accessibilityLabel(image.label)
                    }
                    if guide.discreet { heading }
                    if !scopeFirst { scope.accessibilityHidden(guide.isFamily || (guide.actionFirst || guide.actionBeforeScope || weather || !guide.discreet) && step == 0) }
                }
                .padding(.vertical, 8)
                shortcuts
                if place.selecting {
                    ForEach(place.choices, id: \.self) { index in
                        Button { place.advance(to: index) } label: {
                            Text(guide.steps[index].choice ?? "").fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }
                        .accessibilityIdentifier("guide.choice.\(index)")
                    }
                }
                destinations
                routes
                if verticalSize == .compact { rhythmControl }
                if let length = guide.steps[step].timer {
                    StepTimer(length: length, place: $place)
                }
                let links = place.destinations(in: .bundled, language: app.guides.language, region: app.region)
                ForEach(links.indices, id: \.self) { index in
                    let link = links[index]
                    Button {
                        place.follow(link.guide, step: link.index)
                    } label: {
                        Label(link.label, systemImage: "arrow.turn.down.right")
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guide.jump.\(link.guide.id).\(link.index + 1)")
                }
                if !usesSafetyRoutes && !sensitive && !guide.steps[step].entries.isEmpty {
                    entryLinks
                }
                if guide.format == 1, !usesSafetyRoutes, !sensitive, !guide.steps[step].links.isEmpty {
                    RelatedGuides(links: guide.steps[step].links)
                }
                if guide.id == "water-supply", step == 0, let session, !session.urgent,
                   !session.hidden, session.household != nil {
                    NavigationLink {
                        if let household = session.household, !session.hidden, !session.urgent {
                            StocksView(plan: household)
                        }
                    } label: {
                        Label(app.text("Daily needs"), systemImage: "drop")
                    }
                    .accessibilityIdentifier("guide.waterStocks")
                }
                if step == 0, !sensitive {
                    ForEach(Tool.all.filter { $0.guides.contains(guide.id) && $0.isAvailable() }) { tool in
                        NavigationLink { tool.screen() } label: {
                            Label(tool.title(app), systemImage: tool.symbol)
                                .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("guide.tool.\(tool.id)")
                    }
                }
                if WaterCollectionView.guideSteps[guide.id] == step, session?.urgent != true { WaterCollectionGuideLink() }
                // The link asks for the identity if the plan is locked. The urgent guides must not open the plan.
                if guide.id == "home-fire-plan", step == 0, !inUrgentGuides, let session, !session.urgent, !session.hidden {
                    // The public tab has no cover, so private screens must not open in its stack.
                    Button { showsHomePlan = true } label: {
                        Label(app.text("Home plan", table: "Home"), systemImage: "square.split.bottomrightquarter")
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guide.homePlan")
                }
                // These steps are about the furniture. The check follows the same rules as the home plan.
                if guide.id == "earthquake-prepare", (3 ... 5).contains(step), !inUrgentGuides, let session, !session.urgent, !session.hidden {
                    Button { showsQuakeCheck = true } label: {
                        Label(app.text("Check my rooms", table: "Quake"), systemImage: "checklist")
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guide.quakeCheck")
                }
                if step == 0, session?.urgent != true, NoticeView.guides.contains(guide.id) {
                    NavigationLink { NoticeView() } label: {
                        Label(app.text("Read a notice", table: "Notice"), systemImage: "text.viewfinder").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("guide.notice")
                }
                if let session, !session.urgent, !session.hidden {
                    GuideFunctionLinks(guide: guide.id, step: step)
                }
                Group {
                    if sensitive || !guide.hasSpeechControl || place.selecting {
                        Button(app.text("Read aloud"), systemImage: "speaker.wave.2.fill") {
                            if sensitive { asksToRead = true } else { readAloud() }
                        }
                        .accessibilityIdentifier("guide.read")
                    }
                }
                // A dialog at the row is too small for large text.
                .alert(readWarning, isPresented: $asksToRead) {
                    Button(app.text("Read aloud"), action: readAloud)
                    // The question covers the button at the bottom.
                    Button(app.text("Quick close", table: "DiscreetGuides"), role: .destructive, action: closeQuickly)
                    Button(app.text("Cancel"), role: .cancel) {}
                } message: {
                    Text(app.text("The other person on a call can hear the app read aloud. Do not play audio if it could put anyone in danger.", table: "Search"))
                }
                ForEach(usesSafetyRoutes ? [] : guide.related(at: step, in: app)) { other in
                    NavigationLink { GuideView(guide: other) } label: {
                        Label(other.title, systemImage: other.icon).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityIdentifier("guide.related.\(other.id)")
                }
                ForEach(guide.categories(at: step), id: \.self) { index in
                    if index != step, let category = guide.steps[index].category {
                        Button(category) { place.step = index }
                            .accessibilityIdentifier("guide.category.\(index)")
                    }
                }
                let models = VisualScene.guideScenes(for: guide, step: step, in: .bundled)
                if guide.showsOutdoorSheet {
                    ForEach(models) { scene in
                        OutdoorStudyLink(scene: scene, stopReading: reader.stop)
                    }
                } else if !models.isEmpty {
                    VisualizationDisclosure(guideScenes: models)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if guide.medical {
                        Text(app.text("Not reviewed by a medical professional.", table: "Guides")).font(.subheadline.bold())
                            .accessibilityIdentifier("guide.disclaimer")
                    }
                    if guide.showsViolenceNotice {
                        Text(app.text("Not reviewed by a specialist in support for victims of violence.", table: "DiscreetGuides")).font(.subheadline.bold())
                            .accessibilityIdentifier("guide.supportDisclaimer")
                    }
                    if !sensitive { references }
                }
            }
            if sensitive {
                callNote
                Text(digital ? app.text("Quick close does not stop monitoring or clear call or browser history.", table: "DigitalSafety")
                    : app.text("Quick close does not erase call, message or browser history. Links may leave traces.", table: "GuideBrowser"))
                    .font(.subheadline).accessibilityIdentifier("guide.traces")
                if guide.id == "cannot-call-safely" || guide.id == "violence-at-home-now" {
                    TextServiceSection()
                }
            }
            if digital { digitalLinks }
            if guide.showsEmergencyCall(at: step) { EmergencyCall() }
            if ["gas-smell", "gas-leak-outside", "gas-appliance-fault", "carbon-monoxide"].contains(guide.id) {
                Section {
                    if let line = app.resources.gasService {
                        let service = app.guides.text("Gas emergency service", table: "GuideBrowser")
                        Text(app.guides.text("Only for \(line.operatorName) customers in its service area. For danger to people, call emergency services first.", table: "GuideBrowser"))
                        Text(verbatim: "\(service) · \(line.number)")
                            .accessibilityLabel(Text(service + " " + line.number.map(String.init).joined(separator: " ")))
                        Link(app.text("Source · \(app.regionName(app.region)) (online)"), destination: line.source)
                        Text(app.text("\(app.regionName(app.region)) · Checked on \(line.checked)", table: "Guides"))
                    } else {
                        Text(app.guides.text("From safety, check your gas bill for the supplier’s emergency number. For danger to people call emergency services immediately.", table: "GuideBrowser"))
                    }
                }
            }
            let suppliers = WaterSupplier.directory(region: app.region, guide: guide.id)
            if step == 0, !suppliers.isEmpty {
                Section(app.text("Check your water supplier on your bill", table: "GuideBrowser")) {
                    ForEach(suppliers) { supplier in
                        LabeledContent(supplier.name, value: supplier.number)
                    }
                    if let url = URL(string: "https://gnerc.org/en/sector-participants/water/bazris-monatsileta-reestri-water") {
                        Link("GNERC", destination: url)
                    }
                }
            }
            HelplineSection(guide: guide.id)
            if sensitive {
                VStack(alignment: .leading, spacing: 4) { references }
                    .font(.footnote).buttonStyle(.borderless)
            }
        }
    }

    /// A landscape screen is too short for the scope and two lines of the action. The title still names the subject.
    private var scopeFirst: Bool {
        step == 0 && verticalSize != .compact && !guide.discreet && !guide.actionFirst && !guide.familyActionFirst && !guide.actionBeforeScope && !weather
    }

    @ViewBuilder private var heading: some View {
        Text(guide.title).font(.headline).foregroundStyle(.secondary).dynamicTypeSize(...DynamicTypeSize.accessibility1)
        if scopeFirst { scope.dynamicTypeSize(...DynamicTypeSize.accessibility1).accessibilityHidden(true) }
        if let choice = guide.steps[place.path.lowerBound].choice {
            Text(choice).font(.headline).accessibilityAddTraits(.isHeader)
        }
        if !place.selecting {
            ProgressView(value: Double(position), total: Double(count)).accessibilityHidden(true)
        }
    }

    @ViewBuilder private var digitalLinks: some View {
        let related = DigitalSection.related(to: guide.id, in: Guide.catalog(app))
            .filter { !guide.steps[step].links.contains($0.id) }
        if !related.isEmpty {
            Section(app.text("Related guides", table: "GuideBrowser")) {
                ForEach(related) { card in
                    NavigationLink {
                        GuideView(guide: card)
                    } label: {
                        Label(card.title, systemImage: card.icon).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("related.\(card.id)")
                }
            }
        }
        // Let the reader return to a warning without skipping unread steps.
        if step > 1 {
            DisclosureGroup(app.text("Steps — \(guide.steps.count)")) {
                ForEach(0 ..< step, id: \.self) { index in
                    Button {
                        place.step = index
                    } label: {
                        VStack(alignment: .leading) {
                            Text(app.text("Step \(index + 1) of \(guide.steps.count)")).font(.headline)
                            Text(guide.steps[index].text).lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("guide.return.\(index)")
                }
            }
        }
    }

    @ViewBuilder private var references: some View {
        ForEach(guide.sources) { source in
            if source.publisher.isEmpty {
                Link(destination: source.url) {
                    Text(app.text("Source · \(app.regionName(source.region)) (online)")).multilineTextAlignment(.leading)
                }.frame(minHeight: 44)
                Text(app.text("Checked on \(source.checked). Luchina summary · GPL-3.0-or-later."))
            } else {
                Link(destination: source.url) {
                    Text("\(source.publisher) · \(source.title)").multilineTextAlignment(.leading)
                }.frame(minHeight: 44)
                Text(app.text("\(app.regionName(source.region)) · Checked on \(source.checked)", table: "Guides"))
            }
        }
        if let updated = guide.updated {
            Text(app.text("Luchina guide · \(guide.license) · \(updated)", table: "Guides"))
        }
    }

    @ViewBuilder private var rhythmControl: some View {
        if let rate = guide.steps[step].rhythm { RhythmControl(rhythm: rhythm, rate: rate) }
    }

    @ViewBuilder private var entryLinks: some View {
        let _ = PackageStore.shared.guideRevision
        let library = GuideLibrary.bundled
        let language = app.guides.language
        ForEach(guide.steps[step].entries, id: \.guide) { entry in
            if let target = entry.destination(in: library, language: language, region: app.region) {
                NavigationLink {
                    GuideView(place: target)
                } label: {
                    Label(entry.label[language.rawValue] ?? target.guide.title, systemImage: target.guide.icon)
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .accessibilityIdentifier("guide.link.\(entry.guide).\(entry.step)")
            }
        }
    }

    @ViewBuilder private var shortcuts: some View {
        ForEach(guide.steps[step].shortcuts, id: \.step) { choice in
            Button { place.jump(to: choice.step) } label: {
                Label(choice.label, systemImage: "arrow.turn.down.right")
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
            }
            .accessibilityIdentifier("guide.jump.\(choice.step + 1)")
        }
    }

    @ViewBuilder private var scope: some View {
        if let scope = guide.scope { Text(scope).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
    }

    /// Links have no independent content. A withdrawal removes the related button.
    @ViewBuilder private var destinations: some View {
        let current = guide.steps[step]
        ForEach(current.choices, id: \.self) { choice in
            if let target = choice.step {
                Button { place.advance(to: target) } label: {
                    Label(choice.label, systemImage: "arrow.turn.down.right")
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .id("choice.\(target)")
                .accessibilityFocused($focusedChoice, equals: target)
                .accessibilityIdentifier("guide.choice.\(target + 1)")
            } else if let id = choice.guide, !sensitive {
                RelatedGuides(links: [id], label: choice.label)
            }
        }
        ForEach(current.continuations, id: \.self) { link in
            related(link.guide, label: link.label, step: link.step, content: link.content)
        }
        if guide.format == 2, !usesSafetyRoutes, !sensitive, !current.links.isEmpty {
            RelatedGuides(links: current.links)
        }
    }

    @ViewBuilder private func related(_ id: String, label: String, step: Int = 0, content: String? = nil) -> some View {
        if !sensitive, let document = GuideLibrary.bundled.destination(id, step: step, content: content) {
            let target = Guide(document, app.guides.language, region: app.region)
            NavigationLink {
                GuideView(place: OpenGuide(guide: target, step: step, entryStep: step))
            } label: {
                Label(label, systemImage: target.icon)
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
            }
            .id("guide.link.\(id).\(step + 1)")
            .accessibilityIdentifier("guide.link.\(id)" + (content == nil ? "" : ".\(step + 1)"))
        }
    }

    // The instruction needs the screen space at accessibility sizes. Keep the complete
    // name for VoiceOver even when there is only room for the symbol.
    @ViewBuilder private func stepLabel(_ title: String, symbol: String) -> some View {
        ViewThatFits(in: .horizontal) {
            Label(title, systemImage: symbol).fixedSize()
            Label(title, systemImage: symbol).labelStyle(.iconOnly)
        }
        .accessibilityLabel(title)
    }

    private var firstCareLink: String? {
        guard textSize.isAccessibilitySize, guide.format == 2, !sensitive, !usesSafetyRoutes,
              !place.canAdvance, guide.steps[step].choices.isEmpty,
              GuideTopics.membership[guide.id]?.contains(.waterSafety) == true else { return nil }
        let _ = PackageStore.shared.guideRevision
        let library = GuideLibrary.bundled
        let current = guide.steps[step]
        for link in current.continuations {
            if library.destination(link.guide, step: link.step, content: link.content) != nil {
                return "\(link.guide).\(link.step + 1)"
            }
        }
        return current.links.first { library.destination($0) != nil }
    }

    private func stepControls(_ proxy: ScrollViewProxy) -> some View {
        // A landscape screen is too short for two rows.
        let layout = verticalSize == .compact ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout(spacing: 8))
        return GlassEffectContainer {
            layout {
                if sensitive { quickClose }
                HStack {
                    if place.canGoBack {
                        Button(app.text("Back"), systemImage: "chevron.backward") { place.back() }
                            .labelStyle(.iconOnly).buttonStyle(.glass)
                            .accessibilityLabel(app.text("Previous step")).accessibilityIdentifier("guide.previous")
                    }
                    if guide.hasSpeechControl && !sensitive {
                        Button(reader.active ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"),
                               systemImage: reader.active ? "stop.fill" : "speaker.wave.2.fill") {
                            if reader.active { reader.stop() } else { readAloud() }
                        }
                        .labelStyle(.iconOnly).buttonStyle(.glass)
                        .accessibilityIdentifier(reader.active ? "guide.stopReading" : "guide.read")
                    }
                    Spacer()
                    if let target = guide.steps[step].choices.compactMap(\.step).first {
                        // The reader may need several swipes to reach the choices at large sizes.
                        // Only the row for a specific situation changes the step.
                        Button {
                            proxy.scrollTo("choice.\(target)", anchor: .top)
                            focusedChoice = target
                        } label: {
                            stepLabel(app.text("Choices", table: "GuideBrowser"), symbol: "arrow.down")
                        }
                        .buttonStyle(.glassProminent)
                        .accessibilityIdentifier("guide.choices")
                    } else {
                        if let link = firstCareLink {
                            Button(app.text("Choices", table: "GuideBrowser"), systemImage: "arrow.down") {
                                proxy.scrollTo("guide.link.\(link)", anchor: .top)
                            }
                            .labelStyle(.iconOnly).buttonStyle(.glass)
                            .accessibilityIdentifier("guide.links")
                        }
                        Button {
                            if let next = place.next { place.advance(to: next) } else { finish() }
                        } label: {
                            let title = place.canAdvance ? app.text("Next") : app.text("Done")
                            if textSize.isAccessibilitySize {
                                stepLabel(title, symbol: place.canAdvance ? "chevron.forward" : "checkmark")
                            } else {
                                Text(title)
                            }
                        }.buttonStyle(.glassProminent).accessibilityIdentifier("guide.next")
                    }
                }
            }
        }
        .controlSize(textSize.isAccessibilitySize ? .regular : .large)
        .padding(.horizontal).padding(.vertical, 8)
    }
}

/// Counts down by the clock, so the time stays correct if the screen turns off or the user makes a call.
private struct CountdownLabel: View {
    @Environment(\.appLocale) private var app
    let countdown: OpenGuide.Countdown

    var body: some View {
        TimelineView(.explicit([.now, countdown.end])) { tick in
            HStack {
                Image(systemName: "timer")
                if tick.date < countdown.end {
                    Text(timerInterval: countdown.end.addingTimeInterval(-countdown.length) ... countdown.end)
                        .monospacedDigit().fixedSize()
                } else {
                    Text(countdown.action ?? app.text("Time is up", table: "Guides")).bold()
                        .onAppear {
                            let message = countdown.action ?? app.text("Time is up", table: "Guides")
                            AccessibilityNotification.Announcement(message).post()
                        }
                }
            }
            .frame(minHeight: 44)
        }
        .accessibilityHint(countdown.action ?? countdown.title)
    }
}

private struct StepTimer: View {
    @Environment(\.appLocale) private var app
    let length: TimeInterval
    @Binding var place: OpenGuide
    @State private var elapsed = 0

    var body: some View {
        let id = place.position
        let action = place.guide.steps[place.step].timerAction
        VStack(alignment: .leading, spacing: 8) {
            if let action { Text(action) }
            if action != nil, place.timers[id] == nil, let total = Int(exactly: length) {
                Stepper(value: $elapsed, in: 0 ... total, step: length >= 60 ? 60 : 1) {
                    Text(app.text("Elapsed time", table: "GuideBrowser"))
                    Text(Duration.seconds(elapsed).formatted(.time(pattern: .minuteSecond))).monospacedDigit()
                }
            }

            Text(app.text("The timer has no sound.", table: "Guides")).font(.subheadline).foregroundStyle(.secondary)
            Button {
                if place.timers[id] != nil {
                    place.timers[id] = nil
                    elapsed = 0
                } else {
                    place.timers[id] = OpenGuide.Countdown(id: id, guide: place.id, version: place.guide.version,
                        title: place.guide.title, action: action ?? place.guide.steps[place.step].timerEnd, length: length, end: .now.addingTimeInterval(length - Double(elapsed)))
                }
            } label: {
                Label(place.timers[id] == nil ? app.text("Start the timer · \(Duration.seconds(length - Double(elapsed)).formatted(.time(pattern: .minuteSecond)))", table: "Guides")
                    : app.text("Stop the timer", table: "Guides"), systemImage: place.timers[id] == nil ? "timer" : "stop.fill")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("guide.timer")
        }
    }
}

extension Guide {
    var hasChoices: Bool { steps.contains { $0.choice != nil || !$0.choices.isEmpty } }
    var readScopeAtEachStep: Bool { isWaterGuide || id == "infant-feeding" || steps.contains { $0.choice != nil } }

    func stepSummary(_ app: AppLocale) -> String {
        if hasChoices, let scope { return scope }
        return app.text("Steps — \(steps.count)")
    }

    var isWaterGuide: Bool { GuideTopics.membership[id]?.contains(.wash) == true }

    /// Resolve only against the current public catalog. An update may have removed the named entry.
    static func destination(_ link: String, in catalog: [Guide], allowDiscreet: Bool = false) -> OpenGuide? {
        let parts = link.split(separator: "#", omittingEmptySubsequences: false)
        guard let id = parts.first, let target = catalog.first(where: { $0.id == id }), allowDiscreet || !target.discreet else { return nil }
        if parts.count == 1 { return OpenGuide(guide: target) }
        guard parts.count == 2, let step = target.steps.firstIndex(where: { $0.anchor == String(parts[1]) }) else { return nil }
        return OpenGuide(guide: target, step: step)
    }
}

struct RelatedGuides: View {
    @Environment(\.appLocale) private var app
    let links: [String]
    var label: String?

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        let catalog = Guide.catalog(app)
        ForEach(links, id: \.self) { link in
            if let place = Guide.destination(link, in: catalog) {
                NavigationLink {
                    GuideView(place: place)
                } label: {
                    Label(label ?? place.guide.title, systemImage: place.guide.icon)
                        .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                }
                .id("guide.link.\(link)")
                .accessibilityIdentifier("guide.link.\(link)")
            }
        }
    }
}
