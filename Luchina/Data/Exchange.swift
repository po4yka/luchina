import CryptoKit
import Foundation

enum ExchangeError: Error {
    /// The data is damaged, too large or not made by Luchina.
    case damaged
    case notForThisDevice, unknownDevice, removedDevice, wrongSignature
    case expired, ownCode
    /// A known device shows other keys. Remove it and trust it again.
    case changedKeys
    case tooMuch, notSaved, ownerMissing, planWithoutMe
    /// A newer plan arrived while the user compared this one.
    case planReplaced
}

extension UUID {
    var data: Data { withUnsafeBytes(of: uuid) { Data($0) } }

    init?(data: Data) {
        guard data.count == 16 else { return nil }
        self = data.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
    }
}

extension Date {
    var milliseconds: Int64 { Int64((timeIntervalSince1970 * 1000).rounded()) }
    init(milliseconds: Int64) { self.init(timeIntervalSince1970: Double(milliseconds) / 1000) }

    /// Another iPhone can send any number as a date.
    var plausible: Bool { self >= .distantPast && self < Date(timeIntervalSince1970: 4_102_444_800) }
}

struct PublicKeys: Codable, Equatable {
    let signing: Data
    let sealing: Data
    let link: Data
    var valid: Bool { [signing, sealing, link].allSatisfy { $0.count == 32 } }

    func verifies(_ signature: Data, _ content: Data) -> Bool {
        (try? Curve25519.Signing.PublicKey(rawRepresentation: signing))?.isValidSignature(signature, for: content) == true
    }
}

/// One key for each purpose. The keys stay in the encrypted plan and never enter a backup file.
struct DeviceKeys: Codable, Equatable {
    private let signing: Data
    private let sealing: Data
    let link: Data
    let open: PublicKeys

    init() {
        let signing = Curve25519.Signing.PrivateKey()
        let sealing = Curve25519.KeyAgreement.PrivateKey()
        let link = Curve25519.KeyAgreement.PrivateKey()
        self.signing = signing.rawRepresentation
        self.sealing = sealing.rawRepresentation
        self.link = link.rawRepresentation
        open = PublicKeys(signing: signing.publicKey.rawRepresentation, sealing: sealing.publicKey.rawRepresentation,
                          link: link.publicKey.rawRepresentation)
    }

    /// The content with its signature at the end.
    func sign(_ content: Data) throws -> Data {
        try content + Curve25519.Signing.PrivateKey(rawRepresentation: signing).signature(for: content)
    }

    func sealingKey() throws -> Curve25519.KeyAgreement.PrivateKey { try .init(rawRepresentation: sealing) }
}

/// Splits signed bytes. It does not check the signature.
struct SignedData {
    let content: Data
    let signature: Data

    init?(_ bytes: Data) {
        guard bytes.count > 64 else { return nil }
        content = Data(bytes.dropLast(64))
        signature = Data(bytes.suffix(64))
    }
}

/// Another iPhone that the user trusted in person.
struct Peer: Identifiable, Codable, Equatable {
    let id: UUID
    var person: String
    var member: UUID
    let keys: PublicKeys
    var trusted: Date
    var removed: Date?
    /// Who the user of this iPhone is in the plan of the other iPhone.
    var knowsMeAs: UUID
    /// The last event that this iPhone made for the other one.
    var counter: UInt64 = 0
    /// A Lamport clock for this pair only, so that one iPhone cannot disturb the exchange with another one.
    var order: UInt64 = 0
    /// Events from the other iPhone that are stored here.
    var received = Received(upTo: 0, beyond: [])
    /// Events that the other iPhone confirmed.
    var confirmed = Received(upTo: 0, beyond: [])
    var lastContact: Date?
}

/// One event for one iPhone.
struct Outgoing: Identifiable, Codable, Equatable {
    let id: UUID
    let peer: UUID
    let kind: EventKind
    /// The report, message or plan version.
    let item: UUID
    let counter: UInt64
    var state = Delivery.saved
    /// The time of the last change of the state.
    var changed: Date
    /// The signed event. Not necessary after the other iPhone confirmed it.
    var bytes: Data?
    /// The user removed the iPhone before a receipt. The bytes then have only the counter, so that the sequence continues after a new trust.
    var withdrawn: Bool?
}

