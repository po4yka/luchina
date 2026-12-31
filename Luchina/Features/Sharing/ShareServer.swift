import Foundation
import Network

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
    private let report: @Sendable (Event) -> Void
    private var listeners: [NWListener] = []
    private var channels: [ObjectIdentifier: (channel: ShareChannel, task: Task<Void, Never>)] = [:]
    /// The connections without a readable request, oldest first. A copied first message of the encryption proves nothing.
    private var silent: [ObjectIdentifier] = []
    private var running = true
    private var problems: [Bool] = []

    init(source: ShareSource, access: ShareAccess, idle: Duration = .seconds(60), report: @escaping @Sendable (Event) -> Void) {
        self.source = source
        self.access = access
        self.idle = idle
        self.report = report
    }

    func start(_ routes: [ShareRoute], name: String) {
        guard running else { return }
        let opened = routes.compactMap { try? $0.listener(name: name) }
        for _ in opened.count ..< routes.count { fail(false, of: routes.count) }
        for listener in opened {
            listener.newConnectionHandler = { [weak self] connection in
                guard let self else { return connection.cancel() }
                Task { await self.accept(connection) }
            }
            listener.serviceRegistrationUpdateHandler = { [report] change in if case .add = change { report(.ready) } }
            listener.stateUpdateHandler = { [weak self] state in
                switch state {
                case let .waiting(error), let .failed(error): Task { await self?.fail(error.isRefusal, of: routes.count) }
                default: break
                }
            }
            listener.start(queue: DispatchQueue(label: "luchina.sharing.listener"))
        }
        listeners += opened
    }

    /// One route can fail while another one works.
    private func fail(_ refused: Bool, of count: Int) {
        guard running else { return }
        problems.append(refused)
        if problems.count >= count { report(.failed(refused: problems.contains(true))) }
    }

    /// The port for a test without a search.
    var port: NWEndpoint.Port? { listeners.first?.port }

    func stop() {
        running = false
        listeners.forEach { $0.cancel() }
        listeners = []
        for item in channels.values {
            item.channel.close()
            item.task.cancel()
        }
        channels = [:]
        silent = []
    }

    private func accept(_ connection: NWConnection) {
        guard running else { return connection.cancel() }
        if silent.count >= Self.silentLimit, let oldest = channels.removeValue(forKey: silent.removeFirst()) {
            oldest.channel.close()
            oldest.task.cancel()
        }
        let channel = ShareChannel(connection)
        let id = ObjectIdentifier(channel)
        let task = Task { [source, access, idle, report] in
            try? await Self.serve(channel, source, access, idle, report) { await self.admit(id) }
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

    @concurrent private static func serve(_ channel: ShareChannel, _ source: ShareSource, _ access: ShareAccess, _ idle: Duration,
                                          _ report: @Sendable (Event) -> Void, _ admit: @Sendable () async -> Bool) async throws {
        try await channel.open()
        guard channel.isLocal else { return }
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
