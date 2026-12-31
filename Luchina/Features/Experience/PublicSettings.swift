import Foundation

/// The choices of the user that contain no part of the plan. They work with a locked plan.
enum PublicSettings {
    static let mode = "mode"
    static let simpleView = "simpleView"
    static let tourPending = "tourPending"
    static let preparationHidden = "preparationHidden"
    static let storageLevel = "storageLevel"
    static let rehearsalSteps = "rehearsalSteps"
    static let rehearsalDate = "rehearsalDate"
    static let satelliteSteps = "satelliteSteps"
    static let backupDate = "backupDate"

    /// `UserDefaults` is safe to use from each thread.
    nonisolated(unsafe) static let store: UserDefaults = {
        #if DEBUG && targetEnvironment(simulator)
        // One interface test must not change the mode for the next one.
        if ProcessInfo.processInfo.arguments.contains("-isolatedInventoryTests"), let store = UserDefaults(suiteName: "isolatedTests") {
            store.removePersistentDomain(forName: "isolatedTests")
            // A launch argument cannot end the first setup, because its value would hide the new one.
            if ProcessInfo.processInfo.arguments.contains("-showTour") { store.set(true, forKey: tourPending) }
            return store
        }
        #endif
        return .standard
    }()

    static func date(_ key: String, in store: UserDefaults = store) -> Date? { store.object(forKey: key) as? Date }
}