struct FamilyMessage: Identifiable, Codable, Equatable {
    let id: UUID
    let peer: UUID
    let text: String
    let created: Date
    /// No value for my own message.
    let received: Date?
    let order: UInt64
    let counter: UInt64
}

/// A plan from another iPhone. It changes nothing until the user decides.
struct PlanOffer: Identifiable, Codable, Equatable {
    let peer: UUID
    let counter: UInt64
    let received: Date
    let agreement: Agreement
    var id: UUID { agreement.revision.id }
}

/// Trust and events of this iPhone. A backup does not contain it, because two iPhones must not use the same keys.
struct Exchange: Codable, Equatable {
    static let messageLimit = 1000
    /// One character can have many bytes.
    static let messageBytes = 4000
    /// A trusted iPhone cannot fill the storage of the plan. The oldest received items make space for new ones.
    static let itemLimit = 2000

    let device: UUID
    var keys = DeviceKeys()
    var peers: [Peer] = []
    var outgoing: [Outgoing] = []
    var messages: [FamilyMessage] = []
    var offers: [PlanOffer] = []
    /// Envelopes for other iPhones. No value before the first use.
    var relay: Relay?

    var active: [Peer] { peers.filter { $0.removed == nil } }

    func peer(_ id: UUID) -> Peer? { peers.first { $0.id == id } }

    fileprivate func index(of id: UUID) throws -> Int {
        guard let index = peers.firstIndex(where: { $0.id == id }) else { throw ExchangeError.unknownDevice }
        guard peers[index].removed == nil else { throw ExchangeError.removedDevice }
        return index
    }

    /// The events that the other iPhone did not confirm, oldest first.
    func pending(for peer: UUID) -> [Outgoing] {
        outgoing.filter { $0.peer == peer && $0.state != .received && $0.bytes != nil }.sorted { $0.counter < $1.counter }
    }

    func deliveries(of item: UUID) -> [Outgoing] { outgoing.filter { $0.item == item } }

    /// Both iPhones show the same order. It does not depend on their clocks.
    func thread(with peer: UUID) -> [FamilyMessage] {
        let items = messages.filter { $0.peer == peer }
        return sortedEvents(events: items.map { item in
            EventPosition(order: item.order, sender: (item.received == nil ? device : peer).data, counter: item.counter)
        }).map { items[Int($0)] }
    }

    fileprivate mutating func queue(_ kind: EventKind, item: UUID, body: some Encodable, to peer: UUID, at date: Date) throws -> (order: UInt64, counter: UInt64) {
        let index = try index(of: peer)
        guard pending(for: peer).count < Self.itemLimit else { throw ExchangeError.tooMuch }
        peers[index].order += 1
        peers[index].counter += 1
        let id = UUID()
        let event = try Event(id: id.data, sender: device.data, recipient: peer.data, kind: kind, counter: peers[index].counter,
                              order: peers[index].order, createdMs: date.milliseconds, body: JSONEncoder().encode(body))
        guard let content = encodeEvent(event: event) else { throw ExchangeError.tooMuch }
        outgoing.append(try Outgoing(id: id, peer: peer, kind: kind, item: item, counter: event.counter, changed: date, bytes: keys.sign(content)))
        return (event.order, event.counter)
    }

    mutating func mark(_ ids: Set<UUID>, _ signal: DeliverySignal, at date: Date = .now) {
        for index in outgoing.indices where ids.contains(outgoing[index].id) {
            if outgoing[index].withdrawn == true {
                // The receipt is for the empty event, not for the item.
                if signal == .acknowledged { outgoing[index].bytes = nil }
                continue
            }
            let next = nextDelivery(state: outgoing[index].state, signal: signal)
            if next == outgoing[index].state { continue }
            outgoing[index].state = next
            outgoing[index].changed = date
            if next == .received { outgoing[index].bytes = nil }
        }
    }

