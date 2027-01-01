import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let start = Date(timeIntervalSince1970: 1_800_000_000)
private let hour: TimeInterval = 3600

/// Ann, Cid and Ben trust each other. Cid carries, and Ann never meets Ben again.
private struct Trio {
    var ann = Self.plan("Ann")
    var cid = Self.plan("Cid")
    var ben = Self.plan("Ben")

    private static func plan(_ name: String) -> Household {
        var plan = Household()
        plan.members[0].name = name
        plan.setOwner(plan.members[0].id)
        return plan
    }

    private static func trust(_ first: inout Household, _ second: inout Household) throws {
        func add(_ other: Household, to plan: inout Household) throws -> UUID {
            var member = Member()
            member.name = other.members[0].name
            plan.members.append(member)
            return member.id
        }
        let (there, here) = try (add(second, to: &first), add(first, to: &second))
        try first.prepareExchange()
        try second.prepareExchange()
        try first.trust(DeviceCard(device: second.thisDevice, keys: second.exchange!.keys.open, person: second.members[0].name), member: there, knowsMeAs: here, at: start)
        try second.trust(DeviceCard(device: first.thisDevice, keys: first.exchange!.keys.open, person: first.members[0].name), member: here, knowsMeAs: there, at: start)
    }

    init() throws {
        try Self.trust(&ann, &cid)
        try Self.trust(&cid, &ben)
        try Self.trust(&ann, &ben)
        cid.setCarrying(true)
    }
}

/// One connection. Each side names its envelopes, then all answers go back and forth.
private func meet(_ first: inout Household, _ second: inout Household, at date: Date = start, change: (RelayMessage) -> RelayMessage? = { $0 }) {
    func opening(_ plan: Household, _ peer: UUID) -> [RelayMessage] {
        [.live(ids: plan.exchange!.liveEnvelopes(at: peer, at: date)), .offer(tags: plan.exchange!.envelopeTags(for: peer, at: date))]
    }
    var queue = opening(first, second.thisDevice).map { (true, $0) } + opening(second, first.thisDevice).map { (false, $0) }
    var count = 0
    while !queue.isEmpty, count < 100 {
        count += 1
        let (toSecond, original) = queue.removeFirst()
        guard let message = change(original), let packet = encodeRelay(message: message) else { continue }
        let answers = toSecond ? try? second.answerRelay(packet, from: first.thisDevice, at: date) : try? first.answerRelay(packet, from: second.thisDevice, at: date)
        queue += (answers ?? []).map { (!toSecond, $0) }
    }
    #expect(count < 100)
}

private extension Household {
    var given: [GivenEnvelope] { exchange?.relay?.given ?? [] }
    var carried: [CarriedEnvelope] { exchange?.relay?.carried ?? [] }
    var texts: [String] { exchange?.messages.filter { $0.received != nil }.map(\.text) ?? [] }
}

@Suite struct RelayTests {
    @Test func `a message and its receipt go through a third iPhone`() throws {
        var trio = try Trio()
        let ben = trio.ben.thisDevice
        try trio.ann.sendMessage("Synthetic secret", to: ben, at: start)
        trio.ann.history.append(CheckIn(kind: .safe, place: "Gate", created: start, member: trio.ann.me, author: trio.ann.me, device: trio.ann.thisDevice))
        try trio.ann.sendReport(trio.ann.history[0].id, to: ben, at: start)
        try trio.ann.give(to: ben, through: trio.cid.thisDevice, at: start)
        #expect(trio.ann.given.map(\.accepted) == [nil] && trio.ann.given[0].events.count == 2)

        meet(&trio.ann, &trio.cid)
        #expect(trio.ann.given[0].accepted == start && trio.ann.given[0].envelope == nil)
        #expect(trio.ann.exchange?.outgoing.allSatisfy { $0.state == .saved } == true)
        // The carrier stores only sealed bytes. No text, name, sender ID or recipient ID is readable.
        let envelope = try #require(trio.cid.carried.first).envelope
        let visible = try #require(encodeRelay(message: .deliver(envelope: envelope)))
        for value in [Data("Synthetic".utf8), Data("Gate".utf8), Data("LUE1".utf8), trio.ann.thisDevice.data, ben.data, trio.ann.exchange!.outgoing[0].id.data] {
            #expect(visible.range(of: value) == nil)
        }
        #expect(envelope.sealed.count == 2048 + 32 + 16 || envelope.sealed.count == 1024 + 32 + 16)

        meet(&trio.cid, &trio.ben, at: start.addingTimeInterval(hour))
        #expect(trio.ben.texts == ["Synthetic secret"] && trio.ben.history.map(\.place) == ["Gate"])
        #expect(trio.ben.history[0].device == trio.ann.thisDevice && trio.cid.history.isEmpty && trio.cid.texts.isEmpty)
        #expect(trio.cid.carried.first { $0.origin == trio.ann.thisDevice }?.envelope.sealed.isEmpty == true)
        #expect(trio.ann.exchange?.outgoing.allSatisfy { $0.state == .saved } == true)

        // The receipt of Ben waits at Ben until he meets the carrier again.
        meet(&trio.ben, &trio.cid, at: start.addingTimeInterval(2 * hour))
        meet(&trio.cid, &trio.ann, at: start.addingTimeInterval(3 * hour))
        #expect(trio.ann.exchange?.outgoing.allSatisfy { $0.state == .received } == true)
        // The message is received, so no text about the carrier or its time stays.
        #expect(trio.ann.given.isEmpty && trio.ann.exchange.flatMap { value in value.envelope(with: value.outgoing[0].id) } == nil)
        for plan in [trio.ann, trio.cid, trio.ben] {
            #expect(plan.valid)
            #expect(try JSONDecoder().decode(PlanSnapshot.self, from: JSONEncoder().encode(PlanSnapshot(plan: plan))).plan == plan)
        }
    }

