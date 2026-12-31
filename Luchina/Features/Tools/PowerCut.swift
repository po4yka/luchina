import Foundation

/// Holds the start of a power cut and the answers about the doors. It does not read the private plan.
struct PowerCut: Codable, Equatable {
    static let key = "powerCut"

    enum Fill: String, Codable, CaseIterable {
        case full, half, unknown

        var core: FreezerFill {
            switch self {
            case .full: .full
            case .half: .half
            case .unknown: .unknown
            }
        }
    }

    enum Door: String, Codable, CaseIterable {
        case closed, opened, unknown

        var core: DoorUse {
            switch self {
            case .closed: .closed
            case .opened: .opened
            case .unknown: .unknown
            }
        }
    }

    var fill = Fill.unknown
    var fridgeDoor = Door.unknown
    var freezerDoor = Door.unknown
    /// The length of the power cut after the power is back.
    private(set) var duration: TimeInterval?
    /// The iPhone restarted or its clock changed after the entry of the start.
    private var clockChanged = false
    /// The same doubt when the user entered the end. A later clock change has no effect on the length.
    private var endedInDoubt = false
    /// The time since the start, also after the power is back.
    private var elapsed: TimeInterval
    private var date: Date
    private var uptime: TimeInterval
    private var boot: String?

    /// Returns nil for a start in the future.
    init?(start: Date, at reading: ClockReading = .now) {
        guard start <= reading.date else { return nil }
        elapsed = reading.date.timeIntervalSince(start)
        date = reading.date
        uptime = reading.uptime
        boot = reading.boot
    }

    init?(stored: Data?) {
        guard let stored, let value = try? JSONDecoder().decode(Self.self, from: stored) else { return nil }
        self = value
    }

    var data: Data? { try? JSONEncoder().encode(self) }
    var start: Date { date.addingTimeInterval(-elapsed) }
    var end: Date? { duration.map(start.addingTimeInterval) }
    /// The time without power.
    var length: TimeInterval { duration ?? elapsed }

    /// Without a restart, a change of the iPhone clock does not change the elapsed time.
    /// After a restart, the longer possible time is the more careful one.
    func advanced(to reading: ClockReading = .now) -> Self {
        var value = self
        let clock = reading.date.timeIntervalSince(date)
        if let boot, boot == reading.boot, reading.uptime >= uptime {
            let passed = reading.uptime - uptime
            value.elapsed += passed
            // iOS makes small corrections of the clock.
            if abs(clock - passed) > 120 { value.clockChanged = true }
        } else {
            // The uptime after a known restart is a part of the time that passed.
            let restarted = (boot != nil && reading.boot != nil) || reading.uptime < uptime
            value.elapsed += max(0, clock, restarted ? reading.uptime : reading.uptime - uptime)
            value.clockChanged = true
        }
        value.date = reading.date
        value.uptime = reading.uptime
        value.boot = reading.boot
        return value
    }

    /// Returns nil for a start in the future or after the end. Keeps the answers and the time when the power came back.
    func moved(to start: Date, at reading: ClockReading = .now) -> Self? {
        guard var value = Self(start: start, at: reading) else { return nil }
        value.fill = fill
        value.fridgeDoor = fridgeDoor
        value.freezerDoor = freezerDoor
        if let end = advanced(to: reading).end {
            guard start <= end else { return nil }
            value.duration = end.timeIntervalSince(start)
        }
        return value
    }

    /// Returns nil for a time before the start or in the future. No time means that the power is still off.
    func ended(at end: Date?, reading: ClockReading = .now) -> Self? {
        var value = advanced(to: reading)
        guard let end else { value.duration = nil; value.endedInDoubt = false; return value }
        guard end >= value.start, end <= reading.date else { return nil }
        value.duration = end.timeIntervalSince(value.start)
        value.endedInDoubt = value.clockChanged
        return value
    }

    func confirmed(at reading: ClockReading = .now) -> Self {
        var value = advanced(to: reading)
        value.clockChanged = false
        value.endedInDoubt = false
        return value
    }

    /// The time is doubtful until the user confirms or changes the start.
    var needsCheck: Bool { duration == nil ? clockChanged : endedInDoubt }

    /// The fridge limit for the lock screen. Without a known time there is no timer.
    /// The limits for a freezer are longer than iOS shows a timer.
    func liveTimer(_ app: AppLocale) -> LiveTimerAttributes.ContentState? {
        guard duration == nil, let fridge, fridge.doubts.isEmpty else { return nil }
        return .init(start: start, end: .init(label: app.text("Limit if the door stayed closed", table: "Fridge"), date: start.addingTimeInterval(fridge.limit)),
                     title: app.text("Fridge without power", table: "Fridge"), passed: app.text("The time limit has passed", table: "Fridge"), locale: app.locale.identifier)
    }

    var fridge: ColdEstimate? { fridgeColdTime(elapsed: length, door: fridgeDoor.core, timeKnown: !needsCheck) }

    var freezer: ColdEstimate? {
        freezerColdTime(elapsed: length, fill: fill.core, door: freezerDoor.core, timeKnown: !needsCheck)
    }
}
