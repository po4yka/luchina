import Foundation

enum StatusKind: String, Codable, CaseIterable {
    case safe, help, moving, arrived, changedPlan, lost, unknown

    /// Statuses that a person can give about themselves.
    static let own: [Self] = [.safe, .help, .moving, .arrived, .changedPlan]
    static let reported: [Self] = own + [.lost]

    var isContact: Bool { self != .lost && self != .unknown }

    /// The text of my own status and of an SMS.
    func title(_ app: AppLocale) -> String {
        switch self {
        case .safe: app.text("I’m OK")
        case .help: app.text("I need help")
        case .moving: app.text("Going to a meeting point")
        case .arrived: app.text("I have arrived", table: "Family")
        case .changedPlan: app.text("My plan has changed", table: "Family")
        case .lost, .unknown: memberTitle(app)
        }
    }

    func memberTitle(_ app: AppLocale) -> String {
        switch self {
        case .safe: app.text("Safe", table: "Family")
        case .help: app.text("Needs help", table: "Family")
        case .moving: app.text("On the way", table: "Family")
        case .arrived: app.text("Arrived", table: "Family")
        case .changedPlan: app.text("Changed plan", table: "Family")
        case .lost: app.text("Loss of contact", table: "Family")
        case .unknown: app.text("Unknown", table: "Family")
        }
    }
}

enum ReportSource: String, Codable, CaseIterable {
    case device, call, message, inPerson, other, earlier, exchange

    static let external: [Self] = [.call, .message, .inPerson, .other]

    func title(_ app: AppLocale) -> String {
        switch self {
        case .device: app.text("Entered on this iPhone", table: "Family")
        case .call: app.text("Phone call", table: "Family")
        case .message: app.text("Message", table: "Family")
        case .inPerson: app.text("In person", table: "Family")
        case .other: app.text("Another source", table: "Family")
        case .earlier: app.text("Saved by an earlier version", table: "Family")
        case .exchange: app.text("Trusted iPhone", table: "Exchange")
        }
    }
}

struct Acknowledgement: Codable, Equatable {
    let member: UUID
    let date: Date
}

/// One report about one member. A report never changes. Only acknowledgements are added.
struct CheckIn: Identifiable, Codable, Equatable {
    var id = UUID()
    let kind: StatusKind
    let place: String
    let created: Date
    /// Who the report is about.
    var member: UUID?
    /// Who gave the report.
    var author: UUID?
    /// The device that made this record.
    var device: UUID?
    var source = ReportSource.device
    /// When a report from another person reached this iPhone.
    var received: Date?
    var location: GeoPoint?
    /// The position among the reports of the sending iPhone, only for its user's own status. It does not depend on a clock.
    var order: UInt64?
    private(set) var acknowledgements: [Acknowledgement] = []

    init(kind: StatusKind, place: String, created: Date, member: UUID? = nil, author: UUID? = nil,
         device: UUID? = nil, source: ReportSource = .device, received: Date? = nil) {
        self.kind = kind
        self.place = place
        self.created = created
        self.member = member
        self.author = author
        self.device = device
        self.source = source
        self.received = received
    }

    /// A wrong clock cannot make a report newer than its receipt.
    var time: Date { received.map { min($0, created) } ?? created }
    /// When this iPhone learned about the report. It does not depend on the clock of another iPhone.
    var known: Date { received ?? created }
    /// A wrong clock cannot make a position newer than the receipt of its report.
    var locationTime: Date? { location.map { point in received.map { min($0, point.date) } ?? point.date } }

    mutating func acknowledge(_ member: UUID, at date: Date = .now) {
        guard !acknowledgements.contains(where: { $0.member == member }) else { return }
        acknowledgements.append(Acknowledgement(member: member, date: date))
    }

    mutating func replaceMember(_ old: UUID, with new: UUID) {
        if member == old { member = new }
        if author == old { author = new }
        acknowledgements = acknowledgements.map { $0.member == old ? Acknowledgement(member: new, date: $0.date) : $0 }
    }

