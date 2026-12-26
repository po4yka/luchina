import Foundation

/// Moves complete packets between two iPhones. It knows nothing about trust or content.
@MainActor protocol PacketLink: AnyObject {
    /// Ends when the connection closes.
    var packets: AsyncStream<Data> { get }
    /// Returns after the system accepted the packet for transmission.
    func send(_ packet: Data) async throws
    func close()
}

/// One iPhone nearby. The name of a radio or a service does not identify it.
@MainActor struct NearbyDevice {
    let id: String
    let connect: () async throws -> any PacketLink
}

enum CarrierKind: String, CaseIterable, Identifiable {
    case wifi, bluetooth
    var id: Self { self }
}

enum CarrierState: Equatable {
    case starting, searching, off, refused, unavailable
}

/// Finds iPhones and accepts connections with one radio, only in the foreground.
@MainActor protocol Carrier: AnyObject {
    var kind: CarrierKind { get }
    var onState: (CarrierState) -> Void { get set }
    var onFound: (NearbyDevice) -> Void { get set }
    var onAccept: (any PacketLink) -> Void { get set }
    /// The system can ask for a permission here.
    func start()
    func stop()
}

enum LinkError: Error { case closed }

/// Cuts a stream of packets into pieces for a radio and restores them.
@MainActor final class PacketStream {
    let packets: AsyncStream<Data>
    private let output: AsyncStream<Data>.Continuation
    private var buffer = FrameBuffer()

    init() { (packets, output) = AsyncStream.makeStream() }

    /// False if the other device sends data that is not a packet.
    func add(_ data: Data) -> Bool {
        guard let found = try? buffer.add(data) else { return false }
        found.forEach { output.yield($0) }
        return true
    }

    func finish() { output.finish() }

    static func pieces(of packet: Data, size: Int) -> [Data] {
        let bytes = FrameBuffer.frame(packet)
        return stride(from: 0, to: bytes.count, by: max(1, size)).map { Data(bytes.dropFirst($0).prefix(max(1, size))) }
    }
}