    @Test func `a withdrawn consent replaces the envelope at the carrier`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        trio.ann.members[0].sharesLocation = true
        var status = CheckIn(kind: .help, place: "Gate", created: start, member: trio.ann.me, author: trio.ann.me, device: trio.ann.thisDevice)
        status.location = GeoPoint(latitude: 42.5063, longitude: 1.5218, accuracy: 12, date: start)
        trio.ann.history.append(status)
        try trio.ann.sendReport(status.id, to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        var early = trio
        func withdraw(_ plan: inout Household) {
            plan.members[0].sharesLocation = false
            plan.stopSharedLocations(at: start)
        }
        // The first envelope did not leave the iPhone.
        withdraw(&early.ann)
        #expect(early.ann.given.count == 1 && early.ann.given[0].id != trio.ann.given[0].id)
        meet(&early.ann, &early.cid)
        meet(&early.cid, &early.ben)
        #expect(early.ben.history.map(\.place) == ["Gate"] && early.ben.history[0].location == nil)

        // The carrier has the first envelope. It deletes this one at the next meeting.
        meet(&trio.ann, &trio.cid)
        let first = try #require(trio.cid.carried.first).envelope.id
        withdraw(&trio.ann)
        meet(&trio.ann, &trio.cid)
        meet(&trio.ann, &trio.cid)
        #expect(!trio.cid.carried.isEmpty && !trio.cid.carried.contains { $0.envelope.id == first })
        meet(&trio.cid, &trio.ben)
        #expect(trio.ben.history.map(\.place) == ["Gate"] && trio.ben.history[0].location == nil)
    }

