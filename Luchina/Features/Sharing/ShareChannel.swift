import Foundation
import Network
import WiFiAware

final class ShareChannel: Sendable {
    private static let queue = DispatchQueue(label: "luchina.sharing", attributes: .concurrent)
    private let connection: NWConnection

    init(_ connection: NWConnection) { self.connection = connection }

    func open() async throws {
        let (states, report) = AsyncStream.makeStream(of: NWConnection.State.self)
        connection.stateUpdateHandler = { report.yield($0) }
        connection.start(queue: DispatchQueue(label: "luchina.sharing.connection", target: Self.queue))
        try await limited(.seconds(10)) {
            for await state in states {
                switch state {
                case .ready: return
                case .failed, .cancelled: throw ShareError.interrupted
                case .waiting(.posix(.ECONNREFUSED)): throw ShareError.interrupted
                default: break
                }
            }
            throw ShareError.interrupted
        }
        connection.stateUpdateHandler = { [connection] state in if case .failed = state { connection.cancel() } }
    }

    func close() { connection.cancel() }

    var isLocal: Bool { LocalLink.current.contains(connection.endpoint, through: connection.currentPath?.availableInterfaces.map(\.name) ?? []) }

    func isNearby(_ route: ShareRoute) async -> Bool {
        if isLocal { return true }
        guard route == .aware, let path = connection.currentPath else { return false }
        return await (try? path.wifiAware) != nil
    }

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

enum ShareAccess: Sendable {
    case everyone
    case trusted(own: Data, peer: Data)
}

struct SharePipe {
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

enum ShareRoute: Sendable, Hashable {
    case wifi(String)
    case aware

    private static let domain = "local."
    static let books = Self.wifi("_luchina-share._tcp")
    static let files = Self.wifi("_luchina-file._tcp")
    static let awareService = "_luchina-file._tcp"

    static var supportsAware: Bool {
        WACapabilities.supportedFeatures.contains(.wifiAware) && WAPublishableService.allServices[awareService] != nil && WASubscribableService.allServices[awareService] != nil
    }

    var restarts: Bool { self == .aware }

    private var isDirect: Bool { self != .books }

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

struct ShareHost: Identifiable, Hashable, Sendable {
    let name: String
    let endpoint: NWEndpoint
    let route: ShareRoute
    var id: String { "\(route) \(name)" }
}

@MainActor final class ShareSearch {
    private let restart: Duration
    private let make: @MainActor (ShareRoute) throws -> NWBrowser
    private var browsers: [ShareRoute: NWBrowser] = [:]
    private var restarts: [ShareRoute: Task<Void, Never>] = [:]
    private var found: [ShareRoute: [ShareHost]] = [:]
    private var problems: [ShareRoute: Bool] = [:]

    init(restart: Duration = .seconds(5), make: @escaping @MainActor (ShareRoute) throws -> NWBrowser = { try $0.browser() }) {
        self.restart = restart
        self.make = make
    }

    func start(_ routes: [ShareRoute], onChange: @escaping @MainActor ([ShareHost]) -> Void, onProblem: @escaping @MainActor (_ refused: Bool?) -> Void) {
        stop()
        for route in routes { open(route, of: routes.count, onChange, onProblem) }
    }

    private func open(_ route: ShareRoute, of count: Int, _ onChange: @escaping @MainActor ([ShareHost]) -> Void, _ onProblem: @escaping @MainActor (Bool?) -> Void) {
        guard let browser = try? make(route) else {
            onProblem(problem(route, false, of: count))
            return reopen(route, of: count, onChange, onProblem)
        }
        browser.stateUpdateHandler = { [weak self, weak browser] state in
            MainActor.assumeIsolated {
                guard let self, self.isCurrent(route, browser) else { return }
                switch state {
                case .ready: onProblem(self.problem(route, nil, of: count))
                case let .waiting(error): onProblem(self.problem(route, error.isRefusal, of: count))
                case let .failed(error):
                    onProblem(self.problem(route, error.isRefusal, of: count))
                    guard route.restarts else { return }
                    self.found[route] = nil
                    onChange(self.hosts)
                    self.reopen(route, of: count, onChange, onProblem)
                default: break
                }
            }
        }
        browser.browseResultsChangedHandler = { [weak self, weak browser] results, _ in
            MainActor.assumeIsolated {
                guard let self, self.isCurrent(route, browser) else { return }
                self.found[route] = results.map { result in
                    if case let .service(name, _, _, _) = result.endpoint { return ShareHost(name: name, endpoint: result.endpoint, route: route) }
                    return ShareHost(name: "\(result.endpoint)", endpoint: result.endpoint, route: route)
                }
                onChange(self.hosts)
            }
        }
        browsers[route] = browser
        browser.start(queue: .main)
    }

    private func reopen(_ route: ShareRoute, of count: Int, _ onChange: @escaping @MainActor ([ShareHost]) -> Void, _ onProblem: @escaping @MainActor (Bool?) -> Void) {
        guard route.restarts else { return }
        browsers.removeValue(forKey: route)?.cancel()
        restarts[route] = Task { [weak self, restart] in
            guard (try? await Task.sleep(for: restart)) != nil, !Task.isCancelled else { return }
            self?.open(route, of: count, onChange, onProblem)
        }
    }

    private func isCurrent(_ route: ShareRoute, _ browser: NWBrowser?) -> Bool { browser != nil && browsers[route] === browser }

    private var hosts: [ShareHost] { found.values.joined().sorted { $0.id < $1.id } }

    private func problem(_ route: ShareRoute, _ refused: Bool?, of count: Int) -> Bool? {
        problems[route] = refused
        return problems.count == count ? problems.values.contains(true) : nil
    }

    func stop() {
        browsers.values.forEach { $0.cancel() }
        browsers = [:]
        restarts.values.forEach { $0.cancel() }
        restarts = [:]
        found = [:]
        problems = [:]
    }
}

extension NWError {
    var isRefusal: Bool { if case .dns(-65570) = self { true } else { false } }
}
