import AVFoundation
import SwiftUI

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

    func interrupt(_ reason: Problem) {
        guard isPlaying else { return }
        stop()
        problem = reason
    }

    @SoundActor static var usesExternalOutput: Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType != .builtInSpeaker }
    }

    private nonisolated static func silenceOnExternalOutput(_ player: AVAudioPlayer) -> any NSObjectProtocol {
        nonisolated(unsafe) let player = player
        return NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { _ in
            if AVAudioSession.sharedInstance().currentRoute.outputs.contains(where: { $0.portType != .builtInSpeaker }) { player.pause() }
        }
    }

    @SoundActor static func playOnSpeaker(_ sound: Data, audible: Bool) throws -> Playback {
        #if DEBUG && targetEnvironment(simulator)
        if UserDefaults.standard.bool(forKey: "simulateSound") { return Playback(setAudible: { _ in }, stop: {}) }
        #endif
        let session = AVAudioSession.sharedInstance()
        let release: @SoundActor () -> Void = {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(.soloAmbient)
        }
        do {
            try session.setCategory(.playback)
            try session.setActive(true)
            try Task.checkCancellation()
            if usesExternalOutput { throw Problem.externalOutput }
            let player = try AVAudioPlayer(data: sound)
            player.numberOfLoops = -1
            player.volume = audible ? 1 : 0
            guard player.play() else { throw Problem.failed }
            let guardian = silenceOnExternalOutput(player)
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

    static let whistle = wave(seconds: 7) { time in
        let blast = time.truncatingRemainder(dividingBy: 1.5)
        guard time < 4.5, blast < 1 else { return 0 }
        let phase = 2 * .pi * 3000 * blast - 12 * cos(2 * .pi * 25 * blast)
        return min(1, blast / 0.01, (1 - blast) / 0.01) * max(-1, min(1, 1.5 * sin(phase)))
    }

    static let tone = wave(seconds: 1) { sin(2 * .pi * 800 * $0) }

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
    func managesSound(_ sound: SignalSound, keepsAwake: Bool? = nil) -> some View {
        let center = NotificationCenter.default
        return runsWhileVisible { sound.stop() }
            .keepsAwake(while: keepsAwake ?? sound.isPlaying)
            .onReceive(center.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: DispatchQueue.main)) { note in
                let context = note.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                if context?.source != .app { sound.interrupt(.interrupted) }
            }
            .onReceive(center.publisher(for: AVAudioSession.routeChangeNotification).receive(on: DispatchQueue.main)) { note in
                guard sound.isPlaying else { return }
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