    /// Replaces the content of the events that have no receipt. Nothing of it goes out after a new trust.
    fileprivate mutating func withdraw(for peer: UUID, at date: Date) {
        mark(Set(outgoing.filter { $0.peer == peer }.map(\.id)), .failed, at: date)
        for index in outgoing.indices where outgoing[index].peer == peer && outgoing[index].withdrawn != true {
            guard let bytes = outgoing[index].bytes else { continue }
            outgoing[index].withdrawn = true
            outgoing[index].bytes = SignedData(bytes).flatMap { decodeEvent(bytes: $0.content) }.flatMap { event in
                var event = event
                event.kind = .withdrawn
                event.body = Data()
                return encodeEvent(event: event)
            }.flatMap { try? keys.sign($0) }
        }
    }

    func receipt(for peer: UUID) throws -> Data {
        let index = try index(of: peer)
        guard let content = encodeReceipt(receipt: Receipt(sender: device.data, recipient: peer.data, received: peers[index].received)) else {
            throw ExchangeError.damaged
        }
        return try keys.sign(content)
    }
}

// MARK: Event content

struct GeoPoint: Codable, Hashable {
    let latitude: Double
    let longitude: Double
    /// Metres.
    let accuracy: Double
    let date: Date

    var valid: Bool {
        (-90 ... 90).contains(latitude) && (-180 ... 180).contains(longitude) && (0 ... 1_000_000).contains(accuracy) && date.plausible
    }

    /// The same digits in every language, so that the recipient can type them.
    var text: String {
        String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), latitude, longitude)
    }
}

private struct StatusBody: Codable {
    let id: UUID
    let kind: StatusKind
    let place: String
    let created: Int64
    /// No value for the person who uses the sending iPhone. The two plans can have different IDs for this person.
    let member: UUID?
    /// No value for an unknown author.
    let author: UUID?
    /// The person who uses the sending iPhone is the author.
    let mine: Bool
    let source: ReportSource
    var location: GeoPoint?
    /// The position of my own status among all reports of this iPhone. The last one describes the state now, also if an older one is sent later.
    let sequence: UInt64?
}

extension Exchange {
    /// Writes each waiting status again without its location. The ID and the counter stay, so the other iPhone accepts only one of the two.
    fileprivate mutating func removeLocations(at date: Date) {
        var changed: Set<UUID> = []
        for index in outgoing.indices where outgoing[index].kind == .status && outgoing[index].withdrawn != true {
            guard let bytes = outgoing[index].bytes, var event = SignedData(bytes).flatMap({ decodeEvent(bytes: $0.content) }),
                  var body = try? JSONDecoder().decode(StatusBody.self, from: event.body), body.location != nil else { continue }
            body.location = nil
            // Without new bytes, the event must not go out.
            outgoing[index].bytes = (try? JSONEncoder().encode(body)).flatMap { data in
                event.body = data
                return encodeEvent(event: event)
            }.flatMap { try? keys.sign($0) }
            changed.insert(outgoing[index].id)
        }
        replaceEnvelopes(with: changed, at: date)
    }
}

private struct MessageBody: Codable {
    let text: String
}

extension Household {
    static let placeLimit = 200
    private static let placeBytes = 800

    /// The user of this iPhone must be known, because a report names its author.
    private mutating func withExchange<T>(_ edit: (inout Exchange) throws -> T) throws -> T {
        guard me != nil else { throw ExchangeError.ownerMissing }
        // Another device ID follows a restore. Its keys and counters start again.
        if exchange?.device != thisDevice { exchange = Exchange(device: thisDevice) }
        guard var value = exchange else { throw ExchangeError.notSaved }
        let result = try edit(&value)
        exchange = value
        return result
    }

    /// The choice in the record of the person who uses this iPhone.
    var sharesMyLocation: Bool { members.first { $0.id == me }?.sharesLocation == true }

