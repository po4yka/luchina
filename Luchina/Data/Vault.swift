import CryptoKit
import LocalAuthentication
import Security
import SwiftData
import SwiftUI

@Model
final class EncryptedPlan {
    var payload: Data
    init(payload: Data) { self.payload = payload }
}

enum VaultError: Error {
    case keyUnavailable, corrupted
}

@MainActor
struct Vault {
    let context: ModelContext
    let key: SymmetricKey

    static func open() async throws -> Vault {
        let auth = LAContext()
        guard try await auth.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Откройте семейный план и запасы") else {
            throw VaultError.keyUnavailable
        }
        let dir = URL.applicationSupportDirectory.appending(path: "Private", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                attributes: [.protectionKey: FileProtectionType.complete])
        var location = dir
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try location.setResourceValues(flags)
        let config = ModelConfiguration(url: dir.appending(path: "Plan.store"), cloudKitDatabase: .none)
        let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let empty = try context.fetchCount(FetchDescriptor<EncryptedPlan>()) == 0
        let key = try readKey(auth, allowCreation: empty)
        return Vault(context: context, key: key)
    }

    private static func readKey(_ auth: LAContext, allowCreation: Bool) throws -> SymmetricKey {
        let identity: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "Luchina",
            kSecAttrAccount as String: "plan.v1",
        ]
        var query = identity
        query[kSecUseAuthenticationContext as String] = auth
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data, data.count == 32 {
            return SymmetricKey(data: data)
        }
        guard status == errSecItemNotFound, allowCreation,
              let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
                                                           .userPresence, nil) else { throw VaultError.keyUnavailable }
        var item = identity
        let key = SymmetricKey(size: .bits256)
        item[kSecAttrAccessControl as String] = access
        item[kSecValueData as String] = key.withUnsafeBytes { Data($0) }
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw VaultError.keyUnavailable }
        return key
    }

    func read() throws -> Household {
        guard let row = try row() else { return Household() }
        let box = try AES.GCM.SealedBox(combined: row.payload)
        let data = try AES.GCM.open(box, using: key)
        return try JSONDecoder().decode(Household.self, from: data)
    }

    private func row() throws -> EncryptedPlan? {
        let rows = try context.fetch(FetchDescriptor<EncryptedPlan>())
        guard rows.count <= 1 else { throw VaultError.corrupted }
        return rows.first
    }

    func write(_ household: Household) throws {
        let data = try JSONEncoder().encode(household)
        guard let payload = try AES.GCM.seal(data, using: key).combined else { throw VaultError.corrupted }
        if let existing = try row() {
            existing.payload = payload
        } else {
            context.insert(EncryptedPlan(payload: payload))
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

@Observable @MainActor
final class Session {
    private var vault: Vault?
    private(set) var household: Household?
    private(set) var opening = false
    var error: String?
    private var generation = 0

    func unlock() async {
        guard !opening, household == nil else { return }
        error = nil
        opening = true
        defer { opening = false }
        let request = generation
        do {
            let store = try await Vault.open()
            guard request == generation else { return }
            household = try store.read()
            vault = store
        } catch {
            guard request == generation else { return }
            self.error = "Не удалось открыть данные. Проверьте код-пароль устройства и повторите попытку. Существующий план сохранён."
        }
    }

    func lock() {
        generation += 1
        household = nil
        vault = nil
        error = nil
    }

    @discardableResult
    func update(_ edit: (inout Household) -> Void) -> Bool {
        guard var next = household, let vault else { return false }
        edit(&next)
        do {
            try vault.write(next)
            household = next
            return true
        } catch {
            self.error = "Изменения не сохранены. Проверьте свободное место и попробуйте снова."
            return false
        }
    }
}
