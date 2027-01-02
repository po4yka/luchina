import AVFoundation
import SwiftUI

@MainActor @Observable
final class SignalLight {
    struct Pulse: Equatable {
        let on: Bool
        let duration: Duration
    }

    enum Signal: Equatable {
        case steady
        case repeating([Pulse])

        static let sos: Signal = {
            let dot = Duration.milliseconds(250)
            let flashes = [1, 1, 1, 3, 3, 3, 1, 1, 1]
            return .repeating(flashes.enumerated().flatMap { index, length in
                [Pulse(on: true, duration: dot * length),
                 Pulse(on: false, duration: dot * (index == flashes.count - 1 ? 7 : 1))]
            })
        }()
    }

    private(set) var signal: Signal?
    private(set) var failed = false
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var observation: NSKeyValueObservation?
    @ObservationIgnored private let setLight: @MainActor (Bool) throws -> Void
    @ObservationIgnored private let sleep: @MainActor (Duration) async throws -> Void

    init(setLight: @escaping @MainActor (Bool) throws -> Void = SignalLight.setTorch,
         sleep: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0, tolerance: .zero) })
    {
        self.setLight = setLight
        self.sleep = sleep
    }

    func start(_ next: Signal) {
        stop()
        failed = false
        signal = next
        KeepAwake.set(true, for: self)
        switch next {
        case .steady:
            do {
                try setLight(true)
                stopWhenTurnedOffElsewhere()
            } catch { fail() }
        case .repeating(let pulses):
            task = Task {
                do {
                    while !pulses.isEmpty {
                        for pulse in pulses {
                            try Task.checkCancellation()
                            try setLight(pulse.on)
                            try await sleep(pulse.duration)
                        }
                    }
                } catch {
                    if !Task.isCancelled { fail() }
                }
            }
        }
    }

    func stop() {
        guard signal != nil || failed else { return }
        observation = nil
        task?.cancel()
        task = nil
        signal = nil
        KeepAwake.set(false, for: self)
        do {
            try setLight(false)
            failed = false
        } catch { failed = true }
    }

    private func stopWhenTurnedOffElsewhere() {
        observation = AVCaptureDevice.default(for: .video)?.observe(\.isTorchActive, options: [.old, .new]) { [weak self] _, change in
            guard change.oldValue == true, change.newValue == false else { return }
            Task { @MainActor in
                guard let self, self.signal == .steady,
                      AVCaptureDevice.default(for: .video)?.isTorchActive == false else { return }
                self.stop()
            }
        }
    }

    private func fail() {
        stop()
        failed = true
    }

    #if DEBUG && targetEnvironment(simulator)
    private static let isSimulated = ProcessInfo.processInfo.arguments.contains("-simulateLight")
    #endif

    static var isAvailable: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if isSimulated { return true }
        #endif
        return AVCaptureDevice.default(for: .video)?.hasTorch == true
    }

    static func setTorch(_ on: Bool) throws {
        #if DEBUG && targetEnvironment(simulator)
        if isSimulated { return }
        #endif
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { throw CocoaError(.featureUnsupported) }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        if on {
            try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
        } else {
            device.torchMode = .off
        }
    }
}

private struct LightLifetime: ViewModifier {
    @Environment(Session.self) private var session
    let light: SignalLight

    func body(content: Content) -> some View {
        content
            .onChange(of: light.signal) { _, signal in
                if signal != nil { session.lock() }
            }
            .onDisappear { light.stop() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                light.stop()
            }
    }
}

extension View {
    func managesLight(_ light: SignalLight) -> some View {
        modifier(LightLifetime(light: light))
    }
}
