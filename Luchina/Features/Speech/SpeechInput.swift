import AVFoundation
import SwiftUI
import Synchronization

/// The installed packages that write down speech. `docs/SPEECH.md` describes the files and the limits.
enum SpeechModels {
    static let model = "model.tzf"
    static let voiceDetector = "vad.onnx"

    static func package(for language: String, in packages: some Collection<InstalledPackage>) -> InstalledPackage? {
        packages
            .filter { $0.manifest.type == .speech && $0.manifest.languages?.contains(language) == true }
            .min { $0.id < $1.id }
    }

    /// The core opens the model for this call only.
    @concurrent static func write(_ sound: SpeechSound, language: String, package: InstalledPackage) async throws -> String {
        guard let model = package.url(model), let detector = package.url(voiceDetector) else { throw SpeechError.Model }
        let samples = try sound.samples(rate: Double(speechSampleRate()))
        try Task.checkCancellation()
        return try transcribe(model: model.path(percentEncoded: false), voiceDetector: detector.path(percentEncoded: false), language: language, samples: samples)
    }
}

/// The sound of one recording. It is only in memory, and the app never writes it to a file.
final class SpeechSound: Sendable {
    static let limit = 60.0
    private let rate: Double
    private let recorded = Mutex<[Float]>([])

    init(rate: Double) { self.rate = rate }

    /// Uses the first channel. The sound after the limit is lost.
    func append(_ buffer: AVReadOnlyAudioPCMBuffer) {
        guard case let .float(span) = buffer.channelData(0) else { return }
        let stride = buffer.stride
        recorded.withLock { samples in
            let count = min(buffer.frameLength, Int(rate * Self.limit) - samples.count)
            for index in 0 ..< max(0, count) { samples.append(span[index * stride]) }
        }
    }

    func samples(rate target: Double) throws -> [Float] {
        let source = recorded.withLock { $0 }
        guard !source.isEmpty, rate != target else { return source }
        guard let input = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1), let output = AVAudioFormat(standardFormatWithSampleRate: target, channels: 1),
              let converter = AVAudioConverter(from: input, to: output),
              let from = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: AVAudioFrameCount(source.count)),
              let to = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: AVAudioFrameCount(Double(source.count) * target / rate) + 1024),
              let start = from.floatChannelData?[0], let result = to.floatChannelData?[0] else { throw CocoaError(.featureUnsupported) }
        start.update(from: source, count: source.count)
        from.frameLength = AVAudioFrameCount(source.count)
        // The converter calls the block on this thread before `convert` returns.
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

/// Records only after a tap, and only while the screen is visible.
@Observable @MainActor
final class SpeechInput {
    enum State: Equatable { case idle, starting, recording, writing }
    enum Problem: Equatable { case denied, silent, failed }

    /// The microphone and the model, which a test can replace.
    struct System {
        var isAllowed: @MainActor () async -> Bool = { await AVAudioApplication.requestRecordPermission() }
        /// Starts the recording and returns its sound and the action that ends it.
        var record: @MainActor () throws -> (sound: SpeechSound, stop: @MainActor () -> Void) = SpeechInput.record
        var write: @Sendable (SpeechSound, String, InstalledPackage) async throws -> String = { try await SpeechModels.write($0, language: $1, package: $2) }
    }

    private(set) var state = State.idle
    private(set) var problem: Problem?
    private let system: System
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var recording: (sound: SpeechSound, stop: @MainActor () -> Void)?
    @ObservationIgnored private var finish: (() -> Void)?

    init(system: System = System()) { self.system = system }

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

    /// Ends the recording and writes the text.
    func stop() {
        guard state == .recording else { return }
        work?.cancel()
        finish?()
    }

    /// Deletes the recording.
    func cancel() {
        guard state != .idle else { return }
        end(nil)
    }

    /// A call, another app or a change of the headset stopped the recording.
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

    private static func record() throws -> (sound: SpeechSound, stop: @MainActor () -> Void) {
        let session = AVAudioSession.sharedInstance()
        let engine = AVAudioEngine()
        let stop: @MainActor () -> Void = {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            // Guide speech must obey silent mode again.
            try? session.setCategory(.soloAmbient, mode: .default)
        }
        do {
            try session.setCategory(.record, mode: .default)
            try session.setActive(true)
            let format = engine.inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw CocoaError(.featureUnsupported) }
            let sound = SpeechSound(rate: format.sampleRate)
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

/// The rows for speech. The screen owns `input` and needs `speechInput(_:language:)`. The rows are empty without a package for the language, because the keyboard always works.
struct SpeechRows: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    var store = PackageStore.shared
    let input: SpeechInput
    let language: String
    /// Stops other sound of the screen.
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
                        var spoken = AttributedString(text)
                        spoken.languageIdentifier = language
                        AccessibilityNotification.Announcement(spoken).post()
                    }
                }
                .disabled(input.state == .starting)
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
            Text(app.text("The iPhone writes at most one minute of speech, without internet. It does not save the sound. Check the text, especially numbers.", table: "Speech"))
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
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
    /// Deletes the recording when the user leaves the screen or the app, opens the urgent guides, or selects another language.
    /// It is on the screen and not on a row, because a row also disappears when its state changes or the list scrolls.
    func speechInput(_ input: SpeechInput, language: String) -> some View { modifier(SpeechLife(input: input, language: language)) }
}

private struct SpeechLife: ViewModifier {
    @Environment(\.appLocale) private var app
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    let input: SpeechInput
    let language: String

    func body(content: Content) -> some View {
        let center = NotificationCenter.default
        return content
            .onChange(of: language) { input.cancel() }
            // The urgent sheet covers the stop button, and its rhythm needs the sound.
            .onChange(of: session?.urgent) { if $1 == true { input.cancel() } }
            // Without its package, the button that ends the recording is not on the screen.
            .onChange(of: SpeechModels.package(for: language, in: PackageStore.shared.installed.values)) { input.cancel() }
            .onChange(of: input.problem) { if let problem = $1 { AccessibilityNotification.Announcement(problem.message(app)).post() } }
            .onReceive(center.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: DispatchQueue.main)) { note in
                // A late notification about the end of a recording must not stop the next one.
                let context = note.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                if context?.source != .app { input.interrupt() }
            }
            // The engine stops when a headset connects or disconnects. It can also send this at its start, while it runs.
            .onReceive(center.publisher(for: .AVAudioEngineConfigurationChange).receive(on: DispatchQueue.main)) { note in
                if (note.object as? AVAudioEngine)?.isRunning == false { input.interrupt() }
            }
            .onReceive(center.publisher(for: AVAudioSession.mediaServicesWereResetNotification).receive(on: DispatchQueue.main)) { _ in input.interrupt() }
            .runsWhileVisible { input.cancel() }
    }
}
