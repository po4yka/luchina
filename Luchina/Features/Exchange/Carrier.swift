import Foundation

@MainActor protocol PacketLink: AnyObject {
    var packets: AsyncStream<Data> { get }
    func send(_ packet: Data) async throws
    func close()
}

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

@MainActor protocol Carrier: AnyObject {
    var kind: CarrierKind { get }
    var onState: (CarrierState) -> Void { get set }
    var onFound: (NearbyDevice) -> Void { get set }
    var onAccept: (any PacketLink) -> Void { get set }
    func start()
    func stop()
}

enum LinkError: Error { case closed }

@MainActor final class PacketStream {
    static let pause = 1 << 20
    static let limit = 4 << 20

    let packets: AsyncStream<Data>
    private let queue = PacketQueue()
    private var buffer = FrameBuffer()

    init() { packets = AsyncStream { [queue] in await queue.next() } }

    func add(_ data: Data) -> Bool {
        guard let found = try? buffer.add(data) else { return false }
        found.forEach(queue.add)
        return queue.size <= Self.limit
    }

    func whenReady(_ work: @escaping @MainActor () -> Void) {
        if queue.size < Self.pause { work() } else { queue.onSpace = work }
    }

    func finish() { queue.finish() }

    static func pieces(of packet: Data, size: Int) -> [Data] {
        let bytes = FrameBuffer.frame(packet)
        return stride(from: 0, to: bytes.count, by: max(1, size)).map { Data(bytes.dropFirst($0).prefix(max(1, size))) }
    }
}

@MainActor private final class PacketQueue {
    private var packets: [Data] = []
    private var waiting: CheckedContinuation<Data?, Never>?
    private var isFinished = false
    private(set) var size = 0
    var onSpace: (() -> Void)?

    func add(_ packet: Data) {
        guard !isFinished else { return }
        if let waiting {
            self.waiting = nil
            return waiting.resume(returning: packet)
        }
        packets.append(packet)
        size += packet.count
    }

    func next() async -> Data? {
        guard packets.isEmpty else {
            let packet = packets.removeFirst()
            size -= packet.count
            if size < PacketStream.pause, let onSpace {
                self.onSpace = nil
                onSpace()
            }
            return packet
        }
        if isFinished || Task.isCancelled { return nil }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { waiting = $0 }
        } onCancel: {
            Task { @MainActor in self.wake() }
        }
    }

    func finish() {
        isFinished = true
        onSpace = nil
        wake()
    }

    private func wake() {
        waiting?.resume(returning: nil)
        waiting = nil
    }
}