    /// The recipient can be in another zone, so the time names its zone.
    func text(_ app: AppLocale, zone: TimeZone = .current, withLocation: Bool = true) -> String {
        [kind.title(app), place, withLocation ? locationText(app) : "", app.timestamp(created) + " " + app.zoneOffset(zone, at: created)]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// The time of the position follows only if it is not the time of the status.
    private func locationText(_ app: AppLocale) -> String {
        guard let location else { return "" }
        let accuracy = app.text("±\(app.decimal(location.accuracy)) m", table: "Compass")
        let time = abs(created.timeIntervalSince(location.date)) < 60 ? "" : ", " + app.timestamp(location.date)
        return location.text + " (" + accuracy + time + ")"
    }
}

struct MemberState: Equatable {
    /// The state to show now. Old good news becomes unknown.
    let kind: StatusKind
    let last: CheckIn?
    /// A request for help that a later record of lost contact did not answer.
    var help: CheckIn?
    var current: Bool { last != nil && last?.kind == kind }
}

extension AppLocale {
    func zoneOffset(_ zone: TimeZone, at date: Date) -> String {
        let minutes = zone.secondsFromGMT(for: date) / 60
        let value = "UTC" + (minutes < 0 ? "−" : "+") + String(abs(minutes) / 60)
        return minutes % 60 == 0 ? value : value + ":" + String(format: "%02d", abs(minutes) % 60)
    }

    func age(of date: Date, at now: Date) -> String {
        let format = Duration.UnitsFormatStyle(allowedUnits: [.days, .hours, .minutes], width: .abbreviated, maximumUnitCount: 2)
            .locale(currentLocale)
        return Duration.seconds(max(0, now.timeIntervalSince(date))).formatted(format)
    }
}

extension Household {
    func latest(of member: UUID) -> CheckIn? {
        latest(history.filter { $0.member == member })
    }

    func latest(_ reports: [CheckIn]) -> CheckIn? {
        let newest = Dictionary(grouping: reports.filter { $0.order != nil }, by: \.device).mapValues { $0.compactMap(\.order).max() ?? 0 }
        // The clock of the other iPhone can go back. Its later report still replaces the earlier one.
        let reports = reports.filter { $0.order == nil || $0.order == newest[$0.device] }
        // This iPhone adds its own reports in order. Its clock can change between them.
        if reports.allSatisfy({ $0.received == nil }) { return reports.last }
        return reports.enumerated().max { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }?.element
    }

    /// True for the latest report about a person while it describes the state now.
    func isCurrent(_ report: CheckIn, at date: Date) -> Bool {
        guard let member = report.member, member != me else {
            return latest(myUpdates)?.id == report.id && state(report, at: date).current
        }
        let state = state(of: member, at: date)
        return (state.current && state.last?.id == report.id) || state.help?.id == report.id
    }

    func state(of member: UUID, at date: Date) -> MemberState {
        let reports = history.filter { $0.member == member }
        if let help = lateHelp(reports) { return self.state(help, at: date) }
        var state = state(latest(reports), missed: missedContact(member, at: date) != nil, at: date)
        if state.kind == .lost {
            let contacts = reports.filter(\.kind.isContact)
            if let contact = lateHelp(contacts) ?? latest(contacts), contact.kind == .help { state.help = contact }
        }
        return state
    }

    /// A request for help that arrived after all other news. If the clock of its iPhone is slow, it looks older than a report from another source.
    /// It can also be an old request that arrived late. The app cannot tell the difference, so the user sees the request until a new report.
    private func lateHelp(_ reports: [CheckIn]) -> CheckIn? {
        guard let arrival = reports.map(\.known).max() else { return nil }
        // One bundle can bring several reports. Its iPhone gives their order.
        let last = Dictionary(grouping: reports.filter { $0.known == arrival }, by: \.device).values
        guard last.count == 1, let device = last.first?.first?.device,
              let report = latest(reports.filter { $0.device == device }),
              report.kind == .help, report.received == arrival else { return nil }
        return report
    }

    func state(_ last: CheckIn?, missed: Bool = false, at date: Date) -> MemberState {
        guard let last else { return MemberState(kind: .unknown, last: nil) }
        // Never hide a request for help or a loss of contact because it is old.
        if last.kind == .help || last.kind == .lost { return MemberState(kind: last.kind, last: last) }
        let age = date.timeIntervalSince(last.time)
        let fresh = age >= -300 && age < Double(freshHours * 3600) && !missed &&
            restoredDate.map { last.time > $0 } ?? true
        return MemberState(kind: fresh ? last.kind : .unknown, last: last)
    }

    /// Reports from the person who uses this iPhone. Earlier versions did not record a member.
    var myUpdates: [CheckIn] { history.filter { $0.member == nil || $0.member == me } }
}
