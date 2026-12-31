import CryptoKit
import Foundation
@testable import Luchina
import PDFKit
import SwiftData
import Testing

private let english = AppLocale(language: .english, region: "001")
private func date(_ value: String) throws -> Date { try Date(value, strategy: .iso8601) }

/// The exact field names of the earlier builds.
func legacyPlan(version: Int, people: Int = 1, pets: Int = 0, contact: String = "", phone: String? = nil, window: String = "",
                hours: Int = 6, fallback: String = "", fields: String = "") -> Data {
    let base = #"""
    {"city":"Test","people":\#(people),"pets":\#(pets),"contact":"\#(contact)"\#(phone.map { #","internationalPhone":"\#($0)""# } ?? ""),
    "window":"\#(window)","hours":\#(hours),"fallback":"\#(fallback)",
    "points":[{"id":"00000000-0000-0000-0000-000000000001","name":"Gate","latitude":41.7,"longitude":44.8,"updated":5}],
    "history":[{"id":"00000000-0000-0000-0000-000000000002","kind":"safe","place":"Home","created":10}],
    "stocks":["water",{"amount":0,"person":2,"updated":0},"power",{"amount":0,"person":3,"updated":0},"cash",{"amount":7,"person":1,"updated":0}]\#(fields.isEmpty ? "" : "," + fields)}
    """#
    return Data((version == 1 ? base : #"{"version":\#(version),"plan":\#(base)}"#).utf8)
}

private func supplies(_ individual: String = "[]") -> String {
    #""inventoryData":{"target":9,"reviewDays":30,"batches":[],"purchases":[],"individual":\#(individual)}"#
}

private let cabinet = #""cabinetData":[{"id":"00000000-0000-0000-0000-000000000003","name":"Sample","genericName":"","genericConfirmed":false,"manufacturer":"","package":"","code":"","owner":"Person One","instructions":"","schedule":"","place":"","storage":"","unit":"","photos":[]}]"#

@MainActor private func store(_ bytes: Data? = nil) throws -> Vault {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
    if let bytes {
        try vault.context.insert(EncryptedPlan(payload: #require(AES.GCM.seal(bytes, using: vault.key).combined)))
        try vault.context.save()
    }
    return vault
}

@Suite struct FamilyMigrationTests {
    @Test(arguments: 1 ... 4) @MainActor func `each earlier version keeps its data and bytes until a save`(_ version: Int) throws {
        let extra = [version >= 3 ? supplies() : "", version >= 4 ? cabinet : ""].filter { !$0.isEmpty }.joined(separator: ",")
        let vault = try store(legacyPlan(version: version, people: 3, pets: 2, contact: "Aunt, call after 18", phone: "+995555010203",
                                         window: "evenings, Tbilisi", hours: 12, fallback: "Go to the gate", fields: extra))
        let row = try #require(vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        let original = row.payload
        let plan = try vault.read()
        #expect(row.payload == original && !vault.context.hasChanges)
        #expect(plan.city == "Test" && plan.people == 3 && plan.members.count == 3 && plan.pets.count == 2)
        #expect(Set(plan.members.map(\.id) + plan.pets.map(\.id)).count == 5)
        #expect(plan.contacts.map(\.name) == ["Aunt, call after 18"] && plan.contacts.first?.phone == "+995555010203")
        #expect(plan.windowNote == "evenings, Tbilisi" && plan.windows.isEmpty)
        #expect(plan.rules.map(\.hours) == [12] && plan.rules.first?.action == "Go to the gate")
        #expect(plan.points.first?.name == "Gate" && plan.points.first?.kind == nil && plan.points.first?.latitude == 41.7)
        let report = try #require(plan.history.first)
        #expect(report.kind == .safe && report.place == "Home" && report.created == Date(timeIntervalSinceReferenceDate: 10))
        #expect(report.source == .earlier && report.author == nil && report.member == nil && report.received == nil)
        #expect(plan.cash(in: "GEL")?.amount == 7 && plan.stocks[.water]?.person == 2)
        #expect(plan.me == nil && plan.devices.count == 1)
        #expect(plan.members.allSatisfy { !$0.sharesLocation })
        #expect(plan.inventory.target == (version >= 3 ? 9 : 3))
        // A label without a matching member stays text.
        #expect(plan.medicines.map(\.owner) == (version == 4 ? ["Person One"] : []) && plan.medicines.allSatisfy { $0.ownerID == nil })
        try vault.write(plan)
        #expect(try Vault(context: vault.context, key: vault.key).read() == plan)
        let saved = try AES.GCM.open(AES.GCM.SealedBox(combined: row.payload), using: vault.key)
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: saved).version == 8)
    }

    @Test func `empty contact fields do not create records`() throws {
        let plan = try JSONDecoder().decode(PlanSnapshot.self, from: legacyPlan(version: 2)).plan
        #expect(plan.contacts.isEmpty && plan.rules.isEmpty && plan.windowNote.isEmpty)
        #expect(plan.me == plan.members.first?.id)
        let waiting = try JSONDecoder().decode(PlanSnapshot.self, from: legacyPlan(version: 2, hours: 24)).plan
        #expect(waiting.rules.map(\.hours) == [24])
    }

    @Test func `rates link to members only with a certain match`() throws {
        let rates = #"["water",{"people":[1,2],"pets":[0.5]},"power",{"people":[1,2],"pets":[0.5],"needsReview":true}]"#
        func open(_ people: Int) throws -> Household {
            try JSONDecoder().decode(PlanSnapshot.self, from: legacyPlan(version: 3, people: people, pets: 1, fields: supplies(rates))).plan
        }
        let plan = try open(2)
        let water = try #require(plan.inventory.individual[.water])
        #expect(water.rates.map(\.id) == plan.members.map(\.id) + plan.pets.map(\.id))
        #expect(water.rates.map(\.value) == [1, 2, 0.5] && water.needsReview != true && water.unlinked == nil)
        let review = try #require(plan.inventory.individual[.power])
        #expect(review.rates.isEmpty && review.needsReview == true && review.unlinked?.people == [1, 2] && review.unlinked?.pets == [0.5])
        let changed = try open(3)
        #expect(changed.inventory.individual[.water]?.unlinked?.people == [1, 2])
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONEncoder().encode(PlanSnapshot(plan: changed))).plan == changed)
    }

    @Test(arguments: [
        #"{"version":9,"plan":{}}"#, #"{"version":8,"plan":{}}"#, #"{"version":7,"plan":{}}"#, #"{"version":6,"plan":{}}"#, #"{"version":0,"plan":{}}"#, #"{"version":5,"plan":{"city":"Test"}}"#, #"{"version":5}"#, "[]", "",
    ]) @MainActor func `unreadable plans stay unchanged`(_ text: String) async throws {
        let vault = try store(Data(text.utf8))
        let row = try #require(vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        let original = row.payload
        let session = Session()
        await session.unlock(english) { _ in vault }
        #expect(session.household == nil && session.error != nil)
        #expect(!session.update { $0.city = "Lost" })
        #expect(row.payload == original)
    }

    @Test @MainActor func `an old plan inside a new envelope is rejected`() throws {
        let old = String(decoding: legacyPlan(version: 4, fields: supplies() + "," + cabinet), as: UTF8.self)
        let relabeled = old.replacingOccurrences(of: #""version":4"#, with: #""version":5"#)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: Data(relabeled.utf8)) }
    }

    @Test @MainActor func `the size limit applies without photos and keeps the saved plan`() async throws {
        let vault = try store()
        let session = Session()
        await session.unlock(english) { _ in vault }
        #expect(session.update { $0.city = "Saved" })
        let row = try #require(vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first)
        let saved = row.payload
        #expect(!session.update { $0.windowNote = String(repeating: "X", count: PlanBackup.limit) })
        #expect(session.error == "The plan exceeds the backup limit. Remove a photo or shorten the text.")
        #expect(row.payload == saved && session.household?.windowNote.isEmpty == true)
    }

    @Test @MainActor func `a failed save keeps the bytes of an earlier version`() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let key = SymmetricKey(size: .bits256)
        func open(writable: Bool) throws -> Vault {
            let config = ModelConfiguration(url: folder.appending(path: "old.store"), allowsSave: writable, cloudKitDatabase: .none)
            return try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: key)
        }
        let first = try open(writable: true)
        let payload = try #require(AES.GCM.seal(legacyPlan(version: 4, window: "18:00", fields: supplies() + "," + cabinet), using: key).combined)
        first.context.insert(EncryptedPlan(payload: payload))
        try first.context.save()
        let denied = try open(writable: false)
        let session = Session()
        await session.unlock(english) { _ in denied }
        #expect(session.household?.windowNote == "18:00")
        #expect(!session.update { $0.windowNote = "" })
        #expect(session.error != nil && session.household?.windowNote == "18:00")
        #expect(try open(writable: true).context.fetch(FetchDescriptor<EncryptedPlan>()).first?.payload == payload)
    }

    @Test(arguments: [3, 4]) func `backups of earlier versions restore with a new device`(_ version: Int) throws {
        let header = Data("Luchina.backup.1\n".utf8)
        let key = SymmetricKey(size: .bits256)
        let bytes = legacyPlan(version: version, people: 2, window: "18:00", fields: version == 4 ? supplies() + "," + cabinet : supplies())
        let box = try #require(AES.GCM.seal(bytes, using: key, authenticating: header).combined)
        let verified = try PlanBackup.open(header + box, code: key.withUnsafeBytes { Data($0).base64EncodedString() }).plan
        #expect(verified.windowNote == "18:00")
        let current = Household()
        let restored = verified.restored(over: current)
        #expect(restored.valid && restored.thisDevice != verified.thisDevice && restored.thisDevice != current.thisDevice)
        // The old backup does not name an iPhone, so only this iPhone is active.
        #expect(restored.me == nil && restored.devices.filter { $0.replaced == nil }.map(\.id) == [restored.thisDevice])
    }

    @Test func `a second restore of one backup still knows this iPhone`() throws {
        let backup = Household()
        let first = backup.restored(over: backup)
        var saved = backup
        saved.members.append(Member())
        let again = saved.restored(over: saved.restored(over: first))
        #expect(again.valid && again.me == backup.me && again.devices.count { $0.replaced == nil } == 1)
        #expect(first.me == backup.me)
    }

    @Test func `a restore does not report missing people or old safety`() throws {
        var backup = Household()
        let ben = Member(name: "Ben")
        backup.save(ben)
        backup.windows = try [ContactWindow(hour: 20, zone: "GMT", agreed: date("2027-01-01T00:00:00Z"))]
        func report(_ kind: StatusKind, _ time: String) throws -> CheckIn {
            try CheckIn(kind: kind, place: "", created: date(time), member: ben.id, source: .call, received: date(time))
        }
        backup.history = try [report(.safe, "2027-01-05T17:00:00Z")]
        let restore = try date("2027-01-05T18:00:00Z")
        let soon = backup.restored(over: backup, at: restore)
        #expect(try backup.state(of: ben.id, at: date("2027-01-05T18:01:00Z")).kind == .safe)
        #expect(try soon.state(of: ben.id, at: date("2027-01-05T18:01:00Z")).kind == .unknown)
        var late = try backup.restored(over: backup, at: date("2027-01-09T12:00:00Z"))
        #expect(try backup.missedContact(ben.id, at: date("2027-01-09T12:01:00Z")) != nil)
        #expect(try late.missedContact(ben.id, at: date("2027-01-09T12:01:00Z")) == nil)
        #expect(try late.missedContact(ben.id, at: date("2027-01-09T20:30:00Z"))?.ended == date("2027-01-09T20:30:00Z"))
        try late.history.append(report(.safe, "2027-01-09T13:00:00Z"))
        #expect(try late.state(of: ben.id, at: date("2027-01-09T13:01:00Z")).kind == .safe)
        backup.history = try [report(.help, "2027-01-05T17:00:00Z")]
        #expect(backup.restored(over: backup, at: restore).state(of: ben.id, at: restore).kind == .help)
    }

    @Test func `a restore after another branch leaves one active record of this iPhone`() {
        let first = Household()
        let second = first.restored(over: first)
        // A return to the older backup forgets the second record. The newer backup still has it.
        let again = second.restored(over: first.restored(over: second))
        #expect(again.valid && again.me == first.me && again.devices.count { $0.replaced == nil } == 1)
    }

    @Test @MainActor func `restoring on the same iPhone keeps its owner and retires the old device ID`() async throws {
        let vault = try store()
        let session = Session()
        await session.unlock(english) { _ in vault }
        #expect(session.update { $0.city = "Before" })
        let saved = try #require(session.household)
        let backup = try PlanBackup(saved)
        #expect(session.update { $0.city = "After" })
        let verified = try PlanBackup.open(backup.file, code: backup.recoveryCode).plan
        #expect(session.update { $0 = verified.restored(over: $0) })
        let restored = try #require(session.household)
        #expect(restored.city == "Before" && restored.me == saved.me && restored.thisDevice != saved.thisDevice)
        #expect(restored.devices.first { $0.id == saved.thisDevice }?.replaced != nil)
        #expect(restored.revision == saved.revision)
    }
}

@Suite struct FamilyMemberTests {
    @Test func `removal clears references and keeps labels`() {
        var plan = Household()
        var second = Member(name: "Ben")
        plan.save(second)
        plan.medicines = [Medicine(name: "Sample", owner: "Ben", ownerID: second.id), Medicine(name: "Other", owner: "Guest")]
        plan.pets = [Pet(name: "Rex", caregiver: second.id)]
        plan.groups = [FamilyGroup(name: "City", members: [second.id])]
        plan.windows = [ContactWindow(zone: "Europe/Berlin", group: plan.groups[0].id)]
        plan.confirm(second.id, source: .call)
        #expect(plan.medicines.map(\.ownerID) == [second.id, nil])
        second.name = "Benjamin"
        plan.save(second)
        #expect(plan.medicines[0].owner == "Benjamin")
        #expect(plan.valid)
        #expect(plan.canRemove(second))
        plan.removeMember(second.id)
        // The supply estimate needs one person. A member without household supplies can always go.
        #expect(!plan.canRemove(plan.members[0]) && plan.canRemove(Member(sharesSupplies: false)))
        plan.removeGroup(plan.groups[0].id)
        #expect(plan.valid && plan.confirmations.isEmpty && plan.pets[0].caregiver == nil && plan.windows[0].group == nil)
        #expect(plan.medicines[0].ownerID == nil && plan.medicines[0].owner == "Benjamin")
    }

    @Test func `a corrected name never moves a medicine to another person`() {
        var plan = Household()
        plan.medicines = [Medicine(name: "Sample", owner: "Ann")]
        var first = plan.members[0]
        first.name = "Ann"
        plan.save(first)
        first.name = "Bob"
        plan.save(first)
        plan.save(Member(name: "Ann"))
        #expect(plan.medicines[0].ownerID == nil && plan.medicines[0].owner == "Ann")
        // An empty name keeps the last label of a selected owner.
        plan.medicines[0].ownerID = first.id
        plan.save(first)
        first.name = ""
        plan.save(first)
        #expect(plan.medicines[0].owner == "Bob")
    }

    @Test func `a link follows the member when the numbers change`() throws {
        var plan = Household()
        plan.members = [Member(), Member(), Member()]
        let second = plan.members[1].id
        let medicine = Medicine(name: "Sample", ownerID: second)
        plan.medicines = [medicine]
        #expect(plan.ownerLabel(medicine, english) == "Person 2")
        plan.removeMember(plan.members[0].id)
        #expect(plan.ownerLabel(medicine, english) == "Person 1")
    }

    @Test func `only members who use the supplies change the estimate`() {
        var plan = Household()
        plan.stocks[.water] = Stock(amount: 12, person: 2, expires: nil)
        #expect(plan.report(at: .now).known.first?.days == 6)
        plan.save(Member(name: "Far", sharesSupplies: false))
        #expect(plan.report(at: .now).known.first?.days == 6)
        plan.save(Member(name: "Near"))
        #expect(plan.report(at: .now).known.first?.days == 3)
        plan.members = plan.members.filter { !$0.sharesSupplies }
        #expect(!plan.valid)
    }

    @Test func `a dangling reference makes a plan invalid`() {
        let stranger = UUID()
        var plan = Household()
        plan.groups = [FamilyGroup(name: "X", members: [stranger])]
        #expect(!plan.valid)
        plan = Household()
        plan.thisDevice = stranger
        #expect(!plan.valid)
        plan = Household()
        plan.medicines = [Medicine(name: "X", ownerID: stranger)]
        #expect(!plan.valid)
    }

    @Test @MainActor func `an agreement change needs new confirmations`() async throws {
        let vault = try store()
        let session = Session()
        await session.unlock(english) { _ in vault }
        let me = try #require(session.household?.me)
        #expect(session.update { $0.confirm(me, source: .device) })
        #expect(session.household?.confirmation(of: me)?.revision == session.household?.revision.id)
        #expect(session.update { $0.history.append(CheckIn(kind: .safe, place: "", created: .now, member: me)) })
        #expect(session.household?.revision.number == 1)
        #expect(session.update { $0.points.append(MeetingPoint(name: "Gate", kind: .primary)) })
        let plan = try #require(session.household)
        #expect(plan.revision.number == 2 && plan.revision.date != nil)
        #expect(plan.confirmation(of: me)?.number == 1 && plan.confirmation(of: me)?.revision != plan.revision.id)
    }

    @Test func `contact phones keep local numbers and check international ones`() {
        #expect("0555 010 203".contactPhone == "0555 010 203")
        #expect("+995 555 01-02-03".contactPhone == "+995555010203")
        #expect("+0".contactPhone == nil && "+12 call".contactPhone == nil && "".contactPhone == "")
    }
}

@Suite struct ContactWindowTests {
    /// 20:00 in Berlin. Berlin and New York change their clocks on different dates. Tbilisi never does.
    @Test(arguments: [
        ("2027-03-13T12:00:00Z", "2027-03-13T19:00:00Z", 14, 23),
        ("2027-03-14T12:00:00Z", "2027-03-14T19:00:00Z", 15, 23),
        ("2027-03-28T12:00:00Z", "2027-03-28T18:00:00Z", 14, 22),
        ("2027-10-31T12:00:00Z", "2027-10-31T19:00:00Z", 15, 23),
        ("2027-11-07T12:00:00Z", "2027-11-07T19:00:00Z", 14, 23),
    ]) func `two zones agree on the next contact across clock changes`(_ now: String, _ expected: String, _ newYork: Int, _ tbilisi: Int) throws {
        // Each person has a separate copy of the agreed values.
        let first = ContactWindow(hour: 20, zone: "Europe/Berlin")
        let second = ContactWindow(hour: 20, zone: "Europe/Berlin")
        let start = try #require(first.next(at: date(now))?.start)
        #expect(try start == date(expected))
        #expect(try second.next(at: date(now))?.start == start)
        func hour(_ zone: String) throws -> Int {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = try #require(TimeZone(identifier: zone))
            return calendar.component(.hour, from: start)
        }
        #expect(try hour("America/New_York") == newYork && hour("Asia/Tbilisi") == tbilisi)
    }

    @Test func `skipped and repeated clock times happen once`() throws {
        let window = ContactWindow(hour: 2, minute: 30, zone: "Europe/Berlin")
        let spring = try #require(window.next(startingAfter: date("2027-03-27T12:00:00Z"))?.start)
        #expect(try spring == date("2027-03-28T01:00:00Z"))
        #expect(try window.next(startingAfter: spring)?.start == date("2027-03-29T00:30:00Z"))
        let autumn = try #require(window.next(startingAfter: date("2027-10-30T12:00:00Z"))?.start)
        #expect(try autumn == date("2027-10-31T00:30:00Z"))
        #expect(try window.next(startingAfter: autumn)?.start == date("2027-11-01T01:30:00Z"))
    }

    /// The gap can reach midnight or last 30 minutes.
    @Test(arguments: [
        ("America/Nuuk", 23, 30, "2027-03-27T12:00:00Z", "2027-03-28T01:00:00Z", "2027-03-29T00:30:00Z"),
        ("Australia/Lord_Howe", 2, 0, "2027-10-02T12:00:00Z", "2027-10-02T15:30:00Z", "2027-10-03T15:00:00Z"),
        ("Antarctica/Troll", 1, 30, "2027-03-27T12:00:00Z", "2027-03-28T01:00:00Z", "2027-03-28T23:30:00Z"),
        ("America/Santiago", 0, 0, "2027-09-04T12:00:00Z", "2027-09-05T04:00:00Z", "2027-09-06T03:00:00Z"),
    ]) func `a clock change never removes a contact`(_ zone: String, _ hour: Int, _ minute: Int, _ now: String, _ moved: String, _ after: String) throws {
        let window = ContactWindow(hour: hour, minute: minute, zone: zone)
        let start = try #require(window.next(startingAfter: date(now))?.start)
        #expect(try start == date(moved))
        #expect(try window.next(startingAfter: start)?.start == date(after))
    }

    @Test func `weekdays belong to the agreed zone and an open window stays current`() throws {
        // Sunday 23:30 in Los Angeles is Monday in Tbilisi.
        let window = ContactWindow(hour: 23, minute: 30, zone: "America/Los_Angeles", weekdays: [1], minutes: 60)
        let next = try #require(window.next(at: date("2027-01-06T00:00:00Z")))
        #expect(try next.start == date("2027-01-11T07:30:00Z"))
        #expect(try window.next(at: date("2027-01-11T08:29:00Z")) == next)
        #expect(try window.next(at: date("2027-01-11T08:30:00Z"))?.start == date("2027-01-18T07:30:00Z"))
        #expect(try window.localTimes(in: #require(TimeZone(identifier: "Asia/Tbilisi")), from: date("2027-01-06T00:00:00Z")).first?.dayOffset == 1)
    }

    @Test func `local times list both clock changes`() throws {
        let window = ContactWindow(hour: 20, zone: "Europe/Berlin")
        let times = try window.localTimes(in: #require(TimeZone(identifier: "Asia/Tbilisi")), from: date("2027-01-10T00:00:00Z"))
        #expect(times.map(\.hour) == [23, 22, 23])
        #expect(try times[1].from == date("2027-03-28T18:00:00Z"))
    }

    @Test func `an unknown zone stays readable`() {
        let window = ContactWindow(zone: "Mars/Base")
        var plan = Household()
        plan.windows = [window]
        #expect(plan.valid && window.next(at: .now) == nil && plan.nextWindow(at: .now) == nil)
        #expect(!ContactWindow(hour: 24, zone: "GMT").valid && !ContactWindow(zone: "GMT", weekdays: []).valid)
        #expect(!ContactWindow(zone: "GMT", weekdays: [1, 1]).valid && !ContactWindow(zone: "GMT", weekdays: [8]).valid)
    }

    @Test func `missed contact starts the agreed rules`() throws {
        var plan = Household()
        let ben = Member(name: "Ben")
        let far = Member(name: "Far")
        plan.save(ben)
        plan.save(far)
        plan.groups = [FamilyGroup(name: "City", members: [ben.id])]
        plan.windows = try [ContactWindow(hour: 20, zone: "GMT", group: plan.groups[0].id, agreed: date("2027-01-01T12:00:00Z"))]
        plan.rules = [MissedRule(hours: 12, action: "Go"), MissedRule(hours: 2, action: "Call")]
        #expect(try plan.missedContact(ben.id, at: date("2027-01-01T20:29:00Z")) == nil)
        let missed = try #require(plan.missedContact(ben.id, at: date("2027-01-01T20:30:00Z")))
        #expect(try plan.dueRules(missed, at: date("2027-01-01T22:29:00Z")).isEmpty)
        #expect(try plan.dueRules(missed, at: date("2027-01-01T22:30:00Z")).map(\.action) == ["Call"])
        #expect(try plan.dueRules(missed, at: date("2027-01-02T09:00:00Z")).map(\.action) == ["Call", "Go"])
        #expect(try plan.missedContact(far.id, at: date("2027-01-03T00:00:00Z")) == nil)
        #expect(try plan.missedContact(#require(plan.me), at: date("2027-01-03T00:00:00Z")) == nil)
        // Nobody is missing while the user of this iPhone is unknown.
        var unknown = plan
        unknown.devices[0].owner = nil
        #expect(try unknown.missedContact(ben.id, at: date("2027-01-03T00:00:00Z")) == nil)
        // Far joins on day 3 and is not late for days 1 and 2.
        var joined = plan
        joined.groups[0].members.append(far.id)
        try joined.updateExpectations(from: plan, at: date("2027-01-03T12:00:00Z"))
        #expect(try joined.missedContact(far.id, at: date("2027-01-03T20:29:00Z")) == nil)
        #expect(try joined.missedContact(far.id, at: date("2027-01-03T20:30:00Z")) != nil)
        #expect(try joined.missedContact(ben.id, at: date("2027-01-03T00:00:00Z"))?.ended == missed.ended)
        // A record of lost contact is not contact. A report inside the window is.
        try plan.history.append(CheckIn(kind: .lost, place: "", created: date("2027-01-01T21:00:00Z"), member: ben.id))
        #expect(try plan.missedContact(ben.id, at: date("2027-01-01T22:00:00Z")) == missed)
        try plan.history.append(CheckIn(kind: .safe, place: "", created: date("2027-01-01T20:10:00Z"), member: ben.id))
        #expect(try plan.missedContact(ben.id, at: date("2027-01-02T20:00:00Z")) == nil)
        #expect(try plan.missedContact(ben.id, at: date("2027-01-02T20:30:00Z")) != nil)
    }

    @Test(arguments: [("19:44:59", true), ("19:45:00", false), ("19:55:00", false), ("20:10:00", false)])
    func `a report shortly before a contact time counts`(time: String, isMissed: Bool) throws {
        var plan = Household()
        let ben = Member(name: "Ben")
        plan.save(ben)
        plan.windows = try [ContactWindow(hour: 20, zone: "GMT", agreed: date("2027-01-01T12:00:00Z"))]
        plan.history = try [CheckIn(kind: .safe, place: "", created: date("2027-01-01T\(time)Z"), member: ben.id)]
        #expect(try (plan.missedContact(ben.id, at: date("2027-01-01T20:30:00Z")) != nil) == isMissed)
        // The next day needs a new report.
        #expect(try plan.missedContact(ben.id, at: date("2027-01-02T20:30:00Z")) != nil)
    }

    @Test func `an early report counts only for a contact time that is near`() throws {
        var plan = Household()
        let ben = Member(name: "Ben")
        plan.save(ben)
        let agreed = try date("2027-01-01T12:00:00Z")
        plan.windows = [ContactWindow(hour: 20, zone: "GMT", agreed: agreed), ContactWindow(hour: 20, minute: 20, zone: "GMT", agreed: agreed)]
        // This report is in the first contact time, but 20 minutes before the second.
        plan.history = try [CheckIn(kind: .safe, place: "", created: date("2027-01-01T20:00:00Z"), member: ben.id)]
        #expect(try plan.missedContact(ben.id, at: date("2027-01-01T20:50:00Z"))?.window.minute == 20)
        plan.history = try [CheckIn(kind: .safe, place: "", created: date("2027-01-01T20:05:00Z"), member: ben.id)]
        #expect(try plan.missedContact(ben.id, at: date("2027-01-01T20:50:00Z")) == nil)
        // In Berlin the clock skips 02:30 on this day. The contact time starts at 03:00, which is 01:00 GMT.
        plan.windows = try [ContactWindow(hour: 2, minute: 30, zone: "Europe/Berlin", agreed: date("2027-03-27T12:00:00Z"))]
        for (time, isMissed) in [("00:44:00", true), ("00:46:00", false)] {
            plan.history = try [CheckIn(kind: .safe, place: "", created: date("2027-03-28T\(time)Z"), member: ben.id)]
            #expect(try (plan.missedContact(ben.id, at: date("2027-03-28T02:00:00Z")) != nil) == isMissed)
        }
    }

    @Test func `a restore is not an early report`() throws {
        var plan = Household()
        let ben = Member(name: "Ben")
        plan.save(ben)
        plan.windows = try [ContactWindow(hour: 20, zone: "GMT", agreed: date("2027-01-01T12:00:00Z"))]
        plan.restoredDate = try date("2027-01-01T19:55:00Z")
        #expect(try plan.missedContact(ben.id, at: date("2027-01-01T20:30:00Z")) != nil)
    }
}

@Suite struct FamilyStateTests {
    @Test func `a longer open window still counts today`() throws {
        var old = Household()
        let ben = Member(name: "Ben")
        old.save(ben)
        old.windows = try [ContactWindow(hour: 20, zone: "GMT", agreed: date("2027-01-01T00:00:00Z"))]
        old.history = try [report(.safe, "2027-01-01T17:00:00Z", ben.id)]
        let now = try date("2027-01-01T20:15:00Z")
        func edit(_ change: (inout ContactWindow) -> Void) -> Household {
            var plan = old
            change(&plan.windows[0])
            plan.windows[0].agreed = now
            plan.updateExpectations(from: old, at: now)
            return plan
        }
        let longer = edit { $0.minutes = 45 }
        #expect(try longer.missedContact(ben.id, at: date("2027-01-01T20:44:00Z")) == nil)
        #expect(try longer.missedContact(ben.id, at: date("2027-01-01T20:45:00Z"))?.ended == date("2027-01-01T20:45:00Z"))
        // The family moved the contact to a later time today.
        let later = edit { $0.hour = 22 }
        #expect(try later.missedContact(ben.id, at: date("2027-01-01T21:00:00Z")) == nil)
        #expect(try later.missedContact(ben.id, at: date("2027-01-01T22:30:00Z")) != nil)
    }

    @Test func `dates that one iPhone sets do not change the agreement`() {
        var old = Household()
        old.windows = [ContactWindow(zone: "GMT")]
        var plan = old
        plan.windows[0].agreed = .distantPast
        plan.windows[0].joined = [UUID(): .now]
        plan.windows[0].missed = [UUID(): DateInterval(start: .now, duration: 60)]
        plan.updateRevision(from: old)
        #expect(plan.revision == old.revision)
        plan.windows[0].minutes = 60
        plan.updateRevision(from: old)
        #expect(plan.revision.number == old.revision.number + 1)
    }

    @Test func `a new schedule keeps a missed contact until there is news`() throws {
        var old = Household()
        let ben = Member(name: "Ben")
        old.save(ben)
        old.windows = try [ContactWindow(hour: 20, zone: "GMT", agreed: date("2027-01-01T00:00:00Z"))]
        old.history = try [report(.safe, "2027-01-01T17:00:00Z", ben.id)]
        let now = try date("2027-01-01T20:40:00Z")
        let missed = try #require(old.missedContact(ben.id, at: now))
        var plan = old
        plan.windows[0].minutes = 35
        plan.windows[0].agreed = now
        plan.updateExpectations(from: old, at: now)
        #expect(plan.missedContact(ben.id, at: now)?.time == missed.time)
        #expect(plan.state(of: ben.id, at: now).kind == .unknown)
        // A second change keeps it too.
        var again = plan
        again.windows[0].hour = 21
        again.updateExpectations(from: plan, at: now)
        #expect(again.missedContact(ben.id, at: now)?.time == missed.time)
        // A group without the person keeps it. A report from before the window does not end it.
        var moved = plan
        moved.groups = [FamilyGroup(name: "Me", members: [plan.members[0].id])]
        moved.windows[0].group = moved.groups[0].id
        moved.updateExpectations(from: plan, at: now)
        try moved.history.append(report(.safe, "2027-01-01T19:40:00Z", ben.id))
        #expect(moved.missedContact(ben.id, at: now)?.time == missed.time && moved.state(of: ben.id, at: now).kind == .unknown)
        // It is not lost while the owner of this iPhone is unknown.
        var unknown = old
        unknown.devices[0].owner = nil
        var edited = unknown
        edited.windows[0].hour = 9
        edited.windows[0].agreed = now
        edited.updateExpectations(from: unknown, at: now)
        #expect(edited.missedContact(ben.id, at: now) == nil)
        edited.setOwner(edited.members[0].id)
        #expect(edited.missedContact(ben.id, at: now)?.time == missed.time)
        try again.history.append(report(.safe, "2027-01-01T20:45:00Z", ben.id))
        #expect(try again.missedContact(ben.id, at: date("2027-01-01T20:50:00Z")) == nil)
    }

    private func report(_ kind: StatusKind, _ created: String, _ member: UUID, received: String? = nil) throws -> CheckIn {
        try CheckIn(kind: kind, place: "", created: date(created), member: member, author: member, source: .call, received: received.map(date))
    }

    @Test(arguments: [StatusKind.safe, .moving, .arrived, .changedPlan]) func `old good news becomes unknown`(_ kind: StatusKind) throws {
        var plan = Household()
        let ben = Member()
        plan.save(ben)
        #expect(plan.state(of: ben.id, at: .now) == MemberState(kind: .unknown, last: nil))
        plan.history = try [report(kind, "2027-01-01T12:00:00Z", ben.id)]
        #expect(try plan.state(of: ben.id, at: date("2027-01-01T17:59:00Z")).kind == kind)
        let old = try plan.state(of: ben.id, at: date("2027-01-01T18:00:00Z"))
        #expect(old.kind == .unknown && old.last?.kind == kind && !old.current)
        #expect(try plan.isCurrent(plan.history[0], at: date("2027-01-01T17:59:00Z")))
        #expect(try !plan.isCurrent(plan.history[0], at: date("2027-01-01T18:00:00Z")))
    }

    @Test func `a missed window ends a fresh state and help stays visible`() throws {
        var plan = Household()
        let ben = Member()
        plan.save(ben)
        plan.windows = try [ContactWindow(hour: 14, zone: "GMT", agreed: date("2027-01-01T00:00:00Z"))]
        plan.history = try [report(.safe, "2027-01-01T12:00:00Z", ben.id)]
        #expect(try plan.state(of: ben.id, at: date("2027-01-01T14:29:00Z")).kind == .safe)
        #expect(try plan.state(of: ben.id, at: date("2027-01-01T14:30:00Z")).kind == .unknown)
        plan.history = try [report(.help, "2027-01-01T12:00:00Z", ben.id)]
        #expect(try plan.state(of: ben.id, at: date("2027-01-05T00:00:00Z")).kind == .help)
    }

    @Test func `a loss of contact does not hide a request for help`() throws {
        var plan = Household()
        let ben = Member()
        plan.save(ben)
        plan.history = try [report(.help, "2027-01-01T12:00:00Z", ben.id),
                            CheckIn(kind: .lost, place: "", created: date("2027-01-01T15:00:00Z"), member: ben.id)]
        let now = try date("2027-01-03T00:00:00Z")
        let state = plan.state(of: ben.id, at: now)
        #expect(state.kind == .lost && state.help?.id == plan.history[0].id)
        #expect(plan.isCurrent(plan.history[0], at: now) && plan.isCurrent(plan.history[1], at: now))
        plan.history = try [plan.history[0], report(.safe, "2027-01-01T13:00:00Z", ben.id), plan.history[1]]
        #expect(plan.state(of: ben.id, at: now).help == nil && !plan.isCurrent(plan.history[0], at: now))
    }

    @Test func `a slow clock does not hide a request for help`() throws {
        var plan = Household()
        let ben = Member()
        plan.save(ben)
        let safe = try report(.safe, "2027-01-01T10:00:00Z", ben.id)
        // The iPhone of Ben is three hours slow. It sent the request at 12:00.
        var help = try report(.help, "2027-01-01T09:00:00Z", ben.id, received: "2027-01-01T12:00:00Z")
        help.device = UUID()
        help.order = 7
        let now = try date("2027-01-01T12:01:00Z")
        for history in [[safe, help], [help, safe]] {
            plan.history = history
            #expect(plan.state(of: ben.id, at: now).kind == .help && plan.isCurrent(help, at: now) && !plan.isCurrent(safe, at: now))
        }
        // One bundle brings two reports with the same receipt time.
        var moving = try report(.moving, "2027-01-01T08:50:00Z", ben.id, received: "2027-01-01T12:00:00Z")
        moving.device = help.device
        moving.order = 6
        for history in [[safe, moving, help], [help, moving, safe]] {
            plan.history = history
            #expect(plan.state(of: ben.id, at: now).kind == .help)
        }
        // A later loss of contact does not remove the request.
        plan.history = try [safe, help, CheckIn(kind: .lost, place: "", created: date("2027-01-01T12:20:00Z"), member: ben.id)]
        let lost = try plan.state(of: ben.id, at: date("2027-01-01T12:21:00Z"))
        #expect(lost.kind == .lost && lost.help?.id == help.id)
        // A new report ends the request.
        plan.history = try [safe, help, report(.safe, "2027-01-01T12:30:00Z", ben.id)]
        #expect(try plan.state(of: ben.id, at: date("2027-01-01T12:31:00Z")).kind == .safe)
        // The same iPhone already sent a later report, so its old request is not new.
        var later = try report(.safe, "2027-01-01T09:30:00Z", ben.id, received: "2027-01-01T11:00:00Z")
        later.device = help.device
        later.order = 8
        plan.history = [later, help]
        #expect(plan.state(of: ben.id, at: now).kind == .safe)
    }

    @Test func `a late old report and a wrong clock do not hide newer news`() throws {
        var plan = Household()
        let ben = Member()
        plan.save(ben)
        plan.history = try [
            report(.help, "2027-01-01T12:00:00Z", ben.id, received: "2027-01-01T12:05:00Z"),
            report(.safe, "2027-01-01T10:00:00Z", ben.id, received: "2027-01-01T13:00:00Z"),
        ]
        #expect(plan.latest(of: ben.id)?.kind == .help)
        // The sender's clock is one year ahead.
        plan.history = try [report(.safe, "2028-01-01T10:00:00Z", ben.id, received: "2027-01-01T13:00:00Z")]
        #expect(try plan.state(of: ben.id, at: date("2027-01-02T00:00:00Z")).kind == .unknown)
        plan.history = try [report(.safe, "2028-01-01T10:00:00Z", ben.id)]
        #expect(try plan.state(of: ben.id, at: date("2027-01-02T00:00:00Z")).kind == .unknown)
    }

    @Test func `acknowledgements are added once and survive a save`() throws {
        var plan = Household()
        let me = try #require(plan.me)
        var event = CheckIn(kind: .arrived, place: "Gate", created: .now, member: me, author: me, device: plan.thisDevice)
        #expect(event.acknowledgements.isEmpty && event.received == nil)
        event.acknowledge(me, at: Date(timeIntervalSinceReferenceDate: 1))
        event.acknowledge(me, at: Date(timeIntervalSinceReferenceDate: 2))
        #expect(event.acknowledgements.map(\.date) == [Date(timeIntervalSinceReferenceDate: 1)])
        plan.history = [event]
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONEncoder().encode(PlanSnapshot(plan: plan))).plan == plan)
    }

    @Test func `a message names the zone of its time`() throws {
        let event = try CheckIn(kind: .safe, place: "", created: date("2027-01-01T12:00:00Z"))
        #expect(try event.text(english, zone: #require(TimeZone(identifier: "Asia/Tbilisi"))).hasSuffix("UTC+4"))
        #expect(try event.text(english, zone: #require(TimeZone(identifier: "America/St_Johns"))).hasSuffix("UTC−3:30"))
    }
}

@Suite @MainActor struct PaperTests {
    private func sample() -> Household {
        var plan = Household()
        plan.city = "Hidden city"
        plan.members[0].name = "Ann"
        plan.members[0].phone = "+995555010203"
        plan.members[0].zone = "Asia/Tbilisi"
        plan.members[0].duties = "Collect documents"
        plan.members.append(Member(name: "Quiet", zone: "Asia/Tokyo", duties: "Close the water"))
        plan.contacts = [TrustedContact(name: "Aunt", phone: "0555 010"), TrustedContact(name: "Private friend", phone: "0555 999")]
        plan.points = [MeetingPoint(name: "Village", kind: .outOfTown), MeetingPoint(name: "Gate", kind: .primary, latitude: 41.7, longitude: 44.8)]
        plan.windows = [ContactWindow(name: "Evening", zone: "Europe/Berlin")]
        plan.rules = [MissedRule(hours: 6, action: "Go to the gate")]
        plan.medicines = [Medicine(name: "Hidden medicine")]
        return plan
    }

    private func text(_ paper: PaperPlan) throws -> (String, PDFDocument) {
        let document = try #require(PDFDocument(data: paper.pdf()))
        return (try #require(document.string).replacingOccurrences(of: "\n", with: " "), document)
    }

    @Test(arguments: PaperFormat.allCases) func `a document contains only the selected values`(_ format: PaperFormat) throws {
        let plan = sample()
        let app = AppLocale(language: .english, region: "GE")
        var selection = PaperSelection(plan, app: app)
        selection.contacts = [plan.contacts[0].id]
        selection.members = [plan.members[0].id]
        selection.coordinates = false
        let now = try date("2027-01-10T00:00:00Z")
        let (content, document) = try text(PaperPlan(plan: plan, selection: selection, format: format, app: app, date: now))
        for value in ["Ann", "+995555010203", "Aunt", "Gate", "Village", "Europe/Berlin", "Asia/Tbilisi", "Go to the gate", "112"] {
            #expect(content.contains(value), "\(value)")
        }
        for value in ["Private friend", "0555 999", "41.7", "Hidden", "Collect documents", "Quiet", "Tokyo"] { #expect(!content.contains(value), "\(value)") }
        #expect(document.page(at: 0)?.bounds(for: .mediaBox).size == PaperPlan.page.size)
        selection.regions = []; selection.members = []; selection.contacts = []; selection.points = []; selection.windows = []
        selection.rules = false
        #expect(PaperPlan(plan: plan, selection: selection, format: format, app: app).blocks.isEmpty)
    }

    @Test func `a lock removes the copies of the share sheet`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        for name in ["A", ".com.apple.ShareSheet.Activity"] {
            let place = folder.appending(path: name, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
            try Data("plan".utf8).write(to: place.appending(path: "Luchina.pdf"))
        }
        removeSharedFiles(in: folder)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path()).isEmpty)
    }

    @Test func `points follow their purpose and a region without data shows no number`() throws {
        let plan = sample()
        let paper = PaperPlan(plan: plan, selection: PaperSelection(plan, app: english), format: .a4, app: english)
        #expect(paper.blocks.first?.lines == [english.text("No verified emergency number for this region. Only general guides are available.")])
        let points = try #require(paper.blocks.first { $0.title == "Meeting points" })
        #expect(points.lines.first?.contains("Gate") == true)
    }

    @Test(arguments: PaperFormat.allCases) func `long plans continue without lost text in every language`(_ format: PaperFormat) throws {
        var plan = sample()
        plan.contacts = (0 ..< 90).map { TrustedContact(name: "Contact \($0)", phone: "0555 \(1000 + $0)") }
        for language in AppLanguage.allCases {
            var selection = PaperSelection(plan, app: english)
            selection.language = language
            let (content, document) = try text(PaperPlan(plan: plan, selection: selection, format: format, app: english))
            #expect(document.pageCount > 1)
            #expect(content.contains("0555 1000") && content.contains("0555 1089"))
        }
    }
}
