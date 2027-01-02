import AVFoundation
import SwiftUI

extension Tool {
    static let phrasebook = Tool(
        id: "phrasebook",
        symbol: "character.bubble",
        title: { $0.text("Phrasebook", table: "Phrasebook") },
        detail: { $0.text("Phrases to show or play in 31 languages", table: "Phrasebook") },
        isAvailable: { !Phrasebook.bundled.available.isEmpty },
        screen: { AnyView(PhrasebookView()) }
    )
}

/// Asks the system for the voices on its own queue, one request at a time. `speechVoices()` blocks its thread until a Swift task
/// of the system replies. Requests on the threads of Swift concurrency can block all of them, and then no reply comes.
@globalActor actor VoiceActor {
    static let shared = VoiceActor()
    private let queue = DispatchSerialQueue(label: "voices", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    /// The voice service can take minutes to answer.
    @VoiceActor static func installed() -> [AVSpeechSynthesisVoice] { AVSpeechSynthesisVoice.speechVoices() }
}

@MainActor @Observable
final class PhraseSpeaker: NSObject, AVSpeechSynthesizerDelegate {
    private var current: ObjectIdentifier?
    @ObservationIgnored private var recording: PhraseRecording?
    var isSpeaking: Bool { current != nil }
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    nonisolated private static let preferred = ["en": "en-US", "pt": "pt-PT", "es": "es-ES", "fr": "fr-FR", "nl": "nl-NL"]

    @VoiceActor static func voice(for language: String) -> AVSpeechSynthesisVoice? { voice(for: language, in: VoiceActor.installed()) }

    nonisolated static func voice(for language: String, in voices: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
        voices
            .filter { Locale.Language(identifier: $0.language).languageCode?.identifier == language && !$0.voiceTraits.contains(.isNoveltyVoice) }
            .max { rank($0, language) < rank($1, language) }
    }

    nonisolated private static func rank(_ voice: AVSpeechSynthesisVoice, _ language: String) -> Int {
        (voice.language == preferred[language] ? 10 : 0) + voice.quality.rawValue
    }

    func playRecording(_ text: String, slow: Bool) -> Bool {
        stop()
        let recording = PhraseRecording()
        self.recording = recording
        current = ObjectIdentifier(recording)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
            try session.setActive(true)
            try recording.play(text, slow: slow) { [weak self, weak recording] in
                guard let self, let recording, self.recording === recording else { return }
                self.stop()
            }
            return true
        } catch {
            stop()
            return false
        }
    }

    func speak(_ text: String, voice: AVSpeechSynthesisVoice, slow: Bool = false) {
        stop()
        synthesizer.delegate = self
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.6 : 0.85)
        current = ObjectIdentifier(utterance)
        synthesizer.speak(utterance)
    }

    func stop() {
        guard isSpeaking else { return }
        current = nil
        if let recording {
            recording.stop()
            self.recording = nil
        } else {
            synthesizer.stopSpeaking(at: .immediate)
        }
        release()
    }

    private func release() {
        let session = AVAudioSession.sharedInstance()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        try? session.setCategory(.soloAmbient, mode: .default)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        finish(ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        finish(ObjectIdentifier(utterance))
    }

    private nonisolated func finish(_ finished: ObjectIdentifier) {
        Task { @MainActor in
            guard current == finished else { return }
            current = nil
            release()
        }
    }
}

private struct LanguageList: View {
    let codes: [String]
    let name: (String) -> String
    let selection: String?
    let select: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List(codes, id: \.self) { code in
            Button { select(code); dismiss() } label: {
                HStack {
                    Text(name(code))
                    Spacer()
                    if selection == code { Image(systemName: "checkmark") }
                }
            }.accessibilityAddTraits(selection == code ? .isSelected : [])
        }
    }
}

struct PhrasebookView: View {
    @Environment(\.appLocale) private var app
    @AppStorage("phrasebookLanguage") private var saved = ""
    var book = Phrasebook.bundled

    var destination: String?
    var region: String?
    @State private var selected: String?

    private var language: String? {
        [selected, destination, saved].compactMap { $0 }.first { book.available.contains($0) } ?? book.suggestion(for: app)
    }

