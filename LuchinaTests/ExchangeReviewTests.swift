import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing
import UIKit

private let app = AppLocale(language: .english, region: "001")
private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func connect(_ host: inout Household, _ guest: inout Household, as member: UUID) throws {
    try host.prepareExchange()
    let invitation = try Invitation(from: host, guest: member, app: app, at: start)
    try guest.trust(invitation.card, member: invitation.host, knowsMeAs: invitation.guest, at: start)
    let answer = try InvitationAnswer(to: invitation, from: guest, app: app)
    try host.trust(answer.card, member: invitation.guest, knowsMeAs: invitation.host, at: start)
}

private func pair() throws -> (ann: Household, ben: Household) {
    var ann = Household()
    ann.members[0].name = "Ann"
    var member = Member()
    member.name = "Ben"
    ann.members.append(member)
    var ben = Household()
    try connect(&ann, &ben, as: member.id)
    return (ann, ben)
}

private extension Household {
    var peerID: UUID { exchange!.peers[0].id }
    var packets: [Data] { exchange!.pending(for: peerID).compactMap(\.bytes) }

    @discardableResult mutating func add(_ kind: StatusKind, about member: UUID? = nil, source: ReportSource = .device) -> UUID {
        history.append(CheckIn(kind: kind, place: "", created: start, member: member ?? me, author: me, device: thisDevice, source: source))
        return history.last!.id
    }
}

@MainActor private func open(_ plan: Household) async throws -> Session {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
    try vault.write(plan)
    let session = Session()
    await session.unlock(app) { _ in vault }
    return session
}

/// A connection from a stranger who sends nothing.
@MainActor private final class SilentLink: PacketLink {
    let packets: AsyncStream<Data>
    private let output: AsyncStream<Data>.Continuation
    var closed = false

    init() { (packets, output) = AsyncStream.makeStream() }

    func send(_: Data) async throws {}

    func close() {
        closed = true
        output.finish()
    }
}

@MainActor private final class SilentCarrier: Carrier {
    let kind = CarrierKind.wifi
    var onState: (CarrierState) -> Void = { _ in }
    var onFound: (NearbyDevice) -> Void = { _ in }
    var onAccept: (any PacketLink) -> Void = { _ in }
    func start() {}
    func stop() {}
}

