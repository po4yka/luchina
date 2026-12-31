import AVFoundation
import SwiftUI

/// Repeats a sound through the iPhone speaker. A tool supplies the sound and the screen.
@MainActor @Observable
final class SignalSound {
    enum Problem: Error {
        case failed, interrupted, externalOutput
    }

    struct Playback {
        let setAudible: @SoundActor (Bool) -> Void
        let stop: @SoundActor () -> Void
    }

    @SoundActor private final class Output {
        var playback: Playback?
        nonisolated init() {}
    }

    private(set) var problem: Problem?
    private var output: Output?
    @ObservationIgnored private var starting: Task<Void, Never>?
    @ObservationIgnored private let play: @SoundActor (Data, Bool) throws -> Playback

    /// Also true while the sound starts, so the user can stop it at once.
    var isPlaying: Bool { output != nil }

    init(play: @escaping @SoundActor (Data, Bool) throws -> Playback = SignalSound.playOnSpeaker) {
        self.play = play
    }

    func start(_ sound: Data, audible: Bool = true) {
        stop()
        problem = nil
        let output = Output()
        self.output = output
        starting = Task { @SoundActor [play] in
            do {
                try Task.checkCancellation()
                output.playback = try play(sound, audible)
            } catch {
                await self.fail(output, error as? Problem ?? .failed)
            }
        }
    }

    private func fail(_ output: Output, _ reason: Problem) {
        // A late failure must not end the next sound.
        guard self.output === output else { return }
        self.output = nil
        problem = reason
    }

    func setAudible(_ audible: Bool) {
        guard let output else { return }
        Task { @SoundActor in output.playback?.setAudible(audible) }
    }

    func stop() {
        guard let output else { return }
        self.output = nil
        starting?.cancel()
        Task { @SoundActor in
            output.playback?.stop()
            output.playback = nil
        }
    }

    /// A loud sound must not start again without the user.
    func interrupt(_ reason: Problem) {
        guard isPlaying else { return }
        stop()
        problem = reason
    }

    @SoundActor static var usesExternalOutput: Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType != .builtInSpeaker }
    }

    /// The signal is as loud as possible, so it must not reach headphones. The screen gets the same notification later on the main thread.
    /// Without a queue, this code runs at once on the thread of the notification.
    private nonisolated static func silenceOnExternalOutput(_ player: AVAudioPlayer) -> any NSObjectProtocol {
        nonisolated(unsafe) let player = player
        return NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { _ in
            if AVAudioSession.sharedInstance().currentRoute.outputs.contains(where: { $0.portType != .builtInSpeaker }) { player.pause() }
        }
    }

    @SoundActor static func playOnSpeaker(_ sound: Data, audible: Bool) throws -> Playback {
        #if DEBUG && targetEnvironment(simulator)
        // A UI test uses this argument, because the simulator plays through the Mac.
        if UserDefaults.standard.bool(forKey: "simulateSound") { return Playback(setAudible: { _ in }, stop: {}) }
        #endif
        let session = AVAudioSession.sharedInstance()
        let release: @SoundActor () -> Void = {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            // Guide speech must obey silent mode again.
            try? session.setCategory(.soloAmbient)
        }
        do {
            // This category plays in silent mode.
            try session.setCategory(.playback)
            try session.setActive(true)
            // The user can stop the sound while the session starts.
            try Task.checkCancellation()
            // iOS can select the speaker only in a category that also records. A sound must not ask for the microphone.
            if usesExternalOutput { throw Problem.externalOutput }
            let player = try AVAudioPlayer(data: sound)
            player.numberOfLoops = -1
            player.volume = audible ? 1 : 0
            guard player.play() else { throw Problem.failed }
            let guardian = silenceOnExternalOutput(player)
            // The output can change between the first check and the observer.
            if usesExternalOutput {
                player.stop()
                NotificationCenter.default.removeObserver(guardian)
                throw Problem.externalOutput
            }
            return Playback(setAudible: { player.setVolume($0 ? 1 : 0, fadeDuration: 0.005) },
                            stop: { NotificationCenter.default.removeObserver(guardian); player.stop(); release() })
        } catch {
            release()
            throw error
        }
    }
}

