import AVFoundation
import SwiftUI

/// The sentences of two people. They are only in memory.
@Observable @MainActor
final class Conversation {
    struct Turn: Identifiable, Equatable {
        let id: Int
        let text: String
        let translation: String
        let source: String
        let target: String
    }

    /// The newest is first.
    private(set) var turns: [Turn] = []
    /// The last speech, while it has no translation. The speaker sees what the iPhone understood.
    private(set) var heard: (text: String, language: String)?
    let translator: Translator

    init(translator: Translator? = nil) { self.translator = translator ?? Translator() }

    /// Returns `nil` if the text has no translation. `translator` has the reason.
    func add(_ text: String, from source: String, to target: String, app: AppLocale) async -> Turn? {
        // The user can stop the sentence before this runs.
        guard !Task.isCancelled else { return nil }
        heard = (text, source)
        await translator.check(source, target)
        // A cancelled sentence must not clear the next one.
        guard !Task.isCancelled else { return nil }
        await translator.translate(text, from: source, to: target, app: app)
        guard !Task.isCancelled, case let .done(translation) = translator.output else { return nil }
        let turn = Turn(id: turns.count, text: text, translation: translation, source: source, target: target)
        turns.insert(turn, at: 0)
        heard = nil
        return turn
    }

    /// Keeps an urgent text and its emergency call on the screen, also after the call.
    func stop() {
        guard ![.urgent, .failed].contains(translator.output) else { return }
        clear()
    }

    func clear() {
        translator.clear()
        heard = nil
    }

    func delete() {
        clear()
        turns = []
    }
}

