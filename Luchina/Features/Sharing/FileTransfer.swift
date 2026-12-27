import SwiftUI

/// Moves one large file between two trusted iPhones. It runs only with an open plan, in the foreground and after a tap.
@Observable @MainActor
final class FileTransfer {
    enum State: Equatable {
        case off
        /// The app calculates the hash of the file.
        case preparing(String)
        case offering(FileOffer, sent: Int64, connected: Bool)
        case searching
        case offered(FileOffer)
        case receiving(FileOffer, Int64)
        /// The connection ended. The app searches for the other iPhone.
        case lost(FileOffer, Int64)
        case checking(FileOffer)
        case received(FileOffer)
        case failed(ShareError)
    }

    private(set) var state = State.off
    private(set) var peer: UUID?
    private(set) var items: [ReceivedFiles.Item] = []
    /// No route works. True if the user refused the access.
    private(set) var networkProblem: Bool?
    let files: ReceivedFiles
    @ObservationIgnored private weak var session: Session?
    @ObservationIgnored private let routes: [ShareRoute]
    @ObservationIgnored private let search = ShareSearch()
    @ObservationIgnored private var server: ShareServer?
    @ObservationIgnored private var client: ShareClient?
    @ObservationIgnored private var hosts: [ShareHost] = []
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var opened: URL?
    @ObservationIgnored private var watch: Task<Void, Never>?

    init(session: Session, files: ReceivedFiles = ReceivedFiles(), routes: [ShareRoute] = ShareRoute.forFiles) {
        self.session = session
        self.files = files
        self.routes = routes
    }

    var isRunning: Bool {
        switch state {
        case .off, .received, .failed: false
        default: true
        }
    }

    func refresh() { items = files.items() }

    /// Ends all connections. A received part stays for the next start.
    func stop() {
        let server = server
        Task { await server?.stop() }
        search.stop()
        work?.cancel()
        watch?.cancel()
        client?.close()
        opened?.stopAccessingSecurityScopedResource()
        (self.server, client, work, watch, opened, hosts, peer) = (nil, nil, nil, nil, nil, [], nil)
        state = .off
        items = []
        networkProblem = nil
        KeepAwake.set(false, for: self)
    }

    private func access(to id: UUID) -> ShareAccess? {
        guard let session, !session.hidden, let exchange = session.household?.exchange, let peer = exchange.peer(id), peer.removed == nil else { return nil }
        return .trusted(own: exchange.keys.link, peer: peer.keys.link)
    }

    private func begin(_ peer: UUID) {
        stop()
        refresh()
        self.peer = peer
        KeepAwake.set(true, for: self)
        // A removed iPhone, a new user of this iPhone or a lock ends the transfer.
        watch = Task { [weak self] in
            while (try? await Task.sleep(for: .seconds(1))) != nil, let self {
                if isRunning, access(to: peer) == nil { return stop() }
            }
        }
    }

    private func fail(_ error: any Error) {
        let reason = error as? ShareError ?? .storage
        let peer = peer
        stop()
        refresh()
        self.peer = peer
        state = .failed(reason)
    }

    // MARK: Sending

    /// `url` can be on an external drive. The app reads it there and makes no copy.
    func send(_ url: URL, to id: UUID) {
        guard let access = access(to: id) else { return }
        begin(id)
        if url.startAccessingSecurityScopedResource() { opened = url }
        let name = FileOffer.safeName(url.lastPathComponent)
        state = .preparing(name)
        work = Task {
            do {
                let hash = try await Self.hash(url)
                guard !Task.isCancelled else { return }
                let offer = FileOffer(name: name, size: hash.size, sha256: hash.sha256)
                guard offer.valid else { throw ShareError.unreadable }
                let source = try ShareSource(list: [offer], files: [offer.id: ["file": .init(url: url, size: offer.size)]])
                let (events, report) = AsyncStream.makeStream(of: ShareServer.Event.self)
                let server = ShareServer(source: source, access: access) { report.yield($0) }
                self.server = server
                state = .offering(offer, sent: 0, connected: false)
                await server.start(routes, name: UUID().uuidString)
                for await event in events {
                    guard !Task.isCancelled, case let .offering(_, sent, connected) = state else { return }
                    switch event {
                    case .ready: networkProblem = nil
                    case let .failed(refused): networkProblem = refused
                    case .unreadable: throw ShareError.unreadable
                    case let .connections(count): state = .offering(offer, sent: sent, connected: count > 0)
                    case let .sent(_, upTo): state = .offering(offer, sent: upTo, connected: connected)
                    }
                }
            } catch { if !Task.isCancelled { fail(error as? ShareError ?? .unreadable) } }
        }
    }

