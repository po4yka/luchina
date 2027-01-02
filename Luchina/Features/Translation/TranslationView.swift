import AVFoundation
import SwiftUI
@preconcurrency import Translation

extension AppLocale {
    var translationWarning: String { text("Machine translation. No person checked it. It can contain errors.", table: "Translation") }
}

extension Tool {
    static let translation = Tool(
        id: "translation",
        symbol: "translate",
        title: { $0.text("Translation", table: "Translation") },
        detail: { $0.text("Translate a text on this iPhone.", table: "Translation") },
        terms: { $0.text("Translators", table: "Travel") + " Apple Translation OPUS-MT TranslateGemma Tbilisi AI Lab MADLAD" },
        screen: { AnyView(TranslationView()) }
    )
}

@Observable @MainActor
final class Translator {
    enum Pair: Equatable { case checking, ready, needsDownload, unsupported }
    enum Output: Equatable { case none, working, done(String), failed }

    struct System {
        var status: @MainActor (String, String) async -> Pair = { source, target in
            if TranslationChoices.shared.primary(source, target) != .apple { return .ready }
            return await Translator.status(source, target)
        }
        var translate: (@MainActor (String, String, String) async throws -> String)?
    }

    static func appleOnly() -> Translator {
        Translator(system: System(status: { await Translator.status($0, $1) }))
    }

    #if DEBUG
    static let standIn = System(status: { _, _ in .ready }, translate: { text, _, target in "[\(target)] \(text)" })
    #endif

    static let limit = 1000

    static func hasPackage(_ source: String, _ target: String) -> Bool {
        source == "ka" && ["ru", "en"].contains(target)
    }

    static func package(_ source: String, _ target: String) -> InstalledPackage? {
        guard hasPackage(source, target),
              let package = PackageStore.shared.installed["opus.\(source)-\(target)"],
              package.manifest.type == .translation, package.manifest.languages == [source, target] else { return nil }
        return package
    }

    static func engine(_ source: String, _ target: String) -> String {
        TranslationChoices.shared.primary(source, target).name
    }

    static func caption(_ text: String, _ source: String, _ target: String) async -> RoutedTranslation? {
        guard source != target, await System().status(source, target) == .ready else { return nil }
        return try? await TranslationChoices.shared.primary(source, target).allParts(text, source, target)
    }

    nonisolated static func status(_ source: String, _ target: String) async -> Pair {
        switch await LanguageAvailability().status(from: .init(identifier: source), to: .init(identifier: target)) {
        case .installed: .ready
        case .supported: .needsDownload
        case .unsupported: .unsupported
        @unknown default: .unsupported
        }
    }

    nonisolated static func systemLanguages() async -> [String] {
        await LanguageAvailability().supportedLanguages.compactMap { $0.languageCode?.identifier }
    }

    private(set) var pair = Pair.checking
    private(set) var output = Output.none
    private(set) var trace: TranslationTrace?
    private(set) var download: TranslationSession.Configuration?
    private(set) var downloadFailed = false
    @ObservationIgnored private var languages: [String] = []
    private let system: System
    @ObservationIgnored private var number = 0
    @ObservationIgnored private var checks = 0

    init(system: System? = nil) {
        #if DEBUG
        let isTest = ProcessInfo.processInfo.arguments.contains("-translationStandIn")
        self.system = system ?? (isTest ? Self.standIn : System())
        #else
        self.system = system ?? System()
        #endif
    }

    func check(_ source: String, _ target: String) async {
        guard !Task.isCancelled else { return }
        clear()
        if languages != [source, target] { (languages, download, downloadFailed) = ([source, target], nil, false) }
        checks += 1
        let check = checks
        pair = .checking
        let found = source == target ? .unsupported : await system.status(source, target)
        if !Task.isCancelled, check == checks { pair = found }
    }

    func isReady(_ source: String, _ target: String) async -> Bool { await system.status(source, target) == .ready }

    func clear() {
        number += 1
        output = .none
        trace = nil
    }

    func stop() {
        if output == .working { clear() }
    }

    func startDownload() {
        guard languages.count == 2 else { return }
        (download, downloadFailed) = (.init(source: .init(identifier: languages[0]), target: .init(identifier: languages[1])), false)
    }

    func finishDownload(_ prepare: () async throws -> Void) async {
        let pair = languages
        let error: (any Error)?
        do { try await prepare(); error = nil } catch let found { error = found }
        guard !Task.isCancelled, pair.count == 2, pair == languages else { return }
        downloadFailed = error.map { !($0 is CancellationError) } ?? false
        await check(pair[0], pair[1])
        if pair == languages { download = nil }
    }

    func translate(_ text: String, from source: String, to target: String) async {
        let text = String(text.trimmed.prefix(Self.limit))
        clear()
        guard !text.isEmpty, pair == .ready else { return }
        let number = number
        output = .working
        do {
            let value: String
            if let translate = system.translate {
                value = try await translate(text, source, target)
            } else {
                let translated = try await TranslationChoices.shared.primary(source, target).run(text, source, target)
                guard number == self.number, !Task.isCancelled else { return }
                value = translated.text
                trace = translated.trace
            }
            guard number == self.number else { return }
            output = value.trimmed.isEmpty ? .failed : .done(value)
        } catch {
            if number == self.number { output = .failed }
        }
    }
}

