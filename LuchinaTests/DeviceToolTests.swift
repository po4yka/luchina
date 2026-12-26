import AVFoundation
import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import SwiftUI
import Testing

/// Replaces the speaker.
@SoundActor private final class Speaker {
    var starts = 0
    var stops = 0
    var audible: [Bool] = []
    var error: SignalSound.Problem?
    nonisolated init() {}

    func set(error: SignalSound.Problem?) { self.error = error }

    func play(_: Data, _ on: Bool) throws -> SignalSound.Playback {
        if let error { throw error }
        starts += 1
        audible = [on]
        return .init(setAudible: { self.audible.append($0) }, stop: { self.stops += 1 })
    }
}

/// SwiftUI observes the sound only in the body of a view.
private struct SoundHost: View {
    let sound: SignalSound
    var body: some View { Text(verbatim: "").managesSound(sound) }
}

private func samples(_ wave: Data) -> [Int16] {
    wave.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
}

@Test @MainActor func `the whistle has three loud blasts and a pause`() throws {
    let values = samples(SignalSound.whistle)
    let rate = SignalSound.sampleRate
    #expect(values.count == rate * 7)
    #expect(try AVAudioPlayer(data: SignalSound.whistle).duration == 7)
    func peak(_ from: Double, _ to: Double) -> Int {
        values[Int(from * Double(rate)) ..< Int(to * Double(rate))].map { abs(Int($0)) }.max() ?? 0
    }
    for start in [0, 1.5, 3] {
        #expect(peak(start + 0.02, start + 0.98) == Int(Int16.max))
        #expect(peak(start + 1.001, start + 1.499) == 0)
    }
    #expect(peak(4.5, 7) == 0)
}

@Test @MainActor func `the Morse tone repeats without a click`() {
    let values = samples(SignalSound.tone)
    #expect(values.count == SignalSound.sampleRate)
    #expect(values.first == 0)
    #expect(abs(Int(values.last ?? .max)) < 4000)
}

@Test func `the app does not ask for the microphone`() {
    // The camera text proves that this is the information of the app.
    #expect(Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil)
    #expect(Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") == nil)
}

@Test @MainActor func `an interruption stops the sound and does not start it again`() async throws {
    let speaker = Speaker()
    let sound = SignalSound(play: speaker.play)
    sound.start(SignalSound.tone)
    #expect(sound.isPlaying)
    sound.interrupt(.interrupted)
    #expect(!sound.isPlaying && sound.problem == .interrupted)
    #expect(await speaker.starts == speaker.stops)
    sound.interrupt(.failed)
    #expect(sound.problem == .interrupted)

    await speaker.set(error: .externalOutput)
    sound.start(SignalSound.tone)
    for _ in 0 ..< 50 where sound.isPlaying { try await Task.sleep(for: .milliseconds(20)) }
    #expect(!sound.isPlaying && sound.problem == .externalOutput)
    await speaker.set(error: nil)
    sound.start(SignalSound.tone)
    while await speaker.starts == 0 { await Task.yield() }
    #expect(sound.isPlaying && sound.problem == nil)
    sound.stop()
    #expect(await speaker.starts == speaker.stops)
}

@Test(.timeLimit(.minutes(1))) @MainActor func `a slow audio start never holds the screen, and a stop leaves no sound`() async {
    let speaker = Speaker()
    let gate = DispatchSemaphore(value: 0)
    let sound = SignalSound(play: { data, audible in
        gate.wait()
        return try speaker.play(data, audible)
    })
    sound.start(SignalSound.tone)
    #expect(sound.isPlaying)
    sound.stop()
    sound.start(SignalSound.tone)
    sound.stop()
    #expect(!sound.isPlaying && sound.problem == nil)
    gate.signal()
    #expect(await speaker.starts <= 1 && speaker.starts == speaker.stops)
    // An earlier start must not end this one.
    sound.start(SignalSound.tone)
    gate.signal()
    while await speaker.starts == speaker.stops { await Task.yield() }
    #expect(sound.isPlaying && sound.problem == nil)
    sound.stop()
    #expect(await speaker.starts == speaker.stops)
}

@Test @MainActor func `the sound locks the plan and stops on an interruption, in the background and after the screen closes`() async throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    let speaker = Speaker()
    let sound = SignalSound(play: speaker.play)
    let session = Session()
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    await session.unlock(.suggested) { _ in vault }
    #expect(session.household != nil)
    window.rootViewController = UIHostingController(rootView: SoundHost(sound: sound).environment(session))
    window.isHidden = false
    window.layoutIfNeeded()
    try await Task.sleep(for: .milliseconds(300))
    func waitForStop() async throws {
        for _ in 0 ..< 50 where sound.isPlaying { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!sound.isPlaying)
    }

    sound.start(SignalSound.tone)
    for _ in 0 ..< 50 where session.household != nil { try await Task.sleep(for: .milliseconds(20)) }
    #expect(session.household == nil && UIApplication.shared.isIdleTimerDisabled)
    NotificationCenter.default.post(name: AVAudioSession.didBecomeInactiveNotification, object: nil)
    try await waitForStop()
    #expect(sound.problem == .interrupted)

    sound.start(SignalSound.tone)
    NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: UIApplication.shared)
    try await waitForStop()

    sound.start(SignalSound.tone)
    window.rootViewController = UIViewController()
    try await waitForStop()
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}