    @Test func `late, repeated and reversed envelopes have one effect`() throws {
        var trio = try Trio()
        let (ben, cid, ann) = (trio.ben.thisDevice, trio.cid.thisDevice, trio.ann.thisDevice)
        var envelopes: [Envelope] = []
        for text in ["One", "Two", "Three"] {
            try trio.ann.sendMessage(text, to: ben, at: start)
            try trio.ann.give(to: ben, through: cid, at: start)
            try envelopes.append(#require(trio.ann.given.last?.envelope))
        }
        #expect(trio.ann.given.count == 1)
        for envelope in envelopes.reversed() + envelopes {
            let packet = try #require(encodeRelay(message: .deliver(envelope: envelope)))
            #expect(try trio.ben.answerRelay(packet, from: cid, at: start).count == 1)
        }
        // A repeat changes nothing, so it also causes no write.
        let saved = trio.ben
        _ = try trio.ben.answerRelay(#require(encodeRelay(message: .deliver(envelope: envelopes[2]))), from: cid, at: start)
        #expect(trio.ben == saved)
        #expect(trio.ben.texts.sorted() == ["One", "Three", "Two"] && trio.ben.exchange?.thread(with: ann).map(\.text) == ["One", "Two", "Three"])
        // The direct way later changes nothing.
        for item in trio.ann.exchange!.pending(for: ben) { #expect(try trio.ben.ingest(#require(item.bytes), at: start)) }
        #expect(trio.ben.texts.count == 3)
    }

    @Test func `an expired envelope is refused by the carrier and by the recipient`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Old", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        let envelope = try #require(trio.ann.given[0].envelope)
        let late = start.addingTimeInterval(73 * hour)
        let deliver = try #require(encodeRelay(message: .deliver(envelope: envelope)))
        #expect(throws: ExchangeError.expired) { try trio.ben.answerRelay(deliver, from: cid, at: late) }
        let give = try #require(encodeRelay(message: .give(envelope: envelope)))
        #expect(try trio.cid.answerRelay(give, from: trio.ann.thisDevice, at: late) == [.refused(id: envelope.id, reason: .expired)])
        // The carrier cannot make its life longer.
        var changed = envelope
        changed.expiresMs = late.milliseconds + 1000
        let longer = try #require(encodeRelay(message: .deliver(envelope: changed)))
        #expect(throws: ExchangeError.notForThisDevice) { try trio.ben.answerRelay(longer, from: cid, at: late) }
        meet(&trio.ann, &trio.cid)
        meet(&trio.cid, &trio.ben, at: late)
        #expect(trio.ben.texts.isEmpty && trio.cid.exchange?.envelopeTags(for: ben, at: late).isEmpty == true)
        // The message is still at its author and can go again.
        try trio.ann.give(to: ben, through: cid, at: late)
        meet(&trio.ann, &trio.cid, at: late)
        meet(&trio.cid, &trio.ben, at: late)
        #expect(trio.ben.texts == ["Old"])
    }

    @Test func `a changed envelope leaves the plan as it was`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        let envelope = try #require(trio.ann.given[0].envelope)
        let saved = trio.ben
        var bad: [Envelope] = [0, 31, 40, envelope.sealed.count - 1].map { index in
            var item = envelope
            item.sealed[index] ^= 1
            return item
        }
        for path in [\Envelope.id, \.tag, \.lock] {
            var item = envelope
            item[keyPath: path][0] ^= 1
            bad.append(item)
        }
        for item in bad {
            let packet = try #require(encodeRelay(message: .deliver(envelope: item)))
            #expect(throws: ExchangeError.self) { try trio.ben.answerRelay(packet, from: cid, at: start) }
        }
        #expect(throws: ExchangeError.self) { try trio.ben.answerRelay(Data("LUM1".utf8), from: cid, at: start) }
        #expect(trio.ben == saved)
        // The carrier cannot open it, and it cannot give its own envelope the name of Ann.
        let own = try #require(encodeRelay(message: .deliver(envelope: envelope)))
        #expect(throws: ExchangeError.notForThisDevice) { try trio.cid.answerRelay(own, from: ben, at: start) }
    }

    @Test func `a carrier that lies cannot make a receipt`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        let id = trio.ann.given[0].id.data
        // It says that it has the envelope and that Ben has it. It deletes the envelope.
        for message in [RelayMessage.held(ids: [id]), .done(id: id, proof: Data(count: 32)), .refused(id: id, reason: .full)] {
            _ = try trio.ann.answerRelay(#require(encodeRelay(message: message)), from: cid, at: start)
        }
        #expect(trio.ann.exchange?.outgoing.map(\.state) == [.saved] && trio.ann.given[0].accepted == start)
        _ = try trio.ann.answerRelay(#require(encodeRelay(message: .held(ids: []))), from: cid, at: start)
        #expect(trio.ann.given[0].accepted == nil && trio.ann.given[0].problem == .dropped)
        // Another iPhone cannot speak for the carrier.
        _ = try trio.ann.answerRelay(#require(encodeRelay(message: .held(ids: [id]))), from: ben, at: start)
        #expect(trio.ann.given[0].accepted == nil)
        #expect(trio.ann.exchange?.outgoing.map(\.state) == [.saved])
    }

    @Test func `only the recipient ends the delivery`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        let id = trio.cid.carried[0].envelope.id
        for peer in [ann, ben] {
            _ = try trio.cid.answerRelay(#require(encodeRelay(message: .done(id: id, proof: Data(count: 32)))), from: peer, at: start)
            // Ben cannot remove an envelope of Ann with an empty list.
            _ = try trio.cid.answerRelay(#require(encodeRelay(message: .live(ids: peer == ann ? [id] : []))), from: peer, at: start)
        }
        #expect(trio.cid.carried.count == 1 && trio.cid.carried[0].delivered == nil)
        // The origin does not get its own envelope.
        #expect(try trio.cid.answerRelay(#require(encodeRelay(message: .fetch(ids: [id]))), from: ann, at: start).isEmpty)
    }

    @Test func `the carrier must permit it and has limits`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        trio.cid.setCarrying(false)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        #expect(trio.cid.carried.isEmpty && trio.ann.given[0].problem == .notWanted && trio.ann.given[0].accepted == nil)
        trio.cid.setCarrying(true)
        meet(&trio.ann, &trio.cid)
        #expect(trio.ann.given[0].accepted != nil && trio.ann.given[0].problem == nil)
        let template = trio.cid.carried[0].envelope
        for number in 0 ..< 200 {
            var item = template
            item.id = UUID().data
            _ = try trio.cid.answerRelay(#require(encodeRelay(message: .give(envelope: item))), from: number.isMultiple(of: 2) ? ann : ben, at: start)
        }
        #expect(trio.cid.carried.count == 32 && trio.cid.valid)
        // Off deletes everything.
        trio.cid.setCarrying(false)
        #expect(trio.cid.carried.isEmpty)
        meet(&trio.ann, &trio.cid)
        #expect(trio.ann.given[0].problem == .dropped)
    }

    @Test func `a trusted person cannot write a letter with the name of another person`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Real", to: ben, at: start)
        let event = try #require(trio.ann.exchange?.pending(for: ben).first?.bytes)
        // Cid knows the public key of Ben and has a real event of Ann. The seal, the lock and the time are correct.
        func forge(_ signer: Household) throws -> Data {
            let (id, proof) = (UUID().data, Data(repeating: 7, count: 32))
            let (tag, lock, expires) = (Data(count: 16), Data(SHA256.hash(data: proof)), envelopeExpiry(nowMs: start.milliseconds))
            let header = try #require(envelopeHeader(id: id, tag: tag, lock: lock, expiresMs: expires))
            let letter = try #require(encodeLetter(letter: Letter(id: id, sender: ann.data, recipient: ben.data, expiresMs: expires, proof: proof, packets: [event])))
            let clear = try #require(try padLetter(content: signer.exchange!.keys.sign(letter)))
            let key = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: trio.ben.exchange!.keys.open.sealing)
            var sender = try HPKE.Sender(recipientKey: key, ciphersuite: .Curve25519_SHA256_ChachaPoly, info: Data("Luchina.relay.1".utf8))
            let sealed = try sender.seal(clear, authenticating: header)
            return try #require(encodeRelay(message: .deliver(envelope: Envelope(id: id, tag: tag, lock: lock, expiresMs: expires, sealed: sender.encapsulatedKey + sealed))))
        }
        let saved = trio.ben
        #expect(throws: ExchangeError.wrongSignature) { try trio.ben.answerRelay(forge(trio.cid), from: cid, at: start) }
        #expect(trio.ben == saved)
        // The same letter with the signature of Ann is accepted, so only the signature made the difference.
        #expect(try trio.ben.answerRelay(forge(trio.ann), from: cid, at: start).count == 1 && trio.ben.texts == ["Real"])
    }

    @Test func `a break after any packet loses nothing and shows no false state`() throws {
        for limit in 0 ..< 14 {
            var trio = try Trio()
            let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
            try trio.ann.sendMessage("Hello", to: ben, at: start)
            try trio.ann.give(to: ben, through: cid, at: start)
            // First one packet is lost, then the connection ends after the same number of packets, as with a lock.
            for ends in [false, true] {
                for (first, second) in [(\Trio.ann, \Trio.cid), (\.cid, \.ben), (\.cid, \.ann)] as [(WritableKeyPath<Trio, Household>, WritableKeyPath<Trio, Household>)] {
                    var count = 0
                    var (one, two) = (trio[keyPath: first], trio[keyPath: second])
                    meet(&one, &two) { message in
                        count += 1
                        return ends ? (count > limit ? nil : message) : (count == limit ? nil : message)
                    }
                    (trio[keyPath: first], trio[keyPath: second]) = (one, two)
                    let received = trio.ann.exchange?.outgoing.map(\.state) == [.received]
                    #expect(!received || trio.ben.texts == ["Hello"])
                    #expect(trio.ben.texts.count <= 1 && trio.ann.valid && trio.cid.valid && trio.ben.valid)
                }
            }
            for _ in 0 ..< 2 {
                meet(&trio.ann, &trio.cid)
                meet(&trio.cid, &trio.ben)
                meet(&trio.cid, &trio.ann)
            }
            #expect(trio.ben.texts == ["Hello"] && trio.ann.exchange?.outgoing.map(\.state) == [.received], "\(limit)")
        }
    }

    @Test func `an automatic receipt has only a receipt and a new envelope replaces the old one after its arrival`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        // Ben has a message for Ann that he gave to nobody.
        try trio.ben.sendMessage("Not for a carrier", to: ann, at: start)
        try trio.ann.sendMessage("One", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        meet(&trio.cid, &trio.ben)
        // The receipt of Ben waits until he meets the carrier again.
        meet(&trio.ben, &trio.cid)
        meet(&trio.cid, &trio.ann)
        #expect(trio.ann.texts.isEmpty && trio.ben.given.allSatisfy { $0.events.isEmpty })
        #expect(trio.ann.exchange?.outgoing.map(\.state) == [.received])

        // A second envelope waits. The carrier keeps the first one until the second one is there.
        try trio.ann.sendMessage("Two", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        let old = try #require(trio.ann.given.first { !$0.events.isEmpty }).id
        try trio.ann.sendMessage("Three", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid) { if case .give = $0 { nil } else { $0 } }
        #expect(trio.cid.carried.contains { $0.envelope.id == old.data } && trio.ann.given.contains { $0.id == old })
        meet(&trio.ann, &trio.cid)
        #expect(!trio.ann.given.contains { $0.id == old })
        meet(&trio.ann, &trio.cid)
        #expect(!trio.cid.carried.contains { $0.envelope.id == old.data })
        meet(&trio.cid, &trio.ben)
        #expect(trio.ben.texts == ["One", "Two", "Three"])
    }

    @Test func `a refused event keeps the envelope and an expired receipt does not stop a new one`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        let packet = try #require(encodeRelay(message: .deliver(envelope: trio.cid.carried[0].envelope)))
        // The plan is full: only the receipt counts, and the carrier keeps the message.
        #expect(try trio.ben.answerRelay(packet, from: cid, receiptOnly: true, at: start).isEmpty && trio.ben.texts.isEmpty)
        // A gap that is too large refuses the event.
        var strict = trio.ben
        let index = try #require(trio.ann.exchange?.peers.firstIndex { $0.id == ben })
        var far = trio.ann
        far.exchange?.peers[index].counter = 5000
        try far.sendMessage("Far", to: ben, at: start)
        try far.give(to: ben, through: cid, at: start)
        let distant = try #require(far.given.last?.envelope)
        let bad = try #require(encodeRelay(message: .deliver(envelope: distant)))
        let answers = try strict.answerRelay(bad, from: cid, at: start)
        #expect(answers.isEmpty && strict.texts == ["Hello"] && ann != ben)

        #expect(try trio.ben.answerRelay(packet, from: cid, at: start).count == 1)
        let first = try #require(trio.ben.given.first).id
        let later = start.addingTimeInterval(80 * hour)
        try trio.ann.give(to: ben, through: cid, at: later)
        meet(&trio.ann, &trio.cid, at: later)
        meet(&trio.cid, &trio.ben, at: later)
        #expect(trio.ben.given.count == 1 && trio.ben.given[0].id != first)
        // An unusable key of one iPhone does not hide the envelopes of another one.
        let zero = PublicKeys(signing: Data(count: 32), sealing: Data(count: 32), link: Data(count: 32))
        try trio.ann.trust(DeviceCard(device: UUID(), keys: zero, person: "Zoe"), member: UUID(), knowsMeAs: UUID(), at: later)
        meet(&trio.ben, &trio.cid, at: later)
        meet(&trio.cid, &trio.ann, at: later)
        #expect(trio.ann.exchange?.outgoing.map(\.state) == [.received])
    }

    @Test func `a removed iPhone ends its envelopes`() throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        let envelope = trio.cid.carried[0].envelope
        // Ben lost the iPhone. The next meeting takes the envelope from the carrier.
        var lost = trio
        lost.ann.removePeer(ben, at: start)
        #expect(lost.ann.given.isEmpty)
        meet(&lost.ann, &lost.cid)
        #expect(lost.cid.carried.isEmpty)
        // Ann lost her iPhone. Ben and the carrier refuse what comes from it.
        trio.ben.removePeer(ann, at: start)
        let packet = try #require(encodeRelay(message: .deliver(envelope: envelope)))
        #expect(throws: ExchangeError.removedDevice) { try trio.ben.answerRelay(packet, from: cid, at: start) }
        trio.cid.removePeer(ann, at: start)
        #expect(trio.cid.carried.isEmpty)
        #expect(throws: ExchangeError.removedDevice) { try trio.cid.answerRelay(packet, from: ann, at: start) }
        #expect(throws: ExchangeError.unknownDevice) { try trio.cid.answerRelay(packet, from: UUID(), at: start) }
    }

    @Test func `a plan does not go through a carrier`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ann.sendPlan(to: ben, at: start)
        #expect(throws: ExchangeError.self) { try trio.ann.give(to: ben, through: cid, at: start) }
        #expect(throws: ExchangeError.self) { try trio.ann.give(to: cid, through: cid, at: start) }
        try trio.ann.sendMessage("Hello", to: ben, at: start)
        try trio.ann.give(to: ben, through: cid, at: start)
        meet(&trio.ann, &trio.cid)
        meet(&trio.cid, &trio.ben)
        #expect(trio.ben.texts == ["Hello"] && trio.ben.openOffers.isEmpty)
    }