struct TranslationView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session: Session?
    @AppStorage("translationSource") private var savedSource = ""
    @AppStorage("translationTarget") private var savedTarget = ""
    @State private var translator = Translator()
    @State private var speech = SpeechInput()
    @State private var speaker = PhraseSpeaker()
    @State private var languages: [String] = []
    @State private var text: String
    @State private var from: String?
    @State private var to: String?
    @State private var canAnswer = false
    @State private var checkedRevision: String?
    @State private var work: Task<Void, Never>?
    @FocusState private var isEditing: Bool

    init(text: String = "", source: String? = nil, target: String? = nil) {
        _text = State(initialValue: text)
        _from = State(initialValue: source)
        _to = State(initialValue: target)
    }

    private var source: String { from ?? (savedSource.isEmpty ? app.language.rawValue : savedSource) }
    private var target: String {
        if let to { return to }
        return savedTarget.isEmpty ? Phrasebook.bundled.suggestion(for: app).flatMap { $0 == source ? nil : $0 } ?? (source == "en" ? "de" : "en") : savedTarget
    }

    var body: some View {
        List {
            Section {
                Picker(app.text("From", table: "Translation"), selection: Binding(get: { source }, set: { if from == nil { savedSource = $0 } else { from = $0 } })) { names }
                    .accessibilityIdentifier("translation.source")
                Picker(app.text("To", table: "Translation"), selection: Binding(get: { target }, set: { if to == nil { savedTarget = $0 } else { to = $0 } })) { names }
                    .accessibilityIdentifier("translation.target")
                Button(app.text("Swap the languages", table: "Translation"), systemImage: "arrow.up.arrow.down") {
                    let (from, to) = (source, target)
                    if self.from == nil && self.to == nil { (savedSource, savedTarget) = (to, from) }
                    else { (self.from, self.to) = (to, from) }
                    if case let .done(result) = translator.output { text = result }
                }
                .accessibilityIdentifier("translation.swap")
            }
            .pickerStyle(.navigationLink)
            CameraTranslationLink(source: source, target: target)
            if source != target { TranslatorLink(source: source, target: target) }
            switch translator.pair {
            case .checking: ProgressView().frame(maxWidth: .infinity)
            case .ready:
                Text(Translator.engine(source, target)).font(.caption)
                field
                if canAnswer, SpeechModels.hasRows(for: source, in: .shared), SpeechModels.hasRows(for: target, in: .shared) {
                    Section {
                        NavigationLink { ConversationView(mine: source, theirs: target) } label: {
                            DetailLabel(title: app.text("Talk with another person", table: "Translation"),
                                        detail: app.text("Each person speaks. The iPhone translates and reads aloud.", table: "Translation"), symbol: "person.2.wave.2")
                        }
                        .accessibilityIdentifier("translation.conversation")
                    }
                }
            case .needsDownload: languageDownload
            case .unsupported:
                unsupported
                if Translator.hasPackage(source, target) {
                    NavigationLink { PackagesView() } label: {
                        Label("OPUS-MT · " + app.text("Offline packages", table: "Packages"), systemImage: "arrow.down.circle")
                    }
                }
            }
            output
            Section {
                phrasebook
            } footer: {
                Text(app.text("In an emergency, tap Urgent. The app does not save the text.", table: "Translation"))
                    .accessibilityIdentifier("translation.limits")
            }
        }
        .navigationTitle(app.text("Translation", table: "Translation"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task {
            let system = await Translator.systemLanguages()
            languages = Set(system + Phrasebook.bundled.available + AppLanguage.allCases.map(\.rawValue)).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
        }
        .speechInput(speech, language: source)
        .task(id: TranslationChoices.shared.revision(source, target)) {
            let revision = TranslationChoices.shared.revision(source, target)
            if checkedRevision == revision, case .done = translator.output { return }
            canAnswer = false
            await translator.check(source, target)
            let isReady = await translator.isReady(target, source)
            if !Task.isCancelled { canAnswer = isReady; checkedRevision = revision }
        }
        .onChange(of: text) { work?.cancel(); translator.clear() }
        .onChange(of: session?.urgent) { if $1 == true { work?.cancel(); translator.stop() } }
        .onDisappear {
            work?.cancel()
            translator.stop()
        }
        .translationTask(translator.download) { session in
            await translator.finishDownload { try await session.prepareTranslation() }
        }
    }

    @ViewBuilder private var names: some View {
        ForEach(languages.isEmpty ? [source, target] : Array(Set(languages + [source, target])).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }, id: \.self) { Text(name($0)).tag($0) }
    }

    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    private var field: some View {
        Section {
            TextField(app.text("Text", table: "Translation"), text: $text, axis: .vertical)
                .lineLimit(2 ... 8).focused($isEditing).accessibilityIdentifier("translation.text")
            SpeechRows(input: speech, language: source, starts: { isEditing = false; speaker.stop(); translator.stop() }) { text = $0 }
            Button(app.text("Translate", table: "Translation"), systemImage: "translate") {
                isEditing = false
                work?.cancel()
                work = Task {
                    await translator.translate(text, from: source, to: target)
                    let message: AttributedString? = switch translator.output {
                    case let .done(result): AttributedString(app.translationWarning + " ") + TranslatedText.spoken(result, language: target)
                    case .failed: AttributedString(app.text("The translation did not work. Try a shorter text or use the phrasebook.", table: "Translation"))
                    case .none, .working: nil
                    }
                    if let message, !Task.isCancelled { AccessibilityNotification.Announcement(message).post() }
                }
            }
            .disabled(text.trimmed.isEmpty || translator.output == .working || speech.state != .idle)
            .accessibilityIdentifier("translation.start")
        } footer: {
            if text.trimmed.count > Translator.limit { Text(app.text("The app translates only the first \(Translator.limit) characters.", table: "Translation")) }
        }
    }

    private var languageDownload: some View {
        Section {
            Text(app.text("These languages are not on this iPhone. Download them while you have internet. Then the translation works offline.", table: "Translation"))
                .accessibilityIdentifier("translation.missing")
            Button(app.text("Download the languages", table: "Translation"), systemImage: "arrow.down.circle") {
                translator.startDownload()
            }
            .disabled(translator.download != nil)
            .accessibilityIdentifier("translation.download")
            if translator.downloadFailed { Text(app.text("The download did not finish. Check the connection and try again.", table: "Translation")).foregroundStyle(.secondary) }
        }
    }

    private var unsupported: some View {
        DetailLabel(title: app.text("No translation for this pair", table: "Translation"),
                    detail: source == target ? app.text("Select two different languages.", table: "Translation")
                        : app.text("iOS cannot translate \(name(source)) → \(name(target)). Use the phrasebook.", table: "Translation"),
                    symbol: "xmark.circle", color: .orange)
            .accessibilityIdentifier("translation.unsupported")
    }

    @ViewBuilder private var output: some View {
        switch translator.output {
        case .none: EmptyView()
        case .working:
            ProgressView().frame(maxWidth: .infinity)
            Button(app.text("Cancel"), role: .cancel) {
                work?.cancel()
                translator.stop()
            }
        case let .done(result):
            CompareLink(text: String(text.trimmed.prefix(Translator.limit)), result: result, source: source, target: target, trace: translator.trace)
            TranslationChecks(source: text, result: result)
            TranslatedText(speaker: speaker, isRecording: speech.state != .idle, text: result, language: target)
        case .failed:
            Text(app.text("The translation did not work. Try a shorter text or use the phrasebook.", table: "Translation")).accessibilityIdentifier("translation.failed")
        }
    }

    @ViewBuilder private var phrasebook: some View {
        if !Phrasebook.bundled.available.isEmpty {
            NavigationLink { PhrasebookView(destination: target) } label: {
                DetailLabel(title: app.text("Phrasebook", table: "Phrasebook"), detail: app.text("Phrases to show or play in 31 languages", table: "Phrasebook"), symbol: "character.bubble")
            }
            .accessibilityIdentifier("translation.phrasebook")
        }
    }
}