    /// Only my own status can have a location, and only while I agree to share it.
    func canSendLocation(of report: CheckIn) -> Bool {
        report.location != nil && sharesMyLocation && report.source == .device && (report.member == nil || report.member == me)
    }

    /// Without my consent, no event without a receipt keeps a location. An iPhone that has the event already ignores the new content.
    mutating func stopSharedLocations(at date: Date = .now) {
        guard !sharesMyLocation else { return }
        exchange?.removeLocations(at: date)
    }

    mutating func sendReport(_ id: UUID, to peer: UUID, withLocation: Bool = true, at date: Date = .now) throws {
        guard let index = history.firstIndex(where: { $0.id == id }), let me else { throw ExchangeError.ownerMissing }
        let report = history[index]
        let sequence = self.sequence(at: index)
        let canSend = canSendLocation(of: report)
        // Each person sends their own status. Another iPhone can carry it only in a sealed envelope, and nobody gets a report about themselves.
        guard report.source != .exchange, exchange?.peer(peer).map({ $0.member != report.member }) != false else { throw ExchangeError.damaged }
        try withExchange { exchange in
            guard !exchange.deliveries(of: id).contains(where: { $0.peer == peer && $0.withdrawn != true }) else { return }
            // Earlier versions did not record a member for my own status.
            let member = report.member ?? me
            let author = report.author ?? (report.source == .device ? me : nil)
            var place = String(report.place.prefix(Self.placeLimit))
            while place.utf8.count > Self.placeBytes { place.removeLast() }
            // Another person used this iPhone before.
            let source = report.source == .device && (author != me || member != me) ? .other : report.source
            let body = StatusBody(id: id, kind: report.kind, place: place, created: report.created.milliseconds,
                                  member: member == me ? nil : member, author: author == me ? nil : author, mine: author == me,
                                  source: source, location: withLocation && canSend ? report.location : nil, sequence: source == .device ? sequence : nil)
            _ = try exchange.queue(.status, item: id, body: body, to: peer, at: date)
        }
    }

    mutating func sendMessage(_ text: String, to peer: UUID, at date: Date = .now) throws {
        let text = text.trimmed
        guard !text.isEmpty, text.count <= Exchange.messageLimit, text.utf8.count <= Exchange.messageBytes else { throw ExchangeError.tooMuch }
        try withExchange { exchange in
            let id = UUID()
            let place = try exchange.queue(.message, item: id, body: MessageBody(text: text), to: peer, at: date)
            exchange.messages.append(FamilyMessage(id: id, peer: peer, text: text, created: date, received: nil, order: place.order, counter: place.counter))
        }
    }

    mutating func sendPlan(to peer: UUID, at date: Date = .now) throws {
        let agreement = Agreement(self)
        try withExchange { exchange in
            // The same version waits already. After a receipt it can go again, because the other user can have lost the offer.
            guard !exchange.deliveries(of: agreement.revision.id).contains(where: { $0.peer == peer && $0.state != .received && $0.withdrawn != true }) else { return }
            _ = try exchange.queue(.plan, item: agreement.revision.id, body: agreement, to: peer, at: date)
        }
    }

    // MARK: Receiving