@Test @MainActor func `Morse continues with the output that works`() async {
    let speaker = Speaker()
    var torchFails = true
    var light: [Bool] = []
    let signal = MorseSignal(setTorch: { if $0, torchFails { throw CocoaError(.featureUnsupported) }; light.append($0) },
                             sound: SignalSound(play: speaker.play), sleep: { _ in await Task.yield() })
    let pulses = morse(text: "E").pulses
    signal.start(pulses, usesLight: true, usesSound: true)
    while await speaker.audible.count < 5 { await Task.yield() }
    #expect(signal.isSending && signal.lightFailed && signal.sound.isPlaying)
    // Without the sound, nothing is left to send.
    signal.sound.interrupt(.interrupted)
    signal.soundStopped()
    #expect(!signal.isSending && signal.lightFailed)

    signal.start(pulses, usesLight: true, usesSound: false)
    while signal.isSending { await Task.yield() }
    #expect(signal.lightFailed)

    torchFails = false
    light = []
    await speaker.set(error: .externalOutput)
    signal.start(pulses, usesLight: true, usesSound: true)
    while light.count < 4 || signal.sound.isPlaying { await Task.yield() }
    #expect(signal.isSending && !signal.lightFailed && signal.sound.problem == .externalOutput)
    signal.stop()
    #expect(!signal.isSending && light.last == false)
}

@Test @MainActor func `the Morse light holds off Auto-Lock after the sound stops, and stops when the screen closes`() async throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    let signal = MorseSignal(setTorch: { _ in }, sound: SignalSound(play: Speaker().play))
    window.rootViewController = UIHostingController(rootView: MorseView(signal: signal).environment(Session()))
    window.isHidden = false
    window.layoutIfNeeded()
    try await Task.sleep(for: .milliseconds(300))
    signal.start(morse(text: "SOS").pulses, usesLight: true, usesSound: true)
    try await Task.sleep(for: .milliseconds(200))
    signal.sound.interrupt(.interrupted)
    try await Task.sleep(for: .milliseconds(200))
    #expect(signal.isSending && UIApplication.shared.isIdleTimerDisabled)
    window.rootViewController = UIViewController()
    for _ in 0 ..< 50 where signal.isSending { try await Task.sleep(for: .milliseconds(20)) }
    #expect(!signal.isSending)
    try await Task.sleep(for: .milliseconds(100))
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}

@Test @MainActor func `Morse light and sound use the same pulses`() async {
    let speaker = Speaker()
    var light: [Bool] = []
    var waits: [Duration] = []
    let signal = MorseSignal(setTorch: { light.append($0) }, sound: SignalSound(play: speaker.play),
                             sleep: { waits.append($0); await Task.yield() })
    let pulses = morse(text: "A").pulses
    signal.start(pulses, usesLight: true, usesSound: true)
    while waits.count < 4 { await Task.yield() }
    #expect(Array(waits.prefix(4)) == [1, 1, 3, 7].map { MorseSignal.unit * $0 })
    #expect(Array(light.prefix(4)) == [true, false, true, false])
    while await speaker.audible.count < 5 { await Task.yield() }
    #expect(await Array(speaker.audible.prefix(5)) == [false, true, false, true, false])
    signal.stop()
    #expect(!signal.isSending && !signal.sound.isPlaying)
    #expect(light.last == false)
    #expect(await speaker.stops == 1)
}

@Test @MainActor func `Morse uses only the selected outputs`() async {
    let speaker = Speaker()
    var light: [Bool] = []
    let signal = MorseSignal(setTorch: { light.append($0) }, sound: SignalSound(play: speaker.play), sleep: { _ in await Task.yield() })
    let pulses = morse(text: "E").pulses
    signal.start(pulses, usesLight: false, usesSound: true)
    while await speaker.audible.count < 4 { await Task.yield() }
    signal.stop()
    #expect(light.isEmpty)

    signal.start(pulses, usesLight: true, usesSound: false)
    while light.count < 4 { await Task.yield() }
    signal.stop()
    #expect(await speaker.starts == 1)

    signal.start([], usesLight: true, usesSound: true)
    #expect(!signal.isSending)
    await speaker.set(error: .failed)
    signal.start(pulses, usesLight: false, usesSound: true)
    while signal.sound.isPlaying { await Task.yield() }
    // The view reports the end of the sound.
    signal.soundStopped()
    #expect(!signal.isSending && signal.sound.problem == .failed)
}

