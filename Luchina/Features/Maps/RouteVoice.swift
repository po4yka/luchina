import AVFoundation

/// Speaks the directions. The audio session can block its thread for some seconds, and the map must continue to read the position in that time.
@SoundActor
final class RouteVoice: NSObject, AVSpeechSynthesizerDelegate {
    private var synthesizer: AVSpeechSynthesizer?
    private var current: ObjectIdentifier?

    nonisolated override init() { super.init() }

    /// A new direction replaces the one that is not complete.
    func speak(_ text: String, voice: AVSpeechSynthesisVoice) {
        let synthesizer = synthesizer ?? AVSpeechSynthesizer()
        self.synthesizer = synthesizer
        synthesizer.delegate = self
        let session = AVAudioSession.sharedInstance()
        // A direction is audible also in silent mode, also on a locked iPhone. Music becomes quiet and a podcast stops only during it.
        try? session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        current = ObjectIdentifier(utterance)
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }

    func stop() {
        guard current != nil else { return }
        current = nil
        synthesizer?.stopSpeaking(at: .immediate)
        release()
    }

    private func release() {
        let session = AVAudioSession.sharedInstance()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        // Guide speech must obey silent mode again.
        try? session.setCategory(.soloAmbient, mode: .default)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { finish(ObjectIdentifier(utterance)) }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { finish(ObjectIdentifier(utterance)) }

    private nonisolated func finish(_ finished: ObjectIdentifier) {
        Task { @SoundActor in
            guard current == finished else { return }
            current = nil
            release()
        }
    }
}
