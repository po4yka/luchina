import Foundation
import UniformTypeIdentifiers

struct NoticeInbox: Sendable {
    let folder: URL

    static var shared: Self? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "NoticeGroup") as? String,
              let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { return nil }
        return Self(folder: root.appending(path: "Incoming", directoryHint: .isDirectory))
    }

    var languageFile: URL { folder.deletingLastPathComponent().appending(path: "Language") }

    func pending(at date: Date = .now) throws -> [URL] {
        let files = FileManager.default
        guard files.fileExists(atPath: folder.path(percentEncoded: false)) else { return [] }
        let items = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey, .isRegularFileKey, .isSymbolicLinkKey])
        var found: [(Date, URL)] = []
        for url in items {
            let info = try url.resourceValues(forKeys: [.creationDateKey, .isRegularFileKey, .isSymbolicLinkKey])
            guard info.isRegularFile == true, info.isSymbolicLink != true, let created = info.creationDate else { continue }
            if date.timeIntervalSince(created) > 86_400 {
                try files.removeItem(at: url)
            } else if UUID(uuidString: url.deletingPathExtension().lastPathComponent) != nil {
                found.append((created, url))
            }
        }
        return found.sorted { $0.0 < $1.0 }.map(\.1)
    }

    func receive(_ source: URL, as type: UTType) throws {
        let files = FileManager.default
        let info = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true,
              [.pdf, .image, .audio].contains(where: type.conforms(to:)),
              let suffix = type.preferredFilenameExtension, try pending().count < 5 else { throw CocoaError(.fileReadUnsupportedScheme) }
        var folder = folder
        try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try folder.setResourceValues(flags)
        let id = UUID().uuidString
        let partial = folder.appending(path: "." + id)
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        guard files.createFile(atPath: partial.path(percentEncoded: false), contents: nil, attributes: [.protectionKey: FileProtectionType.complete]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        defer { try? files.removeItem(at: partial) }
        let output = try FileHandle(forWritingTo: partial)
        var remaining = (type.conforms(to: .audio) ? 128 : type.conforms(to: .image) ? 64 : 20) << 20
        var empty = true
        while let data = try input.read(upToCount: 256 << 10), !data.isEmpty {
            empty = false
            remaining -= data.count
            guard remaining >= 0 else { throw CocoaError(.fileReadTooLarge) }
            try output.write(contentsOf: data)
        }
        try output.close()
        guard !empty else { throw CocoaError(.fileReadCorruptFile) }
        try files.moveItem(at: partial, to: folder.appending(path: id + "." + suffix))
    }
}
