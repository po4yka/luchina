import Foundation

enum SensorSimulation {
    #if DEBUG && targetEnvironment(simulator)
    static let mode = UserDefaults.standard.string(forKey: "simulateSensors")
    #else
    static let mode: String? = nil
    #endif
}
