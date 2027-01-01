import CryptoKit
import Foundation

/// An envelope that this iPhone gave to a carrier for a third iPhone.
struct GivenEnvelope: Identifiable, Codable, Equatable {
    enum Problem: String, Codable {
        /// The carrier refused the envelope.
        case notWanted, full, expired
        /// The carrier had the envelope and does not have it now.
        case dropped
    }

    let id: UUID
    let carrier: UUID
    let recipient: UUID
    /// The events inside. Empty if there is only a receipt.
    let events: Set<UUID>
    let expires: Date
    /// When the carrier confirmed that it has the envelope. This is not a receipt from the recipient.
    var accepted: Date?
    var problem: Problem?
    /// Not necessary after the carrier confirmed it.
    var envelope: Envelope?
}

/// An envelope of another iPhone. This iPhone cannot open it.
struct CarriedEnvelope: Codable, Equatable {
    let origin: UUID
    let received: Date
    /// Empty after the delivery. The record stays until the end of its life, so that a repeat has no effect.
    var envelope: Envelope
    var delivered: Date?
}

struct Relay: Codable, Equatable {
    /// The user permits the trusted iPhones to leave envelopes here.
    var carries = false
    var carried: [CarriedEnvelope] = []
    var given: [GivenEnvelope] = []

    var valid: Bool {
        carried.count <= 64 && carried.reduce(0) { $0 + $1.envelope.sealed.count } <= 1 << 20
            && Set(carried.map(\.envelope.id)).count == carried.count && Set(given.map(\.id)).count == given.count
    }

    var waiting: Int { carried.count { $0.delivered == nil } }

    mutating func forget(_ peer: UUID) {
        carried.removeAll { $0.origin == peer }
        given.removeAll { $0.carrier == peer || $0.recipient == peer }
    }
}

extension Exchange {
    private static let sealInfo = Data("Luchina.relay.1".utf8)
    private static let tagInfo = Data("Luchina.relay.tag.1".utf8)
    /// 64 KiB without the padding length, the signature and the fields of the letter.
    private static let letterLimit = 65536 - 4 - 64 - 92

    private func trusted(_ id: UUID) throws -> Peer {
        guard let peer = peer(id) else { throw ExchangeError.unknownDevice }
        guard peer.removed == nil else { throw ExchangeError.removedDevice }
        return peer
    }

