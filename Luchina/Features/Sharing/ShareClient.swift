import Foundation
import Network

/// Reads files from one other iPhone. A new client continues a partial file.
actor ShareClient {
    private let channel: ShareChannel
    private let pipe: SharePipe
    private let patience: Duration

    private init(channel: ShareChannel, pipe: SharePipe, patience: Duration) {
        self.channel = channel
        self.pipe = pipe
        self.patience = patience
    }

    static func connect(_ host: ShareHost, _ access: ShareAccess) async throws -> ShareClient {
        try await connect(host.route.connection(to: host.endpoint), access)
    }

    static func connect(_ connection: NWConnection, _ access: ShareAccess, patience: Duration = .seconds(30)) async throws -> ShareClient {
        let channel = ShareChannel(connection)
        do {
            try await channel.open()
            let pipe = try await channel.limited(.seconds(15)) { try await SharePipe.call(channel, access) }
            return ShareClient(channel: channel, pipe: pipe, patience: patience)
        } catch {
            channel.close()
            throw error
        }
    }

    nonisolated func close() { channel.close() }

    private func ask(_ request: ShareRequest) async throws { try await pipe.send(JSONEncoder().encode(request)) }

    private func answer(_ kind: UInt8) async throws -> Data {
        let bytes = try await channel.limited(patience) { try await pipe.receive() }
        guard bytes.first == kind else { throw bytes == ShareReply.refused ? ShareError.refused : ShareError.damaged }
        return Data(bytes.dropFirst())
    }

    func list<T: Decodable & Sendable>(_: T.Type) async throws -> T {
        try await ask(.list)
        guard let list = try? await JSONDecoder().decode(T.self, from: answer(ShareReply.list)) else { throw ShareError.damaged }
        return list
    }

    private func read(_ item: String, _ path: String, from start: Int64, to end: Int64, _ store: (Data) throws -> Void) async throws {
        var position = start
        while position < end {
            try Task.checkCancellation()
            var left = Int(min(Int64(ShareRequest.blockSize), end - position))
            try await ask(.read(item: item, path: path, from: position, count: left))
            while left > 0 {
                let part = try await answer(ShareReply.part)
                guard (1 ... left).contains(part.count) else { throw ShareError.damaged }
                try store(part)
                left -= part.count
                position += Int64(part.count)
            }
        }
    }

    /// Only for small files.
    func data(_ item: String, _ path: String, size: Int64) async throws -> Data {
        guard size <= PublicList.descriptionLimit else { throw ShareError.damaged }
        var result = Data()
        try await read(item, path, from: 0, to: size) { result += $0 }
        return result
    }

    /// Continues after the last byte that is in `target`. The caller checks the hash of the complete file.
    func fetch(_ item: String, _ path: String, size: Int64, to target: URL, protection: FileProtectionType, progress: @Sendable (Int64) -> Void) async throws {
        if !FileManager.default.fileExists(atPath: target.path) {
            guard FileManager.default.createFile(atPath: target.path, contents: nil, attributes: [.protectionKey: protection]) else { throw ShareError.storage }
        }
        let handle = try FileHandle(forWritingTo: target)
        defer { try? handle.close() }
        var position = try Int64(handle.seekToEnd())
        if position > size {
            try handle.truncate(atOffset: 0)
            position = 0
        }
        progress(position)
        var reported = position
        try await read(item, path, from: position, to: size) { part in
            do { try handle.write(contentsOf: part) } catch { throw ShareError.storage }
            position += Int64(part.count)
            // One report for each MiB is enough for the screen.
            if position - reported >= 1 << 20 || position == size {
                reported = position
                progress(position)
            }
        }
        try handle.synchronize()
    }
}
