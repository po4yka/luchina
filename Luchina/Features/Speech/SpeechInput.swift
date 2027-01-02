import AVFoundation
import SwiftUI
import Synchronization

enum SpeechModels {
    static let model = "model.tzf"
    static let voiceDetector = "vad.onnx"

    static let languages: Set = ["af", "ar", "az", "bg", "bs", "cs", "da", "de", "el", "en", "es", "et", "fi", "fr", "he", "hr", "hu", "hy", "is", "it", "ka", "kk", "ky", "lt", "lv", "mk", "nl", "no", "pl", "pt", "ro", "ru", "sk", "sl", "sq", "sr", "sv", "tg", "tk", "tr", "uk", "uz"]

    static func decoderLanguage(_ language: String) -> String {
        ["uz": "uz-Latn", "no": "no-Bokmål"][language] ?? language
    }

    static func recognizes(_ manifest: PackageManifest, _ language: String) -> Bool {
        manifest.type == .speech && manifest.languages?.contains(language) == true
    }

    @MainActor static func offer(for language: String, in store: PackageStore) -> PackageManifest? {
        store.available.filter { recognizes($0, language) }.min { $0.id < $1.id }
    }

    @MainActor static func hasRows(for language: String, in store: PackageStore) -> Bool {
        package(for: language, in: store.installed.values) != nil || store.trust.canDownload && languages.contains(language)
    }

    static func package(for language: String, in packages: some Collection<InstalledPackage>) -> InstalledPackage? {
        packages
            .filter { recognizes($0.manifest, language) }
            .min { $0.id < $1.id }
    }

    @concurrent static func write(_ sound: SpeechSound, language: String, package: InstalledPackage) async throws -> String {
        guard let model = package.url(model), let detector = package.url(voiceDetector) else { throw SpeechError.Model }
        let samples = try sound.samples(rate: Double(speechSampleRate()))
        try Task.checkCancellation()
        return try transcribe(model: model.path(percentEncoded: false), voiceDetector: detector.path(percentEncoded: false), language: decoderLanguage(language), samples: samples)
    }
}

final class SpeechSound: Sendable {
    static let limit = 60.0
    let rate: Double
    private let capacity: Int
    private let recorded = Mutex((samples: [Float](), closed: false))

    init(rate: Double, limit: Double = SpeechSound.limit) {
        self.rate = rate
        capacity = Int(rate * limit)
    }

    func close() { recorded.withLock { $0.closed = true } }

    func take() -> [Float]? {
        recorded.withLock { sound in
            if sound.closed && sound.samples.isEmpty { return nil }
            defer { sound.samples = [] }
            return sound.samples
        }
    }

    func append(_ buffer: AVReadOnlyAudioPCMBuffer) {
        guard case let .float(span) = buffer.channelData(0) else { return }
        let stride = buffer.stride
        recorded.withLock { sound in
            guard !sound.closed else { return }
            let count = min(buffer.frameLength, capacity - sound.samples.count)
            for index in 0 ..< max(0, count) { sound.samples.append(span[index * stride]) }
        }
    }

    func samples(rate target: Double) throws -> [Float] {
        let source = recorded.withLock { $0.samples }
        guard !source.isEmpty, rate != target else { return source }
        guard let input = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1), let output = AVAudioFormat(standardFormatWithSampleRate: target, channels: 1),
              let converter = AVAudioConverter(from: input, to: output),
              let from = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: AVAudioFrameCount(source.count)),
              let to = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: AVAudioFrameCount(Double(source.count) * target / rate) + 1024),
              let start = from.floatChannelData?[0], let result = to.floatChannelData?[0] else { throw CocoaError(.featureUnsupported) }
        start.update(from: source, count: source.count)
        from.frameLength = AVAudioFrameCount(source.count)
        nonisolated(unsafe) var rest: AVAudioPCMBuffer? = from
        var problem: NSError?
        converter.convert(to: to, error: &problem) { _, status in
            defer { rest = nil }
            status.pointee = rest == nil ? .endOfStream : .haveData
            return rest
        }
        if let problem { throw problem }
        return Array(UnsafeBufferPointer(start: result, count: Int(to.frameLength)))
    }
}

@Observable @MainActor
final class SpeechInput {
    enum State: Equatable { case idle, starting, recording, writing }
    enum Problem: Equatable { case denied, silent, failed }

