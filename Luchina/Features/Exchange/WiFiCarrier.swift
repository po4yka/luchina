import Foundation
import Network

/// Uses the local Wi-Fi network, or a direct connection between two iPhones without a router.
@MainActor final class WiFiCarrier: Carrier {
    private static let service = "_luchina._tcp"
    let kind = CarrierKind.wifi
    var onState: (CarrierState) -> Void = { _ in }
    var onFound: (NearbyDevice) -> Void = { _ in }
    var onAccept: (any PacketLink) -> Void = { _ in }
    private var listener: NWListener?
    private var browser: NWBrowser?
    /// A new name for each start, so that a network cannot recognize the iPhone.
    private let name: String

    init(name: String = UUID().uuidString) { self.name = name }

    private static var parameters: NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.connectionTimeout = 10
        // Without this, a connection to an iPhone that went away stays open.
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 5
        tcp.keepaliveInterval = 3
        tcp.keepaliveCount = 3
        tcp.connectionDropTime = 15
        let value = NWParameters(tls: nil, tcp: tcp)
        value.includePeerToPeer = true
        value.prohibitedInterfaceTypes = [.cellular]
        return value
    }

    func start() {
        onState(.starting)
        do {
            let listener = try NWListener(using: Self.parameters)
            listener.service = NWListener.Service(name: name, type: Self.service)
            listener.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated { self?.onAccept(WiFiLink(connection)) }
            }
            listener.stateUpdateHandler = { [weak self] state in
                MainActor.assumeIsolated {
                    switch state {
                    case let .waiting(error): self?.report(error)
                    case let .failed(error): self?.report(error)
                    default: break
                    }
                }
            }
            listener.start(queue: .main)
            self.listener = listener
        } catch {
            onState(.unavailable)
            return
        }
        let browser = NWBrowser(for: .bonjour(type: Self.service, domain: nil), using: Self.parameters)
        browser.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                switch state {
                case .ready: self?.onState(.searching)
                case let .waiting(error), let .failed(error): self?.report(error)
                default: break
                }
            }
        }
        browser.browseResultsChangedHandler = { [weak self] _, changes in
            MainActor.assumeIsolated {
                guard let self else { return }
                for case let .added(result) in changes {
                    guard case let .service(name, _, _, _) = result.endpoint, name != self.name else { continue }
                    self.onFound(NearbyDevice(id: "wifi." + name) {
                        let link = WiFiLink(NWConnection(to: result.endpoint, using: Self.parameters))
                        try await link.open()
                        return link
                    })
                }
            }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    private func report(_ error: NWError) {
        // kDNSServiceErr_PolicyDenied: the user did not allow access to the local network.
        if case .dns(-65570) = error { onState(.refused) } else { onState(.unavailable) }
    }

    func stop() {
        listener?.cancel()
        browser?.cancel()
        listener = nil
        browser = nil
    }
}

@MainActor private final class WiFiLink: PacketLink {
    private let connection: NWConnection
    private let stream = PacketStream()
    private var opening: CheckedContinuation<Void, any Error>?
    private var closed = false
    var packets: AsyncStream<Data> { stream.packets }

    init(_ connection: NWConnection) {
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                switch state {
                case .ready:
                    self?.opening?.resume()
                    self?.opening = nil
                case .failed, .cancelled, .waiting: self?.close()
                default: break
                }
            }
        }
        connection.start(queue: .main)
        receive()
    }

    func open() async throws {
        if closed { throw LinkError.closed }
        if connection.state == .ready { return }
        try await withCheckedThrowingContinuation { opening = $0 }
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, complete, error in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let data, !self.stream.add(data) { return self.close() }
                if complete || error != nil { return self.close() }
                // TCP makes the other iPhone wait.
                self.stream.whenReady { [weak self] in self?.receive() }
            }
        }
    }

    func send(_ packet: Data) async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            connection.send(content: FrameBuffer.frame(packet), completion: .contentProcessed { error in
                if let error { done.resume(throwing: error) } else { done.resume() }
            })
        }
    }

    func close() {
        closed = true
        opening?.resume(throwing: LinkError.closed)
        opening = nil
        stream.finish()
        connection.cancel()
    }
}
