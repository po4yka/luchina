import CryptoKit
import Foundation

struct RecoveryCode: Codable, Equatable {
    private static let info = Data("Luchina.recovery.1".utf8)
    private static let exportInfo = Data("Luchina.export.1".utf8)
    private let bytes: Data
    let created: Date

    init(at date: Date = .now) {
        bytes = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) }
        created = date
    }

    init?(_ text: String, at date: Date = .now) {
        let digits = Array(text.filter { !$0.isWhitespace && $0 != "-" })
        guard digits.count == 32, digits.allSatisfy(\.isHexDigit) else { return nil }
        let bytes = stride(from: 0, to: 32, by: 2).compactMap { UInt8(String(digits[$0 ... $0 + 1]), radix: 16) }
        guard bytes.count == 16 else { return nil }
        self.bytes = Data(bytes)
        created = date
    }

    var valid: Bool { bytes.count == 16 }

    var text: String {
        let digits = bytes.map { String(format: "%02X", $0) }
        return stride(from: 0, to: 16, by: 2).map { digits[$0] + digits[$0 + 1] }.joined(separator: " ")
    }

    var key: SymmetricKey { key(Self.info) }
    var exportKey: SymmetricKey { key(Self.exportInfo) }

    private func key(_ info: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: bytes), info: info, outputByteCount: 32)
    }

    func opensSameCopies(as other: RecoveryCode) -> Bool { bytes == other.bytes }
}

struct KeptCopy: Identifiable, Codable, Equatable {
    let id: UUID
    let copy: UUID
    let device: UUID
    let person: String
    let created: Date
    let received: Date
    let size: Int
    let digest: Data
    let mine: Bool

    var valid: Bool {
        digest.count == SHA256.byteCount && (1 ... PlanBackup.fileLimit).contains(size) && person.count <= DeviceCard.nameLimit && created.plausible
    }
}

struct RecoveryHelper: Identifiable, Codable, Equatable {
    let id: UUID
    let person: String
    let created: Date
    let documents: Bool
    let code: Date
    var belongings: Bool?
}

struct FamilyRecovery: Codable, Equatable {
    var code: RecoveryCode?
    var helpers: [RecoveryHelper] = []
    var accepts: Set<UUID> = []
    var kept: [KeptCopy] = []

    var valid: Bool {
        code?.valid != false && kept.allSatisfy(\.valid) && Set(kept.filter(\.mine).map(\.device)).count == kept.count(where: \.mine) &&
            Set(kept.map(\.id)).count == kept.count && Set(helpers.map(\.id)).count == helpers.count
    }
}

extension Household {
    var recoveryValid: Bool {
        recovery?.valid != false && files.count == sealedRecords.count + (recovery?.kept ?? []).count
    }

    mutating func changeRecovery(_ edit: (inout FamilyRecovery) throws -> Void) rethrows {
        var value = recovery ?? FamilyRecovery()
        try edit(&value)
        recovery = value
    }

    func recovered(over current: Household, code: RecoveryCode, created: Date? = nil, at date: Date = .now) -> Household {
        let (lost, owner) = (thisDevice, me)
        var plan = restored(over: current, at: date)
        if let exchange = current.exchange, exchange.device == current.thisDevice, !devices.contains(where: { $0.id == current.thisDevice }), let owner {
            let unused = plan.thisDevice
            plan.devices.removeAll { $0.id == unused }
            for index in plan.devices.indices where plan.devices[index].successor == unused { plan.devices[index].successor = current.thisDevice }
            var device = Device()
            device.id = current.thisDevice
            plan.devices.append(device)
            plan.thisDevice = device.id
            plan.exchange = exchange
            for peer in exchange.active where peer.member == owner || !members.contains(where: { $0.id == peer.member }) { plan.removePeer(peer.id, at: date) }
        }
        let source = current.recovery?.kept.first { $0.mine && $0.created.milliseconds == created?.milliseconds }
        if let index = plan.devices.firstIndex(where: { $0.id == lost && $0.replaced == nil }) {
            plan.devices[index].replaced = date
            plan.devices[index].successor = plan.thisDevice
        }
        if let owner { plan.setOwner(owner) }
        let exchange = plan.exchange
        plan.changeRecovery { recovery in
            recovery.code = code
            recovery.kept.removeAll(where: \.mine)
            recovery.helpers = source.flatMap { copy in
                exchange?.peer(copy.device).map {
                    [RecoveryHelper(id: $0.id, person: $0.person, created: copy.created, documents: documents != nil, code: code.created, belongings: belongings != nil)]
                }
            } ?? []
        }
        return plan
    }
}

struct CopyOffer: Codable, Equatable {
    enum Purpose: String, Codable { case keep, giveBack }

    let copy: UUID
    let purpose: Purpose
    let person: String
    let created: Int64
    let size: Int
    let digest: Data

    var valid: Bool {
        (1 ... PlanBackup.fileLimit).contains(size) && digest.count == SHA256.byteCount && !person.trimmed.isEmpty &&
            person.count <= DeviceCard.nameLimit && Date(milliseconds: created).plausible
    }
}

enum CopyRefusal: String, Codable {
    case notWanted
    case older, damaged, notSaved
}

enum CopyMessage: Codable, Equatable {
    case offer(CopyOffer)
    case need(copy: UUID, from: Int)
    case stored(copy: UUID)
    case refused(copy: UUID, CopyRefusal)
}

enum CopyPacket {
    private struct Envelope: Codable {
        let sender: UUID
        let recipient: UUID
        let message: CopyMessage
    }

    static let partSize = 60_000
    private static let control = Data("LUC1".utf8)
    private static let part = Data("LUC2".utf8)

    case message(CopyMessage)
    case part(copy: UUID, from: Int, Data)

    static func isCopy(_ packet: Data) -> Bool { packet.starts(with: control) || packet.starts(with: part) }

    static func write(_ message: CopyMessage, to peer: UUID, _ exchange: Exchange) throws -> Data {
        try exchange.keys.sign(control + JSONEncoder().encode(Envelope(sender: exchange.device, recipient: peer, message: message)))
    }

    static func writePart(_ copy: UUID, from: Int, of file: Data) -> Data {
        part + copy.data + withUnsafeBytes(of: UInt64(from).bigEndian) { Data($0) } + file.dropFirst(from).prefix(partSize)
    }

    static func read(_ packet: Data, from peer: Peer, _ exchange: Exchange) throws -> CopyPacket {
        if packet.starts(with: part) {
            let body = Data(packet.dropFirst(part.count))
            guard body.count > 24, body.count <= 24 + partSize, let copy = UUID(data: Data(body.prefix(16))),
                  let from = Int(exactly: body.dropFirst(16).prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }) else { throw ExchangeError.damaged }
            return .part(copy: copy, from: from, Data(body.dropFirst(24)))
        }
        guard packet.count <= 8192, let signed = SignedData(packet), signed.content.starts(with: control) else { throw ExchangeError.damaged }
        guard peer.keys.verifies(signed.signature, signed.content) else { throw ExchangeError.wrongSignature }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: signed.content.dropFirst(control.count)) else { throw ExchangeError.damaged }
        guard envelope.sender == peer.id, envelope.recipient == exchange.device else { throw ExchangeError.notForThisDevice }
        return .message(envelope.message)
    }
}