    /// Two trusted iPhones calculate the same key. The carrier cannot, so the tag tells it nothing.
    private func tagKey(with peer: Peer) throws -> SymmetricKey {
        try keys.sealingKey().sharedSecretFromKeyAgreement(with: .init(rawRepresentation: peer.keys.sealing))
            .hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data(), sharedInfo: Self.tagInfo, outputByteCount: 32)
    }

    private static func tag(_ id: Data, to recipient: UUID, _ key: SymmetricKey) -> Data {
        Data(HMAC<SHA256>.authenticationCode(for: id + recipient.data, using: key).prefix(16))
    }

    /// The events that a carrier can take. A plan is too large and needs a decision, so it goes directly.
    func relayable(to recipient: UUID) -> [Outgoing] { pending(for: recipient).filter { $0.kind != .plan } }

    /// Makes one envelope with the receipt and the selected events. A receipt alone has its own envelope, so it never changes what the user gave.
    mutating func seal(to recipient: UUID, through carrier: UUID, events: [Outgoing], at date: Date) throws {
        let peer = try trusted(recipient)
        guard try trusted(carrier).id != recipient else { throw ExchangeError.damaged }
        var packets = [try receipt(for: recipient)]
        var size = packets[0].count + 4
        var inside: Set<UUID> = []
        for item in events {
            guard let bytes = item.bytes, size + bytes.count + 4 <= Self.letterLimit else { break }
            size += bytes.count + 4
            packets.append(bytes)
            inside.insert(item.id)
        }
        let id = UUID()
        let expires = envelopeExpiry(nowMs: date.milliseconds)
        let proof = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
        let lock = Data(SHA256.hash(data: proof))
        let tag = try Self.tag(id.data, to: recipient, tagKey(with: peer))
        guard let header = envelopeHeader(id: id.data, tag: tag, lock: lock, expiresMs: expires),
              let content = encodeLetter(letter: Letter(id: id.data, sender: device.data, recipient: recipient.data, expiresMs: expires, proof: proof, packets: packets)),
              let clear = try padLetter(content: keys.sign(content)) else { throw ExchangeError.tooMuch }
        var sender = try HPKE.Sender(recipientKey: Curve25519.KeyAgreement.PublicKey(rawRepresentation: peer.keys.sealing), ciphersuite: .Curve25519_SHA256_ChachaPoly, info: Self.sealInfo)
        let sealed = try sender.seal(clear, authenticating: header)
        let envelope = Envelope(id: id.data, tag: tag, lock: lock, expiresMs: expires, sealed: sender.encapsulatedKey + sealed)
        var relay = relay ?? Relay()
        // The carrier keeps an accepted envelope until it has this one.
        relay.given.removeAll { $0.carrier == carrier && $0.recipient == recipient && $0.events.isEmpty == inside.isEmpty && $0.accepted == nil }
        relay.given.append(GivenEnvelope(id: id, carrier: carrier, recipient: recipient, events: inside, expires: Date(milliseconds: expires), envelope: envelope))
        self.relay = relay
    }

    /// Seals the envelopes with changed events again. A carrier deletes the earlier envelope when it meets this iPhone and takes the new one.
    mutating func replaceEnvelopes(with changed: Set<UUID>, at date: Date) {
        for item in relay?.given ?? [] where !item.events.isDisjoint(with: changed) {
            // An expired or dropped envelope has nothing to send. Its record tells the user what happened.
            guard item.expires > date, item.accepted != nil || item.envelope != nil else { continue }
            // An envelope that did not leave this iPhone must not go out with the earlier content.
            if item.accepted == nil { relay?.given.removeAll { $0.id == item.id } }
            try? seal(to: item.recipient, through: item.carrier, events: pending(for: item.recipient).filter { item.events.contains($0.id) }, at: date)
        }
    }

    /// Opens an envelope for this iPhone. The signature proves the sender, and the carrier cannot change anything.
    fileprivate func open(_ envelope: Envelope, at date: Date) throws -> (letter: Letter, sender: UUID) {
        guard envelopeIsCurrent(expiresMs: envelope.expiresMs, nowMs: date.milliseconds) else { throw ExchangeError.expired }
        guard envelope.sealed.count > 32, let header = envelopeHeader(id: envelope.id, tag: envelope.tag, lock: envelope.lock, expiresMs: envelope.expiresMs),
              var recipient = try? HPKE.Recipient(privateKey: keys.sealingKey(), ciphersuite: .Curve25519_SHA256_ChachaPoly, info: Self.sealInfo,
                                                  encapsulatedKey: Data(envelope.sealed.prefix(32))),
              let clear = try? recipient.open(Data(envelope.sealed.dropFirst(32)), authenticating: header) else { throw ExchangeError.notForThisDevice }
        guard let signed = unpadLetter(bytes: clear).flatMap({ SignedData($0) }), let letter = decodeLetter(bytes: signed.content),
              letter.id == envelope.id, letter.expiresMs == envelope.expiresMs, Data(SHA256.hash(data: letter.proof)) == envelope.lock else { throw ExchangeError.damaged }
        guard letter.recipient == device.data, let sender = UUID(data: letter.sender) else { throw ExchangeError.notForThisDevice }
        guard try trusted(sender).keys.verifies(signed.signature, signed.content) else { throw ExchangeError.wrongSignature }
        return (letter, sender)
    }

    /// The envelopes that this carrier must keep. It deletes all others from this iPhone.
    func liveEnvelopes(at carrier: UUID, at date: Date = .now) -> [Data] {
        relay?.given.filter { $0.carrier == carrier && $0.expires > date && ($0.envelope != nil || $0.accepted != nil) }.map(\.id.data) ?? []
    }

    /// The envelopes that can be for this iPhone.
    func envelopeTags(for peer: UUID, at date: Date = .now) -> [EnvelopeTag] {
        guard relay?.carries == true else { return [] }
        return relay?.carried.filter { $0.origin != peer && $0.delivered == nil && $0.envelope.expiresMs > date.milliseconds }
            .map { EnvelopeTag(id: $0.envelope.id, tag: $0.envelope.tag) } ?? []
    }

    /// The last envelope with this event that the user gave to a carrier.
    func envelope(with event: UUID) -> GivenEnvelope? {
        let all = relay?.given.filter { $0.events.contains(event) } ?? []
        return all.last { $0.accepted != nil } ?? all.last
    }

    /// Runs after each receipt, before each packet of a carrier and when the plan opens.
    mutating func pruneRelay(at date: Date) {
        guard var value = relay else { return }
        value.carried.removeAll { !envelopeIsCurrent(expiresMs: $0.envelope.expiresMs, nowMs: date.milliseconds) }
        let open = Set(outgoing.filter { $0.state != .received && $0.bytes != nil }.map(\.id))
        // An expired envelope with a message stays, so that the user sees that it was not delivered.
        value.given.removeAll { $0.events.isEmpty ? $0.expires <= date : $0.events.isDisjoint(with: open) }
        for index in value.given.indices where value.given[index].expires <= date { value.given[index].envelope = nil }
        if value != relay { relay = value }
    }

    /// The part of the carrier and of the origin. It never opens an envelope.
    fileprivate mutating func answer(_ message: RelayMessage, from peer: UUID, at date: Date) throws -> [RelayMessage] {
        var relay = relay ?? Relay()
        defer { if relay != Relay() || self.relay != nil { self.relay = relay } }
        func held() -> RelayMessage { .held(ids: relay.carried.filter { $0.origin == peer }.map(\.envelope.id)) }
        switch message {
        case let .live(ids):
            relay.carried.removeAll { $0.origin == peer && !ids.contains($0.envelope.id) }
            return ids.isEmpty ? [] : [held()]
        case let .held(ids):
            var missing: [RelayMessage] = []
            for index in relay.given.indices where relay.given[index].carrier == peer && relay.given[index].expires > date {
                if ids.contains(relay.given[index].id.data) {
                    if relay.given[index].accepted == nil { relay.given[index].accepted = date }
                    relay.given[index].problem = nil
                    relay.given[index].envelope = nil
                } else if relay.given[index].accepted != nil {
                    relay.given[index].accepted = nil
                    relay.given[index].problem = .dropped
                } else if let envelope = relay.given[index].envelope {
                    missing.append(.give(envelope: envelope))
                }
            }
            // The new envelope arrived, so the earlier one for the same way is not necessary.
            for item in relay.given where item.carrier == peer && ids.contains(item.id.data) {
                guard let place = relay.given.firstIndex(where: { $0.id == item.id }) else { continue }
                let earlier = Set(relay.given[..<place].filter { $0.carrier == peer && $0.recipient == item.recipient && $0.events.isEmpty == item.events.isEmpty }.map(\.id))
                relay.given.removeAll { earlier.contains($0.id) }
            }
            return missing
        case let .refused(id, reason):
            for index in relay.given.indices where relay.given[index].id.data == id && relay.given[index].carrier == peer && relay.given[index].accepted == nil {
                relay.given[index].problem = switch reason {
                case .notWanted: .notWanted
                case .full: .full
                case .expired: .expired
                }
            }
            return []
        case let .give(envelope):
            guard relay.carries else { return [.refused(id: envelope.id, reason: .notWanted)] }
            let known = relay.carried.map { Carried(id: $0.envelope.id, origin: $0.origin.data, size: UInt32($0.envelope.sealed.count)) }
            switch carry(held: known, envelope: envelope, origin: peer.data, nowMs: date.milliseconds) {
            case .store: relay.carried.append(CarriedEnvelope(origin: peer, received: date, envelope: envelope))
            case .known: break
            case let .refused(reason): return [.refused(id: envelope.id, reason: reason)]
            }
            return [held()]
        case let .offer(tags):
            // One unusable key must not hide the envelopes of the other iPhones.
            let keys = active.filter { $0.id != peer }.compactMap { try? tagKey(with: $0) }
            let mine = tags.filter { item in keys.contains { Self.tag(item.id, to: device, $0) == item.tag } }
            return mine.isEmpty ? [] : [.fetch(ids: mine.map(\.id))]
        case let .fetch(ids):
            guard relay.carries else { return [] }
            return relay.carried.filter { $0.origin != peer && $0.delivered == nil && ids.contains($0.envelope.id) }.map { .deliver(envelope: $0.envelope) }
        case let .done(id, proof):
            let lock = Data(SHA256.hash(data: proof))
            for index in relay.carried.indices where relay.carried[index].envelope.id == id && relay.carried[index].envelope.lock == lock && relay.carried[index].delivered == nil {
                relay.carried[index].delivered = date
                relay.carried[index].envelope.sealed = Data()
            }
            return []
        case .deliver: return []
        }
    }
}

