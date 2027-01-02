import Foundation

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
    static let backupIdentity = "backupIdentity"
    static let backupCheck = "backupCheck"

    nonisolated(unsafe) static let store: UserDefaults = {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-isolatedInventoryTests"), let store = UserDefaults(suiteName: "isolatedTests") {
            store.removePersistentDomain(forName: "isolatedTests")
            if ProcessInfo.processInfo.arguments.contains("-showTour") { store.set(true, forKey: tourPending) }
            return store
        }
        #endif
        return .standard
    }()

    static func date(_ key: String, in store: UserDefaults = store) -> Date? { store.object(forKey: key) as? Date }
}