@Test func `a bearing names its north and rejects invalid readings`() throws {
    let trueNorth = try #require(Bearing(trueHeading: 10, magneticHeading: 4, accuracy: 5))
    #expect(trueNorth.isTrue && trueNorth.degrees == 10 && !trueNorth.isPoor)
    let magnetic = try #require(Bearing(trueHeading: -1, magneticHeading: 4, accuracy: 35))
    #expect(!magnetic.isTrue && magnetic.degrees == 4 && magnetic.isPoor)
    #expect(Bearing(trueHeading: 10, magneticHeading: 4, accuracy: -1) == nil)
    let sectors = [0, 22.4, 22.6, 90, 180, 270, 337.4, 337.6, 359.9].map {
        Bearing(trueHeading: $0, magneticHeading: 0, accuracy: 1)?.sector
    }
    #expect(sectors == [0, 0, 1, 2, 4, 6, 7, 0, 0])
}

@Test @MainActor func `pressure keeps only recorded readings of the last day`() throws {
    let name = "PressureTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    let log = PressureLog(defaults: defaults)
    let start = Date(timeIntervalSince1970: 1_000_000)
    let sensor = PressureSensor(log: log)
    sensor.record(1010, at: start)
    #expect(sensor.hpa == 1010 && sensor.change == nil)
    sensor.record(1009, at: start.addingTimeInterval(300))
    #expect(log.readings(at: start.addingTimeInterval(300)).count == 1)
    sensor.record(1007, at: start.addingTimeInterval(3600))
    let change = try #require(sensor.change)
    #expect(change.hpa == -3 && change.trend == .falling)
    #expect(change.from == 1_000_000 && change.to == 1_003_600)

    // The first reading is now too old. A reading from the future does not count.
    #expect(log.readings(at: start.addingTimeInterval(86401)).map(\.hpa) == [1007])
    #expect(log.readings(at: start.addingTimeInterval(-1)).isEmpty)
    sensor.clear()
    #expect(sensor.change == nil && log.readings(at: start).isEmpty)
    defaults.set([[1.0], [1_000_000, 1010]], forKey: PressureLog.key)
    #expect(log.readings(at: start).count == 1)
}

@Test func `the long edge gives the angle to the horizon`() {
    #expect(TiltSensor.degrees(gravityY: 0) == 0)
    #expect(TiltSensor.degrees(gravityY: -1) == 90)
    #expect(abs(TiltSensor.degrees(gravityY: -0.5) - 30) < 1e-9)
    #expect(abs(TiltSensor.degrees(gravityY: 0.5) + 30) < 1e-9)
    #expect(TiltSensor.degrees(gravityY: -1.01) == 90)
}

@Test func `ten seconds give about 3,4 km`() throws {
    let app = AppLocale(language: .russian, region: "GE")
    let distance = try #require(stormDistance(seconds: 10))
    #expect(app.text("about \(app.decimal(distance, fraction: 1 ... 1)) km", table: "Storm") == "около 3,4 км")
}

@Test func `conversions use the selected number format`() throws {
    let german = AppLocale(language: .german, region: "DE").locale
    let value = try #require("1,5".number(in: german))
    let feet = try #require(convert(value: value, from: .mile, to: .foot))
    #expect(UnitsView.format(feet, locale: german) == "7.920")
    let litres = try #require(convert(value: 1, from: .usGallon, to: .litre))
    #expect(UnitsView.format(litres, locale: german) == "3,78541")
    #expect(UnitsView.format(litres, locale: Locale(identifier: "en_US")) == "3.78541")
    #expect(UnitsView.format(-0.0, locale: german) == "0")
    #expect("abc".number(in: german) == nil)
    // The keyboard can add a line break.
    #expect("1,5\n".number(in: german) == 1.5)
    #expect(AppLocale(language: .english, region: "US").decimal(-0.04, fraction: 1 ... 1) == "0.0")
    #expect(MorseView.visible("\u{200B}") == "U+200B" && MorseView.visible("!") == "!")
}

@Test @MainActor func `every unit has a translated group`() {
    for quantity in UnitsView.Quantity.allCases {
        for unit in quantity.units { #expect(convert(value: 300, from: unit, to: quantity.units[0]) != nil) }
    }
}

private struct ActivityHost: View {
    let active: Bool
    var body: some View { Text(verbatim: "").keepsAwake(while: active) }
}

@Test @MainActor func `a tool and the CPR rhythm hold off Auto-Lock independently`() async throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    let session = Session()
    let host = UIHostingController(rootView: AnyView(ActivityHost(active: false).environment(session)))
    func show(_ active: Bool) async throws {
        host.rootView = AnyView(ActivityHost(active: active).environment(session))
        try await Task.sleep(for: .milliseconds(200))
    }
    window.rootViewController = host
    window.isHidden = false
    try await show(false)
    let rhythm = Rhythm(play: { _, _ in }, silence: {})
    defer { rhythm.stop() }
    try await show(true)
    #expect(UIApplication.shared.isIdleTimerDisabled)
    rhythm.start(rate: 110)
    rhythm.stop()
    #expect(UIApplication.shared.isIdleTimerDisabled)

    // The tool stops, and later its screen closes. The rhythm continues.
    rhythm.start(rate: 110)
    try await show(false)
    #expect(UIApplication.shared.isIdleTimerDisabled)
    try await show(true)
    window.rootViewController = UIViewController()
    try await Task.sleep(for: .milliseconds(200))
    #expect(rhythm.started != nil && UIApplication.shared.isIdleTimerDisabled)
    rhythm.stop()
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}
