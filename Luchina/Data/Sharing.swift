import CryptoKit
import Foundation

enum ShareRequest: Codable, Equatable, Sendable {
    case list
    case read(item: String, path: String, from: Int64, count: Int)

    static let sizeLimit = 4096
    static let blockSize = 4 << 20
}

enum ShareReply {
    static let refused = Data([0])
    static let list: UInt8 = 1
    static let part: UInt8 = 2
    static let partSize = 128 * 1024
}

enum ShareError: String, Error, Codable {
    case interrupted
    case refused, damaged
    case noSpace, storage, notPermitted, noNetwork
    case unreadable
    case changed
}

struct ShareSource: Sendable {
    struct File: Sendable {
        let url: URL
        let size: Int64

        func read(from: Int64, count: Int, with handle: FileHandle) -> Data? {
            guard (try? handle.seek(toOffset: UInt64(from))) != nil, let data = try? handle.read(upToCount: count), data.count == count else { return nil }
            return data
        }
    }

    let list: Data
    private let files: [String: [String: File]]

    init(list: some Encodable, files: [String: [String: File]]) throws {
        self.list = try JSONEncoder().encode(list)
        self.files = files
    }

    func file(_ item: String, _ path: String, from: Int64, count: Int) -> File? {
        guard let file = files[item]?[path], (1 ... ShareRequest.blockSize).contains(count), from >= 0, from <= file.size, Int64(count) <= file.size - from else { return nil }
        return file
    }
}

struct PublicList: Codable, Equatable, Sendable {
    struct Entry: Codable, Equatable, Sendable {
        let id: String
        let version: Int
        let size: Int64
    }

    static let limit = 200
    static let descriptionLimit: Int64 = 1_500_000
    static let bulletinItem = "bulletins"
    static let description = "package.json"

    var format = 1
    let books: [Entry]
    let bulletins: [Entry]

    var valid: Bool {
        format == 1 && books.count <= Self.limit && bulletins.count <= Self.limit
            && books.allSatisfy { PackageManifest.isID($0.id) && $0.version >= 1 && (1 ... Self.descriptionLimit).contains($0.size) }
            && bulletins.allSatisfy { PackageManifest.isID($0.id) && $0.version >= 1 && (1 ... Int64(SignedBulletin.sizeLimit)).contains($0.size) }
    }
}

extension ShareSource {
    static func open(books: [InstalledPackage], bulletins: [BulletinStore.Item]) throws -> (source: ShareSource, list: PublicList) {
        var files: [String: [String: File]] = [:]
        var entries: [PublicList.Entry] = []
        for book in books.filter(\.manifest.canBeShared).sorted(by: { $0.id < $1.id }).prefix(PublicList.limit) {
            let description = book.folder.appending(path: PublicList.description)
            guard let size = try? description.resourceValues(forKeys: [.fileSizeKey]).fileSize else { continue }
            var parts = [PublicList.description: File(url: description, size: Int64(size))]
            for file in book.manifest.files { if let url = book.url(file.path) { parts["Files/" + file.path] = File(url: url, size: file.size) } }
            files["book." + book.id] = parts
            entries.append(.init(id: book.id, version: book.manifest.version, size: Int64(size)))
        }
        var news: [PublicList.Entry] = []
        for item in bulletins.filter({ !$0.bulletin.isExpired() }).prefix(PublicList.limit) {
            guard let size = try? item.file.resourceValues(forKeys: [.fileSizeKey]).fileSize else { continue }
            files[PublicList.bulletinItem, default: [:]][item.id] = File(url: item.file, size: Int64(size))
            news.append(.init(id: item.id, version: item.bulletin.version, size: Int64(size)))
        }
        let list = PublicList(books: entries, bulletins: news)
        return try (ShareSource(list: list, files: files), list)
    }
}

extension PackageManifest {
    var canBeShared: Bool { type == .book && redistribution == true }
}

struct FileOffer: Codable, Equatable, Identifiable, Sendable {
    static let nameLimit = 120
    let name: String
    let size: Int64
    let sha256: String
    var id: String { sha256 }

    var valid: Bool {
        (1 ... 1_000_000_000_000).contains(size) && sha256.wholeMatch(of: /[0-9a-f]{64}/) != nil && name == Self.safeName(name)
    }

    static func safeName(_ text: String) -> String {
        let bad = CharacterSet.controlCharacters.union(.illegalCharacters).union(.newlines).union(CharacterSet(charactersIn: "/\\:\u{202A}\u{202B}\u{202C}\u{202D}\u{202E}\u{2066}\u{2067}\u{2068}\u{2069}\u{200E}\u{200F}"))
        var name = String(String.UnicodeScalarView(text.unicodeScalars.filter { !bad.contains($0) })).trimmingCharacters(in: .whitespaces)
        while name.hasPrefix(".") { name.removeFirst() }
        while name.count > nameLimit || name.utf8.count > 240 {
            name.remove(at: name.index(name.startIndex, offsetBy: name.count / 2))
        }
        return name.trimmingCharacters(in: .whitespaces).isEmpty ? "file" : name.trimmingCharacters(in: .whitespaces)
    }
}

struct ReceivedFiles: Sendable {
    struct Item: Codable, Equatable, Identifiable, Sendable {
        let offer: FileOffer
        let device: UUID
        let date: Date
        var id: String { offer.id }
    }

    let root: URL

    init(root: URL = .applicationSupportDirectory.appending(path: "Received", directoryHint: .isDirectory)) { self.root = root }

    private func folder(_ id: String) -> URL { root.appending(path: id, directoryHint: .isDirectory) }
    private func note(_ id: String) -> URL { folder(id).appending(path: "info.json") }
    func part(_ offer: FileOffer) -> URL { folder(offer.id).appending(path: "part") }
    func file(_ offer: FileOffer) -> URL { folder(offer.id).appending(path: "File/" + offer.name) }

    private func size(_ url: URL) -> Int64? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size].flatMap { ($0 as? NSNumber)?.int64Value }
    }

    func isComplete(_ offer: FileOffer) -> Bool { size(file(offer)) == offer.size }
    func received(_ offer: FileOffer) -> Int64 { isComplete(offer) ? offer.size : size(part(offer)) ?? 0 }

    func items() -> [Item] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).compactMap { id in
            guard let item = try? JSONDecoder().decode(Item.self, from: Data(contentsOf: note(id))), item.offer.valid, item.id == id else { return nil }
            return item
        }.sorted { $0.date > $1.date }
    }

    func begin(_ offer: FileOffer, from device: UUID, at date: Date = .now) throws {
        guard offer.valid else { throw ShareError.damaged }
        try FileManager.default.createDirectory(at: folder(offer.id), withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        var place = root
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try place.setResourceValues(flags)
        try JSONEncoder().encode(Item(offer: offer, device: device, date: date)).write(to: note(offer.id), options: [.atomic, .completeFileProtection])
    }

    func finish(_ offer: FileOffer) throws {
        let part = part(offer)
        guard try packageHash(part) == (offer.size, offer.sha256) else {
            try? FileManager.default.removeItem(at: part)
            throw ShareError.damaged
        }
        let target = file(offer)
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        if FileManager.default.fileExists(atPath: target.path) { try FileManager.default.removeItem(at: target) }
        try FileManager.default.moveItem(at: part, to: target)
    }

    func remove(_ id: String) throws {
        guard id.wholeMatch(of: /[0-9a-f]{64}/) != nil else { return }
        try FileManager.default.removeItem(at: folder(id))
    }
}
