import Foundation
import Network
import WiFiAware

/// One connection that moves complete frames. The reader asks for each frame, so a fast sender cannot fill the memory.
final class ShareChannel: Sendable {
    private static let queue = DispatchQueue(label: "luchina.sharing", attributes: .concurrent)
    private let connection: NWConnection

    init(_ connection: NWConnection) { self.connection = connection }

    func open() async throws {
        let (states, report) = AsyncStream.makeStream(of: NWConnection.State.self)
        connection.stateUpdateHandler = { report.yield($0) }
        // Each connection has its own order of events.
        connection.start(queue: DispatchQueue(label: "luchina.sharing.connection", target: Self.queue))
        try await limited(.seconds(10)) {
            for await state in states {
                switch state {
                case .ready: return
                case .failed, .cancelled: throw ShareError.interrupted
                // The other iPhone is there, but it no longer shares.
                case .waiting(.posix(.ECONNREFUSED)): throw ShareError.interrupted
                default: break
                }
            }
            throw ShareError.interrupted
        }
        connection.stateUpdateHandler = { [connection] state in if case .failed = state { connection.cancel() } }
    }

    func close() { connection.cancel() }

    /// False for a VPN or for an address outside the networks of this iPhone.
    var isLocal: Bool { LocalLink.current.contains(connection.endpoint, through: connection.currentPath?.availableInterfaces.map(\.name) ?? []) }

    /// Closes the connection if the work does not finish in time or if the task is cancelled.
    nonisolated(nonsending) func limited<T: Sendable>(_ time: Duration, _ work: nonisolated(nonsending) () async throws -> T) async throws -> T {
        let limit = Task { [connection] in
            try await Task.sleep(for: time)
            connection.cancel()
        }
        defer { limit.cancel() }
        return try await withTaskCancellationHandler(operation: work) { close() }
    }

    func send(_ frame: Data) async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            connection.send(content: FrameBuffer.frame(frame), completion: .contentProcessed { error in
                if error == nil { done.resume() } else { done.resume(throwing: ShareError.interrupted) }
            })
        }
    }

    func receive(limit: Int) async throws -> Data {
        let head = try await read(4)
        let length = head.reduce(0) { $0 << 8 | Int($1) }
        guard (1 ... limit).contains(length) else {
            close()
            throw ShareError.damaged
        }
        return try await read(length)
    }

    private func read(_ count: Int) async throws -> Data {
        try await withCheckedThrowingContinuation { done in
            connection.receive(minimumIncompleteLength: count, maximumLength: count) { data, _, _, _ in
                if let data, data.count == count { done.resume(returning: data) } else { done.resume(throwing: ShareError.interrupted) }
            }
        }
    }
}

/// Who can use a connection.
enum ShareAccess: Sendable {
    /// Each iPhone on the same network. Only for public data.
    case everyone
    /// Only the owner of the key `peer`.
    case trusted(own: Data, peer: Data)
}

/// The channel with the optional encryption. Only one task uses it.
struct SharePipe {
    /// A part of a file with its kind and the overhead of the encryption.
    private static let frameLimit = ShareReply.partSize + 1024
    let channel: ShareChannel
    var secure: SecureLink?

    static func call(_ channel: ShareChannel, _ access: ShareAccess) async throws -> SharePipe {
        guard case let .trusted(own, peer) = access else { return SharePipe(channel: channel) }
        guard let secure = callPeer(purpose: .file, own: own, peer: peer), let first = secure.writeHandshake() else { throw ShareError.refused }
        try await channel.send(first)
        guard try await secure.readHandshake(packet: channel.receive(limit: 1024)) else { throw ShareError.refused }
        return SharePipe(channel: channel, secure: secure)
    }

    /// An unknown iPhone gets no answer.
    static func answer(_ channel: ShareChannel, _ access: ShareAccess) async throws -> SharePipe {
        guard case let .trusted(own, peer) = access else { return SharePipe(channel: channel) }
        guard let secure = answerPeer(purpose: .file, own: own), try await secure.readHandshake(packet: channel.receive(limit: 1024)), secure.peer() == peer,
              let reply = secure.writeHandshake() else { throw ShareError.refused }
        try await channel.send(reply)
        return SharePipe(channel: channel, secure: secure)
    }

    func send(_ message: Data) async throws {
        guard let secure else { return try await channel.send(message) }
        guard let bytes = secure.encrypt(message: message) else { throw ShareError.interrupted }
        try await channel.send(bytes)
    }

    func receive(limit: Int = Self.frameLimit) async throws -> Data {
        let bytes = try await channel.receive(limit: min(limit + 1024, FrameBuffer.limit))
        guard let secure else { return bytes }
        guard let message = secure.decrypt(bytes: bytes) else { throw ShareError.damaged }
        return message
    }
}

/// The ways to find another iPhone. Wi-Fi Aware needs no router, but the two iPhones must be paired in iOS first.
enum ShareRoute: Sendable, Hashable {
    case wifi(String)
    case aware

    private static let domain = "local."
    static let books = Self.wifi("_luchina-share._tcp")
    static let files = Self.wifi("_luchina-file._tcp")
    static let awareService = "_luchina-file._tcp"

