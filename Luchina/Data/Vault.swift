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

/// One sealed document, photo or family copy. The record with its ID is in the plan.
@Model
final class StoredFile {
    var id: UUID
    @Attribute(.externalStorage) var payload: Data
    init(id: UUID, payload: Data) {
        self.id = id
        self.payload = payload
    }
}

enum VaultError: Error {
    case keyUnavailable, corrupted, tooLarge
}

@MainActor
struct Vault {
    let context: ModelContext
    let key: SymmetricKey

    #if DEBUG && targetEnvironment(simulator)
    // A UI test gets a separate process-local database. No disk store or Keychain access.
    static let usesTestStore = ProcessInfo.processInfo.arguments.contains("-isolatedInventoryTests")
    private static let testStore = Result {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try (ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config), SymmetricKey(size: .bits256))
    }

    private static func openTestStore() throws -> Vault {
        let (container, key) = try testStore.get()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let vault = Vault(context: context, key: key)
        if ProcessInfo.processInfo.arguments.contains("-trustedPeer"), try context.fetchCount(FetchDescriptor<EncryptedPlan>()) == 0 {
            // A synthetic iPhone that is never near.
            var plan = Household()
            var member = Member()
            member.name = "Ben"
            plan.members.append(member)
            plan.setOwner(plan.members[0].id)
            try plan.trust(DeviceCard(device: UUID(), keys: DeviceKeys().open, person: member.name), member: member.id, knowsMeAs: plan.members[0].id)
            if ProcessInfo.processInfo.arguments.contains("-secondPeer") {
                var other = Member()
                other.name = "Cid"
                plan.members.append(other)
                try plan.trust(DeviceCard(device: UUID(), keys: DeviceKeys().open, person: other.name), member: other.id, knowsMeAs: plan.members[0].id)
            }
            try vault.write(plan)
        }
        if ProcessInfo.processInfo.arguments.contains("-sampleRooms"), try vault.read().rooms == nil {
            var plan = try vault.read()
            plan.rooms = ScannedRoom.samples
            try vault.write(plan)
        }
        return vault
    }
    #endif

    static func open(_ app: AppLocale) async throws -> Vault {
        #if DEBUG && targetEnvironment(simulator)
        if usesTestStore { return try openTestStore() }
        #endif
        let auth = LAContext()
        guard try await auth.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: app.text("Unlock your family plan and supplies")) else {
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
        let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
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
        if status == errSecUserCanceled { throw CancellationError() }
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
        let addStatus = SecItemAdd(item as CFDictionary, nil)
        if addStatus == errSecUserCanceled { throw CancellationError() }
        guard addStatus == errSecSuccess else { throw VaultError.keyUnavailable }
        return key
    }

    func read() throws -> Household {
        guard let row = try row() else { return Household() }
        let box = try AES.GCM.SealedBox(combined: row.payload)
        let data = try AES.GCM.open(box, using: key)
        return try JSONDecoder().decode(PlanSnapshot.self, from: data).plan
    }

    private func row() throws -> EncryptedPlan? {
        let rows = try context.fetch(FetchDescriptor<EncryptedPlan>())
        guard rows.count <= 1 else { throw VaultError.corrupted }
        return rows.first
    }

    func file(_ id: UUID) throws -> Data {
        // A separate context, so that large files do not stay in memory.
        var search = FetchDescriptor<StoredFile>(predicate: #Predicate { $0.id == id })
        search.fetchLimit = 1
        guard let row = try ModelContext(context.container).fetch(search).first else { throw VaultError.corrupted }
        return row.payload
    }

    private func change(files: [UUID: Data], removing: Set<UUID>) throws {
        let replaced = removing.union(files.keys)
        guard !replaced.isEmpty else { return }
        for id in replaced {
            for row in try context.fetch(FetchDescriptor<StoredFile>(predicate: #Predicate { $0.id == id })) { context.delete(row) }
        }
        for (id, payload) in files { context.insert(StoredFile(id: id, payload: payload)) }
    }

    /// Saves the plan and its files in one transaction.
    func write(_ household: Household, files: [UUID: Data] = [:], removing: Set<UUID> = [], reserve: Int = 0) throws {
        guard household.valid else { throw VaultError.corrupted }
        let data = try JSONEncoder().encode(PlanSnapshot(plan: household))
        guard PlanBackup.fits(data, reserve: reserve) else { throw VaultError.tooLarge }
        guard let payload = try AES.GCM.seal(data, using: key).combined else { throw VaultError.corrupted }
        do {
            if let existing = try row() {
                existing.payload = payload
            } else {
                context.insert(EncryptedPlan(payload: payload))
            }
            try change(files: files, removing: removing)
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
    var error: String.LocalizationValue?
    var reminderFailed = false
    /// No value means that the alarms are off or not checked yet.
    var contactAlarms: ContactAlarms.State?
    /// Private screens stay covered until the session is locked.
    private(set) var hidden = false
    /// The urgent guides are open. A lock can remove the screen below them and close them, so it waits.
    var urgent = false { didSet { leaveGuide() } }
    /// The open public guide. It has no private data and stays after the lock. A discreet guide must not open again, so its place is not kept.
    var guide: OpenGuide? { didSet { if guide?.guide.discreet == true { guide = nil } } }
    private var generation = 0

    func unlock(_ app: AppLocale, open: @MainActor (AppLocale) async throws -> Vault = Vault.open) async {
        guard !opening, household == nil else { return }
        error = nil
        opening = true
        defer { opening = false }
        let request = generation
        do {
            let store = try await open(app)
            // The change from the locked screen to the plan would close the urgent guides.
            guard request == generation, !urgent else { return }
            let plan = try store.read()
            household = plan
            vault = store
            // Nothing runs while the plan is locked, so old envelopes go now. A plan without them stays as it is.
            var current = plan.exchange
            current?.pruneRelay(at: .now)
            if current != plan.exchange { update { $0.exchange = current } }
        } catch let error as LAError where [.userCancel, .systemCancel, .appCancel].contains(error.code) {
            return
        } catch is CancellationError {
            return
        } catch {
            guard request == generation else { return }
            self.error = "Could not open your data. Check the device passcode and try again. The existing plan has not changed."
        }
    }

    /// Covers the plan without closing the screens above it.
    func hide() { hidden = true }

    /// Locks a hidden plan after the last public screen above it closes.
    func leaveGuide() { if hidden, !urgent { lock() } }

    func lock() {
        generation += 1
        hidden = false
        urgent = false
        household = nil
        vault = nil
        error = nil
    }

    /// Opens the recorded tracks. There is no key while the plan is locked.
    var trackKey: Curve25519.KeyAgreement.PrivateKey? { vault?.trackKey }

    /// The sealed bytes of a document, a photo or a family copy.
    func file(_ id: UUID) throws -> Data {
        guard let vault else { throw VaultError.keyUnavailable }
        return try vault.file(id)
    }

    /// The sealed files that a backup of this plan needs.
    func files(of plan: Household) async throws -> [UUID: Data] {
        var files: [UUID: Data] = [:]
        for record in plan.sealedRecords {
            // A plan can have hundreds of files. The interface and the lock must work between them.
            await Task.yield()
            try Task.checkCancellation()
            files[record.id] = try file(record.id)
        }
        return files
    }

    /// `reserve` keeps space for the changes of the user when another iPhone sends data.
    /// `files` has the content of each new record. The files of removed records are deleted.
    @discardableResult
    func update(reserve: Int = 0, files: [UUID: Data] = [:], _ edit: (inout Household) throws -> Void) -> Bool {
        guard let household, let vault else { return false }
        var next = household
        do {
            try edit(&next)
            next.updateExpectations(from: household)
            next.updateRevision(from: household)
            next.removePeers(after: household)
            next.stopSharedLocations()
            guard next.files.subtracting(household.files).isSubset(of: files.keys), next.files.isSuperset(of: files.keys) else { throw VaultError.corrupted }
            try vault.write(next, files: files, removing: household.files.subtracting(next.files), reserve: reserve)
            self.household = next
            return true
        } catch VaultError.tooLarge {
            self.error = "The plan exceeds the backup limit. Remove a photo or shorten the text."
            return false
        } catch {
            self.error = "Changes were not saved. Check available storage and try again."
            return false
        }
    }
}
