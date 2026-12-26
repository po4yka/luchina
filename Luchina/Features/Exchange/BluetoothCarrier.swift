import CoreBluetooth
import Foundation

/// Each iPhone advertises one service without a name and also looks for it. The app must be open on both iPhones.
/// The calling iPhone writes to one characteristic and gets the answers as notifications.
@MainActor final class BluetoothCarrier: NSObject, Carrier {
    fileprivate static let service = CBUUID(string: "6B1D3C52-8A0E-4E0B-9C39-5B0C6C7E2A10")
    fileprivate static let channel = CBUUID(string: "6B1D3C52-8A0E-4E0B-9C39-5B0C6C7E2A11")
    let kind = CarrierKind.bluetooth
    var onState: (CarrierState) -> Void = { _ in }
    var onFound: (NearbyDevice) -> Void = { _ in }
    var onAccept: (any PacketLink) -> Void = { _ in }
    private var central: CBCentralManager?
    private var peripheral: CBPeripheralManager?
    private let output = CBMutableCharacteristic(type: channel, properties: [.write, .notify], value: nil, permissions: .writeable)
    private var calls: [UUID: CallLink] = [:]
    private var answers: [UUID: AnswerLink] = [:]
    private var seen: Set<UUID> = []

    func start() {
        onState(.starting)
        central = CBCentralManager(delegate: self, queue: .main)
        peripheral = CBPeripheralManager(delegate: self, queue: .main)
    }

    func stop() {
        calls.values.forEach { $0.close() }
        answers.values.forEach { $0.close() }
        if central?.state == .poweredOn { central?.stopScan() }
        if peripheral?.state == .poweredOn {
            peripheral?.stopAdvertising()
            peripheral?.removeAllServices()
        }
        central = nil
        peripheral = nil
        calls = [:]
        answers = [:]
        seen = []
    }

    fileprivate func disconnect(_ device: CBPeripheral) {
        // The entry stays until the system confirms the end. A late confirmation must not close the next connection.
        central?.cancelPeripheralConnection(device)
    }

    private func call(_ device: CBPeripheral) async throws -> any PacketLink {
        for _ in 0 ..< 30 where calls[device.identifier]?.closed == true { try await Task.sleep(for: .milliseconds(100)) }
        guard let central, central.state == .poweredOn, calls[device.identifier]?.closed != false else { throw LinkError.closed }
        let link = CallLink(device, carrier: self)
        calls[device.identifier] = link
        central.connect(device)
        // Core Bluetooth never stops an attempt to connect.
        let limit = Task {
            try? await Task.sleep(for: .seconds(10))
            if !Task.isCancelled { link.close() }
        }
        defer { limit.cancel() }
        try await link.open()
        return link
    }
}

extension BluetoothCarrier: @MainActor CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            onState(.searching)
            central.scanForPeripherals(withServices: [Self.service])
        case .unauthorized: onState(.refused)
        case .poweredOff: onState(.off)
        case .unsupported: onState(.unavailable)
        default: onState(.starting)
        }
        if central.state != .poweredOn {
            calls.values.forEach { $0.close() }
            calls = [:]
            seen = []
        }
    }

    func centralManager(_: CBCentralManager, didDiscover device: CBPeripheral, advertisementData _: [String: Any], rssi _: NSNumber) {
        guard seen.insert(device.identifier).inserted else { return }
        onFound(NearbyDevice(id: "bluetooth." + device.identifier.uuidString) { [weak self] in
            guard let self else { throw LinkError.closed }
            return try await self.call(device)
        })
    }

    func centralManager(_: CBCentralManager, didConnect device: CBPeripheral) { device.discoverServices([Self.service]) }

    func centralManager(_: CBCentralManager, didFailToConnect device: CBPeripheral, error _: (any Error)?) { calls.removeValue(forKey: device.identifier)?.close() }

    func centralManager(_: CBCentralManager, didDisconnectPeripheral device: CBPeripheral, error _: (any Error)?) { calls.removeValue(forKey: device.identifier)?.close() }
}

extension BluetoothCarrier: @MainActor CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral.state == .poweredOn else {
            answers.values.forEach { $0.close() }
            answers = [:]
            return
        }
        peripheral.removeAllServices()
        let service = CBMutableService(type: Self.service, primary: true)
        service.characteristics = [output]
        peripheral.add(service)
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [Self.service]])
    }

    func peripheralManager(_: CBPeripheralManager, central: CBCentral, didSubscribeTo _: CBCharacteristic) {
        answers[central.identifier]?.close()
        let link = AnswerLink { [weak self] piece in
            guard let self, let peripheral = self.peripheral else { return nil }
            return peripheral.updateValue(piece, for: self.output, onSubscribedCentrals: [central])
        } size: { central.maximumUpdateValueLength }
        answers[central.identifier] = link
        onAccept(link)
    }

    func peripheralManager(_: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom _: CBCharacteristic) {
        answers.removeValue(forKey: central.identifier)?.close()
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        guard let first = requests.first else { return }
        for request in requests {
            guard let link = answers[request.central.identifier], let value = request.value, link.receive(value) else {
                peripheral.respond(to: first, withResult: .writeNotPermitted)
                return
            }
        }
        peripheral.respond(to: first, withResult: .success)
    }

    func peripheralManagerIsReady(toUpdateSubscribers _: CBPeripheralManager) { answers.values.forEach { $0.ready() } }
}