    /// Checks and stores one signed event or receipt. A copy of an event changes nothing.
    /// The result is true if the sender needs a receipt.
    mutating func ingest(_ packet: Data, from expected: UUID? = nil, at date: Date = .now) throws -> Bool {
        guard let signed = SignedData(packet) else { throw ExchangeError.damaged }
        guard var exchange, exchange.device == thisDevice else { throw ExchangeError.unknownDevice }
        // Without the user of this iPhone, a report cannot be linked to the correct person. No receipt goes out.
        guard me != nil else { throw ExchangeError.ownerMissing }
        if let receipt = decodeReceipt(bytes: signed.content) {
            let index = try Self.check(signed, receipt.sender, receipt.recipient, expected, exchange)
            let peer = exchange.peers[index]
            guard let confirmed = mergeReceipt(known: peer.confirmed, receipt: receipt.received, lastCounter: peer.counter) else {
                throw ExchangeError.damaged
            }
            exchange.peers[index].confirmed = confirmed
            exchange.peers[index].lastContact = date
            let ids = exchange.outgoing.filter { $0.peer == peer.id && wasReceived(received: confirmed, counter: $0.counter) }.map(\.id)
            exchange.mark(Set(ids), .acknowledged, at: date)
            exchange.pruneRelay(at: date)
            self.exchange = exchange
            return false
        }
        guard let event = decodeEvent(bytes: signed.content) else { throw ExchangeError.damaged }
        let index = try Self.check(signed, event.sender, event.recipient, expected, exchange)
        switch arrive(received: exchange.peers[index].received, localOrder: exchange.peers[index].order, counter: event.counter, order: event.order) {
        case .duplicate: return true
        case .refused: throw ExchangeError.damaged
        case let .new(received):
            exchange.peers[index].received = received
            exchange.peers[index].lastContact = date
            exchange.peers[index].order = max(exchange.peers[index].order, event.order)
            var next = self
            next.exchange = exchange
            try next.apply(event, from: exchange.peers[index], at: date)
            guard next.valid else { throw ExchangeError.damaged }
            self = next
            return true
        }
    }

    private static func check(_ signed: SignedData, _ sender: Data, _ recipient: Data, _ expected: UUID?, _ exchange: Exchange) throws -> Int {
        guard recipient == exchange.device.data else { throw ExchangeError.notForThisDevice }
        guard let sender = UUID(data: sender), expected == nil || expected == sender else { throw ExchangeError.unknownDevice }
        let index = try exchange.index(of: sender)
        guard exchange.peers[index].keys.verifies(signed.signature, signed.content) else { throw ExchangeError.wrongSignature }
        return index
    }

    private mutating func apply(_ event: Event, from peer: Peer, at date: Date) throws {
        guard let id = UUID(data: event.id) else { throw ExchangeError.damaged }
        switch event.kind {
        case .status:
            let body = try JSONDecoder().decode(StatusBody.self, from: event.body)
            let created = Date(milliseconds: body.created)
            guard body.kind != .unknown, body.place.count <= Self.placeLimit, body.place.utf8.count <= Self.placeBytes, body.location?.valid != false,
                  created.plausible, body.source != .exchange, body.source != .device || (body.mine && body.member == nil) else { throw ExchangeError.damaged }
            let member = body.member ?? peer.member
            let author = body.mine ? peer.member : body.author == peer.knowsMeAs ? me : body.author
            // Only I report my own status.
            guard member != me, member != peer.knowsMeAs else { return }
            let known = history.first { $0.id == body.id }
            if known?.device == peer.id { return }
            var report = CheckIn(kind: body.kind, place: body.place, created: created, member: member, author: author,
                                 device: peer.id, source: body.source == .device ? .exchange : body.source, received: date)
            // Nobody replaces a saved report or blocks a report of another iPhone with its ID.
            report.id = known == nil ? body.id : id
            report.location = body.location
            report.order = body.sequence
            history.append(report)
            dropOldReports(from: peer.id)
        case .message:
            let text = try JSONDecoder().decode(MessageBody.self, from: event.body).text.trimmed
            let created = Date(milliseconds: event.createdMs)
            guard !text.isEmpty, text.count <= Exchange.messageLimit, text.utf8.count <= Exchange.messageBytes, created.plausible else { throw ExchangeError.damaged }
            exchange?.messages.append(FamilyMessage(id: id, peer: peer.id, text: text, created: created,
                                                    received: date, order: event.order, counter: event.counter))
            let stored = exchange?.messages.filter { $0.peer == peer.id && $0.received != nil } ?? []
            let old = Set(stored.dropLast(Exchange.itemLimit).map(\.id))
            if !old.isEmpty { exchange?.messages.removeAll { old.contains($0.id) } }
        case .withdrawn: break
        case .plan:
            let agreement = try JSONDecoder().decode(Agreement.self, from: event.body)
            guard agreement.valid else { throw ExchangeError.damaged }
            try offer(PlanOffer(peer: peer.id, counter: event.counter, received: date, agreement: agreement))
        }
    }