extension Household {
    /// Gives the waiting statuses and messages for one iPhone to another trusted iPhone.
    mutating func give(to recipient: UUID, through carrier: UUID, at date: Date = .now) throws {
        guard me != nil else { throw ExchangeError.ownerMissing }
        guard var value = exchange, value.device == thisDevice, !value.relayable(to: recipient).isEmpty else { throw ExchangeError.unknownDevice }
        try value.seal(to: recipient, through: carrier, events: value.relayable(to: recipient), at: date)
        exchange = value
    }

    /// Off deletes the envelopes of the other iPhones.
    mutating func setCarrying(_ on: Bool) {
        guard exchange != nil else { return }
        var relay = exchange?.relay ?? Relay()
        relay.carries = on
        if !on { relay.carried = [] }
        exchange?.relay = relay
    }

    /// Handles one packet about envelopes from a connected trusted iPhone and returns the answers.
    /// With `receiptOnly`, a delivery stores no event and gets no answer, so the carrier keeps it.
    mutating func answerRelay(_ packet: Data, from peer: UUID, receiptOnly: Bool = false, at date: Date = .now) throws -> [RelayMessage] {
        guard let message = decodeRelay(bytes: packet) else { throw ExchangeError.damaged }
        guard var value = exchange, value.device == thisDevice, let known = value.peer(peer) else { throw ExchangeError.unknownDevice }
        guard known.removed == nil else { throw ExchangeError.removedDevice }
        guard me != nil else { throw ExchangeError.ownerMissing }
        value.pruneRelay(at: date)
        guard case let .deliver(envelope) = message else {
            let answers = try value.answer(message, from: peer, at: date)
            exchange = value
            return answers
        }
        let (letter, sender) = try value.open(envelope, at: date)
        var next = self
        next.exchange = value
        var needsReceipt = false
        var complete = !receiptOnly
        for bytes in letter.packets where !receiptOnly || SignedData(bytes).flatMap({ decodeReceipt(bytes: $0.content) }) != nil {
            // An event from a later version of the app gets no receipt. The other events continue.
            do { needsReceipt = try next.ingest(bytes, from: sender, at: date) || needsReceipt } catch { complete = false }
        }
        let isNew = next.exchange?.peer(sender)?.received != value.peer(sender)?.received
        let onItsWay = value.relay?.given.contains { $0.carrier == peer && $0.recipient == sender && $0.events.isEmpty && ($0.envelope != nil || $0.accepted != nil) } == true
        // `pruneRelay` removed an expired receipt. A carrier that repeats an envelope cannot cause more work or a new receipt each time.
        if needsReceipt, isNew || !onItsWay {
            // Only the receipt goes back the same way. The user decides which messages go to a carrier.
            try next.exchange?.seal(to: sender, through: peer, events: [], at: date)
        }
        self = next
        // The carrier keeps an envelope with a refused event. A later version of the app can read it before the end of its time.
        return complete ? [.done(id: letter.id, proof: letter.proof)] : []
    }
}