    struct System {
        var isAllowed: @MainActor () async -> Bool = { await AVAudioApplication.requestRecordPermission() }
        var record: @MainActor () throws -> (sound: SpeechSound, stop: @MainActor () -> Void) = { try SpeechInput.record() }
        var write: @Sendable (SpeechSound, String, InstalledPackage) async throws -> String = { try await SpeechModels.write($0, language: $1, package: $2) }
    }

    #if DEBUG
    static let standIn = System(isAllowed: { true }, record: { (SpeechSound(rate: 16000), {}) },
                                write: { _, language, _ in language == "de" ? "Er kommt um 15:30 Uhr." : "Where is the station?" })
    #endif

    private(set) var state = State.idle
    private(set) var problem: Problem?
    private let system: System
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var recording: (sound: SpeechSound, stop: @MainActor () -> Void)?
    @ObservationIgnored private var finish: (() -> Void)?

    init(system: System? = nil) {
        #if DEBUG
        let isTest = ProcessInfo.processInfo.arguments.contains("-speechStandIn")
        self.system = system ?? (isTest ? Self.standIn : System())
        #else
        self.system = system ?? System()
        #endif
    }

    func start(_ language: String, _ package: InstalledPackage, done: @escaping (String) -> Void) {
        guard state == .idle else { return }
        (state, problem) = (.starting, nil)
        finish = { [weak self] in self?.write(language, package, done) }
        work = Task {
            let isAllowed = await system.isAllowed()
            guard !Task.isCancelled else { return }
            guard isAllowed else { return end(.denied) }
            do { recording = try system.record() } catch { return end(.failed) }
            state = .recording
            try? await Task.sleep(for: .seconds(SpeechSound.limit))
            if !Task.isCancelled { stop() }
        }
    }

    func stop() {
        guard state == .recording else { return }
        work?.cancel()
        finish?()
    }

    func cancel() {
        guard state != .idle else { return }
        end(nil)
    }

    func interrupt() {
        if state == .recording { end(.failed) }
    }

    private func write(_ language: String, _ package: InstalledPackage, _ done: @escaping (String) -> Void) {
        guard let sound = recording?.sound else { return end(.failed) }
        release()
        state = .writing
        work = Task {
            let result = try? await system.write(sound, language, package)
            guard !Task.isCancelled else { return }
            guard let text = result?.trimmed else { return end(.failed) }
            end(text.isEmpty ? .silent : nil)
            if !text.isEmpty { done(text) }
        }
    }

    private func end(_ problem: Problem?) {
        work?.cancel()
        release()
        (state, self.problem, work, finish) = (.idle, problem, nil, nil)
    }

    private func release() {
        recording?.stop()
        recording = nil
    }

    static func record(limit: Double = SpeechSound.limit) throws -> (sound: SpeechSound, stop: @MainActor () -> Void) {
        let session = AVAudioSession.sharedInstance()
        let engine = AVAudioEngine()
        let stop: @MainActor () -> Void = {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(.soloAmbient, mode: .default)
        }
        do {
            try session.setCategory(.record, mode: .default)
            try session.setActive(true)
            let format = engine.inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw CocoaError(.featureUnsupported) }
            let sound = SpeechSound(rate: format.sampleRate, limit: limit)
            try engine.inputNode.installAudioTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in sound.append(buffer) }
            engine.prepare()
            try engine.start()
            return (sound, stop)
        } catch {
            stop()
            throw error
        }
    }
}