extension SignalSound {
    static let sampleRate = 44_100

    /// Three blasts of one second, half a second apart, repeat every seven seconds.
    /// The pitch varies around 3 kHz, where hearing is most sensitive.
    static let whistle = wave(seconds: 7) { time in
        let blast = time.truncatingRemainder(dividingBy: 1.5)
        guard time < 4.5, blast < 1 else { return 0 }
        let phase = 2 * .pi * 3000 * blast - 12 * cos(2 * .pi * 25 * blast)
        return min(1, blast / 0.01, (1 - blast) / 0.01) * max(-1, min(1, 1.5 * sin(phase)))
    }

    /// Whole cycles keep the repeat free of clicks.
    static let tone = wave(seconds: 1) { sin(2 * .pi * 800 * $0) }

    /// Returns a mono 16-bit WAV file.
    static func wave(seconds: Int, sample: (Double) -> Double) -> Data {
        let count = seconds * sampleRate
        var data = Data(capacity: 44 + count * 2)
        func append(_ value: some FixedWidthInteger) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        append(UInt32(36 + count * 2))
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(UInt32(sampleRate))
        append(UInt32(sampleRate * 2))
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(UInt32(count * 2))
        for index in 0 ..< count {
            append(Int16(sample(Double(index) / Double(sampleRate)) * Double(Int16.max)))
        }
        return data
    }
}

extension View {
    /// Stops the sound when the user leaves, a call interrupts it or another audio device connects.
    /// A tool that also uses another output supplies its own state for Auto-Lock.
    func managesSound(_ sound: SignalSound, keepsAwake: Bool? = nil) -> some View {
        let center = NotificationCenter.default
        return runsWhileVisible { sound.stop() }
            .keepsAwake(while: keepsAwake ?? sound.isPlaying)
            .onReceive(center.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: DispatchQueue.main)) { note in
                // A late notification about stop() must not stop the next sound.
                let context = note.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                if context?.source != .app { sound.interrupt(.interrupted) }
            }
            .onReceive(center.publisher(for: AVAudioSession.routeChangeNotification).receive(on: DispatchQueue.main)) { note in
                guard sound.isPlaying else { return }
                // The player already stopped, also if the new device is away again.
                let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap(AVAudioSession.RouteChangeReason.init)
                if reason == .newDeviceAvailable { return sound.interrupt(.externalOutput) }
                Task { if await SignalSound.usesExternalOutput { sound.interrupt(.externalOutput) } }
            }
            .onReceive(center.publisher(for: AVAudioSession.mediaServicesWereResetNotification).receive(on: DispatchQueue.main)) { _ in
                sound.interrupt(.failed)
            }
    }
}

struct SoundProblem: View {
    @Environment(\.appLocale) private var app
    let sound: SignalSound

    var body: some View {
        if let problem = sound.problem {
            Label(text(problem), systemImage: "exclamationmark.triangle")
                .onAppear { AccessibilityNotification.Announcement(text(problem)).post() }
        }
    }

    private func text(_ problem: SignalSound.Problem) -> String {
        switch problem {
        case .failed: app.text("Could not play the sound. Try again.", table: "Whistle")
        case .interrupted: app.text("Another app or a call interrupted the sound. Start it again.", table: "Whistle")
        case .externalOutput: app.text("The signal uses only the iPhone speaker. Disconnect headphones and other audio devices, or turn off Bluetooth in Settings. Then start the signal again.", table: "Whistle")
        }
    }
}

/// The volume buttons can make a signal silent.
struct LowVolumeWarning: View {
    @Environment(\.appLocale) private var app
    @State private var volume = AVAudioSession.sharedInstance().outputVolume
    let sound: SignalSound

    var body: some View {
        Group {
            if sound.isPlaying, volume < 0.8 {
                Label(app.text("The volume is low. Raise it with the side buttons.", table: "Whistle"), systemImage: "speaker.wave.1")
            }
        }
        .onReceive(AVAudioSession.sharedInstance().publisher(for: \.outputVolume).receive(on: DispatchQueue.main)) { volume = $0 }
    }
}
