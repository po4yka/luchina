import Foundation
import Network
import Synchronization

/// Sends the files of one source. It reads no other data of the app.
actor ShareServer {
    enum Event: Sendable {
        case ready
        /// No route works.
        case failed(refused: Bool)
        /// A file of this source is not readable now.
        case unreadable
        case connections(Int)
        /// The bytes of one item that one connection received.
        case sent(item: String, upTo: Int64)
    }

    /// Four public readers are enough for a home. More connections cannot slow down this iPhone.
    static let connectionLimit = 4
    /// A stranger can open connections and say nothing. The oldest one closes, so that they do not keep a trusted iPhone out.
    static let silentLimit = 8

    private let source: ShareSource
    private let access: ShareAccess
    private let idle: Duration
    private let restart: Duration
    private let make: @Sendable (ShareRoute, String) throws -> NWListener
    private let report: @Sendable (Event) -> Void
    private var listeners: [ShareRoute: NWListener] = [:]
    private var restarts: [ShareRoute: Task<Void, Never>] = [:]
    private var channels: [ObjectIdentifier: (channel: ShareChannel, task: Task<Void, Never>)] = [:]
    /// The connections without a readable request, oldest first. A copied first message of the encryption proves nothing.
    private var silent: [ObjectIdentifier] = []
    private var running = true
    /// Routes that do not work now, and whether the user refused the access. The handlers report while they hold it, so the order of the events stays.
    private let problems = Mutex<[ShareRoute: Bool]>([:])

    /// A test gives its own listeners and a short pause.
    init(source: ShareSource, access: ShareAccess, idle: Duration = .seconds(60), restart: Duration = .seconds(5),
         make: @escaping @Sendable (ShareRoute, String) throws -> NWListener = { try $0.listener(name: $1) }, report: @escaping @Sendable (Event) -> Void) {
        self.source = source
        self.access = access
        self.idle = idle
        self.restart = restart
        self.make = make
        self.report = report
    }

    func start(_ routes: [ShareRoute], name: String) {
        for route in routes { open(route, name, of: routes.count) }
    }

    private func open(_ route: ShareRoute, _ name: String, of count: Int) {
        guard running else { return }
        guard let listener = try? make(route, name) else {
            fail(route, false, of: count)
            return reopen(route, name, of: count)
        }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return connection.cancel() }
            Task { await self.accept(connection, route) }
        }
        listener.serviceRegistrationUpdateHandler = { [weak self] change in if case .add = change { self?.work(route) } }
        listener.stateUpdateHandler = { [weak self] state in
            switch state {
            // Only Bonjour reports a registration.
            case .ready where route == .aware: self?.work(route)
            case let .waiting(error): self?.fail(route, error.isRefusal, of: count)
            case let .failed(error):
                self?.fail(route, error.isRefusal, of: count)
                Task { await self?.reopen(route, name, of: count) }
            default: break
            }
        }
        listeners[route] = listener
        listener.start(queue: DispatchQueue(label: "luchina.sharing.listener"))
    }

    /// The open connections continue.
    private func reopen(_ route: ShareRoute, _ name: String, of count: Int) {
        guard running, route.restarts else { return }
        listeners.removeValue(forKey: route)?.cancel()
        restarts[route]?.cancel()
        restarts[route] = Task { [weak self, restart] in
            guard (try? await Task.sleep(for: restart)) != nil else { return }
            await self?.open(route, name, of: count)
        }
    }

    private nonisolated func work(_ route: ShareRoute) {
        problems.withLock {
            $0[route] = nil
            report(.ready)
        }
    }

    /// One route can fail while another one works. The same route can fail many times.
    private nonisolated func fail(_ route: ShareRoute, _ refused: Bool, of count: Int) {
        problems.withLock {
            $0[route] = refused
            if $0.count >= count { report(.failed(refused: $0.values.contains(true))) }
        }
    }

    /// The port for a test without a search.
    var port: NWEndpoint.Port? { listeners.values.first?.port }

    func stop() {
        running = false
        listeners.values.forEach { $0.cancel() }
        listeners = [:]
        restarts.values.forEach { $0.cancel() }
        restarts = [:]
        for item in channels.values {
            item.channel.close()
            item.task.cancel()
        }
        channels = [:]
        silent = []
    }

    private func accept(_ connection: NWConnection, _ route: ShareRoute) {
        guard running else { return connection.cancel() }
        if silent.count >= Self.silentLimit, let oldest = channels.removeValue(forKey: silent.removeFirst()) {
            oldest.channel.close()
            oldest.task.cancel()
        }
        let channel = ShareChannel(connection)
        let id = ObjectIdentifier(channel)
        let task = Task { [source, access, idle, report] in
            try? await Self.serve(channel, route, source, access, idle, report) { await self.admit(id) }
            channel.close()
            self.close(id)
        }
        channels[id] = (channel, task)
        silent.append(id)
    }

    private var readers: Int { channels.count - silent.count }

    /// The first request of a connection takes one of the places.
    private func admit(_ id: ObjectIdentifier) -> Bool {
        guard let index = silent.firstIndex(of: id), readers < Self.connectionLimit else { return false }
        silent.remove(at: index)
        report(.connections(readers))
        return true
    }

    private func close(_ id: ObjectIdentifier) {
        guard channels.removeValue(forKey: id) != nil else { return }
        if let index = silent.firstIndex(of: id) { silent.remove(at: index) } else { report(.connections(readers)) }
    }

    @concurrent private static func serve(_ channel: ShareChannel, _ route: ShareRoute, _ source: ShareSource, _ access: ShareAccess, _ idle: Duration,
                                          _ report: @Sendable (Event) -> Void, _ admit: @Sendable () async -> Bool) async throws {
        try await channel.open()
        guard await channel.isNearby(route) else { return }
        let pipe = try await channel.limited(.seconds(15)) { try await SharePipe.answer(channel, access) }
        var open: (url: URL, handle: FileHandle)?
        defer { try? open?.handle.close() }
        var isAdmitted = false
        while !Task.isCancelled {
            let bytes = try await channel.limited(isAdmitted ? idle : min(idle, .seconds(15))) { try await pipe.receive(limit: ShareRequest.sizeLimit) }
            // An unknown request ends the connection.
            guard bytes.count <= ShareRequest.sizeLimit, let request = try? JSONDecoder().decode(ShareRequest.self, from: bytes) else { return try await refuse(pipe) }
            if !isAdmitted {
                guard await admit() else { return }
                isAdmitted = true
            }
            switch request {
            case .list:
                try await channel.limited(idle) { try await pipe.send(Data([ShareReply.list]) + source.list) }
            case let .read(item, path, from, count):
                guard let file = source.file(item, path, from: from, count: count) else { return try await refuse(pipe) }
                if open?.url != file.url {
                    try? open?.handle.close()
                    open = (try? FileHandle(forReadingFrom: file.url)).map { (file.url, $0) }
                }
                var sent = 0
                while sent < count {
                    // Without an answer, the other iPhone would connect again without end.
                    guard let handle = open?.handle, let part = file.read(from: from + Int64(sent), count: min(count - sent, ShareReply.partSize), with: handle) else {
                        // First the answer, because the sender then stops this server.
                        try? await refuse(pipe)
                        return report(.unreadable)
                    }
                    try await channel.limited(idle) { try await pipe.send(Data([ShareReply.part]) + part) }
                    sent += part.count
                }
                report(.sent(item: item, upTo: from + Int64(count)))
            }
        }
    }

    private static func refuse(_ pipe: SharePipe) async throws {
        try await pipe.channel.limited(.seconds(5)) {
            try await pipe.send(ShareReply.refused)
            // The answer must arrive before the connection closes.
            _ = try? await pipe.receive(limit: 1)
        }
    }
}