    /// The position of my own report. A stored value stays correct after old reports of other people are dropped.
    private func sequence(at index: Int) -> UInt64 {
        if let order = history[index].order { return order }
        let fixed = history[..<index].lastIndex { $0.device == thisDevice && $0.order != nil }
        return fixed.map { (history[$0].order ?? 0) + UInt64(index - $0) } ?? UInt64(index) + 1
    }

    /// Keeps what the state of each member needs. The counters still refuse a dropped report that arrives again.
    private mutating func dropOldReports(from peer: UUID) {
        let reports = history.filter { $0.device == peer }
        guard reports.count > Exchange.itemLimit else { return }
        var needed: Set<UUID> = []
        for member in members {
            let all = reports.filter { $0.member == member.id }
            for part in [all, all.filter(\.kind.isContact)] {
                needed.formUnion([latest(part), part.filter { $0.order != nil }.max { ($0.order ?? 0) < ($1.order ?? 0) }].compactMap { $0?.id })
            }
        }
        let old = Set(reports.map(\.id).filter { !needed.contains($0) }.prefix(reports.count - Exchange.itemLimit))
        for index in history.indices where history[index].device == thisDevice && history[index].source == .device { history[index].order = sequence(at: index) }
        history.removeAll { old.contains($0.id) }
    }

    // MARK: Transfer with codes

    private static let bundleMagic = Data("LUB1".utf8)
    private static let bundleInfo = Data("Luchina.bundle.1".utf8)
    /// One series of codes. A later series continues with the events that are still missing.
    private static let bundleLimit = 200_000

