import CryptoKit
import Foundation

struct PlanBackup {
    private static let header = Data("Luchina.backup.2\n".utf8)
    /// Files from before the documents. The complete rest is the sealed plan.
    private static let firstHeader = Data("Luchina.backup.1\n".utf8)
    private static let lengthSize = 4
    /// The plan without its files.
    static let limit = 16 * 1024 * 1024
    static let fileLimit = limit + FamilyDocument.totalLimit + FamilyDocument.countLimit * FamilyDocument.overhead +
        BelongingPhoto.totalLimit + BelongingPhoto.countLimit * BelongingPhoto.overhead
    // Combined AES-GCM stores the 12-byte nonce and the 16-byte tag with the ciphertext.
    static func fits(_ snapshot: Data, reserve: Int = 0) -> Bool { snapshot.count <= limit - header.count - lengthSize - 28 - reserve }

    /// A checked plan with its sealed documents and photos.
    struct Content {
        let plan: Household
        let files: [UUID: Data]
        /// No value in a file from an earlier version.
        let created: Date?
        /// Not nil if a recovery code opened the file.
        var code: RecoveryCode?
    }

    let file: Data
    let recoveryCode: String

    init(_ plan: Household, files: [UUID: Data] = [:], at date: Date = .now) throws {
        let key = SymmetricKey(size: .bits256)
        file = try Self.seal(plan, files: files, key: key, at: date)
        recoveryCode = key.withUnsafeBytes { Data($0).base64EncodedString() }
    }

    @concurrent static func make(_ plan: Household, files: [UUID: Data]) async throws -> PlanBackup { try PlanBackup(plan, files: files) }

    /// The copy for a family iPhone.
    @concurrent static func copy(_ plan: Household, files: [UUID: Data], code: RecoveryCode, at date: Date) async throws -> Data {
        try seal(plan, files: files, key: code.key, at: date)
    }

    private static func seal(_ plan: Household, files: [UUID: Data], key: SymmetricKey, at date: Date) throws -> Data {
        guard plan.valid else { throw VaultError.corrupted }
        var plan = plan
        plan.privateBook = nil
        plan.exchange = nil
        plan.recovery = nil
        let snapshot = try JSONEncoder().encode(PlanSnapshot(plan: plan, created: date))
        guard fits(snapshot) else { throw VaultError.corrupted }
        let start = header + withUnsafeBytes(of: UInt32(snapshot.count + 28).bigEndian) { Data($0) }
        guard let payload = try AES.GCM.seal(snapshot, using: key, authenticating: start).combined else { throw VaultError.corrupted }
        var file = start + payload
        let records = plan.sealedRecords
        file.reserveCapacity(file.count + records.reduce(0) { $0 + $1.sealedSize })
        for record in records {
            guard let sealed = files[record.id] else { throw VaultError.corrupted }
            file += sealed
        }
        // Also proves that each file can be opened. A second copy of all files would need too much memory.
        guard try open(file, key: key, keepsFiles: false).plan == plan else { throw VaultError.corrupted }
        return file
    }

    static func open(_ data: Data, code: String) throws -> Content {
        if let code = RecoveryCode(code) {
            var content = try open(data, key: code.key)
            content.code = code
            return content
        }
        guard let bytes = Data(base64Encoded: code.trimmed), bytes.count == 32 else { throw VaultError.corrupted }
        return try open(data, key: SymmetricKey(data: bytes))
    }

    private static func open(_ data: Data, key: SymmetricKey, keepsFiles: Bool = true) throws -> Content {
        guard data.count <= fileLimit else { throw VaultError.corrupted }
        var rest = data[...]
        let start: Data
        let length: Int
        if data.starts(with: firstHeader) {
            start = firstHeader
            length = data.count - start.count
        } else {
            guard data.starts(with: header), data.count > header.count + lengthSize else { throw VaultError.corrupted }
            start = Data(data.prefix(header.count + lengthSize))
            length = start.suffix(lengthSize).reduce(0) { $0 << 8 | Int($1) }
        }
        rest = rest.dropFirst(start.count)
        guard length <= limit, rest.count >= length else { throw VaultError.corrupted }
        let clear = try AES.GCM.open(AES.GCM.SealedBox(combined: rest.prefix(length)), using: key, authenticating: start)
        rest = rest.dropFirst(length)
        let snapshot = try JSONDecoder().decode(PlanSnapshot.self, from: clear)
        guard (3 ... PlanSnapshot.current).contains(snapshot.version) else { throw VaultError.corrupted }
        guard snapshot.plan.privateBook == nil else { throw VaultError.corrupted }
        var plan = snapshot.plan
        // The device record from the conversion stands for no known iPhone.
        if snapshot.version < 5 { plan.devices[0].replaced = .now }
        var files: [UUID: Data] = [:]
        for record in plan.sealedRecords {
            guard rest.count >= record.sealedSize else { throw VaultError.corrupted }
            try autoreleasepool {
                let sealed = Data(rest.prefix(record.sealedSize))
                _ = try record.open(sealed)
                if keepsFiles { files[record.id] = sealed }
            }
            rest = rest.dropFirst(record.sealedSize)
        }
        guard rest.isEmpty else { throw VaultError.corrupted }
        return Content(plan: plan, files: files, created: snapshot.created)
    }

    @concurrent static func openCopy(_ data: Data, code: String) async throws -> Content { try open(data, code: code) }

    @concurrent static func read(_ url: URL, code: String) async throws -> Content {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { throw VaultError.corrupted }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let data = try handle.read(upToCount: fileLimit + 1) else { throw VaultError.corrupted }
        return try open(data, code: code)
    }
}