struct SpeechRows: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    var store = PackageStore.shared
    let input: SpeechInput
    let language: String
    var isConversation = false
    var starts: () -> Void = {}
    let done: (String) -> Void

    var body: some View {
        if let package = SpeechModels.package(for: language, in: store.installed.values) {
            switch input.state {
            case .idle, .starting:
                Button(app.text("Speak", table: "Speech"), systemImage: "mic") {
                    starts()
                    input.start(language, package) { text in
                        done(text)
                        if isConversation { return }
                        var spoken = AttributedString(text)
                        spoken.languageIdentifier = language
                        AccessibilityNotification.Announcement(spoken).post()
                    }
                }
                .dimmedWhenDisabled()
                .disabled(input.state == .starting)
                .accessibilityLabel(label)
                .accessibilityIdentifier("speech.start")
            case .recording:
                Button(app.text("Stop and write the text", table: "Speech"), systemImage: "stop.circle.fill", role: .destructive) { input.stop() }
                    .accessibilityIdentifier("speech.stop")
            case .writing:
                ProgressView(app.text("Writing the text…", table: "Speech")).frame(maxWidth: .infinity)
            }
            if let problem = input.problem {
                Label(problem.message(app), systemImage: "exclamationmark.triangle").accessibilityIdentifier("speech.problem")
                if problem == .denied, let url = URL(string: UIApplication.openSettingsURLString) {
                    Button(app.text("Open Settings", table: "Speech"), systemImage: "gear") { openURL(url) }
                }
            }
            if !isConversation {
                Text(app.text("The iPhone writes at most one minute of speech, without internet. It does not save the sound. Check the text, especially numbers.", table: "Speech"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } else if SpeechModels.hasRows(for: language, in: store) {
            SpeechOffer(store: store, language: language).id(language)
        }
    }
}

struct SpeechOffer: View {
    @Environment(\.appLocale) private var app
    let store: PackageStore
    let language: String
    var forAudio = false
    @State private var asked = false

    var body: some View {
        if let transfer = store.transfers.values.filter({ SpeechModels.recognizes($0.manifest, language) }).min(by: { $0.manifest.id < $1.manifest.id }) {
            TransferRows(store: store, transfer: transfer)
        } else {
            Button(app.text("Download speech recognition", table: "Speech"), systemImage: "arrow.down.circle", action: download)
                .dimmedWhenDisabled()
                .disabled(store.check == .running)
                .accessibilityIdentifier("speech.download")
            if asked {
                switch store.check {
                case .running:
                    ProgressView(app.text("Checking…"))
                case let .failed(error):
                    DetailLabel(title: app.text("The list is not available", table: "Packages"), detail: PackagesView.message(error, app), symbol: "wifi.exclamationmark", color: .orange)
                        .accessibilityIdentifier("speech.download.failed")
                case .done where SpeechModels.offer(for: language, in: store) == nil:
                    Text(app.text("The server has no speech recognition for this language now.", table: "Speech")).foregroundStyle(.secondary)
                case .none, .done:
                    EmptyView()
                }
            }
            Text(forAudio
                ? app.text("TinyASR · ≈40 MB. The server can see your IP address and the selected package.", table: "Speech")
                : app.text("After a download of about 40 MB, you can speak and not type. The server can see your IP address and the selected package.", table: "Speech"))
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func download() {
        asked = true
        Task {
            if SpeechModels.offer(for: language, in: store) == nil { await store.checkForPackages() }
            if let offer = SpeechModels.offer(for: language, in: store) { store.start(offer.id) }
        }
    }
}

extension SpeechRows {
    private var label: Text {
        var words = AttributedString(app.text("Speak", table: "Speech"))
        words.languageIdentifier = app.language.rawValue
        guard isConversation, let name = Locale(identifier: language).localizedString(forLanguageCode: language) else { return Text(words) }
        var spoken = AttributedString(", " + name)
        spoken.languageIdentifier = language
        return Text(words + spoken)
    }
}

private struct DimmedWhenDisabled: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View { content.opacity(isEnabled ? 1 : 0.4) }
}

extension SpeechInput.Problem {
    func message(_ app: AppLocale) -> String {
        switch self {
        case .denied: app.text("The app has no access to the microphone. You can allow it in Settings.", table: "Speech")
        case .silent: app.text("The iPhone found no speech. Speak closer to it.", table: "Speech")
        case .failed: app.text("The recording did not work. Try again or type the text.", table: "Speech")
        }
    }
}

extension View {
    func dimmedWhenDisabled() -> some View { modifier(DimmedWhenDisabled()) }

    func speechInput(_ input: SpeechInput, language: String) -> some View { modifier(SpeechLife(input: input, language: language)) }
}

private struct SpeechLife: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session: Session?
    let input: SpeechInput
    let language: String

    func body(content: Content) -> some View {
        let center = NotificationCenter.default
        return content
            .onChange(of: language) { input.cancel() }
            .onChange(of: session?.urgent) { if $1 == true { input.cancel() } }
            .onChange(of: SpeechModels.package(for: language, in: PackageStore.shared.installed.values)) { input.cancel() }
            .onChange(of: input.problem) { if let problem = $1 { AccessibilityNotification.Announcement(problem.message(app)).post() } }
            .onReceive(center.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: DispatchQueue.main)) { note in
                let context = note.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                if context?.source != .app { input.interrupt() }
            }
            .onReceive(center.publisher(for: .AVAudioEngineConfigurationChange).receive(on: DispatchQueue.main)) { note in
                if (note.object as? AVAudioEngine)?.isRunning == false { input.interrupt() }
            }
            .onReceive(center.publisher(for: AVAudioSession.mediaServicesWereResetNotification).receive(on: DispatchQueue.main)) { _ in input.interrupt() }
            .runsWhileVisible { input.cancel() }
    }
}
