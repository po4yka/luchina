import AVFoundation
import SwiftUI

/// Plays one click for each beat. The audio hardware clock keeps the rate.
@SoundActor final class RhythmSound {
    private(set) var engine = AVAudioEngine()
    private var player = AVAudioPlayerNode()

    nonisolated init() { engine.attach(player) }

    /// After a reset of the audio services, iOS cannot use the earlier objects again.
    func reset() {
        (engine, player) = (AVAudioEngine(), AVAudioPlayerNode())
        engine.attach(player)
    }

    /// One beat: a short tone, then silence. The player repeats this buffer.
    nonisolated static func beat(rate: Double, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount((format.sampleRate * 60 / rate).rounded())
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = frames
        for frame in 0 ..< Int(frames) {
            let time = Double(frame) / format.sampleRate
            let sample = time < 0.06 ? sin(2 * .pi * 1000 * time) * (1 - time / 0.06) : 0
            for channel in 0 ..< Int(format.channelCount) { channels[channel][frame] = Float(sample) }
        }
        return buffer
    }

    /// `start` uses the clock of `CACurrentMediaTime()`.
    func play(rate: Double, start: TimeInterval) throws {
        let session = AVAudioSession.sharedInstance()
        // Playback ignores silent mode. Ducking also makes the session mixable.
        try session.setCategory(.playback, options: .duckOthers)
        try session.setActive(true)
        // The user can stop the rhythm while the session starts.
        try Task.checkCancellation()
        player.stop()
        engine.stop()
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1),
              let beat = Self.beat(rate: rate, format: format) else { throw CocoaError(.featureUnsupported) }
        try engine.connectNode(player, to: engine.mainMixerNode, format: format)
        try engine.start()
        player.scheduleBuffer(beat, at: nil, options: .loops)
        // Join the visible beat, also after an interruption.
        let period = 60 / rate
        let earliest = CACurrentMediaTime() + 0.05
        let next = start + max(0, ((earliest - start) / period).rounded(.up)) * period
        try player.playAudio(at: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: next)))
    }

    func stop() {
        player.stop()
        engine.stop()
        let session = AVAudioSession.sharedInstance()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        // Guide speech must obey silent mode again.
        try? session.setCategory(.soloAmbient)
    }
}

/// Runs the visible beat. The beat never waits for the sound and continues without it.
@MainActor @Observable final class Rhythm {
    private(set) var started: Date?
    private(set) var isSilent = false
    @ObservationIgnored private var rate = 0.0
    @ObservationIgnored private var origin: TimeInterval = 0
    @ObservationIgnored private var attempt: Task<Void, Error>?
    @ObservationIgnored private let play: @SoundActor (Double, TimeInterval) throws -> Void
    @ObservationIgnored private let silence: @SoundActor () -> Void
    @ObservationIgnored private let reset: @SoundActor () -> Void

    init(play: @escaping @SoundActor (Double, TimeInterval) throws -> Void, silence: @escaping @SoundActor () -> Void,
         reset: @escaping @SoundActor () -> Void = {}) {
        self.play = play
        self.silence = silence
        self.reset = reset
    }

    convenience init() {
        let sound = RhythmSound()
        self.init(play: { try sound.play(rate: $0, start: $1) }, silence: { sound.stop() }, reset: { sound.reset() })
    }

    func start(rate: Double) {
        stop()
        self.rate = rate
        origin = CACurrentMediaTime() + 0.2
        started = Date(timeIntervalSinceNow: 0.2)
        KeepAwake.set(true, for: self)
        resumeSound()
    }

    func stop() {
        guard started != nil else { return }
        started = nil
        isSilent = false
        attempt?.cancel()
        attempt = nil
        Task { @SoundActor [silence] in silence() }
        KeepAwake.set(false, for: self)
    }

    func resumeSound() {
        guard started != nil else { return }
        attempt?.cancel()
        let attempt = Task { @SoundActor [play, rate, origin] in
            try Task.checkCancellation()
            try play(rate, origin)
        }
        self.attempt = attempt
        let late = Task {
            try await Task.sleep(for: .seconds(1))
            try Task.checkCancellation()
            if self.attempt == attempt { isSilent = true }
        }
        Task {
            let result = await attempt.result
            late.cancel()
            guard self.attempt == attempt else { return }
            if case .success = result { isSilent = false } else { isSilent = true }
        }
    }

    /// The audio services of iOS started again. The next start also needs new audio objects, so this runs without a rhythm too.
    func renewSound() {
        Task { @SoundActor [reset] in reset() }
        resumeSound()
    }

    /// The system stopped the sound, for example for a call.
    func loseSound() {
        guard started != nil else { return }
        attempt?.cancel()
        attempt = nil
        isSilent = true
    }

    /// The heart is bright in the first half of each beat.
    nonisolated static func isBeat(_ date: Date, from start: Date, rate: Double) -> Bool {
        Int((date.timeIntervalSince(start) * rate / 30).rounded()).isMultiple(of: 2)
    }
}

struct RhythmControl: View {
    @Environment(\.appLocale) private var app
    let rhythm: Rhythm
    let rate: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let start = rhythm.started {
                TimelineView(.periodic(from: start, by: 30 / rate)) { tick in
                    Image(systemName: "heart.fill").font(.largeTitle).imageScale(.large).foregroundStyle(.red)
                        .opacity(Rhythm.isBeat(tick.date, from: start, rate: rate) ? 1 : 0.15)
                        .frame(maxWidth: .infinity)
                }
                .accessibilityHidden(true)
                if rhythm.isSilent {
                    Label(app.text("No sound. Follow the visible beat.", table: "Guides"), systemImage: "speaker.slash.fill")
                    Button(app.text("Try the sound again", table: "Guides")) { rhythm.resumeSound() }
                        .frame(minHeight: 44)
                }
            }
            Button {
                if rhythm.started == nil { rhythm.start(rate: rate) } else { rhythm.stop() }
            } label: {
                // A list clips a label with large text.
                HStack {
                    Image(systemName: rhythm.started == nil ? "metronome.fill" : "stop.fill").accessibilityHidden(true)
                    Text(rhythm.started == nil ? app.text("Start the rhythm", table: "Guides") : app.text("Stop the rhythm", table: "Guides"))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("guide.rhythm")
        }
        .buttonStyle(.borderless)
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: RunLoop.main)) {
            // The app also stops its own session.
            let context = $0.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
            if context?.source == .system { rhythm.loseSound() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.resumptionRecommendationNotification).receive(on: RunLoop.main)) { _ in
            rhythm.resumeSound()
        }
        // The engine stops when headphones connect or disconnect.
        .onReceive(NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange).receive(on: RunLoop.main)) { _ in
            rhythm.resumeSound()
        }
    }
}