    /// The receipt and the waiting events for one absent or offline iPhone. Only that iPhone can open them.
    func bundle(for peer: UUID) throws -> Data {
        guard let exchange else { throw ExchangeError.unknownDevice }
        let index = try exchange.index(of: peer)
        var packets = try FrameBuffer.frame(exchange.receipt(for: peer))
        for item in exchange.pending(for: peer) {
            guard let bytes = item.bytes else { continue }
            let frame = FrameBuffer.frame(bytes)
            guard packets.count + frame.count <= Self.bundleLimit else { break }
            packets += frame
        }
        let key = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: exchange.peers[index].keys.sealing)
        var sender = try HPKE.Sender(recipientKey: key, ciphersuite: .Curve25519_SHA256_ChachaPoly, info: Self.bundleInfo)
        return try Self.bundleMagic + sender.encapsulatedKey + sender.seal(packets)
    }

    static func isBundle(_ data: Data) -> Bool { data.starts(with: bundleMagic) }

    struct OpenedBundle {
        let sender: UUID
        /// The kinds of the events that were not stored. No value for an event of a later version of the app.
        var refused: [EventKind?] = []
    }

    /// Stores each valid event. A refused event stays without a receipt.
    mutating func openBundle(_ data: Data, receiptOnly: Bool = false, at date: Date = .now) throws -> OpenedBundle {
        guard let exchange, data.count > 36, Self.isBundle(data) else { throw ExchangeError.damaged }
        let body = data.dropFirst(4)
        guard var recipient = try? HPKE.Recipient(privateKey: exchange.keys.sealingKey(), ciphersuite: .Curve25519_SHA256_ChachaPoly,
                                                  info: Self.bundleInfo, encapsulatedKey: Data(body.prefix(32))),
              let clear = try? recipient.open(Data(body.dropFirst(32))) else { throw ExchangeError.notForThisDevice }
        var buffer = FrameBuffer()
        let packets = try buffer.add(clear)
        guard let first = packets.first, let signed = SignedData(first), let receipt = decodeReceipt(bytes: signed.content),
              let sender = UUID(data: receipt.sender), buffer.isEmpty else { throw ExchangeError.damaged }
        var next = self
        _ = try next.ingest(first, from: sender, at: date)
        var result = OpenedBundle(sender: sender)
        for packet in packets.dropFirst() where !receiptOnly {
            do { _ = try next.ingest(packet, from: sender, at: date) } catch {
                result.refused.append(SignedData(packet).flatMap { decodeEvent(bytes: $0.content) }?.kind)
            }
        }
        self = next
        return result
    }

    // MARK: Trust

    /// Ends the exchange with one iPhone. Copies that it has already stay there.
    mutating func removePeer(_ id: UUID, at date: Date = .now) {
        guard let index = exchange?.peers.firstIndex(where: { $0.id == id && $0.removed == nil }) else { return }
        exchange?.peers[index].removed = date
        exchange?.offers.removeAll { $0.peer == id }
        exchange?.relay?.forget(id)
        exchange?.withdraw(for: id, at: date)
        // A later trust needs a new decision to keep copies.
        recovery?.accepts.remove(id)
    }

    /// The iPhones of a person who left the plan are no longer trusted.
    /// Another user of this iPhone gets a new device ID without the keys, queue and messages of the earlier one. Else the others read the new status as a status of the earlier user.
    mutating func removePeers(after old: Household, at date: Date = .now) {
        // A person who only gets another member ID stays the same person. The old ID is then not in the plan.
        let another = old.me.flatMap { owner in me != owner && (me == nil || members.contains { $0.id == owner }) ? owner : nil }
        if let owner = another {
            // Earlier versions did not record who gave a status. It stays a status of the earlier user.
            for index in history.indices where history[index].member == nil {
                history[index].member = owner
                if history[index].source == .device, history[index].author == nil { history[index].author = owner }
            }
        }
        if exchange != nil, let owner = another, let index = devices.firstIndex(where: { $0.id == thisDevice }) {
            let device = Device(name: devices[index].name, owner: me)
            devices[index].owner = members.contains { $0.id == owner } ? owner : nil
            devices[index].replaced = date
            devices[index].successor = device.id
            devices.append(device)
            thisDevice = device.id
            exchange = nil
            recovery?.accepts = []
        }
        let left = Set(old.members.map(\.id)).subtracting(members.map(\.id))
        for peer in exchange?.active ?? [] where left.contains(peer.member) { removePeer(peer.id, at: date) }
    }

    mutating func trust(_ card: DeviceCard, member: UUID, knowsMeAs: UUID, at date: Date = .now) throws {
        guard card.device != thisDevice else { throw ExchangeError.ownCode }
        // An invitation must not name me as the other person.
        guard member != me, member != knowsMeAs else { throw ExchangeError.damaged }
        try withExchange { exchange in
            if let index = exchange.peers.firstIndex(where: { $0.id == card.device }) {
                guard exchange.peers[index].keys == card.keys else { throw ExchangeError.changedKeys }
                exchange.peers[index].person = card.person
                exchange.peers[index].member = member
                exchange.peers[index].knowsMeAs = knowsMeAs
                exchange.peers[index].trusted = date
                exchange.peers[index].removed = nil
            } else {
                exchange.peers.append(Peer(id: card.device, person: card.person, member: member, keys: card.keys, trusted: date, knowsMeAs: knowsMeAs))
            }
        }
    }

    mutating func prepareExchange() throws { try withExchange { _ in } }
}

/// The public identity of one iPhone. The other person scans it from the screen.
struct DeviceCard: Codable, Equatable {
    static let nameLimit = 100
    let device: UUID
    let keys: PublicKeys
    let person: String

    init(device: UUID, keys: PublicKeys, person: String) {
        self.device = device
        self.keys = keys
        self.person = String(person.prefix(Self.nameLimit))
    }

    var valid: Bool { keys.valid && !person.trimmed.isEmpty && person.count <= Self.nameLimit }
}

/// Shown by the first iPhone. It is valid for a short time and for one answer.
struct Invitation: Codable, Equatable {
    static let lifetime: TimeInterval = 600
    private static let magic = Data("LUI1".utf8)

