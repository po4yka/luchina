import Foundation

/// The simulator has no sensors. UI tests use `-simulateSensors on` or `-simulateSensors denied` to open the tools.
enum SensorSimulation {
    #if DEBUG && targetEnvironment(simulator)
    static let mode = UserDefaults.standard.string(forKey: "simulateSensors")
    #else
    static let mode: String? = nil
    #endif
}
