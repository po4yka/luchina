import Foundation

/// The agreed clock time belongs to one named zone. Every phone derives the same instant from it.
struct ContactWindow: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var hour = 20
    var minute = 0
    var zone: String
    /// Gregorian weekday numbers. Sunday is 1.
    var weekdays = Array(1 ... 7)
    var minutes = 30
    /// No group means all members.
    var group: UUID?
    var method = ""
    /// Contact before this moment was not expected.
    var agreed = Date.now
    /// When a person became part of this contact after the agreement.
    var joined: [UUID: Date] = [:]

    /// An unknown zone stays readable. A different iOS version can have other zone data.
    var valid: Bool {
        (0 ... 23).contains(hour) && (0 ... 59).contains(minute) && (5 ... 1440).contains(minutes) &&
            !weekdays.isEmpty && Set(weekdays).count == weekdays.count && weekdays.allSatisfy((1 ... 7).contains)
    }

    var timeZone: TimeZone? { TimeZone(identifier: zone) }
    private var length: TimeInterval { TimeInterval(minutes * 60) }

    func hasSameSchedule(as other: Self) -> Bool {
        (hour, minute, zone, minutes) == (other.hour, other.minute, other.zone, other.minutes) &&
            weekdays.sorted() == other.weekdays.sorted() && group == other.group
    }

    /// A skipped clock time moves to the end of the gap. A repeated clock time uses its first occurrence.
    func next(startingAfter date: Date) -> DateInterval? {
        guard let timeZone else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let today = calendar.startOfDay(for: date)
        for offset in 0 ... 8 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  weekdays.contains(calendar.component(.weekday, from: day)),
                  let start = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day,
                                            matchingPolicy: .nextTime, repeatedTimePolicy: .first),
                  start > date else { continue }
            return DateInterval(start: start, duration: length)
        }
        return nil
    }

    /// The open window or the next one.
    func next(at date: Date) -> DateInterval? { next(startingAfter: date.addingTimeInterval(-length)) }

    struct LocalTime: Equatable {
        let from: Date
        let hour: Int
        let minute: Int
        let dayOffset: Int
    }

    /// Lists each change of the local clock time in another zone during the next year.
    func localTimes(in other: TimeZone, from date: Date) -> [LocalTime] {
        guard let timeZone else { return [] }
        var source = Calendar(identifier: .gregorian)
        source.timeZone = timeZone
        var target = source
        target.timeZone = other
        var results: [LocalTime] = []
        var cursor = date
        let limit = date.addingTimeInterval(366 * 86400)
        while let start = next(startingAfter: cursor)?.start, start < limit {
            cursor = start
            let here = source.dateComponents([.year, .month, .day], from: start)
            let there = target.dateComponents([.year, .month, .day, .hour, .minute], from: start)
            var utc = source
            utc.timeZone = .gmt
            guard let first = utc.date(from: here),
                  let second = utc.date(from: DateComponents(year: there.year, month: there.month, day: there.day)),
                  let hour = there.hour, let minute = there.minute else { continue }
            let value = LocalTime(from: start, hour: hour, minute: minute, dayOffset: Int((second.timeIntervalSince(first) / 86400).rounded()))
            if let last = results.last, (last.hour, last.minute, last.dayOffset) == (value.hour, value.minute, value.dayOffset) { continue }
            results.append(value)
        }
        return results
    }
}

struct MissedRule: Identifiable, Codable, Equatable {
    var id = UUID()
    /// Hours after the end of a missed window.
    var hours = 6
    var action = ""
}

struct MissedContact: Equatable, Identifiable {
    let member: UUID
    let window: ContactWindow
    let ended: Date
    var id: UUID { member }
}

extension Household {
    func expects(_ member: UUID, in window: ContactWindow) -> Bool {
        guard let group = window.group else { return true }
        return groups.first { $0.id == group }?.members.contains(member) == true
    }

    func nextWindow(at date: Date) -> (window: ContactWindow, time: DateInterval)? {
        windows.filter { window in me.map { expects($0, in: window) } ?? true }.compactMap { window in window.next(at: date).map { (window, $0) } }
            .min { $0.1.start < $1.1.start }
    }

    /// A person who joins a contact is not late for its earlier times.
    mutating func updateExpectations(from old: Household, at date: Date = .now) {
        for index in windows.indices {
            guard let before = old.windows.first(where: { $0.id == windows[index].id }) else { continue }
            for member in members where expects(member.id, in: windows[index]) {
                if old.members.contains(where: { $0.id == member.id }), old.expects(member.id, in: before) { continue }
                windows[index].joined[member.id] = date
            }
        }
    }

    /// The first window that ended without a report since the last contact with this member.
    func missedContact(_ member: UUID, at date: Date) -> MissedContact? {
        // Without an owner of this iPhone, the missing person can be its user.
        guard let me, member != me else { return nil }
        let contact = history.filter { $0.member == member && $0.kind.isContact }.map(\.time).max()
        return windows.filter { expects(member, in: $0) }.compactMap { window -> MissedContact? in
            let since = [window.agreed, window.joined[member], contact].compactMap(\.self).max() ?? window.agreed
            guard let time = window.next(startingAfter: since), time.end <= date else { return nil }
            return MissedContact(member: member, window: window, ended: time.end)
        }.min { $0.ended < $1.ended }
    }

    func dueRules(_ missed: MissedContact, at date: Date) -> [MissedRule] {
        rules.filter { date.timeIntervalSince(missed.ended) >= Double($0.hours * 3600) }.sorted { $0.hours < $1.hours }
    }
}