    let card: DeviceCard
    let token: UUID
    let expires: Date
    /// The inviting person and the invited person in the plan of the first iPhone.
    let host: UUID
    let guest: UUID
    let guestName: String

    init(from plan: Household, guest: UUID, app: AppLocale, at date: Date = .now) throws {
        guard let exchange = plan.exchange, let me = plan.me, guest != me else { throw ExchangeError.ownerMissing }
        card = DeviceCard(device: exchange.device, keys: exchange.keys.open, person: plan.name(of: me, app))
        token = UUID()
        expires = date.addingTimeInterval(Self.lifetime)
        host = me
        self.guest = guest
        guestName = String(plan.name(of: guest, app).prefix(DeviceCard.nameLimit))
    }

    func signed(_ keys: DeviceKeys) throws -> Data { try keys.sign(Self.magic + JSONEncoder().encode(self)) }

    /// No value if the data is not an invitation.
    static func read(_ data: Data, at date: Date = .now) throws -> Invitation? {
        guard let value: Invitation = try readSigned(data, magic, card: \.card) else { return nil }
        guard value.guestName.count <= DeviceCard.nameLimit, value.guest != value.host else { throw ExchangeError.damaged }
        // The clocks of the two iPhones can differ, so only the inviting iPhone checks the exact time.
        guard value.expires > date.addingTimeInterval(-86400) else { throw ExchangeError.expired }
        return value
    }
}

/// Shown by the second iPhone after its user accepts the invitation.
struct InvitationAnswer: Codable, Equatable {
    private static let magic = Data("LUA1".utf8)
    let card: DeviceCard
    let token: UUID

    init(to invitation: Invitation, from plan: Household, app: AppLocale) throws {
        guard let exchange = plan.exchange, let me = plan.me else { throw ExchangeError.ownerMissing }
        card = DeviceCard(device: exchange.device, keys: exchange.keys.open, person: plan.enteredName(of: me).isEmpty ? invitation.guestName : plan.name(of: me, app))
        token = invitation.token
    }

    func signed(_ keys: DeviceKeys) throws -> Data { try keys.sign(Self.magic + JSONEncoder().encode(self)) }

    static func read(_ data: Data, for invitation: Invitation?, at date: Date = .now) throws -> InvitationAnswer? {
        guard let value: InvitationAnswer = try readSigned(data, magic, card: \.card) else { return nil }
        guard let invitation, value.token == invitation.token, date < invitation.expires else { throw ExchangeError.expired }
        return value
    }
}

private func readSigned<T: Decodable>(_ data: Data, _ magic: Data, card: KeyPath<T, DeviceCard>) throws -> T? {
    guard data.starts(with: magic) else { return nil }
    guard data.count <= 4096, let signed = SignedData(data),
          let value = try? JSONDecoder().decode(T.self, from: signed.content.dropFirst(magic.count)),
          value[keyPath: card].valid else { throw ExchangeError.damaged }
    guard value[keyPath: card].keys.verifies(signed.signature, signed.content) else { throw ExchangeError.wrongSignature }
    return value
}

/// Restores packets from a stream or from small radio packets.
struct FrameBuffer {
    static let limit = 256 * 1024
    private var bytes = Data()
    var isEmpty: Bool { bytes.isEmpty }

    static func frame(_ packet: Data) -> Data {
        withUnsafeBytes(of: UInt32(packet.count).bigEndian) { Data($0) } + packet
    }

    mutating func add(_ data: Data) throws -> [Data] {
        bytes += data
        var packets: [Data] = []
        var start = bytes.startIndex
        // One removal at the end. A removal for each packet copies the remaining bytes each time.
        defer { bytes = Data(bytes[start...]) }
        while bytes.endIndex - start >= 4 {
            let content = start + 4
            let length = bytes[start ..< content].reduce(0) { $0 << 8 | Int($1) }
            guard (1 ... Self.limit).contains(length) else { throw ExchangeError.damaged }
            guard bytes.endIndex - content >= length else { break }
            packets.append(Data(bytes[content ..< content + length]))
            start = content + length
        }
        return packets
    }
}
