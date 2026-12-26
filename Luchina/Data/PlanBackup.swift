import CryptoKit
import Foundation

struct PlanBackup {
    private static let header = Data("Luchina.backup.1\n".utf8)
    static let limit = 16 * 1024 * 1024
    // Combined AES-GCM stores the 12-byte nonce and the 16-byte tag with the ciphertext.
    static func fits(_ snapshot: Data, reserve: Int = 0) -> Bool { snapshot.count <= limit - header.count - 28 - reserve }

    let file: Data
    let recoveryCode: String

    init(_ plan: Household) throws {
        guard plan.valid else { throw VaultError.corrupted }
        var plan = plan
        plan.exchange = nil
        let key = SymmetricKey(size: .bits256)
        let snapshot = try JSONEncoder().encode(PlanSnapshot(plan: plan))
        guard let payload = try AES.GCM.seal(snapshot, using: key, authenticating: Self.header).combined,
              payload.count + Self.header.count <= Self.limit else { throw VaultError.corrupted }
        file = Self.header + payload
        recoveryCode = key.withUnsafeBytes { Data($0).base64EncodedString() }
        guard try Self.verify(file, code: recoveryCode) == plan else { throw VaultError.corrupted }
    }

    static func verify(_ data: Data, code: String) throws -> Household {
        guard data.count <= limit, data.starts(with: header),
              let bytes = Data(base64Encoded: code.trimmed), bytes.count == 32 else { throw VaultError.corrupted }
        let box = try AES.GCM.SealedBox(combined: data.dropFirst(header.count))
        let clear = try AES.GCM.open(box, using: SymmetricKey(data: bytes), authenticating: header)
        let snapshot = try JSONDecoder().decode(PlanSnapshot.self, from: clear)
        guard (3 ... PlanSnapshot.current).contains(snapshot.version) else { throw VaultError.corrupted }
        guard snapshot.version < 5 else { return snapshot.plan }
        // The device record from the conversion stands for no known iPhone.
        var plan = snapshot.plan
        plan.devices[0].replaced = .now
        return plan
    }

    @concurrent static func read(_ url: URL, code: String) async throws -> Household {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { throw VaultError.corrupted }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let data = try handle.read(upToCount: limit + 1) else { throw VaultError.corrupted }
        return try verify(data, code: code)
    }
}
