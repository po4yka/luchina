import ActivityKit
import Foundation

struct LiveTimerAttributes: ActivityAttributes {
    static let longest: TimeInterval = 8 * 3600

    enum Kind: String, Codable, CaseIterable {
        case fridge, departure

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

    struct ContentState: Codable, Hashable {
        var start: Date
        var end: Moment
        var later: Moment?
        var title: String
        var passed: String
        var note: String?
        var locale: String
        var zone: String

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
        func hasSameTimes(as other: Self) -> Bool {
            var copy = other
            copy.start = start
            return copy == self
        }
        func isOver(at now: Date = .now) -> Bool { end.date <= now }
        func fits(at now: Date = .now) -> Bool { last.timeIntervalSince(now) <= LiveTimerAttributes.longest }
    }

    let kind: Kind
    let requested: Date
}
