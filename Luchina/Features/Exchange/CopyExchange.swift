import CryptoKit
import SwiftUI

/// Moves the sealed copies between trusted iPhones. `Nearby` carries the packets. The receiver asks for each part.
@Observable @MainActor
final class CopyExchange {
    enum State: Equatable {
        case waiting, moving(Double), stored, refused(CopyRefusal)
    }

    private struct Outgoing {
        let offer: CopyOffer
        let file: Data
        let documents: Bool
        let belongings: Bool?
        let code: Date?
        /// A later trust with the same iPhone needs a new decision.
        let trusted: Date
        /// The copy of another person that goes back.
        let kept: UUID?
    }

    private struct Incoming {
        let offer: CopyOffer
        var data = Data()
    }

    /// The copies from this iPhone, by the ID of the other one.
    private(set) var states: [UUID: State] = [:]
    /// The kept copy that goes back or went back, by the ID of the other iPhone. The other states are about my copy.
    private(set) var returning: [UUID: UUID] = [:]
    /// The part that arrived, by the ID of the other iPhone.
    private(set) var arriving: [UUID: Double] = [:]
    /// The recovery screen waits for my copy.
    var waitsForMine = false
    @ObservationIgnored private let session: Session
    @ObservationIgnored private var outgoing: [UUID: Outgoing] = [:]
    /// The parts stay after a broken connection until the lock.
    @ObservationIgnored private var incoming: [UUID: Incoming] = [:]
    @ObservationIgnored private var generation = 0

    init(session: Session) { self.session = session }

    /// The last connection to this iPhone ended. The parts stay for the next one.
    func pause(_ peer: UUID) {
        if case .moving = states[peer] { states[peer] = .waiting }
        arriving[peer] = nil
    }

    func pause() { Set(states.keys).union(arriving.keys).forEach { pause($0) } }

    /// The state of giving back one kept copy, by the ID of the other iPhone.
    func returns(of copy: UUID) -> [State] { returning.filter { $0.value == copy }.compactMap { states[$0.key] } }

    /// Removes all copies from memory.
    func reset() {
        generation += 1
        states = [:]
        returning = [:]
        arriving = [:]
        outgoing = [:]
        incoming = [:]
        waitsForMine = false
    }

    // MARK: Sending

    /// Prepares a copy of my plan. Nothing goes out before a connection.
    func prepare(for peer: UUID, documents: Bool, belongings: Bool = false, app: AppLocale, at date: Date = .now) async throws {
        guard var plan = session.household, let code = plan.recovery?.code, let trusted = plan.exchange?.peer(peer), trusted.removed == nil else { throw ExchangeError.notSaved }
        if !documents { plan.documents = nil }
        if !belongings { plan.belongings = nil }
        let request = generation
        let files = try await session.files(of: plan)
        let file = try await PlanBackup.copy(plan, files: files, code: code, at: date)
        guard request == generation, session.household?.exchange?.peer(peer)?.trusted == trusted.trusted else { throw CancellationError() }
        let person = String(plan.name(of: plan.me, app).prefix(DeviceCard.nameLimit))
        start(file, .keep, person: person, created: date, peer: peer, documents: documents, belongings: belongings, code: code.created, trusted: trusted.trusted)
    }

    /// The helper gives a kept copy to the new iPhone of its owner.
    func giveBack(_ copy: KeptCopy, to peer: UUID) throws {
        guard let trusted = session.household?.exchange?.peer(peer), trusted.removed == nil else { throw ExchangeError.notSaved }
        let file = try session.file(copy.id)
        guard file.count == copy.size, Data(SHA256.hash(data: file)) == copy.digest else { throw ExchangeError.damaged }
        start(file, .giveBack, person: copy.person, created: copy.created, peer: peer, documents: false, code: nil, trusted: trusted.trusted, kept: copy.id)
    }

    private func start(_ file: Data, _ purpose: CopyOffer.Purpose, person: String, created: Date, peer: UUID, documents: Bool, belongings: Bool? = nil, code: Date?,
                       trusted: Date, kept: UUID? = nil) {
        let offer = CopyOffer(copy: UUID(), purpose: purpose, person: person, created: created.milliseconds, size: file.count,
                              digest: Data(SHA256.hash(data: file)))
        outgoing[peer] = Outgoing(offer: offer, file: file, documents: documents, belongings: belongings, code: code, trusted: trusted, kept: kept)
        returning[peer] = kept
        states[peer] = .waiting
    }

    /// The first packet for each new connection.
    func offer(for peer: UUID) -> (copy: UUID, packet: Data)? {
        guard let item = outgoing[peer], let exchange = session.household?.exchange else { return nil }
        guard let known = exchange.peer(peer), known.removed == nil, known.trusted == item.trusted, !isDeleted(item) else {
            forget(peer)
            return nil
        }
        guard let packet = try? CopyPacket.write(.offer(item.offer), to: peer, exchange) else { return nil }
        return (item.offer.copy, packet)
    }

