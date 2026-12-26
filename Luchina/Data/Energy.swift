import UIKit

/// A capacity as the label shows it.
struct Capacity: Codable, Equatable {
    enum Unit: String, Codable, CaseIterable { case milliampHours, wattHours }

    var amount: Double
    var unit = Unit.milliampHours

    var wattHours: Double { unit == .wattHours ? amount : Luchina.wattHours(milliampHours: amount) }
}

struct PowerBank: Codable, Equatable, Identifiable {
    var id = UUID()
    var capacity: Capacity
    var percent: Int
    var updated = Date.now

    var valid: Bool { (0.1 ... 100_000).contains(capacity.wattHours) && (0 ... 100).contains(percent) }
}

struct EnergyRecord: Codable, Equatable {
    static let dayLimit = 7
    static let readingLimit = 500
    static let bankLimit = 20

    struct Reading: Codable, Equatable {
        let time: Date
        let percent: Int
        let onBattery: Bool
        /// The start of the system in seconds since 1970. A restart or a clock change gives another value.
        var started: Int64 = 0
        /// The app did not run before this reading, so the level before it is unknown.
        var resumed = false
    }

    private(set) var readings: [Reading] = []
    var banks: [PowerBank] = []
    /// The battery of this iPhone. iOS does not give its capacity to an app.
    var phone: Capacity?
    var days = 3

    /// Readings from the future remain after a clock change and would break the order.
    mutating func add(_ reading: Reading) {
        let oldest = reading.time.addingTimeInterval(Double(-Self.dayLimit * 86400))
        readings.removeAll { $0.time > reading.time || $0.time < oldest }
        readings.append(reading)
        readings.removeFirst(max(0, readings.count - Self.readingLimit))
    }

    func estimate(at date: Date) -> BatteryEstimate? {
        batteryEstimate(readings: readings.map {
            BatteryReading(time: Int64($0.time.timeIntervalSince1970), started: $0.started, percent: UInt8(clamping: $0.percent), onBattery: $0.onBattery)
        }, now: Int64(date.timeIntervalSince1970))
    }

    /// No value without the capacity of this iPhone.
    var external: PercentRange? {
        guard !banks.isEmpty, let phone else { return nil }
        return externalCharge(batteries: banks.map { ExternalBattery(wattHours: $0.capacity.wattHours, percent: UInt8(clamping: $0.percent)) },
                              phone: phone.wattHours)
    }

    func budget(percent: Int, at date: Date) -> DailyBudget? {
        dailyBudget(percent: UInt8(clamping: percent), external: external?.low ?? 0, days: UInt32(clamping: days), perDay: estimate(at: date)?.perDay)
    }
}

/// Records the battery level while the app is open. Nothing runs in the background.
@Observable @MainActor
final class EnergyStore {
    static let shared = EnergyStore()

    struct Level: Equatable {
        let percent: Int
        let onBattery: Bool
    }

    private(set) var record = EnergyRecord()
    /// The file exists and is not readable. The app does not replace it until the user deletes it.
    private(set) var damaged = false
    private(set) var level: Level?
    private(set) var lowPower: Bool
    @ObservationIgnored private let file: LocalFile<EnergyRecord>
    @ObservationIgnored private let read: @MainActor () -> Level?
    @ObservationIgnored private let isLowPower: () -> Bool
    @ObservationIgnored private let stopOptionalWork: @MainActor () -> Void
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []
    /// The next reading follows a time without a record.
    @ObservationIgnored private var resumed = true
    /// iOS can run the app for a short time in the background. A reading from that time would hide the gap.
    @ObservationIgnored private var inBackground = UIApplication.shared.applicationState == .background

    init(file: LocalFile<EnergyRecord> = LocalFile("Energy"), read: @escaping @MainActor () -> Level? = EnergyStore.device,
         isLowPower: @escaping () -> Bool = { ProcessInfo.processInfo.isLowPowerModeEnabled },
         stopOptionalWork: @escaping @MainActor () -> Void = { PackageStore.shared.pauseAll() }) {
        self.file = file
        self.read = read
        self.isLowPower = isLowPower
        self.stopOptionalWork = stopOptionalWork
        lowPower = isLowPower()
        load()
        observe(UIApplication.didBecomeActiveNotification) { $0.becomeActive() }
        observe(UIApplication.didEnterBackgroundNotification) { $0.enterBackground() }
        observe(UIDevice.batteryLevelDidChangeNotification) { $0.capture() }
        observe(UIDevice.batteryStateDidChangeNotification) { $0.capture() }
        observe(.NSProcessInfoPowerStateDidChange) { $0.checkPower() }
        capture()
    }

    isolated deinit { observers.forEach(NotificationCenter.default.removeObserver) }

    private func observe(_ name: Notification.Name, _ action: @escaping @MainActor (EnergyStore) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        })
    }

    static func device() -> Level? {
        #if DEBUG && targetEnvironment(simulator)
        // A simulator has no battery.
        let simulated = UserDefaults.standard.integer(forKey: "simulateBattery")
        if simulated > 0 { return Level(percent: simulated, onBattery: true) }
        #endif
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        guard device.batteryLevel >= 0, device.batteryState != .unknown else { return nil }
        return Level(percent: Int((device.batteryLevel * 100).rounded()), onBattery: device.batteryState == .unplugged)
    }

    /// The raw clock also counts the time in sleep and does not follow changes of the date.
    private static var systemStart: Int64 {
        Int64(Date.now.timeIntervalSince1970) - Int64(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) / 1_000_000_000)
    }

    private func load() {
        do {
            record = try file.read() ?? EnergyRecord()
            damaged = false
        } catch {
            damaged = true
        }
    }

    func becomeActive(at date: Date = .now) {
        inBackground = false
        if damaged { load() }
        capture(at: date)
        checkPower()
    }

    /// The last reading of this run. A later level does not belong to it.
    func enterBackground(at date: Date = .now) {
        capture(at: date)
        resumed = true
        inBackground = true
    }

    func capture(at date: Date = .now) {
        level = read()
        guard let level, !damaged, !inBackground else { return }
        let last = record.readings.last
        // The same level again adds nothing, except at the limits of a time without a record.
        if !resumed, let last, last.percent == level.percent, last.onBattery == level.onBattery, date.timeIntervalSince(last.time) < 60 { return }
        if update({ $0.add(.init(time: date, percent: level.percent, onBattery: level.onBattery, started: Self.systemStart, resumed: resumed)) }) { resumed = false }
    }

    func checkPower() {
        let now = isLowPower()
        // A download that the user starts later in this mode continues.
        if now, !lowPower { stopOptionalWork() }
        lowPower = now
    }

    @discardableResult
    func update(_ edit: (inout EnergyRecord) -> Void) -> Bool {
        guard !damaged else { return false }
        var next = record
        edit(&next)
        do {
            try file.write(next)
            record = next
            return true
        } catch { return false }
    }

    /// Deletes the history, the external batteries and the settings.
    func delete() -> Bool {
        do {
            try file.delete()
            record = EnergyRecord()
            damaged = false
            resumed = true
            return true
        } catch { return false }
    }
}
