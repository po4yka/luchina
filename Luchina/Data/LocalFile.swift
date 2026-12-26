import Foundation

/// One value in a protected file on this iPhone. It is outside the encrypted plan and outside backups.
struct LocalFile<Value: Codable> {
    let folder: URL
    private var file: URL { folder.appending(path: "Data.json", directoryHint: .notDirectory) }

    @MainActor init(_ name: String) {
        #if DEBUG && targetEnvironment(simulator)
        if Vault.usesTestStore {
            // Each interface test starts without data and does not change the data of this simulator.
            folder = URL.cachesDirectory.appending(path: "Test" + name, directoryHint: .isDirectory)
            try? FileManager.default.removeItem(at: folder)
            return
        }
        #endif
        folder = URL.applicationSupportDirectory.appending(path: name, directoryHint: .isDirectory)
    }

    init(folder: URL) { self.folder = folder }

    /// No value if there is no file. Throws if the file exists and is not readable.
    func read() throws -> Value? {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return nil }
        return try JSONDecoder().decode(Value.self, from: Data(contentsOf: file))
    }

    func write(_ value: Value) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        // An atomic write replaces the file and its flags, so the folder has the flag.
        var place = folder
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try place.setResourceValues(flags)
        try JSONEncoder().encode(value).write(to: file, options: [.atomic, .completeFileProtection])
    }

    func delete() throws {
        if FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) { try FileManager.default.removeItem(at: folder) }
    }
}
