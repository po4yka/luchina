import SwiftUI

extension Session {
    private static let reserve = 2 * 1024 * 1024

    func ingest(_ packet: Data, from peer: UUID) throws -> Bool {
        guard var plan = household else { throw ExchangeError.notSaved }
        let old = plan
        let answer = try plan.ingest(packet, from: peer)
        guard plan == old || update(reserve: answer ? Self.reserve : 0, { $0 = plan }) else { throw ExchangeError.notSaved }
        return answer
    }

    func answerRelay(_ packet: Data, from peer: UUID) throws -> [RelayMessage] {
        guard var plan = household else { throw ExchangeError.notSaved }
        let old = plan
        let answers = try plan.answerRelay(packet, from: peer)
        if plan == old || update(reserve: Self.reserve, { $0 = plan }) { return answers }
        guard case .deliver = decodeRelay(bytes: packet) else { throw ExchangeError.notSaved }
        return try exchange { try $0.answerRelay(packet, from: peer, receiptOnly: true) }
    }

    func exchange<T>(incoming: Bool = false, _ edit: (inout Household) throws -> T) throws -> T {
        guard var plan = household else { throw ExchangeError.notSaved }
        let result = try edit(&plan)
        guard update(reserve: incoming ? Self.reserve : 0, { $0 = plan }) else { throw ExchangeError.notSaved }
        return result
    }

    func openBundle(_ data: Data) throws -> Household.OpenedBundle {
        do {
            return try exchange(incoming: true) { try $0.openBundle(data) }
        } catch ExchangeError.notSaved {
            _ = try exchange { try $0.openBundle(data, receiptOnly: true) }
            throw ExchangeError.notSaved
        }
    }
}

@Observable @MainActor
final class Nearby {
    enum PeerState: Equatable { case searching, connected, notFound }

    private(set) var running = false
    private(set) var carriers: [CarrierKind: CarrierState] = [:]
    private(set) var peers: [UUID: PeerState] = [:] {
        didSet { KeepAwake.set(peers.values.contains { $0 != .notFound }, for: self) }
    }
    let copies: CopyExchange
    let files: FileTransfer
    @ObservationIgnored private let session: Session
    @ObservationIgnored private let makeCarriers: () -> [any Carrier]
    @ObservationIgnored private let patience: Duration
    @ObservationIgnored private var active: [any Carrier] = []
    @ObservationIgnored private var connections: [Connection] = []
    @ObservationIgnored private var found: [String: NearbyDevice] = [:]
    @ObservationIgnored private var calling: Set<String> = []
    @ObservationIgnored private var unproven: [any PacketLink] = []
    @ObservationIgnored private var tasks: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored private var limit: Task<Void, Never>?

    private final class Connection {
        let peer: UUID
        let link: any PacketLink
        let secure: SecureLink
        var written: Set<UUID> = []
        var offered: Set<UUID> = []
        var live: [Data]?
        var tagged: Set<Data> = []
        var delivered: Set<Data> = []
        var confirmed = false

        init(peer: UUID, link: any PacketLink, secure: SecureLink) {
            self.peer = peer
            self.link = link
            self.secure = secure
        }
    }

    init(session: Session, patience: Duration = .seconds(45), carriers: @escaping () -> [any Carrier] = { [WiFiCarrier(), BluetoothCarrier()] }) {
        self.session = session
        copies = CopyExchange(session: session)
        files = FileTransfer(session: session)
        self.patience = patience
        makeCarriers = carriers
    }

    func start() {
        guard !running, let exchange = session.household?.exchange, !exchange.active.isEmpty else { return }
        running = true
        active = makeCarriers()
        for carrier in active {
            let kind = carrier.kind
            carrier.onState = { [weak self] in self?.carriers[kind] = $0 }
            carrier.onFound = { [weak self] device in
                self?.found[device.id] = device
                self?.run { await self?.call(device) }
            }
            carrier.onAccept = { [weak self] link in self?.run { await self?.answer(link) } }
            carrier.start()
        }
        expect()
        run { [weak self] in
            while (try? await Task.sleep(for: .seconds(5))) != nil, let self {
                let active = Set(session.household?.exchange?.active.map(\.id) ?? [])
                if active.isEmpty { return stop() }
                for connection in connections where !active.contains(connection.peer) { connection.link.close() }
                for device in found.values { run { [weak self] in await self?.call(device) } }
            }
        }
    }

