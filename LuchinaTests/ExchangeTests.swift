import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing
import UIKit

private let english = AppLocale(language: .english, region: "001")
private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func plan(_ name: String) -> Household {
    var plan = Household()
    plan.members[0].name = name
    plan.setOwner(plan.members[0].id)
    return plan
}

/// Ann invites Ben. Ben has a new installation.
private func family(_ guest: Household? = nil, at date: Date = start) throws -> (ann: Household, ben: Household) {
    var ann = plan("Ann")
    ann.city = "Test"
    ann.points = [MeetingPoint(name: "Gate", latitude: 41.7, longitude: 44.8, updated: start)]
    var member = Member()
    member.name = "Ben"
    ann.members.append(member)
    var ben = guest ?? {
        var value = Household()
        value.setOwner(value.members[0].id)
        return value
    }()
    try trust(&ann, &ben, as: member.id, at: date)
    return (ann, ben)
}

private func trust(_ host: inout Household, _ guest: inout Household, as member: UUID, at date: Date = start) throws {
    try host.prepareExchange()
    let invitation = try Invitation(from: host, guest: member, app: english, at: date)
    let shown = try invitation.signed(#require(host.exchange).keys)
    let read = try #require(try Invitation.read(shown, at: date))
    try guest.trust(read.card, member: read.host, knowsMeAs: read.guest, at: date)
    let answer = try InvitationAnswer(to: read, from: guest, app: english).signed(#require(guest.exchange).keys)
    let accepted = try #require(try InvitationAnswer.read(answer, for: invitation, at: date))
    try host.trust(accepted.card, member: invitation.guest, knowsMeAs: invitation.host, at: date)
}

private extension Household {
    var link: Exchange { exchange! }
    var peer: UUID { exchange!.peers[0].id }
    var waiting: [Data] { exchange!.pending(for: peer).compactMap(\.bytes) }

    @discardableResult mutating func report(_ kind: StatusKind, place: String = "", at date: Date = start) -> UUID {
        history.append(CheckIn(kind: kind, place: place, created: date, member: me, author: me, device: thisDevice))
        return history.last!.id
    }

    mutating func change(at date: Date = start, _ edit: (inout Household) -> Void) {
        let old = self
        edit(&self)
        updateRevision(from: old, at: date)
    }

    /// Moves the receipt and the waiting events in one direction.
    mutating func receive(from other: Household, at date: Date = start) throws {
        _ = try openBundle(other.bundle(for: thisDevice), at: date)
    }
}

@Suite struct TrustTests {
    @Test func `an invitation connects two iPhones and survives a save`() throws {
        let (ann, ben) = try family()
        #expect(ann.link.active.map(\.person) == ["Ben"] && ben.link.active.map(\.person) == ["Ann"])
        #expect(ann.link.peers[0].member == ann.members[1].id && ben.link.peers[0].knowsMeAs == ann.members[1].id)
        for value in [ann, ben] {
            #expect(value.valid)
            #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONEncoder().encode(PlanSnapshot(plan: value))).plan == value)
        }
    }

    @Test func `an old, changed or foreign answer is refused`() throws {
        let (ann, ben) = try family()
        let keys = ann.link.keys
        let first = try Invitation(from: ann, guest: ann.members[1].id, app: english, at: start)
        let answer = try InvitationAnswer(to: first, from: ben, app: english).signed(ben.link.keys)
        #expect(throws: ExchangeError.expired) { try InvitationAnswer.read(answer, for: first, at: start.addingTimeInterval(601)) }
        #expect(throws: ExchangeError.expired) { try InvitationAnswer.read(answer, for: nil, at: start) }
        let second = try Invitation(from: ann, guest: ann.members[1].id, app: english, at: start)
        #expect(throws: ExchangeError.expired) { try InvitationAnswer.read(answer, for: second, at: start) }
        var changed = try first.signed(keys)
        changed[changed.count - 1] ^= 1
        #expect(throws: ExchangeError.wrongSignature) { try Invitation.read(changed, at: start) }
        // Another key cannot sign for the card.
        #expect(throws: ExchangeError.wrongSignature) { try Invitation.read(first.signed(ben.link.keys), at: start) }
        #expect(throws: ExchangeError.damaged) { try Invitation.read(Data("LUI1".utf8) + Data(count: 80), at: start) }
        #expect(try Invitation.read(Data("other".utf8), at: start) == nil)
    }

    @Test func `the same iPhone with other keys is refused`() throws {
        var (ann, ben) = try family()
        let card = DeviceCard(device: ben.thisDevice, keys: DeviceKeys().open, person: "Ben")
        #expect(throws: ExchangeError.changedKeys) { try ann.trust(card, member: ann.members[1].id, knowsMeAs: ben.me!) }
        let own = DeviceCard(device: ann.thisDevice, keys: ann.link.keys.open, person: "Ann")
        #expect(throws: ExchangeError.ownCode) { try ann.trust(own, member: ann.members[1].id, knowsMeAs: ann.me!) }
        ben.removePeer(ann.thisDevice)
        #expect(throws: ExchangeError.removedDevice) { try ben.sendMessage("Hello", to: ann.thisDevice) }
    }

    @Test func `a removed iPhone cannot send or get new data`() throws {
        var (ann, ben) = try family()
        try ben.sendMessage("Before", to: ben.peer)
        let packet = try #require(ben.waiting.first)
        try ann.sendMessage("Waiting", to: ann.peer)
        ann.removePeer(ann.peer)
        let saved = ann
        #expect(throws: ExchangeError.removedDevice) { try ann.ingest(packet) }
        #expect(throws: ExchangeError.removedDevice) { try ann.openBundle(ben.bundle(for: ann.thisDevice)) }
        #expect(throws: ExchangeError.removedDevice) { try ann.bundle(for: ann.peer) }
        #expect(ann == saved && ann.link.outgoing.map(\.state) == [.failed] && ann.link.active.isEmpty)
    }

    @Test @MainActor func `removing a member removes their iPhone`() async throws {
        let (ann, _) = try family()
        let session = try await open(ann)
        let member = ann.members[1].id
        #expect(session.update { $0.removeMember(member) })
        #expect(session.household?.link.active.isEmpty == true)
    }

    @Test func `a backup has no keys and a restore ends the trust`() throws {
        let (ann, _) = try family()
        let backup = try PlanBackup(ann)
        let restored = try PlanBackup.open(backup.file, code: backup.recoveryCode).plan
        #expect(restored.exchange == nil && restored.members == ann.members)
        var plan = restored.restored(over: ann)
        #expect(plan.exchange == nil)
        try plan.prepareExchange()
        #expect(plan.link.keys != ann.link.keys && plan.link.device != ann.link.device && plan.link.peers.isEmpty)
    }
}

@Suite struct EventTests {
    @Test func `a status is received only after the other iPhone confirms it`() throws {
        var (ann, ben) = try family()
        let id = ann.report(.safe, place: "Home")
        try ann.sendReport(id, to: ann.peer)
        try ann.sendReport(id, to: ann.peer)
        #expect(ann.link.deliveries(of: id).map(\.state) == [.saved])
        let event = ann.link.outgoing[0].id
        ann.exchange?.mark([event], .written)
        #expect(ann.link.outgoing[0].state == .sent)
        ann.exchange?.mark([event], .failed)
        #expect(ann.link.outgoing[0].state == .sent)
        try ben.receive(from: ann, at: start.addingTimeInterval(60))
        #expect(ann.link.outgoing[0].state == .sent)
        let report = try #require(ben.history.first)
        #expect(report.id == id && report.kind == .safe && report.place == "Home" && report.source == .exchange)
        #expect(report.member == ann.me && report.author == ann.me && report.device == ann.thisDevice)
        #expect(report.received == start.addingTimeInterval(60) && report.acknowledgements.isEmpty)
        try ann.receive(from: ben)
        #expect(ann.link.outgoing[0].state == .received && ann.waiting.isEmpty && ann.link.outgoing[0].bytes == nil)
        // Nothing takes the confirmation back.
        ann.exchange?.mark([event], .failed)
        ann.removePeer(ann.peer)
        #expect(ann.link.outgoing[0].state == .received)
    }

    @Test func `reverse, late and repeated events give the same result`() throws {
        var (ann, ben) = try family()
        for text in ["One", "Two", "Three"] { try ann.sendMessage(text, to: ann.peer) }
        let packets = ann.waiting
        for packet in packets.reversed() + packets { #expect(try ben.ingest(packet)) }
        try ben.sendMessage("Four", to: ben.peer)
        try ann.receive(from: ben)
        #expect(ben.link.thread(with: ben.peer).map(\.text) == ["One", "Two", "Three", "Four"])
        #expect(ann.link.thread(with: ann.peer).map(\.text) == ["One", "Two", "Three", "Four"])
        #expect(ben.link.peers[0].received == Received(upTo: 3, beyond: []) && ann.waiting.isEmpty)
    }

    @Test func `a clock that goes back does not hide a later report`() throws {
        var (ann, ben) = try family()
        let first = ann.report(.help, at: start)
        let second = ann.report(.safe, at: start.addingTimeInterval(-3600))
        try ann.sendReport(first, to: ann.peer)
        try ann.sendReport(second, to: ann.peer)
        for packet in ann.waiting.reversed() { _ = try ben.ingest(packet, at: start) }
        #expect(ben.latest(of: ann.me!)?.id == second)
    }

    @Test func `bad data leaves the plan unchanged`() throws {
        var (ann, ben) = try family()
        try ann.sendMessage("Hello", to: ann.peer)
        let packet = try #require(ann.waiting.first)
        let saved = ben
        for index in [0, 5, 40, packet.count - 70, packet.count - 1] {
            var changed = packet
            changed[index] ^= 0xFF
            #expect(throws: ExchangeError.self) { try ben.ingest(changed) }
        }
        for data in [Data(), Data(count: 64), Data(repeating: 0xFF, count: 300_000), packet.dropLast(10)] {
            #expect(throws: ExchangeError.self) { try ben.ingest(Data(data)) }
            #expect(throws: ExchangeError.self) { try ben.openBundle(Data(data)) }
        }
        #expect(throws: ExchangeError.unknownDevice) { try ben.ingest(packet, from: UUID()) }
        // The sender cannot read or repeat its own event.
        #expect(throws: ExchangeError.notForThisDevice) { try ann.ingest(packet) }
        #expect(ben == saved)
    }

    @Test func `a trusted iPhone cannot report for me or replace a report`() throws {
        var (ann, ben) = try family()
        let own = ben.report(.safe)
        var record = CheckIn(kind: .lost, place: "", created: start, member: ann.members[1].id, author: ann.me, device: ann.thisDevice, source: .call)
        ann.history.append(record)
        // This app does not send a report about Ben to Ben. Another version of the app can do it.
        #expect(throws: ExchangeError.damaged) { try ann.sendReport(record.id, to: ann.peer) }
        let right = ann.link.peers[0].member
        ann.exchange?.peers[0].member = UUID()
        try ann.sendReport(record.id, to: ann.peer)
        ann.exchange?.peers[0].member = right
        record = CheckIn(kind: .help, place: "", created: start, member: ann.me, author: ann.me, device: ann.thisDevice)
        record.id = own
        ann.history.append(record)
        try ann.sendReport(own, to: ann.peer)
        let history = ben.history
        try ben.receive(from: ann)
        // The report about Ben is refused. The other one gets a new ID and does not replace the report of Ben.
        #expect(Array(ben.history.prefix(1)) == history && ben.history.count == 2)
        #expect(ben.history[1].kind == .help && ben.history[1].id != own && ben.latest(of: ben.me!)?.id == own)
    }

    @Test func `an older status that goes later does not replace the newest one`() throws {
        var (ann, ben) = try family()
        let old = ann.report(.safe, at: start)
        let new = ann.report(.help, at: start.addingTimeInterval(60))
        try ann.sendReport(new, to: ann.peer)
        try ann.sendReport(old, to: ann.peer)
        try ben.receive(from: ann, at: start.addingTimeInterval(120))
        #expect(ben.history.map(\.id) == [new, old] && ben.latest(of: ann.me!)?.id == new)
        #expect(ben.state(of: ann.me!, at: start.addingTimeInterval(180)).kind == .help)
        // There is no relay through another iPhone.
        #expect(throws: ExchangeError.damaged) { try ben.sendReport(new, to: ben.peer) }
    }

    @Test func `no receipt goes out without the user of this iPhone`() throws {
        var (ann, ben) = try family()
        try ann.sendReport(ann.report(.help), to: ann.peer)
        ben.devices[0].owner = nil
        let saved = ben
        #expect(throws: ExchangeError.ownerMissing) { try ben.receive(from: ann) }
        #expect(ben == saved)
    }

    @Test func `the trust ends when another person starts to use this iPhone`() throws {
        var (ann, _) = try family()
        // This status waits. It must not go out later as a status of the new user.
        try ann.sendReport(ann.report(.safe), to: ann.peer)
        let card = DeviceCard(device: ann.peer, keys: ann.link.peers[0].keys, person: "Ben")
        var eve = Member()
        eve.name = "Eve"
        ann.members.append(eve)
        var changed = ann
        changed.setOwner(eve.id)
        changed.removePeers(after: ann)
        #expect(changed.exchange == nil && changed.thisDevice != ann.thisDevice && changed.me == eve.id && changed.valid)
        #expect(changed.devices.first { $0.id == ann.thisDevice }?.owner == ann.me)
        try changed.trust(card, member: ann.members[1].id, knowsMeAs: UUID())
        #expect(changed.link.pending(for: card.device).isEmpty && changed.link.keys != ann.link.keys)
        var empty = ann
        empty.devices[0].owner = nil
        empty.removePeers(after: ann)
        #expect(empty.exchange == nil && empty.valid)
        // The same person with another ID keeps the trust.
        var renamed = ann
        renamed.replaceMember(ann.me!, with: UUID())
        renamed.removePeers(after: ann)
        #expect(renamed.me != ann.me && renamed.link.active.count == 1)
    }

    @Test func `a receipt from codes counts without the events`() throws {
        var (ann, ben) = try family()
        try ann.sendMessage("One", to: ann.peer)
        try ben.receive(from: ann)
        try ben.sendMessage("Two", to: ben.peer)
        _ = try ann.openBundle(ben.bundle(for: ben.peer), receiptOnly: true)
        #expect(ann.link.outgoing.map(\.state) == [.received] && ann.link.messages.count == 1)
    }

    @Test func `another person cannot take my member record`() throws {
        var (ann, ben) = try family()
        let card = ann.link.peers[0]
        let same = DeviceCard(device: card.id, keys: card.keys, person: "Ben")
        #expect(throws: ExchangeError.damaged) { try ann.trust(same, member: ann.me!, knowsMeAs: ben.me!) }
        #expect(throws: ExchangeError.damaged) { try ben.trust(DeviceCard(device: UUID(), keys: DeviceKeys().open, person: "Cid"), member: ben.me!, knowsMeAs: UUID()) }
    }

    @Test func `a date or a text outside the limits is refused`() throws {
        var (ann, ben) = try family()
        ann.report(.safe, at: Date(milliseconds: 9_000_000_000_000_000))
        try ann.sendReport(ann.history[0].id, to: ann.peer)
        let packet = try #require(ann.waiting.first)
        #expect(throws: ExchangeError.damaged) { try ben.ingest(packet) }
        // One character with thousands of bytes.
        let long = "e" + String(repeating: "\u{301}", count: 3000)
        #expect(long.count == 1)
        #expect(throws: ExchangeError.tooMuch) { try ann.sendMessage(long, to: ann.peer) }
        #expect(ben.history.isEmpty)
    }

    @Test func `one iPhone does not disturb the exchange with another one`() throws {
        var (ann, ben) = try family()
        var cid = Household()
        cid.setOwner(cid.members[0].id)
        var member = Member()
        member.name = "Cid"
        ann.members.append(member)
        try trust(&ann, &cid, as: member.id)
        ben.exchange?.peers[0].order = 999_000
        try ben.sendMessage("High", to: ben.peer)
        try ann.receive(from: ben)
        let other = cid.thisDevice
        try ann.sendMessage("Hello", to: other)
        for packet in ann.link.pending(for: other).compactMap(\.bytes) { #expect(try cid.ingest(packet)) }
        #expect(cid.link.messages.map(\.text) == ["Hello"])
    }

    @Test func `limits stop long text and a missing user`() throws {
        var (ann, _) = try family()
        #expect(throws: ExchangeError.tooMuch) { try ann.sendMessage(String(repeating: "x", count: 1001), to: ann.peer) }
        #expect(throws: ExchangeError.tooMuch) { try ann.sendMessage("  ", to: ann.peer) }
        var empty = ann
        empty.devices[0].owner = nil
        #expect(throws: ExchangeError.ownerMissing) { try empty.sendMessage("Hello", to: ann.peer) }
    }

    @Test func `an optional location goes with the status`() throws {
        var (ann, ben) = try family()
        ann.report(.safe)
        ann.members[0].sharesLocation = true
        ann.history[0].location = GeoPoint(latitude: 41.71512, longitude: 44.82712, accuracy: 12, date: start)
        try ann.sendReport(ann.history[0].id, to: ann.peer)
        try ben.receive(from: ann)
        #expect(ben.history[0].location == ann.history[0].location)
        #expect(ann.history[0].text(AppLocale(language: .german, region: "DE")).contains("41.71512, 44.82712"))
    }

    @Test func `codes carry a bundle with missed and repeated frames`() throws {
        var (ann, ben) = try family()
        ann.change { $0.windowNote = String(repeating: "Evening. ", count: 400) }
        try ann.sendPlan(to: ann.peer)
        let data = try ann.bundle(for: ann.peer)
        let writer = try #require(writeCodes(data: data))
        let reader = readCodes()
        var result: Data?
        for index in 0 ..< writer.frames() * 6 where result == nil {
            let frame = try #require(writer.nextFrame())
            if index % 3 == 0 { continue }
            // The camera reads most frames more than once.
            result = reader.read(text: frame)?.data ?? reader.read(text: frame)?.data
        }
        #expect(writer.frames() > 3 && result == data)
        #expect(reader.read(text: "https://example.com") == nil)
        #expect(try ben.openBundle(#require(result)).sender == ann.thisDevice)
        // Showing codes does not prove that anybody read them.
        #expect(ann.link.outgoing.map(\.state) == [.saved])
        var other = plan("Eve")
        try other.prepareExchange()
        #expect(throws: ExchangeError.notForThisDevice) { try other.openBundle(data) }
    }
}

@Suite struct AgreementTests {
    private func send(_ from: inout Household, _ to: inout Household) throws {
        try from.sendPlan(to: from.peer)
        try to.receive(from: from)
        try from.receive(from: to)
    }

    @Test func `a new time from another iPhone does not start as a missed contact`() throws {
        var (ann, ben) = try family()
        // `start` is 08:00 GMT.
        ann.windows = [ContactWindow(hour: 20, zone: "GMT", agreed: start.addingTimeInterval(-9 * 86400))]
        try send(&ann, &ben)
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start.addingTimeInterval(-5 * 86400))
        let other = ann.members[0].id, agreed = ben.windows[0].agreed
        ben.history.append(CheckIn(kind: .safe, place: "", created: start.addingTimeInterval(-10 * 3600), member: other))
        #expect(ben.missedContact(other, at: start) == nil)
        // A change of another value keeps the start of the window.
        ann.change { $0.city = "Another city" }
        try send(&ann, &ben)
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        #expect(ben.windows[0].agreed == agreed)
        ann.change { $0.windows[0].hour = 6 }
        try send(&ann, &ben)
        let old = ben
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        ben.updateExpectations(from: old, at: start)
        #expect(ben.windows[0].hour == 6 && ben.missedContact(other, at: start) == nil)
        // The first missed contact is the one of the next day.
        #expect(ben.missedContact(other, at: start.addingTimeInterval(86400)) != nil)
    }

    @Test func `a new iPhone takes the plan and keeps its own values`() throws {
        var (ann, ben) = try family()
        let own = ben.report(.safe)
        ann.members[0].sharesLocation = true
        ben.members[0].sharesLocation = true
        ann.inventory.target = 9
        try send(&ann, &ben)
        #expect(ben.members.count == 1 && ben.openOffers.count == 1)
        let offer = try #require(ben.openOffers.first)
        #expect(ben.relation(to: offer.agreement) == .newer && offer.agreement.members.allSatisfy { !$0.sharesLocation })
        try ben.resolve(offer, taking: Set(PlanPart.allCases), at: start)
        #expect(ben.members.map(\.name) == ["Ann", "Ben"] && ben.me == ann.members[1].id && ben.points == ann.points)
        #expect(ben.history.first { $0.id == own }?.member == ben.me)
        #expect(ben.revision.id == ann.revision.id && ben.openOffers.isEmpty && ben.valid)
        #expect(ben.members.map(\.sharesLocation) == [false, true] && ben.inventory.target != 9)
        #expect(ann.link.outgoing.last?.state == .received)
        // A saved offer cannot be used again.
        #expect(throws: ExchangeError.planReplaced) { try ben.resolve(offer, taking: Set(PlanPart.allCases)) }
        // The user of the other iPhone can need the same plan again.
        try ann.sendPlan(to: ann.peer)
        #expect(ann.link.outgoing.last?.state == .saved)
    }

    /// Both iPhones have the same plan.
    private func shared() throws -> (ann: Household, ben: Household) {
        var (ann, ben) = try family()
        try send(&ann, &ben)
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        return (ann, ben)
    }

    @Test func `an older plan and a repeated plan ask nothing`() throws {
        var (ann, ben) = try shared()
        ben.change { $0.city = "New" }
        try send(&ann, &ben)
        #expect(ben.openOffers.isEmpty && ben.city == "New")
        try send(&ben, &ann)
        #expect(ann.city == "Test" && ann.openOffers.map { ann.relation(to: $0.agreement) } == [.newer])
        try ann.resolve(#require(ann.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        #expect(ann.city == "New" && ann.revision.id == ben.revision.id)
    }

    @Test func `a conflict stays visible until the user selects each part`() throws {
        var (ann, ben) = try shared()
        ann.change { $0.city = "North" }
        ben.change { $0.points.append(MeetingPoint(name: "School", latitude: 41.8, longitude: 44.9, updated: start)) }
        try send(&ann, &ben)
        let offer = try #require(ben.openOffers.first)
        #expect(ben.relation(to: offer.agreement) == .conflict && ben.city == "Test" && ben.points.count == 2)
        try ben.resolve(offer, taking: [.people], at: start)
        #expect(ben.city == "North" && ben.points.count == 2 && ben.openOffers.isEmpty)
        // The decision reaches the other iPhone as a newer plan, not as another conflict.
        try send(&ben, &ann)
        let answer = try #require(ann.openOffers.first)
        #expect(ann.relation(to: answer.agreement) == .newer)
        try ann.resolve(answer, taking: Set(PlanPart.allCases), at: start)
        #expect(Agreement(ann).matches(Agreement(ben)) && ann.revision.id == ben.revision.id)
    }

    @Test func `the same change on both iPhones needs no question`() throws {
        var (ann, ben) = try shared()
        ann.change { $0.city = "North" }
        ben.change { $0.city = "North" }
        ann.confirm(ann.me!, source: .device)
        #expect(ann.revision.id != ben.revision.id)
        try ann.sendPlan(to: ann.peer)
        try ben.sendPlan(to: ben.peer)
        let (first, second) = (ann, ben)
        try ann.receive(from: second)
        try ben.receive(from: first)
        #expect(ann.revision.id == ben.revision.id && ann.openOffers.isEmpty && ben.openOffers.isEmpty)
        #expect(ann.confirmation(of: ann.me!)?.revision == ann.revision.id)
    }

    @Test func `a plan without me cannot replace the people`() throws {
        var (ann, ben) = try shared()
        let removed = ben.me!
        ann.members.append({ var value = Member(); value.name = "Cid"; return value }())
        ann.change { $0.members.removeAll { $0.id == removed } }
        try send(&ann, &ben)
        let offer = try #require(ben.openOffers.first)
        #expect(!ben.canTakePeople(from: offer))
        #expect(throws: ExchangeError.planWithoutMe) { try ben.resolve(offer, taking: Set(PlanPart.allCases)) }
    }
}

// MARK: Live connection

@MainActor private func open(_ plan: Household) async throws -> Session {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
    try vault.write(plan)
    let session = Session()
    await session.unlock(english) { _ in vault }
    return session
}

@MainActor private func wait(_ seconds: Double = 20, until done: () -> Bool) async throws {
    let end = ContinuousClock.now + .seconds(seconds)
    while !done(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
    #expect(done())
}

/// Two Bluetooth connections without a radio. Each piece has 20 bytes and the queue of the system is often full.
@MainActor final class TestCarrier: Carrier {
    let kind = CarrierKind.bluetooth
    var onState: (CarrierState) -> Void = { _ in }
    var onFound: (NearbyDevice) -> Void = { _ in }
    var onAccept: (any PacketLink) -> Void = { _ in }
    weak var other: TestCarrier?
    var links: [AnswerLink] = []
    /// The pieces that pass before the connection breaks.
    var budget = Int.max
    /// The bytes that a person near the two iPhones can record.
    var traffic = Data()
    /// The pieces from the side that was called.
    var answered = 0

    func start() {
        onState(.searching)
        onFound(NearbyDevice(id: "test") { [weak self] in
            guard let self, let other = self.other else { throw LinkError.closed }
            let (here, there) = self.pair()
            other.onAccept(there)
            return here
        })
    }

    func stop() { links.forEach { $0.close() } }

    private func pair() -> (AnswerLink, AnswerLink) {
        var ends: [AnswerLink] = []
        var count = 0
        func end(_ target: Int) -> AnswerLink {
            AnswerLink { [weak self] piece in
                guard let self, self.budget > 0 else { ends.forEach { $0.close() }; return nil }
                count += 1
                if count % 7 == 0 {
                    Task { @MainActor in ends[1 - target].ready() }
                    return false
                }
                self.budget -= 1
                self.traffic += piece
                // The empty packet only ends the connection.
                if target == 0, piece != Data(count: 4) { self.answered += 1 }
                return ends[target].receive(piece) ? true : nil
            } size: { 20 }
        }
        ends = [end(1), end(0)]
        links += ends
        return (ends[0], ends[1])
    }
}

/// One end of a connection that passes whole packets at once.
@MainActor private final class DirectLink: PacketLink {
    private let stream = PacketStream()
    private var other: DirectLink?
    /// Runs when a packet is here and nobody has read it.
    var arrived: () -> Void = {}
    var packets: AsyncStream<Data> { stream.packets }

    static func pair() -> (DirectLink, DirectLink) {
        let (here, there) = (DirectLink(), DirectLink())
        here.other = there
        there.other = here
        return (here, there)
    }

    func send(_ packet: Data) async throws {
        guard let other, other.stream.add(FrameBuffer.frame(packet)) else { throw LinkError.closed }
        other.arrived()
    }

    func close() {
        stream.finish()
        other?.stream.finish()
        other = nil
    }
}

@Suite(.serialized) @MainActor struct NearbyTests {
    private func check(_ first: Session, _ second: Session, _ a: Nearby, _ b: Nearby) async throws {
        a.start()
        b.start()
        try await wait { first.household?.link.outgoing.allSatisfy { $0.state == .received } == true && second.household?.link.messages.count == 2 }
        #expect(second.household?.history.map(\.kind) == [.safe] && second.household?.openOffers.count == 1)
        let peer = try #require(second.household?.peer)
        try second.exchange { try $0.sendMessage("Answer", to: peer) }
        b.flush()
        try await wait { first.household?.link.messages.count == 3 && second.household?.link.outgoing.last?.state == .received }
        #expect(a.peers.values.map(\.self) == [.connected] && b.peers.values.map(\.self) == [.connected])
        #expect(UIApplication.shared.isIdleTimerDisabled)
        a.stop()
        b.stop()
        #expect(!a.running && a.peers.isEmpty && !UIApplication.shared.isIdleTimerDisabled)
    }

    private func sessions() async throws -> (Session, Session) {
        var (ann, ben) = try family(at: .now)
        try ann.sendReport(ann.report(.safe, at: .now), to: ann.peer)
        try ann.sendPlan(to: ann.peer)
        try ann.sendMessage("Synthetic text", to: ann.peer)
        try ben.sendMessage("Hello", to: ben.peer)
        return try await (open(ann), open(ben))
    }

    @Test func `two iPhones exchange events in small radio pieces`() async throws {
        let (first, second) = try await sessions()
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        right.other = left
        try await check(first, second, Nearby(session: first) { [left] }, Nearby(session: second) { [right] })
        for value in ["Synthetic text", "Test", "LUE1"] { #expect(left.traffic.range(of: Data(value.utf8)) == nil) }
        #expect(left.traffic.count > 1000)
    }

    @Test func `a broken connection continues without a loss or a copy`() async throws {
        let (first, second) = try await sessions()
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        left.budget = 60
        let (a, b) = (Nearby(session: first) { [left] }, Nearby(session: second) { [right] })
        a.start()
        b.start()
        try await wait { left.budget == 0 && a.peers.values.first == .notFound }
        #expect(first.household?.link.outgoing.contains { $0.state != .received } == true)
        left.budget = .max
        try await wait { first.household?.link.outgoing.allSatisfy { $0.state == .received } == true }
        #expect(second.household?.history.count == 1 && second.household?.link.messages.count == 2)
        a.stop()
        b.stop()
    }

    @Test func `an unknown iPhone gets no answer and unsent data is marked`() async throws {
        let (first, _) = try await sessions()
        let (_, stranger) = try await sessions()
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        let (a, b) = (Nearby(session: first, patience: .milliseconds(300)) { [left] }, Nearby(session: stranger) { [right] })
        a.start()
        b.start()
        try await wait { a.peers.values.first == .notFound }
        #expect(first.household?.link.outgoing.allSatisfy { $0.state == .failed } == true)
        #expect(stranger.household?.history.isEmpty == true && b.peers.values.first == .searching)
        a.stop()
        b.stop()
    }

    @Test func `two iPhones exchange events over the local network`() async throws {
        let (first, second) = try await sessions()
        try await check(first, second, Nearby(session: first) { [WiFiCarrier()] }, Nearby(session: second) { [WiFiCarrier()] })
    }

    @Test func `a stranger who knows my key gets no answer`() async throws {
        let (first, _) = try await sessions()
        let (other, _) = try await sessions()
        // The stranger trusts the correct key of Ann, but Ann does not trust the stranger.
        var plan = try #require(other.household)
        let ann = try #require(first.household)
        let member = plan.members[1].id
        plan.removePeer(plan.peer)
        try plan.trust(DeviceCard(device: ann.thisDevice, keys: ann.link.keys.open, person: "Ann"), member: member, knowsMeAs: ann.me!)
        let stranger = try await open(plan)
        let (left, right) = (TestCarrier(), TestCarrier())
        right.other = left
        let (a, b) = (Nearby(session: first) { [left] }, Nearby(session: stranger, patience: .milliseconds(500)) { [right] })
        a.start()
        b.start()
        try await wait { b.peers.values.contains(.notFound) }
        #expect(right.traffic.count > 0 && right.answered == 0)
        #expect(a.peers.values.first == .searching && stranger.household?.link.peers.allSatisfy { $0.lastContact == nil } == true)
        a.stop()
        b.stop()
    }

    @Test func `the second trusted iPhone is found when the first one is absent`() async throws {
        let (first, second) = try await sessions()
        var plan = try #require(second.household)
        let absent = DeviceCard(device: UUID(), keys: DeviceKeys().open, person: "Cid")
        try plan.trust(absent, member: UUID(), knowsMeAs: UUID())
        let ann = plan.peer
        plan.exchange?.peers.reverse()
        #expect(plan.peer == absent.device)
        let caller = try await open(plan)
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        let (a, b) = (Nearby(session: caller) { [left] }, Nearby(session: first) { [right] })
        a.start()
        b.start()
        try await wait { a.peers[ann] == .connected }
        #expect(a.peers[absent.device] == .searching)
        a.stop()
        b.stop()
    }

    @Test(arguments: [false, true]) func `a packet that arrives just before Stop does not connect again`(restart: Bool) async throws {
        let (first, second) = try await sessions()
        let (left, right) = (TestCarrier(), TestCarrier())
        let (a, b) = (Nearby(session: first) { [left] }, Nearby(session: second) { [right] })
        a.start()
        b.start()
        let (here, there) = DirectLink.pair()
        left.onFound(NearbyDevice(id: "direct") { right.onAccept(there); return here })
        try await wait { [first, second].allSatisfy { $0.household?.link.outgoing.allSatisfy { $0.state == .received } == true } }
        #expect(b.peers.values.first == .connected)
        var stopped = false
        there.arrived = {
            guard !stopped else { return }
            stopped = true
            b.stop()
            if restart { b.start() }
        }
        let peer = try #require(first.household?.peer)
        try first.exchange { try $0.sendMessage("Late", to: peer) }
        a.flush()
        try await wait { stopped }
        try await Task.sleep(for: .milliseconds(100))
        // A peer in this list holds off Auto-Lock.
        #expect(b.peers.values.map(\.self) == (restart ? [.searching] : []))
        #expect(second.household?.link.messages.contains { $0.text == "Late" } == false)
        a.stop()
        b.stop()
    }

    @Test func `a lock stops a running exchange`() async throws {
        let (first, second) = try await sessions()
        let (left, right) = (TestCarrier(), TestCarrier())
        left.other = right
        let (a, b) = (Nearby(session: first) { [left] }, Nearby(session: second) { [right] })
        a.start()
        b.start()
        try await wait { a.peers.values.first == .connected && first.household?.link.outgoing.allSatisfy { $0.state == .received } == true }
        first.lock()
        let peer = try #require(second.household?.peer)
        try second.exchange { try $0.sendMessage("After the lock", to: peer) }
        b.flush()
        try await wait { b.peers.values.first == .notFound }
        #expect(second.household?.link.outgoing.last?.state != .received && first.household == nil)
        a.stop()
        b.stop()
    }

    @Test func `a lock removes the prepared copy before the plan closes`() async throws {
        let (first, _) = try await sessions()
        let peer = try #require(first.household?.peer)
        #expect(first.update { $0.changeRecovery { $0.code = RecoveryCode() } })
        let nearby = Nearby(session: first) { [] }
        try await nearby.copies.prepare(for: peer, documents: false, app: AppLocale(language: .english, region: "US"))
        nearby.stop()
        #expect(nearby.copies.states[peer] == .waiting)
        nearby.stop(forLock: true)
        #expect(nearby.copies.states.isEmpty && nearby.copies.offer(for: peer) == nil && first.household != nil)
    }

    @Test func `a fast sender waits and loses no packet`() async throws {
        let stream = PacketStream(), packet = Data(count: 100_000)
        var isReady = false
        for _ in 0 ..< 12 { #expect(stream.add(FrameBuffer.frame(packet))) }
        stream.whenReady { isReady = true }
        #expect(!isReady)
        var packets = stream.packets.makeAsyncIterator()
        for _ in 0 ..< 12 { #expect(await packets.next(isolation: #isolation) == packet) }
        #expect(isReady)
        // The reader can wait first, and the end arrives after the last packet.
        let reader = Task { var packets = stream.packets.makeAsyncIterator(); return await packets.next(isolation: #isolation) }
        try await Task.sleep(for: .milliseconds(20))
        #expect(stream.add(FrameBuffer.frame(Data([1]))) && stream.add(FrameBuffer.frame(Data([2]))))
        stream.finish()
        #expect(await reader.value == Data([1]))
        #expect(await packets.next(isolation: #isolation) == Data([2]))
        #expect(await packets.next(isolation: #isolation) == nil)
        // Bluetooth cannot wait, so too much data ends the connection.
        let flooded = PacketStream()
        #expect((0 ..< 60).contains { _ in !flooded.add(FrameBuffer.frame(packet)) })
    }

    @Test func `a stopped reader does not wait for a packet`() async throws {
        let stream = PacketStream()
        let reader = Task { var packets = stream.packets.makeAsyncIterator(); return await packets.next(isolation: #isolation) }
        try await Task.sleep(for: .milliseconds(20))
        reader.cancel()
        #expect(await reader.value == nil)
    }

    @Test func `a locked plan stops the exchange`() async throws {
        let (first, second) = try await sessions()
        let packet = try #require(second.household?.waiting.first)
        let peer = try #require(first.household?.peer)
        first.lock()
        #expect(throws: ExchangeError.notSaved) { try first.ingest(packet, from: peer) }
        let nearby = Nearby(session: first) { [] }
        nearby.start()
        #expect(!nearby.running)
    }
}