    var body: some View {
        List {
            Section {
                NavigationLink { languages } label: {
                    LabeledContent(app.text("Language of the other person", table: "Phrasebook"),
                                   value: language.map(name) ?? app.text("Select", table: "Phrasebook"))
                }
                .accessibilityIdentifier("phrases.language")
                if let language {
                    if book.isTranslation(language, for: app.language) { UncheckedNote() }
                }
            }
            if let language {
                if let pair = TravelPhrases.bundled?.pair(language, for: app.language) {
                    Section {
                        NavigationLink {
                            PhraseTopics(pair: pair)
                        } label: {
                            Label(pair.label("topics"), systemImage: "square.grid.2x2")
                                .badge(pair.index.topics.count)
                        }.accessibilityIdentifier("phrases.topics")
                        NavigationLink {
                            PhraseBoard(pair: pair, region: region ?? app.region)
                        } label: {
                            Label(pair.label("point"), systemImage: "hand.point.up.left")
                        }.accessibilityIdentifier("phrases.board")
                    }
                }
                ForEach(Phrase.Topic.allCases, id: \.self) { topic in
                    let phrases = book.phrases.filter { $0.topic == topic && book.text($0, in: language) != nil }
                    if !phrases.isEmpty {
                        Section(title(topic)) {
                            ForEach(phrases) { phrase in
                                NavigationLink {
                                    PhraseCard(text: book.text(phrase, in: language) ?? "", meaning: book.meaning(phrase, for: app.language),
                                               language: language, isTranslation: book.isTranslation(language, for: app.language))
                                } label: {
                                    Text(book.meaning(phrase, for: app.language)).frame(minHeight: 44)
                                }.accessibilityIdentifier("phrase.\(phrase.id)")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(app.text("Phrasebook", table: "Phrasebook"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private var languages: some View {
        LanguageList(codes: book.available, name: name, selection: language) {
            selected = $0
            if destination == nil { saved = $0 }
        }
            .navigationTitle(app.text("Language of the other person", table: "Phrasebook"))
    }

    private func name(_ code: String) -> String {
        let translated = app.currentLocale.localizedString(forLanguageCode: code) ?? code
        let native = Locale(identifier: code).localizedString(forLanguageCode: code) ?? code
        return translated.lowercased() == native.lowercased() ? translated : "\(translated) · \(native)"
    }

    private func title(_ topic: Phrase.Topic) -> String {
        switch topic {
        case .medical: app.text("Medical help", table: "Phrasebook")
        case .danger: app.text("Danger", table: "Phrasebook")
        case .allergies: app.text("Allergies", table: "Phrasebook")
        case .water: app.text("Water", table: "Phrasebook")
        case .shelter: app.text("Shelter", table: "Phrasebook")
        case .way: app.text("Finding the way", table: "Phrasebook")
        case .family: app.text("Family", table: "Phrasebook")
        case .communication: app.text("Communication", table: "Phrasebook")
        }
    }
}

struct UncheckedNote: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        Label(app.text("No person has checked this translation. It can contain errors.", table: "Phrasebook"), systemImage: "exclamationmark.triangle")
            .accessibilityIdentifier("phrases.unchecked")
    }
}

struct PhraseCard: View {
    @Environment(\.appLocale) private var app
    @ScaledMetric(relativeTo: .largeTitle) private var size = 44.0
    @State private var speaker = PhraseSpeaker()
    @State private var voice: AVSpeechSynthesisVoice?
    @State private var isVoiceKnown = false
    @State private var slow = false
    @State private var recordingFailed = false
    let text: String
    let meaning: String
    let language: String
    let isTranslation: Bool
    var symbol: String?

    private var recorded: Bool {
        language == "ka" && !recordingFailed && PhraseAudio.georgian?.segments(text) != nil
    }

    static func direction(of language: String) -> LayoutDirection {
        Locale.Language(identifier: language).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    private var phrase: AttributedString {
        var value = AttributedString(text)
        value.languageIdentifier = language
        return value
    }

    var body: some View {
        List {
            Section {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 76)).frame(maxWidth: .infinity).accessibilityHidden(true)
                }
                Text(phrase)
                    .font(.system(size: size, weight: .bold))
                    .typesettingLanguage(.init(identifier: language))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, Self.direction(of: language))
                    .padding(.vertical, 12)
                    .accessibilityIdentifier("phrase.text")
            }
            Section {
                if recorded || voice != nil {
                    Button {
                        if speaker.isSpeaking {
                            speaker.stop()
                        } else if recorded {
                            if !speaker.playRecording(text, slow: slow) {
                                recordingFailed = true
                                findVoice()
                            }
                        } else if let voice {
                            speaker.speak(text, voice: voice, slow: slow)
                        }
                    } label: {
                        LargeActionLabel(title: speaker.isSpeaking ? app.text("Stop", table: "Phrasebook") : app.text("Play the phrase", table: "Phrasebook"),
                                         symbol: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                            .contentTransition(.identity)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier("phrase.play")
                    if let pair = TravelPhrases.bundled?.pair(language, for: app.language) {
                        Toggle(pair.label("slow"), isOn: $slow)
                            .disabled(speaker.isSpeaking)
                            .accessibilityIdentifier("phrase.slow")
                    }
                } else if !isVoiceKnown {
                    ProgressView().frame(maxWidth: .infinity)
                } else {
                    Label(app.text("This iPhone has no voice for this language. Show the text to the other person.", table: "Phrasebook"), systemImage: "speaker.slash")
                        .accessibilityIdentifier("phrase.noVoice")
                }
            }
            Section(app.text("Meaning", table: "Phrasebook")) {
                Text(meaning)
                if isTranslation { UncheckedNote() }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton { speaker.stop() } } }
        .runsWhileVisible(start: findVoice, stop: speaker.stop)
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification).receive(on: DispatchQueue.main)) { _ in findVoice() }
    }

    private func findVoice() {
        guard !recorded else { return }
        Task {
            voice = await PhraseSpeaker.voice(for: language)
            isVoiceKnown = true
        }
    }
}