struct TranslatedText: View {
    @Environment(\.appLocale) private var app
    @ScaledMetric(relativeTo: .largeTitle) private var size = 40.0
    @State private var voice: AVSpeechSynthesisVoice?
    @State private var isVoiceKnown = false
    let speaker: PhraseSpeaker
    let isRecording: Bool
    let text: String
    let language: String

    static func spoken(_ text: String, language: String) -> AttributedString {
        var value = AttributedString(text)
        value.languageIdentifier = language
        return value
    }

    var body: some View {
        Section {
            Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                .font(.subheadline).accessibilityIdentifier("translation.label")
            Text(Self.spoken(text, language: language))
                .font(.system(size: size, weight: .bold))
                .typesettingLanguage(.init(identifier: language))
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, PhraseCard.direction(of: language))
                .accessibilityIdentifier("translation.result")
            if let voice {
                Button(speaker.isSpeaking ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"), systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill") {
                    if speaker.isSpeaking { speaker.stop() } else { speaker.speak(text, voice: voice) }
                }
                .disabled(isRecording)
                .accessibilityIdentifier("translation.speak")
            } else if !isVoiceKnown {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Label(app.text("This iPhone has no voice for this language. Show the text to the other person.", table: "Phrasebook"), systemImage: "speaker.slash")
                    .accessibilityIdentifier("translation.noVoice")
            }
        }
        .runsWhileVisible(stop: speaker.stop)
        .onChange(of: text) { speaker.stop() }
        .task(id: language) {
            voice = nil
            isVoiceKnown = false
            let found = await PhraseSpeaker.voice(for: language)
            guard !Task.isCancelled else { return }
            voice = found
            isVoiceKnown = true
        }
    }
}
