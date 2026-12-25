import Foundation
import UserNotifications

/// One reading of the device clocks. The user can change `date`. Only a restart resets `uptime`.
struct ClockReading {
    var date: Date
    var uptime: TimeInterval
    var boot: String?

    static var now: Self {
        // CLOCK_MONOTONIC_RAW also counts the time while the iPhone sleeps.
        Self(date: .now, uptime: Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9, boot: bootID)
    }

    private static let bootID: String? = {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 1 else { return nil }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &bytes, &size, nil, 0) == 0 else { return nil }
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }()
}

/// Holds the time since the explosion. It keeps no location and does not read the private plan.
struct ShelterTimer: Codable, Equatable {
    static let key = "shelterTimer"

    private(set) var elapsed: TimeInterval
    /// The iPhone clock supplied part of the elapsed time, so a wrong clock can make it wrong.
    private(set) var usedClock = false
    var notifies = false
    private var date: Date
    private var uptime: TimeInterval
    private var boot: String?

    /// Returns nil for an explosion time in the future.
    init?(explosion: Date, at reading: ClockReading = .now) {
        guard explosion <= reading.date else { return nil }
        elapsed = reading.date.timeIntervalSince(explosion)
        date = reading.date
        uptime = reading.uptime
        boot = reading.boot
    }

    init?(stored: Data?) {
        guard let stored, let value = try? JSONDecoder().decode(Self.self, from: stored) else { return nil }
        self = value
    }

    var data: Data? { try? JSONEncoder().encode(self) }

    /// Without a restart, a change of the iPhone clock has no effect. After a restart, only that clock is available.
    func advanced(to reading: ClockReading = .now) -> Self {
        var value = self
        if let boot, boot == reading.boot, reading.uptime >= uptime {
            value.elapsed += reading.uptime - uptime
        } else {
            var passed = max(0, reading.date.timeIntervalSince(date))
            // Without a boot identifier a restart is not certain. The shorter time is the safer one.
            if boot == nil, reading.boot == nil, reading.uptime >= uptime { passed = min(passed, reading.uptime - uptime) }
            value.elapsed += passed
            value.usedClock = true
        }
        value.date = reading.date
        value.uptime = reading.uptime
        value.boot = reading.boot
        return value
    }

    var explosion: Date { date.addingTimeInterval(-elapsed) }
    var period: ShelterPeriod { .at(elapsed) }
}

/// The limits come from the sources in `ShelterGuide`. They are not a radiation estimate.
enum ShelterPeriod: CaseIterable {
    case firstDay, secondDay, later

    var end: TimeInterval? {
        switch self {
        case .firstDay: 24 * 3600
        case .secondDay: 48 * 3600
        case .later: nil
        }
    }

    static func at(_ elapsed: TimeInterval) -> Self {
        allCases.first { elapsed < $0.end ?? .infinity } ?? .later
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .firstDay: app.text("First 24 hours", table: "Shelter")
        case .secondDay: app.text("24 to 48 hours", table: "Shelter")
        case .later: app.text("More than 48 hours", table: "Shelter")
        }
    }
}

enum ShelterReminders {
    static let ids = ["shelter.firstDay", "shelter.secondDay"]

    static func requests(_ timer: ShelterTimer, app: AppLocale) -> [UNNotificationRequest] {
        zip(ids, ShelterPeriod.allCases.compactMap(\.end)).compactMap { id, end in
            guard timer.notifies, end > timer.elapsed else { return nil }
            let content = UNMutableNotificationContent()
            content.body = app.text("Shelter timer: check official instructions. This is not permission to go outside.", table: "Shelter")
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: end - timer.elapsed, repeats: false)
            return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        }
    }

    @concurrent static func refresh(_ timer: ShelterTimer?, app: AppLocale) async throws {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard let timer else { return }
        for request in requests(timer, app: app) {
            try Task.checkCancellation()
            try await center.add(request)
        }
    }
}