    @Test func `many long messages fit in parts`() throws {
        var trio = try Trio()
        let (ben, cid) = (trio.ben.thisDevice, trio.cid.thisDevice)
        for _ in 0 ..< 40 { try trio.ann.sendMessage(String(repeating: "я", count: 1000), to: ben, at: start) }
        try trio.ann.give(to: ben, through: cid, at: start)
        let first = trio.ann.given[0].events.count
        #expect((10 ..< 40).contains(first) && trio.ann.given[0].envelope!.sealed.count <= 65_536 + 48)
        var date = start
        for _ in 0 ..< 8 where trio.ben.texts.count < 40 {
            meet(&trio.ann, &trio.cid, at: date)
            meet(&trio.cid, &trio.ben, at: date)
            meet(&trio.cid, &trio.ben, at: date)
            meet(&trio.cid, &trio.ann, at: date)
            date += hour
            if trio.ann.exchange?.relayable(to: ben).isEmpty == false { try trio.ann.give(to: ben, through: cid, at: date) }
        }
        #expect(trio.ben.texts.count == 40)
    }
}

@Suite @MainActor struct RelayStorageTests {
    private func snapshot(_ version: Int, _ plan: Household) throws -> Data {
        var fields = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(PlanSnapshot(plan: plan))) as? [String: Any])
        fields["version"] = version
        return try JSONSerialization.data(withJSONObject: fields)
    }

    @Test func `version 6 with trusted iPhones opens without a loss`() throws {
        var trio = try Trio()
        try trio.ann.sendMessage("Waiting", to: trio.ben.thisDevice, at: start)
        let old = try snapshot(6, trio.ann)
        #expect(!String(decoding: old, as: UTF8.self).contains("relay"))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: old).plan == trio.ann)
        try trio.ann.give(to: trio.ben.thisDevice, through: trio.cid.thisDevice, at: start)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: snapshot(6, trio.ann)) }
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: snapshot(7, trio.ann)).plan == trio.ann)
    }

    @Test func `a store keeps version 6 until a change and stays unchanged after a read failure`() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let context = try ModelContext(ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config))
        let vault = Vault(context: context, key: SymmetricKey(size: .bits256))
        let trio = try Trio()
        func put(_ data: Data) throws -> EncryptedPlan {
            try context.delete(model: EncryptedPlan.self)
            let row = try EncryptedPlan(payload: #require(AES.GCM.seal(data, using: vault.key).combined))
            context.insert(row)
            try context.save()
            return row
        }
        let row = try put(snapshot(6, trio.ann))
        let bytes = row.payload
        let session = Session()
        await session.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
        #expect(session.household == trio.ann && row.payload == bytes)
        #expect(session.update { $0.setCarrying(true) })
        let saved = try AES.GCM.open(.init(combined: context.fetch(FetchDescriptor<EncryptedPlan>())[0].payload), using: vault.key)
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: saved).version == 8)
        // The carrier did not connect for 4 days. The next unlock deletes the envelope.
        var old = trio.cid
        let gone = Date.now.addingTimeInterval(-96 * hour)
        old.exchange?.relay?.carried = [CarriedEnvelope(origin: trio.ann.thisDevice, received: gone, envelope: Envelope(id: UUID().data, tag: Data(count: 16), lock: Data(count: 32), expiresMs: gone.milliseconds + 1000, sealed: Data([1])))]
        _ = try put(snapshot(7, old))
        let third = Session()
        await third.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
        #expect(third.household?.carried.isEmpty == true)
        #expect(try vault.read().carried.isEmpty)
        // Too many envelopes cannot come from this app.
        var damaged = trio.cid
        let envelope = Envelope(id: Data(count: 16), tag: Data(count: 16), lock: Data(count: 32), expiresMs: 0, sealed: Data([1]))
        damaged.exchange?.relay?.carried = (0 ..< 2).map { _ in CarriedEnvelope(origin: UUID(), received: start, envelope: envelope) }
        #expect(!damaged.valid)
        let bad = try put(snapshot(7, damaged))
        let kept = bad.payload
        let second = Session()
        await second.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
        #expect(second.household == nil && second.error != nil && !second.update { $0.city = "New" } && bad.payload == kept)
    }

    @Test func `an almost full plan still reads the receipt in an envelope`() async throws {
        var trio = try Trio()
        let (ann, ben, cid) = (trio.ann.thisDevice, trio.ben.thisDevice, trio.cid.thisDevice)
        try trio.ben.sendMessage("Question", to: ann)
        _ = try trio.ann.ingest(#require(trio.ben.exchange?.pending(for: ann).first?.bytes))
        try trio.ann.sendMessage("Answer", to: ben)
        try trio.ann.give(to: ben, through: cid)
        let envelope = try #require(trio.ann.given.first?.envelope)
        let packet = try #require(encodeRelay(message: .deliver(envelope: envelope)))
        // Only the last 2 MiB are free. They are for the user of this iPhone.
        trio.ben.windowNote = String(repeating: "x", count: PlanBackup.limit - 2 * 1024 * 1024)
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
        try vault.write(trio.ben)
        let session = Session()
        await session.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
        #expect(try session.answerRelay(packet, from: cid).isEmpty)
        #expect(session.household?.exchange?.outgoing.map(\.state) == [.received] && session.household?.texts.isEmpty == true)
    }

    @Test func `a backup has no envelopes`() throws {
        var trio = try Trio()
        try trio.ann.sendMessage("Waiting", to: trio.ben.thisDevice, at: start)
        try trio.ann.give(to: trio.ben.thisDevice, through: trio.cid.thisDevice, at: start)
        let backup = try PlanBackup(trio.ann)
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan.exchange == nil)
    }

    @Test func `a removed iPhone ends a file transfer`() async throws {
        let trio = try Trio()
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
        try vault.write(trio.ann)
        let session = Session()
        await session.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let transfer = FileTransfer(session: session, files: ReceivedFiles(root: folder), routes: [])
        transfer.receive(from: UUID())
        #expect(transfer.state == .off)
        transfer.receive(from: trio.ben.thisDevice)
        #expect(transfer.state == .searching)
        #expect(session.update { $0.removePeer(trio.ben.thisDevice) })
        let end = ContinuousClock.now + .seconds(10)
        while transfer.isRunning, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        #expect(transfer.state == .off && transfer.peer == nil)
    }

    /// The middle iPhone has two connections at the same time. The first and the last iPhone have none with each other.
    @Test func `three connected iPhones pass a message without a direct connection`() async throws {
        var trio = try Trio()
        let ben = trio.ben.thisDevice
        try trio.ann.sendMessage("Synthetic secret", to: ben)
        try trio.ann.give(to: ben, through: trio.cid.thisDevice)
        func open(_ plan: Household) async throws -> Session {
            let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
            try vault.write(plan)
            let session = Session()
            await session.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
            return session
        }
        let (ann, cid, last) = try await (open(trio.ann), open(trio.cid), open(trio.ben))
        let (one, two, three, four) = (TestCarrier(), TestCarrier(), TestCarrier(), TestCarrier())
        one.other = two
        three.other = four
        let nearby = [Nearby(session: ann) { [one] }, Nearby(session: cid) { [two, three] }, Nearby(session: last) { [four] }]
        nearby.forEach { $0.start() }
        let end = ContinuousClock.now + .seconds(20)
        while ann.household?.exchange?.outgoing.allSatisfy({ $0.state == .received }) != true, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        #expect(last.household?.texts == ["Synthetic secret"] && ann.household?.exchange?.outgoing.map(\.state) == [.received])
        #expect(cid.household?.texts.isEmpty == true && nearby[0].peers[ben] == .searching)
        for traffic in [one.traffic, three.traffic] { #expect(traffic.range(of: Data("Synthetic".utf8)) == nil) }
        nearby.forEach { $0.stop() }
    }
}