/// Two people speak in turn. The iPhone writes the speech, translates it and reads it aloud. `docs/TRANSLATION.md` describes the limits.
struct ConversationView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session: Session?
    @Environment(\.dynamicTypeSize) private var textSize
    let mine: String
    let theirs: String
    @State private var conversation = Conversation()
    @State private var speaker = PhraseSpeaker()
    @State private var spoken: Int?
    @State private var voices: [String: AVSpeechSynthesisVoice] = [:]
    @State private var areVoicesKnown = false
    // Each person has a button, but only one can use the microphone.
    @State private var myInput = SpeechInput()
    @State private var theirInput = SpeechInput()
    @State private var work: Task<Void, Never>?
    @State private var voiceSearch: Task<Void, Never>?

    private var isRecording: Bool { myInput.state != .idle || theirInput.state != .idle }
    /// The row that the people must see now.
    private var latest: String? { conversation.heard != nil ? "heard" : conversation.turns.first.map { "turn \($0.id)" } }

    var body: some View {
        // SwiftUI must see that the body reads this state. A read only in the content of the list does not update the rows.
        let content = list(voices: voices, areVoicesKnown: areVoicesKnown, spoken: speaker.isSpeaking ? spoken : nil)
        ScrollViewReader { proxy in
            // With large text, the buttons fill the screen.
            content.onChange(of: latest) { if let latest, textSize.isAccessibilitySize { proxy.scrollTo(latest, anchor: .top) } }
        }
    }

    private func list(voices: [String: AVSpeechSynthesisVoice], areVoicesKnown: Bool, spoken: Int?) -> some View {
        List {
            person(myInput, other: theirInput, from: mine, to: theirs)
            person(theirInput, other: myInput, from: theirs, to: mine)
            problem
            if !conversation.turns.isEmpty, !textSize.isAccessibilitySize { warning }
            ForEach(conversation.turns) { turn in
                TurnRows(turn: turn, isNewest: turn == conversation.turns.first, isRecording: isRecording, isSpeaking: spoken == turn.id,
                         voice: voices[turn.target], isVoiceKnown: areVoicesKnown,
                         speak: { read(turn, $0) }, stop: speaker.stop)
                // With large text, the list moves to the translation, so a label above it is not visible.
                if textSize.isAccessibilitySize, turn == conversation.turns.first { warning }
            }
            Section {} footer: {
                Text(app.text("Tap the microphone button under your language. One recording is at most one minute. Check the text above the translation, especially numbers. The app deletes the conversation when you leave this screen. Do not use it for urgent help.", table: "Translation"))
                    .accessibilityIdentifier("conversation.limits")
            }
        }
        .navigationTitle(app.text("Conversation", table: "Translation"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .speechInput(myInput, language: mine)
        .speechInput(theirInput, language: theirs)
        // The urgent guides cover this screen.
        .onChange(of: session?.urgent) { if $1 == true { stop() } }
        .runsWhileVisible(start: findVoices, stop: stop)
        .onDisappear { if session?.urgent != true { conversation.delete() } }
        // The user can install or remove a voice in the iPhone settings.
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification).receive(on: DispatchQueue.main)) { _ in findVoices() }
    }

    /// The other person reads the buttons in their language, if the app has it.
    private func locale(_ code: String) -> AppLocale {
        var value = app
        if let language = AppLanguage(rawValue: code) { value.language = language }
        return value
    }

    private func person(_ input: SpeechInput, other: SpeechInput, from source: String, to target: String) -> some View {
        // The owner of the iPhone downloads the package and changes the settings.
        let isTheirs = SpeechModels.package(for: source, in: PackageStore.shared.installed.values) != nil && input.problem != .denied
        return Section(Locale(identifier: source).localizedString(forLanguageCode: source) ?? source) {
            SpeechRows(input: input, language: source, isConversation: true, starts: { other.cancel(); stop(); conversation.clear() }) { say($0, from: source, to: target) }
                .environment(\.appLocale, isTheirs ? locale(source) : app)
                .disabled(other.state != .idle)
        }
    }

    @ViewBuilder private var problem: some View {
        if let heard = conversation.heard {
            Section {
                Text(TranslatedText.spoken(heard.text, language: heard.language)).foregroundStyle(.secondary).id("heard").accessibilityIdentifier("conversation.heard")
                switch conversation.translator.output {
                case .urgent: UrgentTextRows()
                case .failed: failure
                case .none where conversation.translator.pair == .needsDownload:
                    Text(app.text("These languages are not on this iPhone. Download them while you have internet. Then the translation works offline.", table: "Translation"))
                        .accessibilityIdentifier("conversation.failed")
                case .none where conversation.translator.pair == .unsupported: failure
                case .none, .working, .done: ProgressView().frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var failure: some View {
        Text(app.text("The translation did not work. Try a shorter text or use the phrasebook.", table: "Translation")).accessibilityIdentifier("conversation.failed")
    }

    /// Both people must know that no person checked the text.
    private var warning: some View {
        let text = { (app: AppLocale) in app.text("Machine translation. No person checked it. It can contain errors.", table: "Translation") }
        return Section {
            Label {
                VStack(alignment: .leading, spacing: 6) {
                    Text(text(app))
                    ForEach([mine, theirs].filter { $0 != app.language.rawValue && AppLanguage(rawValue: $0) != nil }, id: \.self) { language in
                        Text(TranslatedText.spoken(text(locale(language)), language: language))
                    }
                }
            } icon: { Image(systemName: "exclamationmark.triangle") }
                .font(.subheadline).accessibilityIdentifier("conversation.label")
        }
    }

    private func say(_ text: String, from source: String, to target: String) {
        work = Task {
            let turn = await conversation.add(text, from: source, to: target, app: app)
            guard !Task.isCancelled else { return }
            // One message, because VoiceOver can lose the first of two. The voice of the app would speak at the same time.
            if UIAccessibility.isVoiceOverRunning {
                let message = turn.map {
                    AttributedString(app.text("Machine translation. No person checked it. It can contain errors.", table: "Translation") + " ")
                        + TranslatedText.spoken($0.text + " ", language: source) + TranslatedText.spoken($0.translation, language: target)
                }
                    ?? AttributedString(conversation.translator.output == .urgent ? app.text("The app does not translate urgent texts", table: "Translation")
                        : app.text("The translation did not work. Try a shorter text or use the phrasebook.", table: "Translation"))
                AccessibilityNotification.Announcement(message).post()
            } else if let turn {
                // The first sentence can be ready before the voices.
                await voiceSearch?.value
                if !Task.isCancelled, let voice = voices[target] { read(turn, voice) }
            }
        }
    }

    private func read(_ turn: Conversation.Turn, _ voice: AVSpeechSynthesisVoice) {
        spoken = turn.id
        speaker.speak(turn.translation, voice: voice)
    }

    private func findVoices() {
        voiceSearch = Task {
            // The voice service can take minutes to answer. The screen must work during this time.
            voices = await Task.detached { [mine, theirs] in
                let installed = AVSpeechSynthesisVoice.speechVoices()
                return [mine, theirs].reduce(into: [:]) { $0[$1] = PhraseSpeaker.voice(for: $1, in: installed) }
            }.value
            areVoicesKnown = true
        }
    }

    /// The microphone must not record the spoken translation.
    private func stop() {
        work?.cancel()
        conversation.stop()
        speaker.stop()
    }
}

/// The text of one person and its translation, which the other person reads.
private struct TurnRows: View {
    @Environment(\.appLocale) private var app
    @ScaledMetric(relativeTo: .largeTitle) private var size = 34.0
    let turn: Conversation.Turn
    let isNewest: Bool
    let isRecording: Bool
    let isSpeaking: Bool
    let voice: AVSpeechSynthesisVoice?
    let isVoiceKnown: Bool
    let speak: (AVSpeechSynthesisVoice) -> Void
    let stop: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                line(turn.text, turn.source).foregroundStyle(.secondary).accessibilityIdentifier("conversation.text")
                if turn.text.count > Translator.limit {
                    Text(app.text("The app translates only the first \(Translator.limit) characters.", table: "Translation")).font(.footnote)
                }
                line(turn.translation, turn.target).font(isNewest ? .system(size: size, weight: .bold) : .title3.bold()).accessibilityIdentifier("conversation.translation")
            }
            .id("turn \(turn.id)")
            // Reserve the row while iOS finds voices. Inserting a button later can push
            // the machine translation warning off the screen at large text sizes.
            if voice != nil || !isVoiceKnown {
                Button(isSpeaking ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"),
                       systemImage: isVoiceKnown ? (isSpeaking ? "stop.fill" : "speaker.wave.2.fill") : "hourglass") {
                    if isSpeaking { stop() } else if let voice { speak(voice) }
                }
                .dimmedWhenDisabled()
                .disabled(isRecording || voice == nil)
                .accessibilityIdentifier("conversation.speak")
            } else if isNewest, isVoiceKnown {
                Label(app.text("This iPhone has no voice for this language. Show the text to the other person.", table: "Phrasebook"), systemImage: "speaker.slash")
                    .accessibilityIdentifier("conversation.noVoice")
            }
        }
    }

    private func line(_ text: String, _ language: String) -> some View {
        Text(TranslatedText.spoken(text, language: language))
            .typesettingLanguage(.init(identifier: language))
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, PhraseCard.direction(of: language))
    }
}