/// Runs one sender at a time, because the pieces of two packets must not mix.
@MainActor private final class SendQueue {
    private var last: Task<Void, any Error>?

    func run(_ work: @escaping @MainActor () async throws -> Void) async throws {
        let before = last
        let task = Task { @MainActor in
            _ = try? await before?.value
            try await work()
        }
        last = task
        try await task.value
    }
}

/// The connection of the iPhone that found the other one.
@MainActor private final class CallLink: NSObject, PacketLink, @MainActor CBPeripheralDelegate {
    private let device: CBPeripheral
    private weak var carrier: BluetoothCarrier?
    private let stream = PacketStream()
    private let queue = SendQueue()
    private var channel: CBCharacteristic?
    private var waiting: CheckedContinuation<Void, any Error>?
    private(set) var closed = false
    var packets: AsyncStream<Data> { stream.packets }

    init(_ device: CBPeripheral, carrier: BluetoothCarrier) {
        self.device = device
        self.carrier = carrier
        super.init()
        device.delegate = self
    }

    private func wait(_ start: () -> Void) async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            if closed { return done.resume(throwing: LinkError.closed) }
            waiting = done
            start()
        }
    }

    private func finish(_ error: (any Error)?) {
        if let error { waiting?.resume(throwing: error) } else { waiting?.resume() }
        waiting = nil
    }

    func open() async throws { try await wait {} }

    func send(_ packet: Data) async throws {
        try await queue.run { [self] in
            guard let channel else { throw LinkError.closed }
            for piece in PacketStream.pieces(of: packet, size: device.maximumWriteValueLength(for: .withResponse)) {
                try await wait { device.writeValue(piece, for: channel, type: .withResponse) }
            }
        }
    }

    func close() {
        guard !closed else { return }
        closed = true
        finish(LinkError.closed)
        stream.finish()
        carrier?.disconnect(device)
    }

    func peripheral(_: CBPeripheral, didDiscoverServices _: (any Error)?) {
        guard let service = device.services?.first(where: { $0.uuid == BluetoothCarrier.service }) else { return close() }
        device.discoverCharacteristics([BluetoothCarrier.channel], for: service)
    }

    func peripheral(_: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error _: (any Error)?) {
        guard let found = service.characteristics?.first(where: { $0.uuid == BluetoothCarrier.channel }) else { return close() }
        channel = found
        device.setNotifyValue(true, for: found)
    }

    func peripheral(_: CBPeripheral, didUpdateNotificationStateFor _: CBCharacteristic, error: (any Error)?) {
        if error != nil { close() } else { finish(nil) }
    }

    func peripheral(_: CBPeripheral, didWriteValueFor _: CBCharacteristic, error: (any Error)?) {
        if error != nil { close() } else { finish(nil) }
    }

    func peripheral(_: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?) {
        guard error == nil, let value = characteristic.value, stream.add(value) else { return close() }
    }

    func peripheral(_: CBPeripheral, didModifyServices _: [CBService]) { close() }
}

/// The connection of the iPhone that was found. `write` returns false while the queue of the system is full.
@MainActor final class AnswerLink: PacketLink {
    private let write: (Data) -> Bool?
    private let size: () -> Int
    private let stream = PacketStream()
    private let queue = SendQueue()
    private var waiting: CheckedContinuation<Void, any Error>?
    private var closed = false
    private var ended = false
    var packets: AsyncStream<Data> { stream.packets }

    init(write: @escaping (Data) -> Bool?, size: @escaping () -> Int) {
        self.write = write
        self.size = size
    }

    func receive(_ piece: Data) -> Bool {
        guard !closed, stream.add(piece) else { close(); return false }
        return true
    }

    func ready() {
        if closed { end() }
        waiting?.resume()
        waiting = nil
    }

    func send(_ packet: Data) async throws {
        try await queue.run { [self] in
            for piece in PacketStream.pieces(of: packet, size: size()) {
                while true {
                    guard !closed, let accepted = write(piece) else { throw LinkError.closed }
                    if accepted { break }
                    try await withCheckedThrowingContinuation { waiting = $0 }
                }
            }
        }
    }

    func close() {
        guard !closed else { return }
        closed = true
        waiting?.resume(throwing: LinkError.closed)
        waiting = nil
        stream.finish()
        end()
    }

    /// This side cannot end the connection. A packet without content is not valid, so the other side closes.
    private func end() {
        guard !ended else { return }
        ended = write(Data(count: 4)) != false
    }
}
