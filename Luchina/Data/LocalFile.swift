import Foundation

struct LocalFile<Value: Codable> {
    let folder: URL
    private let file: URL

    @MainActor init(_ name: String, file: String = "Data.json") {
        #if DEBUG && targetEnvironment(simulator)
        if Vault.usesTestStore {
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

    func read() throws -> Value? {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return nil }
        return try JSONDecoder().decode(Value.self, from: Data(contentsOf: file))
    }

    func write(_ value: Value) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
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