    /// Off now, because Info.plist has no Wi-Fi Aware service. `docs/SHARING.md` tells how to turn it on.
    static var supportsAware: Bool {
        WAPublishableService.allServices[awareService] != nil && WASubscribableService.allServices[awareService] != nil && WACapabilities.supportedFeatures.contains(.wifiAware)
    }

    /// Books stay on the Wi-Fi network that the user joined. A private file can also use a direct connection, because it needs the correct key.
    private var isDirect: Bool { self != .books }

    /// All ways for a private file on this iPhone.
    static var forFiles: [ShareRoute] { supportsAware ? [.files, .aware] : [.files] }

    private static func parameters(peerToPeer: Bool) -> NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.connectionTimeout = 10
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 5
        tcp.keepaliveInterval = 3
        tcp.keepaliveCount = 3
        tcp.connectionDropTime = 15
        let value = NWParameters(tls: nil, tcp: tcp)
        value.includePeerToPeer = peerToPeer
        value.prohibitedInterfaceTypes = [.cellular]
        return value
    }

    /// `name` is random and changes with each start.
    func listener(name: String) throws -> NWListener {
        switch self {
        case let .wifi(type):
            let listener = try NWListener(using: Self.parameters(peerToPeer: isDirect))
            listener.service = NWListener.Service(name: name, type: type, domain: Self.domain)
            return listener
        case .aware:
            guard let service = WAPublishableService.allServices[Self.awareService] else { throw ShareError.noNetwork }
            let provider: WAPublisherListener = .wifiAware(.connecting(to: service, from: .allPairedDevices))
            let parameters = Self.parameters(peerToPeer: false)
            provider.configureParameters(parameters)
            let listener = try NWListener(using: parameters)
            listener.service = provider.service
            return listener
        }
    }

    func browser() throws -> NWBrowser {
        switch self {
        case let .wifi(type): return NWBrowser(for: .bonjour(type: type, domain: Self.domain), using: Self.parameters(peerToPeer: isDirect))
        case .aware:
            guard let service = WASubscribableService.allServices[Self.awareService] else { throw ShareError.noNetwork }
            let provider: WASubscriberBrowser = .wifiAware(.connecting(to: .allPairedDevices, from: service))
            return NWBrowser(for: provider.makeDescriptor(), using: provider.configureParameters(nil))
        }
    }

    func connection(to endpoint: NWEndpoint) -> NWConnection {
        switch self {
        case .wifi: return NWConnection(to: endpoint, using: Self.parameters(peerToPeer: isDirect))
        case .aware:
            let parameters = Self.parameters(peerToPeer: false)
            parameters.wifiAware = .defaults
            return NWConnection(to: endpoint, using: parameters)
        }
    }
}

/// Another iPhone that offers something now.
struct ShareHost: Identifiable, Hashable, Sendable {
    /// The random name that its screen shows.
    let name: String
    let endpoint: NWEndpoint
    let route: ShareRoute
    var id: String { "\(route) \(name)" }
}

/// Searches with all routes at the same time.
@MainActor final class ShareSearch {
    private var browsers: [NWBrowser] = []
    private var found: [ShareRoute: [ShareHost]] = [:]
    /// Routes that do not work, and whether the user refused the access.
    private var problems: [ShareRoute: Bool] = [:]

    func start(_ routes: [ShareRoute], onChange: @escaping @MainActor ([ShareHost]) -> Void, onProblem: @escaping @MainActor (_ refused: Bool?) -> Void) {
        stop()
        for route in routes {
            guard let browser = try? route.browser() else {
                onProblem(problem(route, false, of: routes.count))
                continue
            }
            browser.stateUpdateHandler = { [weak self] state in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    switch state {
                    case .ready: onProblem(self.problem(route, nil, of: routes.count))
                    case let .waiting(error), let .failed(error): onProblem(self.problem(route, error.isRefusal, of: routes.count))
                    default: break
                    }
                }
            }
            browser.browseResultsChangedHandler = { [weak self] results, _ in
                MainActor.assumeIsolated {
                    guard let self, !self.browsers.isEmpty else { return }
                    self.found[route] = results.map { result in
                        if case let .service(name, _, _, _) = result.endpoint { return ShareHost(name: name, endpoint: result.endpoint, route: route) }
                        return ShareHost(name: "\(result.endpoint)", endpoint: result.endpoint, route: route)
                    }
                    onChange(self.found.values.joined().sorted { $0.id < $1.id })
                }
            }
            browser.start(queue: .main)
            browsers.append(browser)
        }
    }

    /// One route can fail while another one works. No value if at least one works.
    private func problem(_ route: ShareRoute, _ refused: Bool?, of count: Int) -> Bool? {
        problems[route] = refused
        return problems.count == count ? problems.values.contains(true) : nil
    }

    func stop() {
        browsers.forEach { $0.cancel() }
        browsers = []
        found = [:]
        problems = [:]
    }
}

extension NWError {
    /// kDNSServiceErr_PolicyDenied: the user did not allow access to the local network.
    var isRefusal: Bool { if case .dns(-65570) = self { true } else { false } }
}
