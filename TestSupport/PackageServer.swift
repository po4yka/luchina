import CryptoKit
import Foundation
import Network
import Synchronization

/// Builds and signs synthetic packages with a temporary key.
struct TestPackage {
    static let key = Curve25519.Signing.PrivateKey()
    static var publicKey: String { key.publicKey.rawRepresentation.base64EncodedString() }

    var id = "map.test"
    var version = 1
    var type = "document"
    var files: [String: Data]
    /// Replaces or adds fields of the manifest.
    var changes: [String: any Sendable] = [:]

    var manifest: Data {
        let entries = files.sorted { $0.key < $1.key }.map { path, data in
            ["path": path, "size": data.count, "sha256": SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()] as [String: Any]
        }
        let fields: [String: Any] = [
            "format": 1, "id": id, "type": type, "version": version, "minimumApp": "0.1.0", "name": ["en": "Test \(id)"],
            "published": "2026-12-26", "license": "CC0-1.0", "attribution": "Synthetic data", "source": "https://example.com/",
            "size": files.values.reduce(0) { $0 + $1.count }, "files": entries,
        ]
        return (try? JSONSerialization.data(withJSONObject: fields.merging(changes) { $1 }, options: .sortedKeys)) ?? Data()
    }

    func signed(_ key: Curve25519.Signing.PrivateKey = Self.key) -> [String: String] {
        let manifest = manifest
        let signature = (try? key.signature(for: Data("Luchina package 1\n".utf8) + manifest)) ?? Data()
        return ["manifest": manifest.base64EncodedString(), "signature": signature.base64EncodedString()]
    }
}

/// A small HTTP server with byte ranges. A test can hold, change or remove a file.
final class PackageServer: Sendable {
    struct Request: Equatable {
        let path: String
        let range: Int?
    }

    private struct State {
        var files: [String: Data] = [:]
        var holds: [String: Int] = [:]
        var requests: [Request] = []
        var connections = 0
        var sent: Set<String> = []
        var catalog: [String: [String: String]] = [:]
        var answers: [String: String] = [:]
        var heads: [String: String] = [:]
    }

    private let state = Mutex(State())
    private let listener: NWListener
    private let queue = DispatchQueue(label: "PackageServer", attributes: .concurrent)

    init() throws {
        let options = NWParameters.tcp
        options.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: options)
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { if $0 == .ready { ready.signal() } }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            state.withLock { $0.connections += 1 }
            connection.start(queue: queue)
            receive(connection, Data())
        }
        listener.start(queue: queue)
        guard ready.wait(timeout: .now() + 10) == .success else { throw CocoaError(.featureUnsupported) }
    }

    deinit { listener.cancel() }

    func stop() { listener.cancel() }

    var address: String { "http://127.0.0.1:\(listener.port?.rawValue ?? 0)" }
    var requests: [Request] { state.withLock { $0.requests } }
    /// Also counts a connection without a request.
    var connections: Int { state.withLock { $0.connections } }
    /// Files that the server sent to the last byte.
    var sent: Set<String> { state.withLock { $0.sent } }

    /// Publishes the files and replaces the entry in the catalog.
    func publish(_ package: TestPackage, as id: String? = nil, key: Curve25519.Signing.PrivateKey = TestPackage.key) {
        state.withLock {
            $0.catalog[id ?? package.id] = package.signed(key)
            for (path, data) in package.files { $0.files["/\(package.id)/\(package.version)/\(path)"] = data }
            $0.files["/catalog.json"] = try? JSONSerialization.data(withJSONObject: ["format": 1, "packages": $0.catalog])
        }
    }

    func set(_ path: String, _ data: Data?) { state.withLock { $0.files[path] = data } }

    /// Sends only this number of bytes until the hold is nil.
    func hold(_ path: String, _ bytes: Int?) { state.withLock { $0.holds[path] = bytes } }

    /// Sends this complete HTTP answer. An empty text keeps the connection open without an answer.
    func answer(_ path: String, _ text: String?) { state.withLock { $0.answers[path] = text } }

    /// The last request for this path with its headers.
    func head(_ path: String) -> String? { state.withLock { $0.heads[path] } }

    private func receive(_ connection: NWConnection, _ earlier: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] data, _, done, error in
            let all = earlier + (data ?? Data())
            if all.first == 0x16 {
                // A client that starts TLS gets text, which is not a valid handshake.
                send(connection, Data("HTTP/1.1 400 Bad Request\r\n\r\n".utf8), last: true)
            } else if all.range(of: Data("\r\n\r\n".utf8)) != nil {
                answer(connection, String(decoding: all, as: UTF8.self))
            } else if done || error != nil {
                connection.cancel()
            } else {
                receive(connection, all)
            }
        }
    }

    private func answer(_ connection: NWConnection, _ request: String) {
        let lines = request.components(separatedBy: "\r\n")
        let path = lines[0].split(separator: " ").dropFirst().first.map(String.init) ?? ""
        func header(_ name: String) -> String? {
            lines.first { $0.lowercased().hasPrefix(name + ":") }.map { $0.dropFirst(name.count + 1).trimmingCharacters(in: .whitespaces) }
        }
        let start = header("range").flatMap { Int($0.dropFirst("bytes=".count).prefix { $0.isNumber }) }
        let (data, text) = state.withLock {
            $0.requests.append(Request(path: path, range: start))
            $0.heads[path] = request
            return ($0.files[path], $0.answers[path])
        }
        if let text {
            if !text.isEmpty { send(connection, Data(text.utf8), last: true) }
            return
        }
        guard let data else {
            send(connection, Data("HTTP/1.1 404 Not Found\r\nContent-Length: 7\r\nConnection: close\r\n\r\nmissing".utf8), last: true)
            return
        }
        let tag = "\"" + SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined() + "\""
        var from = 0
        var status = "200 OK"
        var extra = ""
        if let start, start < data.count, header("if-range").map({ $0 == tag }) ?? true {
            from = start
            status = "206 Partial Content"
            extra = "Content-Range: bytes \(start)-\(data.count - 1)/\(data.count)\r\n"
        }
        let head = "HTTP/1.1 \(status)\r\nContent-Type: application/octet-stream\r\nAccept-Ranges: bytes\r\nETag: \(tag)\r\n\(extra)"
            + "Content-Length: \(data.count - from)\r\nConnection: close\r\n\r\n"
        send(connection, Data(head.utf8), last: false)
        body(connection, path, data, from)
    }

    private func body(_ connection: NWConnection, _ path: String, _ data: Data, _ from: Int) {
        // A request for the last byte is only the check that the server answers.
        let hold = from == data.count - 1 ? nil : state.withLock { $0.holds[path] }
        let end = min(data.count, from + (1 << 16), hold ?? data.count)
        guard end > from else {
            if case .cancelled = connection.state { return }
            if case .failed = connection.state { return }
            queue.asyncAfter(deadline: .now() + 0.02) { self.body(connection, path, data, from) }
            return
        }
        connection.send(content: data[from ..< end], completion: .contentProcessed { [self] error in
            if error != nil { return connection.cancel() }
            if end == data.count { state.withLock { _ = $0.sent.insert(path) }; finish(connection) } else { body(connection, path, data, end) }
        })
    }

    private func send(_ connection: NWConnection, _ data: Data, last: Bool) {
        connection.send(content: data, completion: .contentProcessed { [self] _ in if last { finish(connection) } })
    }

    private func finish(_ connection: NWConnection) {
        connection.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in })
    }
}