    /// The user deleted the kept copy after the decision to give it back.
    private func isDeleted(_ item: Outgoing) -> Bool {
        guard let kept = item.kept else { return false }
        return session.household?.recovery?.kept.contains { $0.id == kept } != true
    }

    private func forget(_ peer: UUID) {
        outgoing[peer] = nil
        states[peer] = nil
        returning[peer] = nil
    }

    // MARK: Receiving

    /// Handles one packet and returns the answer for the same connection.
    func answer(_ packet: Data, from id: UUID, at date: Date = .now) throws -> Data? {
        guard let exchange = session.household?.exchange else { throw ExchangeError.notSaved }
        guard let peer = exchange.peer(id) else { throw ExchangeError.unknownDevice }
        guard peer.removed == nil else { throw ExchangeError.removedDevice }
        func write(_ message: CopyMessage) throws -> Data { try CopyPacket.write(message, to: id, exchange) }
        switch try CopyPacket.read(packet, from: peer, exchange) {
        case let .message(.offer(offer)):
            if let refusal = refusal(of: offer, from: id, at: date) {
                drop(id)
                return try write(.refused(copy: offer.copy, refusal))
            }
            if kept(offer, from: id)?.copy == offer.copy { return try write(.stored(copy: offer.copy)) }
            if incoming[id]?.offer != offer { incoming[id] = Incoming(offer: offer) }
            let position = incoming[id]?.data.count ?? 0
            arriving[id] = Double(position) / Double(offer.size)
            return try write(.need(copy: offer.copy, from: position))
        case let .part(copy, from, bytes):
            guard var item = incoming[id], item.offer.copy == copy, from == item.data.count, item.data.count + bytes.count <= item.offer.size else { return nil }
            // The user can turn off the copies during the transfer.
            if let refusal = refusal(of: item.offer, from: id, at: date) {
                drop(id)
                return try write(.refused(copy: copy, refusal))
            }
            // Without the second reference, the append does not copy the complete data.
            incoming[id] = nil
            item.data += bytes
            guard item.data.count == item.offer.size else {
                arriving[id] = Double(item.data.count) / Double(item.offer.size)
                defer { incoming[id] = item }
                return try write(.need(copy: copy, from: item.data.count))
            }
            arriving[id] = nil
            guard Data(SHA256.hash(data: item.data)) == item.offer.digest else { return try write(.refused(copy: copy, .damaged)) }
            return try write(save(item, from: id, at: date) ? .stored(copy: copy) : .refused(copy: copy, .notSaved))
        case let .message(.need(copy, from)):
            guard let item = outgoing[id], item.offer.copy == copy, (0 ..< item.offer.size).contains(from) else { return nil }
            guard !isDeleted(item) else {
                forget(id)
                return nil
            }
            states[id] = .moving(Double(from) / Double(item.offer.size))
            return CopyPacket.writePart(copy, from: from, of: item.file)
        case let .message(.stored(copy)):
            guard let item = outgoing[id], item.offer.copy == copy else { return nil }
            if item.offer.purpose == .keep, let code = item.code {
                let helper = RecoveryHelper(id: id, person: peer.person, created: Date(milliseconds: item.offer.created), documents: item.documents, code: code, belongings: item.belongings)
                guard session.update({ plan in
                    plan.changeRecovery { $0.helpers.removeAll { $0.id == id }; $0.helpers.append(helper) }
                }) else { return nil }
            }
            outgoing[id] = nil
            states[id] = .stored
            return nil
        case let .message(.refused(copy, reason)):
            guard outgoing[id]?.offer.copy == copy else { return nil }
            outgoing[id] = nil
            states[id] = .refused(reason)
            return nil
        }
    }

    private func drop(_ peer: UUID) {
        incoming[peer] = nil
        arriving[peer] = nil
    }

    private func kept(_ offer: CopyOffer, from peer: UUID) -> KeptCopy? {
        session.household?.recovery?.kept.first { $0.device == peer && $0.mine == (offer.purpose == .giveBack) }
    }

    private func refusal(of offer: CopyOffer, from peer: UUID, at date: Date) -> CopyRefusal? {
        guard offer.purpose == .giveBack ? waitsForMine : session.household?.recovery?.accepts.contains(peer) == true else { return .notWanted }
        let created = Date(milliseconds: offer.created)
        // A wrong clock must not block all later copies.
        guard offer.valid, created < date.addingTimeInterval(86400) else { return .damaged }
        if offer.purpose == .keep, let known = kept(offer, from: peer), known.created > created { return .older }
        return nil
    }

    private func save(_ item: Incoming, from peer: UUID, at date: Date) -> Bool {
        let mine = item.offer.purpose == .giveBack
        let copy = KeptCopy(id: UUID(), copy: item.offer.copy, device: peer, person: item.offer.person, created: Date(milliseconds: item.offer.created),
                            received: date, size: item.offer.size, digest: item.offer.digest, mine: mine)
        return session.update(files: [copy.id: item.data]) { plan in
            plan.changeRecovery { recovery in
                recovery.kept.removeAll { $0.mine == mine && $0.device == peer }
                recovery.kept.append(copy)
            }
        }
    }
}