@Suite(.serialized) @MainActor struct FileTransferTests {
    /// Different blocks, so that a wrong position changes the hash.
    @concurrent private static func make(_ url: URL, size: Int) async throws {
        FileManager.default.createFile(atPath: url.path, contents: nil)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        var block = Data((0 ..< 1 << 20).map { UInt8(truncatingIfNeeded: $0 &* 131) })
        for start in stride(from: 0, to: size, by: block.count) {
            withUnsafeBytes(of: start) { block.replaceSubrange(0 ..< 8, with: $0) }
            try handle.write(contentsOf: block.prefix(size - start))
        }
    }

    /// Two sessions over the local network. `TEST_RUNNER_LARGE_FILE_MB=5000` checks 5 GB and needs 10 GB of free space.
    @Test func `an interrupted file continues from the received part`() async throws {
        let size = (ProcessInfo.processInfo.environment["LARGE_FILE_MB"].flatMap(Int.init) ?? 300) * 1_000_000
        let trio = try Trio()
        func open(_ plan: Household) async throws -> Session {
            let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            let vault = try Vault(context: ModelContext(ModelContainer(for: EncryptedPlan.self, configurations: config)), key: SymmetricKey(size: .bits256))
            try vault.write(plan)
            let session = Session()
            await session.unlock(AppLocale(language: .english, region: "001")) { _ in vault }
            return session
        }
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "synthetic.bin")
        try await Self.make(source, size: size)
        let (ann, ben) = try await (open(trio.ann), open(trio.ben))
        let sender = FileTransfer(session: ann, files: ReceivedFiles(root: root.appending(path: "Ann")), routes: [.files])
        let receiver = FileTransfer(session: ben, files: ReceivedFiles(root: root.appending(path: "Ben")), routes: [.files])
        func wait(_ seconds: Double = 60, _ done: () -> Bool) async throws {
            let end = ContinuousClock.now + .seconds(seconds)
            while !done() {
                let inTime = ContinuousClock.now < end
                try #require(inTime, "\(sender.state) \(receiver.state)")
                try await Task.sleep(for: .milliseconds(2))
            }
        }
        sender.send(source, to: trio.ben.thisDevice)
        receiver.receive(from: trio.ann.thisDevice)
        var offer: FileOffer?
        try await wait { if case let .offered(value) = receiver.state { offer = value }; return offer != nil }
        let file = try #require(offer)
        #expect(file.size == size && file.name == "synthetic.bin")
        receiver.accept()
        try await wait { receiver.files.received(file) > Int64(size / 5) }
        sender.stop()
        try await wait { if case .lost = receiver.state { true } else { false } }
        try await Task.sleep(for: .milliseconds(1500))
        let part = receiver.files.received(file)
        #expect(part > size / 5 && part < size && !receiver.files.isComplete(file))
        try await Task.sleep(for: .milliseconds(500))
        #expect(receiver.files.received(file) == part)

