import Foundation

struct Announcement: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let date: Date
    let language: String
    let duration: Double
    let text: String
    var captions: [Caption]?
    var candidates: [String]?
    var target: String?

    struct Caption: Codable, Hashable, Sendable {
        let start: Float
        let end: Float
        let text: String
        var translation: String?
        var trace: TranslationTrace?

        func matches(_ span: SpeechSpan) -> Bool {
            start == span.start && end == span.end && text == span.text
        }
    }
}

struct AnnouncementStore: Sendable {
    @MainActor static let shared: AnnouncementStore = {
        let store = AnnouncementStore(folder: LocalFile<Announcement>("Announcements").folder)
        store.removeUnfinishedImports()
        return store
    }()
    let folder: URL

    func item(_ id: UUID) -> LocalFile<Announcement> {
        LocalFile(folder: folder.appending(path: id.uuidString))
    }

    func audio(_ id: UUID) -> URL {
        item(id).folder.appending(path: "Audio.wav")
    }

    func list() throws -> [Announcement] {
        let files = FileManager.default
        guard files.fileExists(atPath: folder.path(percentEncoded: false)) else { return [] }
        return try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .compactMap { url -> Announcement? in
                guard let id = UUID(uuidString: url.lastPathComponent),
                      let entry = try item(id).read(), entry.id == id else { return nil }
                return entry
            }
            .sorted { $0.date > $1.date }
    }

    func removeUnfinishedImports() {
        let files = FileManager.default
        guard let items = try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return }
        for item in items {
            let name = item.lastPathComponent
            if name.hasPrefix("."), UUID(uuidString: String(name.dropFirst())) != nil { try? files.removeItem(at: item) }
        }
    }

    func prepare(_ id: UUID) throws -> URL {
        var directory = folder.appending(path: "." + id.uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try directory.setResourceValues(flags)
        return directory
    }

    func save(_ entry: Announcement, from directory: URL) throws {
        try LocalFile<Announcement>(folder: directory).write(entry)
        try FileManager.default.moveItem(at: directory, to: item(entry.id).folder)
    }
}
