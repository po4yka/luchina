import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import SwiftUI
import Testing

@MainActor private final class LightRecorder {
    var states: [Bool] = []
    var waits: [Duration] = []
    var error: Error?
}

@Test @MainActor func `SOS has one group of flashes and a word gap`() throws {
    guard case .repeating(let pulses) = SignalLight.Signal.sos else { throw CocoaError(.featureUnsupported) }
    #expect(pulses.map(\.on) == Array(repeating: [true, false], count: 9).flatMap { $0 })
    let units = pulses.map { Int($0.duration / .milliseconds(250)) }
    #expect(units == [1, 1, 1, 1, 1, 1, 3, 1, 3, 1, 3, 1, 1, 1, 1, 1, 1, 7])
    #expect(pulses.reduce(.zero) { $0 + $1.duration } == .milliseconds(7500))
}

@Test @MainActor func `SOS repeats the same timing until it stops`() async throws {
    guard case .repeating(let pulses) = SignalLight.Signal.sos else { throw CocoaError(.featureUnsupported) }
    let recorder = LightRecorder()
    let light = SignalLight(setLight: { recorder.states.append($0) }, sleep: { recorder.waits.append($0); await Task.yield() })
    light.start(.sos)
    while recorder.waits.count < pulses.count * 2 { await Task.yield() }
    #expect(Array(recorder.waits.prefix(pulses.count * 2)) == (pulses + pulses).map(\.duration))
    #expect(Array(recorder.states.prefix(pulses.count * 2)) == (pulses + pulses).map(\.on))

    // The fake wait ignores cancellation, as a wait that has just finished does.
    light.stop()
    let count = recorder.states.count
    for _ in 0 ..< 20 { await Task.yield() }
    #expect(recorder.states.count == count)
    #expect(recorder.states.last == false)
    #expect(light.signal == nil)
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}

@Test @MainActor func `real waits keep the pulse length`() async throws {
    let clock = ContinuousClock()
    var changes: [ContinuousClock.Instant] = []
    let light = SignalLight(setLight: { _ in changes.append(clock.now) })
    light.start(.repeating([.init(on: true, duration: .milliseconds(100)), .init(on: false, duration: .milliseconds(300))]))
    while changes.count < 5 { try await Task.sleep(for: .milliseconds(20)) }
    light.stop()
    #expect(changes[1] - changes[0] >= .milliseconds(100))
    #expect(changes[2] - changes[1] >= .milliseconds(300))
    #expect(changes[4] - changes[0] >= .milliseconds(800))
}

@Test @MainActor func `a light failure stops the signal and is shown`() async {
    let recorder = LightRecorder()
    recorder.error = CocoaError(.featureUnsupported)
    let light = SignalLight(setLight: { if $0, let error = recorder.error { throw error } }, sleep: { _ in await Task.yield() })
    light.start(.steady)
    #expect(light.failed && light.signal == nil)
    recorder.error = nil
    light.start(.sos)
    #expect(!light.failed && light.signal == .sos)
    recorder.error = CocoaError(.featureUnsupported)
    while light.signal != nil { await Task.yield() }
    #expect(light.failed)
    #expect(!UIApplication.shared.isIdleTimerDisabled)
}

@Test @MainActor func `a failed turn off is tried again`() {
    let recorder = LightRecorder()
    let light = SignalLight(setLight: { on in
        if !on, let error = recorder.error { throw error }
        recorder.states.append(on)
    })
    light.start(.steady)
    recorder.error = CocoaError(.featureUnsupported)
    light.stop()
    #expect(light.failed && recorder.states == [true])
    recorder.error = nil
    light.stop()
    #expect(!light.failed && recorder.states == [true, false])
}

@Test @MainActor func `the light locks the plan and turns off when the user leaves the app or screen`() async throws {
    let session = Session()
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    await session.unlock(.suggested) { _ in vault }
    #expect(session.household != nil)
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    let recorder = LightRecorder()
    let light = SignalLight(setLight: { recorder.states.append($0) })
    window.rootViewController = UIHostingController(rootView: Text(verbatim: "").managesLight(light).environment(session))
    window.isHidden = false
    window.layoutIfNeeded()
    try await Task.sleep(for: .milliseconds(300))

    light.start(.steady)
    #expect(recorder.states == [true])
    #expect(UIApplication.shared.isIdleTimerDisabled)
    for _ in 0 ..< 50 where session.household != nil { try await Task.sleep(for: .milliseconds(20)) }
    #expect(session.household == nil)
    NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: UIApplication.shared)
    #expect(recorder.states == [true, false])

    light.start(.steady)
    window.rootViewController = UIViewController()
    for _ in 0 ..< 50 where light.signal != nil { try await Task.sleep(for: .milliseconds(20)) }
    #expect(recorder.states == [true, false, true, false])
}

@Test @MainActor func `tools have unique identifiers and translated labels`() {
    #expect(Set(Tool.all.map(\.id)).count == Tool.all.count)
    let english = AppLocale(language: .english, region: "001")
    for language in AppLanguage.allCases where language != .english {
        let app = AppLocale(language: language, region: "001")
        for tool in Tool.all {
            #expect(tool.title(app) != tool.title(english))
            #expect(tool.detail(app) != tool.detail(english))
        }
    }
    #expect(AppLocale(language: .russian, region: "GE").text("Tools", table: "Tools") == "Инструменты")
}
