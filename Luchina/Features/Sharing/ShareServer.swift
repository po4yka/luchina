import Foundation
import Network

/// Sends the files of one source. It reads no other data of the app.
actor ShareServer {
    enum Event: Sendable {
        case ready
        case failed(refused: Bool)
        case connections(Int)
        /// The bytes of one item that one connection received.
        case sent(item: String, upTo: Int64)
    }

    /// Four public readers are enough for a home. More connections cannot slow down this iPhone.
    static let connectionLimit = 4

    private let source: ShareSource
    private let access: ShareAccess
    private let idle: Duration
    private let report: @Sendable (Event) -> Void
    private var listeners: [NWListener] = []
    private var channels: [ObjectIdentifier: (channel: ShareChannel, task: Task<Void, Never>)] = [:]
    private var running = true

    init(source: ShareSource, access: ShareAccess, idle: Duration = .seconds(60), report: @escaping @Sendable (Event) -> Void) {
        self.source = source
        self.access = access
        self.idle = idle
        self.report = report
    }

    func start(_ routes: [ShareRoute], name: String) {
        guard running else { return }
        let opened = routes.compactMap { try? $0.listener(name: name) }
        guard !opened.isEmpty else { return report(.failed(refused: false)) }
        for listener in opened {
            listener.newConnectionHandler = { [weak self] connection in
                guard let self else { return connection.cancel() }
                Task { await self.accept(connection) }
            }
            listener.serviceRegistrationUpdateHandler = { [report] change in if case .add = change { report(.ready) } }
            listener.stateUpdateHandler = { [report] state in
                switch state {
                case let .waiting(error), let .failed(error): report(.failed(refused: error.isRefusal))
                default: break
                }
            }
            listener.start(queue: DispatchQueue(label: "luchina.sharing.listener"))
        }
        listeners += opened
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
    }

    private func accept(_ connection: NWConnection) {
        guard running, channels.count < Self.connectionLimit else { return connection.cancel() }
        let channel = ShareChannel(connection)
        let id = ObjectIdentifier(channel)
        let task = Task { [source, access, idle, report] in
            try? await Self.serve(channel, source, access, idle, report)
            channel.close()
            self.close(id)
        }
        channels[id] = (channel, task)
        report(.connections(channels.count))
    }

    private func close(_ id: ObjectIdentifier) {
        guard channels.removeValue(forKey: id) != nil else { return }
        report(.connections(channels.count))
    }

    @concurrent private static func serve(_ channel: ShareChannel, _ source: ShareSource, _ access: ShareAccess, _ idle: Duration,
                                          _ report: @Sendable (Event) -> Void) async throws {
        try await channel.open()
        let pipe = try await channel.limited(.seconds(15)) { try await SharePipe.answer(channel, access) }
        var open: (url: URL, handle: FileHandle)?
        defer { try? open?.handle.close() }
        while !Task.isCancelled {
            let bytes = try await channel.limited(idle) { try await pipe.receive(limit: ShareRequest.sizeLimit) }
            // An unknown request ends the connection.
            guard bytes.count <= ShareRequest.sizeLimit, let request = try? JSONDecoder().decode(ShareRequest.self, from: bytes) else { return try await refuse(pipe) }
            switch request {
            case .list:
                try await channel.limited(idle) { try await pipe.send(Data([ShareReply.list]) + source.list) }
            case let .read(item, path, from, count):
                guard let file = source.file(item, path, from: from, count: count) else { return try await refuse(pipe) }
                if open?.url != file.url {
                    try? open?.handle.close()
                    open = try (file.url, FileHandle(forReadingFrom: file.url))
                }
                guard let handle = open?.handle else { return }
                try handle.seek(toOffset: UInt64(from))
                var left = count
                while left > 0 {
                    // The file can be shorter now, for example after its removal.
                    guard let part = try handle.read(upToCount: min(left, ShareReply.partSize)), !part.isEmpty else { return try await refuse(pipe) }
                    try await channel.limited(idle) { try await pipe.send(Data([ShareReply.part]) + part) }
                    left -= part.count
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