    func stop(forLock: Bool = false) {
        if forLock || session.household == nil || session.hidden { files.stop() }
        if forLock || session.household == nil { copies.reset() } else { copies.pause() }
        guard running else { return }
        giveUp()
        running = false
        limit?.cancel()
        tasks.values.forEach { $0.cancel() }
        connections.forEach { $0.link.close() }
        active.forEach { $0.stop() }
        tasks = [:]
        connections = []
        active = []
        found = [:]
        calling = []
        carriers = [:]
        peers = [:]
    }

    func flush() {
        guard running else { return }
        expect()
        for connection in connections { run { [weak self] in await self?.send(connection) } }
    }

    private func run(_ work: @escaping @MainActor () async -> Void) {
        let id = UUID()
        tasks[id] = Task { [weak self] in
            await work()
            self?.tasks[id] = nil
        }
    }

    private func expect() {
        let active = session.household?.exchange?.active.map(\.id) ?? []
        peers = Dictionary(uniqueKeysWithValues: active.map { ($0, isConnected($0) ? .connected : .searching) })
        limit?.cancel()
        limit = Task { [weak self, patience] in
            try? await Task.sleep(for: patience)
            if !Task.isCancelled { self?.giveUp() }
        }
    }

    private func isConnected(_ peer: UUID) -> Bool { connections.contains { $0.peer == peer && $0.confirmed } }

    private func giveUp() {
        let missing = peers.filter { $0.value == .searching }.keys
        guard !missing.isEmpty else { return }
        missing.forEach { fail($0) }
    }

    private func fail(_ peer: UUID) {
        peers[peer] = .notFound
        let waiting = session.household?.exchange?.pending(for: peer).filter { $0.state == .saved }.map(\.id) ?? []
        if !waiting.isEmpty { session.update { $0.exchange?.mark(Set(waiting), .failed) } }
    }

    private func call(_ device: NearbyDevice) async {
        guard let exchange = session.household?.exchange, calling.insert(device.id).inserted else { return }
        defer { calling.remove(device.id) }
        for peer in exchange.active where running {
            if isConnected(peer.id) { continue }
            guard let secure = callPeer(purpose: .exchange, own: exchange.keys.link, peer: peer.keys.link), let first = secure.writeHandshake(),
                  let link = try? await device.connect() else { continue }
            var packets = link.packets.makeAsyncIterator()
            let limit = closeLater(link)
            guard (try? await link.send(first)) != nil, let reply = await packets.next(isolation: #isolation), secure.readHandshake(packet: reply), running else {
                limit.cancel()
                link.close()
                continue
            }
            let connection = Connection(peer: peer.id, link: link, secure: secure)
            run { [weak self] in await self?.exchangeEvents(connection, packets, limit, caller: true) }
            return
        }
    }

    private static let unprovenLimit = 8

    private func answer(_ link: any PacketLink) async {
        if unproven.count >= Self.unprovenLimit { unproven.removeFirst().close() }
        unproven.append(link)
        defer { unproven.removeAll { $0 === link } }
        guard let (connection, packets, limit) = await greet(link) else { return link.close() }
        await exchangeEvents(connection, packets, limit, caller: false)
    }

