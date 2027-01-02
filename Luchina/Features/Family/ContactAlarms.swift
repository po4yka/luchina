import AlarmKit
import CryptoKit
import SwiftUI

@MainActor
protocol AlarmStore {
    var isAllowed: Bool { get }
    func waiting() throws -> Set<UUID>
    func add(_ alarm: ContactAlarm) async throws
    func cancel(_ id: UUID) throws
    func requestAccess() async throws -> Bool
}

struct ContactAlarm: Equatable, Identifiable {
    let date: Date
    let title: String

    var id: UUID {
        let hash = Array(SHA256.hash(data: Data("\(Int(date.timeIntervalSince1970))|\(title)".utf8)))
        return UUID(uuid: (hash[0], hash[1], hash[2], hash[3], hash[4], hash[5], hash[6], hash[7],
                           hash[8], hash[9], hash[10], hash[11], hash[12], hash[13], hash[14], hash[15]))
    }
}

@MainActor
enum ContactAlarms {
    static let preference = "contactAlarms"
    static let limit = 20

    enum State: Equatable {
        case active(until: Date)
        case empty
        case failed
    }

    private static var last: Task<State?, Never>?

    static let system: any AlarmStore = {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-alarmStandIn") { return AlarmStandIn() }
        #endif
        return SystemAlarms()
    }()

    static func dates(_ plan: Household, after now: Date) -> [Date] {
        var dates: Set<Date> = []
        for window in plan.windows where plan.me.map({ plan.expects($0, in: window) }) ?? true {
            var cursor = now
            for _ in 0 ..< limit {
                guard let start = window.next(startingAfter: cursor)?.start else { break }
                dates.insert(start)
                cursor = start
            }
        }
        return Array(dates.sorted().prefix(limit))
    }

    private static func alarm(_ date: Date, last: Bool, app: AppLocale) -> ContactAlarm {
        ContactAlarm(date: date, title: last ? app.text("Contact time. Open your plan in Luchina to set more alarms", table: "Family")
            : app.text("Contact time", table: "Family"))
    }

    static func refresh(_ plan: Household, app: AppLocale, enabled: Bool, store: some AlarmStore) async -> State? {
        let previous = last
        let task = Task { () -> State? in
            _ = await previous?.value
            do { return try await update(plan, app: app, enabled: enabled, now: .now, store: store) }
            catch { return .failed }
        }
        last = task
        return await task.value
    }

    static func update(_ plan: Household, app: AppLocale, enabled: Bool, now: Date, store: some AlarmStore) async throws -> State? {
        guard enabled else {
            for id in try store.waiting() { try store.cancel(id) }
            return nil
        }
        guard store.isAllowed else { return .failed }
        let dates = dates(plan, after: now)
        let wanted = dates.map { alarm($0, last: $0 == dates.last, app: app) }
        var waiting = try store.waiting()
        for id in waiting.subtracting(wanted.map(\.id)) { try store.cancel(id) }
        for (index, item) in wanted.enumerated() where !waiting.contains(item.id) {
            do {
                while true {
                    do { try await store.add(item); break }
                    catch AlarmManager.AlarmError.maximumLimitReached {
                        guard let latest = wanted[(index + 1)...].last(where: { waiting.contains($0.id) }) else {
                            throw AlarmManager.AlarmError.maximumLimitReached
                        }
                        try store.cancel(latest.id)
                        waiting.remove(latest.id)
                    }
                }
            } catch {
                for later in wanted[(index + 1)...] where waiting.contains(later.id) { try store.cancel(later.id) }
                guard index > 0 else { return .failed }
                let previous = wanted[index - 1]
                try store.cancel(previous.id)
                do { try await store.add(alarm(previous.date, last: true, app: app)) }
                catch {
                    try? await store.add(previous)
                    return .failed
                }
                return error as? AlarmManager.AlarmError == .maximumLimitReached ? .active(until: previous.date) : .failed
            }
        }
        return dates.last.map(State.active) ?? .empty
    }

    static func requestAccess() async -> Bool { await (try? system.requestAccess()) == true }
}

#if DEBUG && targetEnvironment(simulator)
private final class AlarmStandIn: AlarmStore {
    private var alarms: Set<UUID> = []
    var isAllowed: Bool { true }
    func waiting() -> Set<UUID> { alarms }
    func add(_ alarm: ContactAlarm) { alarms.insert(alarm.id) }
    func cancel(_ id: UUID) { alarms.remove(id) }
    func requestAccess() -> Bool { true }
}
#endif

struct SystemAlarms: AlarmStore {
    private struct Metadata: AlarmMetadata {}

    var isAllowed: Bool { AlarmManager.shared.authorizationState == .authorized }

    func waiting() throws -> Set<UUID> {
        try Set(AlarmManager.shared.alarms.filter { $0.state == .scheduled }.map(\.id))
    }

    func add(_ alarm: ContactAlarm) async throws {
        let title = LocalizedStringResource(String.LocalizationValue(stringLiteral: alarm.title))
        let attributes = AlarmAttributes<Metadata>(presentation: AlarmPresentation(alert: .init(title: title)), tintColor: .orange)
        _ = try await AlarmManager.shared.schedule(id: alarm.id, configuration: .alarm(schedule: .fixed(alarm.date), attributes: attributes))
    }

    func cancel(_ id: UUID) throws { try AlarmManager.shared.cancel(id: id) }

    func requestAccess() async throws -> Bool { try await AlarmManager.shared.requestAuthorization() == .authorized }
}

struct ContactAlarmSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @AppStorage(ContactAlarms.preference) private var enabled = false
    @State private var denied = false
    @State private var asking = false

    var body: some View {
        Section {
            Toggle(app.text("Alarm at contact times", table: "Family"), isOn: Binding(get: { enabled }, set: toggle))
                .disabled(asking).accessibilityIdentifier("window.alarms")
            if denied || session.contactAlarms == .failed {
                Text(app.text("The app could not update the alarms. Check the permission for alarms in Settings. Then turn this off and on again.", table: "Family"))
                    .foregroundStyle(.red)
            } else if enabled, case let .active(until) = session.contactAlarms {
                Text(app.text("Set until \(app.time(until, in: .current))", table: "Family"))
                    .accessibilityIdentifier("window.alarms.until")
            } else if enabled, session.contactAlarms == .empty {
                Text(app.text("No contact time applies to you, so no alarm is set.", table: "Family"))
            }
        } footer: {
            Text(app.text("The alarm sounds at the start of a contact time, also in silent mode. It shows no names. iOS keeps the alarm times outside the protected plan.", table: "Family")
                + "\n\n" + app.text("The app sets up to \(ContactAlarms.limit) alarms and renews them each time you open the plan. The last one asks you to open the plan.", table: "Family"))
        }
    }

    private func toggle(_ value: Bool) {
        denied = false
        guard value else { enabled = false; return }
        asking = true
        Task {
            defer { asking = false }
            let allowed = await ContactAlarms.requestAccess()
            guard session.household != nil else { return }
            enabled = allowed
            denied = !allowed
        }
    }
}
