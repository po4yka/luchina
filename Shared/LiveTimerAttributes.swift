import ActivityKit
import Foundation

/// A timer on the lock screen. It holds only public values of a tool and never a value of the plan.
/// iOS ends a Live Activity after eight hours, so a longer limit has no timer here. See docs/EXPERIENCE.md.
struct LiveTimerAttributes: ActivityAttributes {
    static let longest: TimeInterval = 8 * 3600

    enum Kind: String, Codable, CaseIterable {
        case fridge, departure

        /// The screen that opens after a tap.
        var function: PublicFunction {
            switch self {
            case .fridge: .fridge
            case .departure: .departure
            }
        }
    }

    struct Moment: Codable, Hashable {
        var label: String
        var date: Date
    }

    /// The app writes the texts, because the extension does not know the language that the user selected.
    struct ContentState: Codable, Hashable {
        var start: Date
        var end: Moment
        /// A later time that has no countdown.
        var later: Moment?
        var title: String
        /// Replaces the countdown after the end.
        var passed: String
        var note: String?
        var locale: String
        /// The place of a walk can have a different time zone from the iPhone.
        var zone: String

        /// Returns nil if there is nothing to count. The dates have whole seconds, so equal times give equal states.
        init?(start: Date, end: Moment, later: Moment? = nil, title: String, passed: String, note: String? = nil, locale: String, zone: TimeZone = .current) {
            func whole(_ date: Date) -> Date { Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded()) }
            guard whole(start) < whole(end.date) else { return nil }
            self.start = whole(start)
            self.end = Moment(label: end.label, date: whole(end.date))
            self.later = later.map { Moment(label: $0.label, date: whole($0.date)) }
            self.title = title
            self.passed = passed
            self.note = note
            self.locale = locale
            self.zone = zone.identifier
        }

        var timeZone: TimeZone { TimeZone(identifier: zone) ?? .current }
        var last: Date { max(end.date, later?.date ?? end.date) }
        /// The start only moves the countdown bar, so it is not a different time for the user.
        func hasSameTimes(as other: Self) -> Bool {
            var copy = other
            copy.start = start
            return copy == self
        }
        func isOver(at now: Date = .now) -> Bool { end.date <= now }
        /// iOS must be able to show the timer until its last time. An update does not extend the eight hours of a running timer.
        func fits(at now: Date = .now) -> Bool { last.timeIntervalSince(now) <= LiveTimerAttributes.longest }
    }

    let kind: Kind
    let requested: Date
}