    private func greet(_ link: any PacketLink) async -> (Connection, AsyncStream<Data>.Iterator, Task<Void, Never>)? {
        guard let exchange = session.household?.exchange, let secure = answerPeer(purpose: .exchange, own: exchange.keys.link) else { return nil }
        var packets = link.packets.makeAsyncIterator()
        let limit = closeLater(link)
        guard let first = await packets.next(isolation: #isolation), secure.readHandshake(packet: first), let key = secure.peer(),
              let peer = session.household?.exchange?.active.first(where: { $0.keys.link == key }), running,
              let reply = secure.writeHandshake(), (try? await link.send(reply)) != nil else {
            limit.cancel()
            return nil
        }
        return (Connection(peer: peer.id, link: link, secure: secure), packets, limit)
    }

    private func closeLater(_ link: any PacketLink) -> Task<Void, Never> {
        Task {
            try? await Task.sleep(for: .seconds(15))
            if !Task.isCancelled { link.close() }
        }
    }

    private func exchangeEvents(_ connection: Connection, _ packets: AsyncStream<Data>.Iterator, _ limit: Task<Void, Never>, caller: Bool) async {
        var packets = packets
        connections.append(connection)
        if caller { await sendReceipt(connection) }
        while running, let bytes = await packets.next(isolation: #isolation) {
            guard connections.contains(where: { $0 === connection }), let packet = connection.secure.decrypt(bytes: bytes) else { break }
            do {
                let first = !connection.confirmed
                connection.confirmed = true
                unproven.removeAll { $0 === connection.link }
                limit.cancel()
                peers[connection.peer] = .connected
                if CopyPacket.isCopy(packet) {
                    if let answer = try copies.answer(packet, from: connection.peer) { await transmit(answer, connection) }
                } else if isRelay(packet: packet) {
                    await answerRelay(packet, connection)
                } else if try session.ingest(packet, from: connection.peer) || first && !caller { await sendReceipt(connection) }
            } catch ExchangeError.removedDevice, ExchangeError.unknownDevice, ExchangeError.notSaved {
                break
            } catch {
            }
            await send(connection)
        }
        limit.cancel()
        connection.link.close()
        guard connections.contains(where: { $0 === connection }) else { return }
        connections.removeAll { $0 === connection }
        guard running, connection.confirmed else { return }
        if isConnected(connection.peer) {
            for other in connections where other.peer == connection.peer {
                other.offered = []
                run { [weak self] in await self?.send(other) }
            }
        } else {
            copies.pause(connection.peer)
            fail(connection.peer)
        }
    }

    private func answerRelay(_ packet: Data, _ connection: Connection) async {
        let old = session.household?.exchange?.relay
        guard let answers = try? session.answerRelay(packet, from: connection.peer) else { return }
        for answer in answers {
            switch answer {
            case let .deliver(envelope), let .give(envelope): if !connection.delivered.insert(envelope.id).inserted { continue }
            default: break
            }
            if let packet = encodeRelay(message: answer) { await transmit(packet, connection) }
        }
        guard session.household?.exchange?.relay != old else { return }
        for other in connections where other !== connection { run { [weak self] in await self?.send(other) } }
    }

    private func sendEnvelopes(_ connection: Connection) async {
        guard let exchange = session.household?.exchange, exchange.peer(connection.peer)?.removed == nil else { return }
        let live = exchange.liveEnvelopes(at: connection.peer)
        let tags = exchange.envelopeTags(for: connection.peer).filter { !connection.tagged.contains($0.id) }
        let changed = connection.live != live
        connection.live = live
        connection.tagged.formUnion(tags.map(\.id))
        if changed, let packet = encodeRelay(message: .live(ids: live)) { await transmit(packet, connection) }
        if !tags.isEmpty, let packet = encodeRelay(message: .offer(tags: tags)) { await transmit(packet, connection) }
    }

    private func transmit(_ packet: Data, _ connection: Connection) async {
        guard let bytes = connection.secure.encrypt(message: packet), (try? await connection.link.send(bytes)) != nil else {
            return connection.link.close()
        }
    }

    private func sendReceipt(_ connection: Connection) async {
        guard let packet = try? session.household?.exchange?.receipt(for: connection.peer),
              let bytes = connection.secure.encrypt(message: packet) else { return connection.link.close() }
        try? await connection.link.send(bytes)
    }

    private func send(_ connection: Connection) async {
        guard connection.confirmed else { return }
        if let offer = copies.offer(for: connection.peer), connection.offered.insert(offer.copy).inserted {
            await transmit(offer.packet, connection)
        }
        await sendEnvelopes(connection)
        while let exchange = session.household?.exchange, exchange.peer(connection.peer)?.removed == nil,
              let item = exchange.pending(for: connection.peer).first(where: { !connection.written.contains($0.id) }), let packet = item.bytes {
            connection.written.insert(item.id)
            guard let bytes = connection.secure.encrypt(message: packet), (try? await connection.link.send(bytes)) != nil else {
                return connection.link.close()
            }
            guard session.update({ $0.exchange?.mark([item.id], .written) }) else { return connection.link.close() }
        }
    }
}
