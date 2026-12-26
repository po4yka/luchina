import Foundation

/// One value in a protected file on this iPhone. It is outside the encrypted plan and outside backups.
struct LocalFile<Value: Codable> {
    let folder: URL
    private let file: URL

    @MainActor init(_ name: String, file: String = "Data.json") {
        #if DEBUG && targetEnvironment(simulator)
        if Vault.usesTestStore {
            // Each interface test starts without data and does not change the data of this simulator.
            self.init(folder: .cachesDirectory.appending(path: "Test" + name, directoryHint: .isDirectory), file: file)
            try? delete()
            return
        }
        #endif
        self.init(folder: .applicationSupportDirectory.appending(path: name, directoryHint: .isDirectory), file: file)
    }

    init(folder: URL, file: String = "Data.json") {
        self.folder = folder
        self.file = folder.appending(path: file, directoryHint: .notDirectory)
    }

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