        // The receiver starts again too, as after a new start of the app.
        receiver.stop()
        sender.send(source, to: trio.ben.thisDevice)
        receiver.receive(from: trio.ann.thisDevice)
        try await wait { receiver.state == .offered(file) }
        #expect(receiver.files.received(file) == part)
        receiver.accept()
        try await wait(120) { receiver.state == .received(file) }
        #expect(try packageHash(receiver.files.file(file)) == (file.size, file.sha256))
        // The file changed at the sender. The receiver must say it and not wait without end.
        let second = root.appending(path: "Dan", directoryHint: .isDirectory)
        let other = FileTransfer(session: ben, files: ReceivedFiles(root: second), routes: [.files])
        receiver.stop()
        other.receive(from: trio.ann.thisDevice)
        try await wait { other.state == .offered(file) }
        other.accept()
        try await wait { other.files.received(file) > Int64(size / 5) }
        let changed = root.appending(path: "changed.bin")
        try await Self.make(changed, size: 1000)
        sender.send(changed, to: trio.ben.thisDevice)
        try await wait { other.state == .failed(.changed) }
        // The sender lost its file. The receiver gets an answer and does not connect again and again.
        other.receive(from: trio.ann.thisDevice)
        try await wait { if case .offered = other.state { true } else { false } }
        try FileManager.default.removeItem(at: changed)
        other.accept()
        try await wait { other.state == .failed(.refused) && sender.state == .failed(.unreadable) }
        other.stop()
        print("Transfer: \(size) bytes, interrupted at \(part)")
        sender.stop()
        receiver.stop()
    }
}