@Suite(.serialized) struct ExchangeReviewTests {
    @Test func `a long message history does not stop new messages`() throws {
        var (ann, ben) = try pair()
        ben.exchange?.messages = (0 ..< Exchange.itemLimit).map {
            FamilyMessage(id: UUID(), peer: ann.thisDevice, text: "Old", created: start, received: start, order: UInt64($0) + 1, counter: UInt64($0) + 1)
        }
        try ann.sendMessage("New", to: ann.peerID)
        let packet = try #require(ann.packets.first)
        #expect(throws: Never.self) { try ben.ingest(packet, at: start) }
        #expect(ben.exchange?.messages.last?.text == "New" && ben.exchange?.messages.count == Exchange.itemLimit)
        // A repeated delivery gets a receipt and does not bring the message back.
        ben.exchange?.messages = []
        #expect(try ben.ingest(packet, at: start) && ben.exchange?.messages.isEmpty == true)
        _ = try ann.ingest(#require(ben.exchange).receipt(for: ben.peerID))
        #expect(ann.exchange?.outgoing.map(\.state) == [.received])
    }

    @Test func `a long report history keeps the last status of each member`() throws {
        var (ann, ben) = try pair()
        let peer = ann.thisDevice
        let (cid, dan) = (Member(), Member())
        ben.members += [cid, dan]
        func report(_ kind: StatusKind, _ member: UUID, order: UInt64? = nil) -> CheckIn {
            var value = CheckIn(kind: kind, place: "", created: start, member: member, author: ann.me, device: peer, source: order == nil ? .call : .exchange, received: start)
            value.order = order
            return value
        }
        let own = ben.add(.safe)
        let help = report(.help, cid.id)
        let kept = [help, report(.lost, cid.id), report(.arrived, dan.id)]
        let old = (1 ... Exchange.itemLimit).map { report(.moving, ann.me!, order: UInt64($0)) }
        ben.history += kept + old
        let later = ben.add(.help)
        for _ in old { ann.add(.safe) }
        let id = ann.add(.help)
        try ann.sendReport(id, to: ann.peerID)
        let packet = try #require(ann.packets.first)
        #expect(try ben.ingest(packet, at: start))
        #expect(ben.history.count { $0.device == peer } == Exchange.itemLimit)
        #expect(ben.latest(of: ann.me!)?.id == id && ben.latest(of: dan.id)?.id == kept[2].id)
        #expect(ben.state(of: cid.id, at: start).kind == .lost && ben.state(of: cid.id, at: start).help?.id == help.id)
        #expect(!ben.history.contains { $0.id == old[0].id } && ben.valid)
        let saved = ben.history
        #expect(try ben.ingest(packet, at: start) && ben.history == saved)
        // My own reports stay and keep their order for the other iPhone, also if an older one goes later.
        let last = ben.add(.arrived)
        for item in [last, later, own] { try ben.sendReport(item, to: ben.peerID) }
        for packet in ben.packets { _ = try ann.ingest(packet, at: start) }
        #expect(ann.latest(of: ann.members[1].id)?.id == last)
        // `last`, `later` and `own` arrived in this sequence. A report of another person can lie between them, so the numbers can have gaps.
        let orders = ann.history.suffix(3).compactMap(\.order)
        #expect(orders.count == 3 && orders[0] > orders[1] && orders[1] > orders[2])
    }

    @Test func `a plan from another iPhone keeps who uses my supplies`() throws {
        var (ann, ben) = try pair()
        // Ben lives in another place, as the member form explains.
        ann.members[1].sharesSupplies = false
        #expect(Agreement(ann).members.allSatisfy { $0.sharesSupplies })
        try ann.sendPlan(to: ann.peerID)
        _ = try ben.ingest(#require(ann.packets.first), at: start)
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        // A new person counts until Ben changes it.
        #expect(ben.consumers == Set(ben.members.map(\.id)) && ben.members.count == 2)
        let index = try #require(ben.members.firstIndex { $0.id == ann.me })
        ben.members[index].sharesSupplies = false
        #expect(Agreement(ben).matches(Agreement(ann)))
        let old = ann
        ann.city = "New"
        ann.updateRevision(from: old, at: start)
        try ann.sendPlan(to: ann.peerID)
        for packet in ann.packets { _ = try ben.ingest(packet, at: start) }
        try ben.resolve(#require(ben.openOffers.first), taking: Set(PlanPart.allCases), at: start)
        #expect(ben.city == "New" && ben.consumers == [ben.me!])
    }

    @Test func `my supplies always have a person`() throws {
        var (ann, ben) = try pair()
        ann.members[0].sharesSupplies = false
        let left = ann.members[1].id
        var other = Agreement(ann)
        ben.members = [ann.members[0], Member()]
        other = { var plan = ann; plan.members.removeAll { $0.id == left }; plan.city = "New"; return Agreement(plan) }()
        ben.setOwner(ann.me!)
        let offer = PlanOffer(peer: ben.peerID, counter: 1, received: start, agreement: other)
        ben.exchange?.offers = [offer]
        try ben.resolve(offer, taking: [.people], at: start)
        #expect(ben.consumers == [ben.me!] && ben.valid)
    }

    @Test func `a new trust does not send what waited before the removal`() throws {
        var (ann, ben) = try pair()
        try ann.sendMessage("Before the removal", to: ann.peerID)
        ann.removePeer(ann.peerID)
        let member = ann.members[1].id
        try connect(&ann, &ben, as: member)
        try ann.sendMessage("After the new trust", to: ann.peerID)
        for packet in ann.packets { #expect(try ben.ingest(packet, at: start)) }
        #expect(ben.exchange?.messages.map(\.text) == ["After the new trust"])
        // The sequence has no gap, so later events are not refused.
        #expect(ben.exchange?.peers[0].received == Received(upTo: 2, beyond: []))
        _ = try ann.ingest(#require(ben.exchange).receipt(for: ben.peerID))
        #expect(ann.exchange?.outgoing.map(\.state) == [.failed, .received] && ann.packets.isEmpty)
    }

    @Test func `a status can go again after a new trust`() throws {
        var (ann, ben) = try pair()
        let id = ann.add(.safe)
        try ann.sendReport(id, to: ann.peerID)
        ann.removePeer(ann.peerID)
        let member = ann.members[1].id
        try connect(&ann, &ben, as: member)
        try ann.sendReport(id, to: ann.peerID)
        for packet in ann.packets { #expect(try ben.ingest(packet, at: start)) }
        #expect(ben.history.map(\.id) == [id])
    }

    @Test func `a report that the other iPhone drops is not received`() throws {
        var (ann, ben) = try pair()
        let id = ann.add(.help, about: ann.members[1].id, source: .call)
        #expect(throws: ExchangeError.damaged) { try ann.sendReport(id, to: ann.peerID) }
        for packet in ann.packets { _ = try? ben.ingest(packet, at: start) }
        _ = try ann.ingest(#require(ben.exchange).receipt(for: ben.peerID))
        #expect(ben.history.isEmpty)
        #expect(ann.exchange?.deliveries(of: id).contains { $0.state == .received } == false)
    }

    @Test func `a trusted iPhone cannot sign as another trusted iPhone`() throws {
        var (ann, ben) = try pair()
        var cid = Household()
        let member = Member()
        ann.members.append(member)
        try connect(&ann, &cid, as: member.id)
        let event = Event(id: UUID().data, sender: ben.thisDevice.data, recipient: ann.thisDevice.data, kind: .message,
                          counter: 1, order: 1, createdMs: start.milliseconds, body: Data(#"{"text":"x"}"#.utf8))
        let forged = try #require(cid.exchange).keys.sign(#require(encodeEvent(event: event)))
        #expect(throws: ExchangeError.wrongSignature) { try ann.ingest(forged) }
        try ann.sendMessage("For Ben", to: ben.thisDevice)
        let receipt = Receipt(sender: ben.thisDevice.data, recipient: ann.thisDevice.data, received: Received(upTo: 1, beyond: []))
        let false1 = try #require(cid.exchange).keys.sign(#require(encodeReceipt(receipt: receipt)))
        #expect(throws: ExchangeError.wrongSignature) { try ann.ingest(false1) }
        #expect(ann.exchange?.outgoing.last?.state == .saved)
    }

    @Test func `a new owner does not send an old status of the earlier owner as their own`() throws {
        var (ann, _) = try pair()
        var old = CheckIn(kind: .help, place: "", created: start, source: .earlier)
        old.device = ann.thisDevice
        ann.history.append(old)
        let before = ann
        ann.setOwner(ann.members[1].id)
        ann.removePeers(after: before)
        #expect(!ann.myUpdates.contains { $0.id == old.id } && ann.latest(of: before.me!)?.id == old.id)
    }

    @Test func `an old packet does not reach the new owner`() throws {
        var (ann, ben) = try pair()
        try ben.sendMessage("For Ann", to: ben.peerID)
        let packet = try #require(ben.packets.first)
        let before = ann
        ann.setOwner(ann.members[1].id)
        ann.removePeers(after: before)
        #expect(throws: ExchangeError.self) { try ann.ingest(packet) }
        try ann.prepareExchange()
        #expect(throws: ExchangeError.notForThisDevice) { try ann.ingest(packet) }
        #expect(ann.exchange?.messages.isEmpty == true)
    }

    @Test func `many small packets from a stranger do not block the app`() throws {
        let one = FrameBuffer.frame(Data([1]))
        var bytes = Data()
        for _ in 0 ..< 13107 { bytes += one }
        var buffer = FrameBuffer()
        var count = 0
        // The processor time of this thread does not include the wait on a busy Mac.
        let begin = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        count = try buffer.add(bytes).count
        let time = Duration.nanoseconds(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - begin)
        #expect(count == 13107)
        #expect(time < .milliseconds(100))
    }

    @Test @MainActor func `an almost full plan refuses data and still saves my change`() async throws {
        var (ann, ben) = try pair()
        ben.windowNote = String(repeating: "x", count: 14 * 1024 * 1024 + 500_000)
        try ann.sendMessage("Hello", to: ann.peerID)
        let packet = try #require(ann.packets.first)
        let session = try await open(ben)
        #expect(throws: ExchangeError.notSaved) { try session.ingest(packet, from: ann.thisDevice) }
        #expect(session.household == ben)
        #expect(session.household?.exchange?.peers[0].received.upTo == 0)
        #expect(session.update { $0.city = "Mine" })
    }

    @Test @MainActor func `a search that finds nobody lets the iPhone lock itself`() async throws {
        let (ann, _) = try pair()
        let session = try await open(ann)
        let nearby = Nearby(session: session, patience: .milliseconds(100)) { [] }
        nearby.start()
        #expect(UIApplication.shared.isIdleTimerDisabled)
        try await Task.sleep(for: .milliseconds(600))
        #expect(nearby.peers.values.first == .notFound)
        #expect(!UIApplication.shared.isIdleTimerDisabled)
        nearby.stop()
    }

    @Test func `codes name the data that was not accepted`() throws {
        var (ann, ben) = try pair()
        try ann.sendReport(ann.add(.safe), to: ann.peerID)
        ann.history[0] = CheckIn(kind: .safe, place: "", created: Date(milliseconds: 9_000_000_000_000_000), member: ann.me, author: ann.me, device: ann.thisDevice)
        try ann.sendReport(ann.history[0].id, to: ann.peerID)
        try ann.sendMessage("Hello", to: ann.peerID)
        let result = try ben.openBundle(ann.bundle(for: ann.peerID), at: start)
        #expect(result.refused == [.status] && ben.history.count == 1 && ben.exchange?.messages.count == 1)
        #expect(try ben.openBundle(ann.bundle(for: ann.peerID), receiptOnly: true, at: start).refused.isEmpty)
    }

    @Test @MainActor func `a stranger cannot open many connections`() async throws {
        let (ann, _) = try pair()
        let carrier = SilentCarrier()
        let nearby = try await Nearby(session: open(ann)) { [carrier] }
        nearby.start()
        let links = (0 ..< 20).map { _ in SilentLink() }
        links.forEach { carrier.onAccept($0) }
        try await Task.sleep(for: .milliseconds(200))
        // The newest ones stay, so silent connections do not keep a trusted iPhone out.
        #expect(links.map { $0.closed } == Array(repeating: true, count: 12) + Array(repeating: false, count: 8))
        nearby.stop()
        try await Task.sleep(for: .milliseconds(200))
        #expect(links.allSatisfy { $0.closed })
    }

    @Test @MainActor func `an iPhone removed during a connection gets nothing`() async throws {
        var (ann, _) = try pair()
        try ann.sendMessage("Waiting", to: ann.peerID)
        let session = try await open(ann)
        let peer = ann.peerID
        #expect(session.update { $0.removePeer(peer) })
        #expect(throws: ExchangeError.removedDevice) { try session.household?.exchange?.receipt(for: peer) }
        let nearby = Nearby(session: session) { [] }
        nearby.start()
        #expect(!nearby.running)
    }
}
