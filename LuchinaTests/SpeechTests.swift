import AVFoundation
import Foundation
@testable import Luchina
import Testing

private func speech(_ id: String = "speech.test", _ languages: [String] = ["ru", "uk"], files: [String] = [SpeechModels.model, SpeechModels.voiceDetector]) throws -> InstalledPackage {
    let manifest = TestPackage(id: id, type: "speech", files: Dictionary(uniqueKeysWithValues: files.map { ($0, Data("test".utf8)) }), changes: ["languages": languages]).manifest
    return try InstalledPackage(manifest: PackageManifest.read(manifest, app: "9.0.0"), folder: .temporaryDirectory)
}

private func tone(_ rate: Double, seconds: Double) throws -> SpeechSound {
    let format = try #require(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate * seconds)))
    buffer.frameLength = buffer.frameCapacity
    let data = try #require(buffer.floatChannelData?[0])
    for index in 0 ..< Int(buffer.frameLength) { data[index] = Float(sin(2 * .pi * 440 * Double(index) / rate)) * 0.5 }
    let sound = SpeechSound(rate: rate)
    sound.append(AVReadOnlyAudioPCMBuffer(copying: buffer))
    return sound
}

@Suite struct SpeechPackageTests {
    @Test func selectsThePackageOfTheLanguage() throws {
        let packages = try [speech("speech.b"), speech("speech.a"), speech("speech.0", ["pl"])]
        #expect(SpeechModels.package(for: "ru", in: packages)?.id == "speech.a")
        #expect(SpeechModels.package(for: "ka", in: packages) == nil)
    }

    @Test func refusesAnIncompletePackage() {
        #expect(throws: PackageError.invalid) { try speech("speech.test", []) }
        #expect(throws: PackageError.invalid) { try speech(files: [SpeechModels.model]) }
    }

    @Test func changesTheRateOfTheSound() throws {
        let samples = try tone(48000, seconds: 2).samples(rate: 16000)
        #expect(abs(samples.count - 32000) < 100)
        // The tone stays complete: its power is 0.125.
        let power = samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)
        #expect(abs(power - 0.125) < 0.01)
    }

    @Test func keepsOneMinuteAtMost() throws {
        #expect(try tone(8000, seconds: 61).samples(rate: 8000).count == 480_000)
    }
}

@MainActor @Suite struct SpeechInputTests {
    private final class Microphone { var starts = 0, stops = 0 }

    private func input(_ microphone: Microphone, isAllowed: Bool = true, text: String? = "Где вода?") -> SpeechInput {
        SpeechInput(system: .init(isAllowed: { isAllowed }, record: {
            microphone.starts += 1
            return (SpeechSound(rate: 16000), { microphone.stops += 1 })
        }, write: { _, _, _ in
            guard let text else { throw SpeechError.Model }
            return text
        }))
    }

    private func wait(_ input: SpeechInput, for state: SpeechInput.State) async throws {
        for _ in 0 ..< 500 where input.state != state { try await Task.sleep(for: .milliseconds(10)) }
        #expect(input.state == state)
    }

    @Test func givesTheTextOnceAndReleasesTheMicrophone() async throws {
        let (microphone, package) = (Microphone(), try speech())
        let input = input(microphone)
        var texts: [String] = []
        input.start("ru", package) { texts.append($0) }
        try await wait(input, for: .recording)
        input.stop()
        input.stop()
        #expect(microphone.stops == 1)
        try await wait(input, for: .idle)
        #expect(texts == ["Где вода?"])
        #expect(input.problem == nil)
    }

    @Test func aCancelledRecordingGivesNoText() async throws {
        let (microphone, package) = (Microphone(), try speech())
        let input = input(microphone)
        var texts: [String] = []
        input.start("ru", package) { texts.append($0) }
        try await wait(input, for: .recording)
        input.stop()
        input.cancel()
        try await Task.sleep(for: .milliseconds(50))
        #expect(texts.isEmpty && input.state == .idle && microphone.stops == 1)
    }

    @Test func anInterruptionReleasesTheMicrophoneAndShowsTheProblem() async throws {
        let microphone = Microphone()
        let input = input(microphone)
        input.start("ru", try speech()) { _ in Issue.record("no text") }
        try await wait(input, for: .recording)
        input.interrupt()
        #expect(input.state == .idle && input.problem == .failed && microphone.stops == 1)
    }

    @Test func aLatePermissionDoesNotStartTheMicrophone() async throws {
        let microphone = Microphone()
        let input = SpeechInput(system: .init(isAllowed: { try? await Task.sleep(for: .milliseconds(50)); return true }, record: {
            microphone.starts += 1
            return (SpeechSound(rate: 16000), {})
        }))
        input.start("ru", try speech()) { _ in Issue.record("no text") }
        input.cancel()
        try await Task.sleep(for: .milliseconds(150))
        #expect(microphone.starts == 0 && input.state == .idle)
    }

    @Test(arguments: [(false, "text", .denied), (true, "", .silent), (true, nil, .failed)] as [(Bool, String?, SpeechInput.Problem)])
    func showsTheProblem(isAllowed: Bool, text: String?, problem: SpeechInput.Problem) async throws {
        let microphone = Microphone()
        let input = input(microphone, isAllowed: isAllowed, text: text)
        input.start("ru", try speech()) { _ in Issue.record("no text") }
        if isAllowed {
            try await wait(input, for: .recording)
            input.stop()
        }
        for _ in 0 ..< 500 where input.problem == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(input.problem == problem && input.state == .idle)
        #expect(microphone.starts == (isAllowed ? 1 : 0))
    }
}
