import AVFoundation

struct PhraseAudio: Decodable {
    static let folder = "Phrasebook/Travel/Audio"
    static let track = Bundle.main.url(forResource: "ka", withExtension: "m4a", subdirectory: folder)
    static let georgian: PhraseAudio? = {
        guard track != nil, let url = Bundle.main.url(forResource: "ka", withExtension: "json", subdirectory: folder),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PhraseAudio.self, from: data)
    }()

    let rate: Double
    let clips: [String: [Int64]]

    func segments(_ text: String) -> [Range<Int64>]? {
        var result: [Range<Int64>] = []
        for line in text.components(separatedBy: "\n") {
            guard let values = clips[line], values.count == 2, values[0] >= 0,
                  values[1] > 0, values[1] <= Int64(UInt32.max), values[0] <= Int64.max - values[1] else { return nil }
            result.append(values[0] ..< values[0] + values[1])
        }
        return result
    }
}

@MainActor
final class PhraseRecording {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let speed = AVAudioUnitTimePitch()

    func play(_ text: String, slow: Bool, finished: @escaping @MainActor @Sendable () -> Void) throws {
        guard let url = PhraseAudio.track, let index = PhraseAudio.georgian, let segments = index.segments(text) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let file = try AVAudioFile(forReading: url)
        guard file.processingFormat.sampleRate == index.rate, segments.allSatisfy({ $0.upperBound <= file.length }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        engine.attach(player)
        engine.attach(speed)
        speed.rate = slow ? 0.75 : 1
        try engine.connectNode(player, to: speed, format: file.processingFormat)
        try engine.connectNode(speed, to: engine.mainMixerNode, format: file.processingFormat)
        try engine.start()
        for (offset, segment) in segments.enumerated() {
            let last = offset == segments.count - 1
            player.scheduleSegment(file, startingFrame: segment.lowerBound, frameCount: AVAudioFrameCount(segment.count),
                                   at: nil, completionCallbackType: .dataPlayedBack) { _ in
                if last { Task { @MainActor in finished() } }
            }
        }
        try player.playAudio(at: nil)
    }

    func stop() {
        player.stop()
        engine.stop()
    }
}