    @concurrent private static func hash(_ url: URL) async throws -> (size: Int64, sha256: String) {
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { throw ShareError.unreadable }
        return try packageHash(url)
    }

    // MARK: Receiving

    /// Searches for the selected iPhone and shows its file. Nothing arrives before `accept`.
    func receive(from id: UUID) {
        guard access(to: id) != nil else { return }
        begin(id)
        #if DEBUG && targetEnvironment(simulator)
        if UserDefaults.standard.bool(forKey: "simulateLostFile") {
            state = .lost(FileOffer(name: "synthetic-map-of-the-country.pmtiles", size: 5_000_000_000, sha256: String(repeating: "0", count: 64)), 2_500_000_000)
            return
        }
        #endif
        state = .searching
        search.start(routes) { [weak self] in self?.hosts = $0 } onProblem: { [weak self] in self?.networkProblem = $0 }
        work = Task {
            do {
                let offer = try await find(id)
                state = .offered(offer)
            } catch { if !Task.isCancelled { fail(error) } }
        }
    }

    /// The name of a found iPhone says nothing. Only the right one can answer the handshake.
    private func find(_ id: UUID, _ wanted: FileOffer? = nil) async throws -> FileOffer {
        while true {
            try Task.checkCancellation()
            for host in hosts {
                guard let access = access(to: id) else { throw ShareError.refused }
                guard let next = try? await ShareClient.connect(host, access) else { continue }
                if Task.isCancelled {
                    next.close()
                    throw CancellationError()
                }
                guard let offer = try? await next.list([FileOffer].self).first, offer.valid else {
                    next.close()
                    continue
                }
                // Another name is not another file.
                guard wanted == nil || wanted?.id == offer.id else {
                    next.close()
                    throw ShareError.changed
                }
                client?.close()
                client = next
                return offer
            }
            try await Task.sleep(for: .seconds(1))
        }
    }

    /// Continues after an interruption, also after a new start of the app.
    func accept() {
        guard case let .offered(offer) = state, let peer else { return }
        state = .receiving(offer, files.received(offer))
        work = Task {
            do {
                try await get(offer, from: peer)
                refresh()
                search.stop()
                client?.close()
                KeepAwake.set(false, for: self)
                state = .received(offer)
            } catch { if !Task.isCancelled { fail(error) } }
        }
    }

    private func get(_ offer: FileOffer, from peer: UUID) async throws {
        if files.isComplete(offer) { return }
        guard PackageStore.shared.freeSpace >= offer.size - files.received(offer) + PackageStore.reserve else { throw ShareError.noSpace }
        try files.begin(offer, from: peer)
        refresh()
        while files.received(offer) < offer.size {
            do {
                guard let client else { throw ShareError.interrupted }
                try await client.fetch(offer.id, "file", size: offer.size, to: files.part(offer), protection: .complete) { bytes in
                    Task { @MainActor [weak self] in
                        guard let self, case .receiving(offer, _) = self.state else { return }
                        self.state = .receiving(offer, bytes)
                    }
                }
            } catch ShareError.interrupted {
                // The search still runs, so the transfer continues as soon as the other iPhone is back.
                client?.close()
                client = nil
                state = .lost(offer, files.received(offer))
                // The other iPhone can close each connection at once.
                try await Task.sleep(for: .seconds(1))
                _ = try await find(peer, offer)
                state = .receiving(offer, files.received(offer))
            }
        }
        state = .checking(offer)
        let files = files
        try await Task.detached(priority: .userInitiated) { try files.finish(offer) }.value
    }

    func remove(_ id: String) {
        try? files.remove(id)
        refresh()
    }
}
