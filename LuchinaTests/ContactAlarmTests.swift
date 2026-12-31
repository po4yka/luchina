import AlarmKit
import Foundation
@testable import Luchina
import Testing

private let english = AppLocale(language: .english, region: "001")
private let russian = AppLocale(language: .russian, region: "001")
private func date(_ value: String) throws -> Date { try Date(value, strategy: .iso8601) }

@MainActor
private final class FakeAlarms: AlarmStore {
    var isAllowed = true
    var alarms: [ContactAlarm] = []
    var space = Int.max
    var added = 0

    var titles: [String] { alarms.sorted { $0.date < $1.date }.map(\.title) }

    func waiting() -> Set<UUID> { Set(alarms.map(\.id)) }

    func add(_ alarm: ContactAlarm) throws {
        guard alarms.count < space else { throw AlarmManager.AlarmError.maximumLimitReached }
        alarms.append(alarm)
        added += 1
    }

    func cancel(_ id: UUID) { alarms.removeAll { $0.id == id } }

    func requestAccess() -> Bool { isAllowed }
}

@MainActor
struct ContactAlarmTests {
    private let store = FakeAlarms()

    private func plan(_ windows: ContactWindow...) -> Household {
        var plan = Household()
        plan.windows = windows
        return plan
    }

    @Test func `alarms keep the agreed zone across a clock change`() throws {
        let dates = try ContactAlarms.dates(plan(ContactWindow(hour: 20, zone: "Europe/Berlin")), after: date("2027-03-27T12:00:00Z"))
        #expect(dates.count == ContactAlarms.limit)
        #expect(try dates.prefix(2) == [date("2027-03-27T19:00:00Z"), date("2027-03-28T18:00:00Z")])
    }

    @Test func `contact times at one moment give one alarm, and an open contact gives none`() throws {
        let plan = plan(ContactWindow(hour: 20, zone: "GMT"), ContactWindow(hour: 21, zone: "Europe/Berlin"))
        let dates = try ContactAlarms.dates(plan, after: date("2027-01-05T20:10:00Z"))
        #expect(try dates.first == date("2027-01-06T20:00:00Z"))
        #expect(Set(dates).count == ContactAlarms.limit)
    }

    @Test func `a contact of another group gives no alarm`() throws {
        var plan = plan(ContactWindow(hour: 20, zone: "GMT"))
        let me = Member(name: "Ann"), other = Member(name: "Ben")
        plan.members = [me, other]
        let device = Device(name: "iPhone", owner: me.id)
        plan.devices = [device]
        plan.thisDevice = device.id
        plan.groups = [FamilyGroup(name: "School", members: [other.id])]
        plan.windows[0].group = plan.groups[0].id
        #expect(try ContactAlarms.dates(plan, after: date("2027-01-05T00:00:00Z")).isEmpty)
        plan.groups[0].members.append(me.id)
        #expect(try !ContactAlarms.dates(plan, after: date("2027-01-05T00:00:00Z")).isEmpty)
    }

    @Test func `the text has no plan data, and only the last alarm asks for the renewal`() async throws {
        let plan = plan(ContactWindow(name: "Grandmother", hour: 20, zone: "GMT", method: "Call Ben"))
        let now = try date("2027-01-05T00:00:00Z")
        let state = try await ContactAlarms.update(plan, app: english, enabled: true, now: now, store: store)
        #expect(try state == .active(until: date("2027-01-24T20:00:00Z")))
        #expect(store.titles.dropLast().allSatisfy { $0 == "Contact time" })
        #expect(store.titles.last == "Contact time. Open your plan in Luchina to set more alarms")
    }

    @Test func `a refresh changes only what is different`() async throws {
        let plan = plan(ContactWindow(hour: 20, zone: "GMT"))
        let now = try date("2027-01-05T00:00:00Z")
        _ = try await ContactAlarms.update(plan, app: english, enabled: true, now: now, store: store)
        _ = try await ContactAlarms.update(plan, app: english, enabled: true, now: now, store: store)
        #expect(store.added == ContactAlarms.limit)
        _ = try await ContactAlarms.update(plan, app: russian, enabled: true, now: now, store: store)
        #expect(store.alarms.count == ContactAlarms.limit && store.titles.first == russian.text("Contact time", table: "Family"))
        #expect(store.added == ContactAlarms.limit * 2)
        #expect(try await ContactAlarms.update(self.plan(), app: english, enabled: true, now: now, store: store) == .empty)
        #expect(store.alarms.isEmpty)
    }

    @Test func `turning off removes the alarms also without permission`() async throws {
        let plan = plan(ContactWindow(hour: 20, zone: "GMT"))
        _ = try await ContactAlarms.update(plan, app: english, enabled: true, now: .now, store: store)
        store.isAllowed = false
        #expect(try await ContactAlarms.update(plan, app: english, enabled: true, now: .now, store: store) == .failed)
        #expect(try await ContactAlarms.update(plan, app: english, enabled: false, now: .now, store: store) == nil)
        #expect(store.alarms.isEmpty)
    }

    @Test(arguments: [1, 5]) func `the last alarm that fits asks for the renewal`(space: Int) async throws {
        store.space = space
        let plan = plan(ContactWindow(hour: 20, zone: "GMT"))
        let now = try date("2027-01-05T00:00:00Z")
        for _ in 0 ..< 2 {
            let state = try await ContactAlarms.update(plan, app: english, enabled: true, now: now, store: store)
            #expect(try state == .active(until: date("2027-01-05T20:00:00Z").addingTimeInterval(Double(space - 1) * 86400)))
            #expect(store.alarms.count == space && store.titles.last?.contains("Open your plan") == true)
        }
        store.space = 0
        store.alarms = []
        #expect(try await ContactAlarms.update(plan, app: english, enabled: true, now: now, store: store) == .failed)
    }

    @Test func `at the limit an earlier contact takes the place of the latest one`() async throws {
        store.space = 5
        let evening = ContactWindow(hour: 20, zone: "GMT"), morning = ContactWindow(hour: 8, zone: "GMT")
        let now = try date("2027-01-05T00:00:00Z")
        _ = try await ContactAlarms.update(plan(evening), app: english, enabled: true, now: now, store: store)
        let both = plan(evening, morning)
        let state = try await ContactAlarms.update(both, app: english, enabled: true, now: now, store: store)
        #expect(store.alarms.map(\.date).sorted() == Array(ContactAlarms.dates(both, after: now).prefix(5)))
        #expect(try state == .active(until: date("2027-01-07T08:00:00Z")))
        #expect(store.titles.last?.contains("Open your plan") == true)
    }

    @Test func `after another error the alarms that stay still ask for the renewal`() async throws {
        let plan = plan(ContactWindow(hour: 20, zone: "GMT"))
        let failing = FailingOnce()
        let state = try await ContactAlarms.update(plan, app: english, enabled: true, now: date("2027-01-05T00:00:00Z"), store: failing)
        #expect(state == .failed)
        #expect(failing.store.alarms.count == 5 && failing.store.titles.last?.contains("Open your plan") == true)
    }
}

/// The sixth alarm fails one time.
@MainActor
private final class FailingOnce: AlarmStore {
    let store = FakeAlarms()
    private var calls = 0
    var isAllowed: Bool { true }
    func waiting() -> Set<UUID> { store.waiting() }
    func cancel(_ id: UUID) { store.cancel(id) }
    func requestAccess() -> Bool { true }
    func add(_ alarm: ContactAlarm) throws {
        calls += 1
        if calls == 6 { throw CocoaError(.featureUnsupported) }
        try store.add(alarm)
    }
}
