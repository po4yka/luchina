import Foundation

/// The bulletins on this iPhone. They are public, so they are outside the plan and stay readable with a locked plan.
@Observable @MainActor
final class BulletinStore {
    struct Item: Identifiable, Equatable, Sendable {
        let bulletin: Bulletin
        let file: URL
        var id: String { bulletin.id }
    }

    static let limit = 100
    static let shared = BulletinStore(root: PackageFolder.main.root.deletingLastPathComponent().appending(path: PackageFolder.main.root.lastPathComponent + "-Bulletins"),
                                      keys: PackageFolder.main.trust.keys)

    private(set) var items: [Item] = []
    let keys: [Data]
    @ObservationIgnored private let root: URL

    init(root: URL, keys: [Data]) {
        self.root = root
        self.keys = keys
        refresh()
    }

    /// Checks each signature again. A file from a key that the app no longer trusts is not visible.
    func refresh() {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []
        items = names.compactMap { name in
            let file = root.appending(path: name)
            guard let bulletin = try? SignedBulletin.read(Data(contentsOf: file)).open(keys: keys), name == bulletin.id + ".json" else { return nil }
            return Item(bulletin: bulletin, file: file)
        }.sorted { ($0.bulletin.published, $0.id) > ($1.bulletin.published, $1.id) }
    }

    /// The highest version that was here, also after its removal. The signature stays with it, as for a package.
    private func last(_ id: String) -> URL { root.appending(path: "Versions/" + id + ".json") }

    /// Checks a bulletin without saving it.
    func check(_ data: Data, at date: Date = .now) throws(PackageError) -> Bulletin {
        let bulletin = try SignedBulletin.read(data).open(keys: keys)
        guard !bulletin.isExpired(at: date) else { throw .invalid }
        if let known = items.first(where: { $0.id == bulletin.id }), known.bulletin.version >= bulletin.version { throw .notNewer }
        if let old = try? SignedBulletin.read(Data(contentsOf: last(bulletin.id))).open(keys: keys), old.id == bulletin.id, old.version > bulletin.version { throw .notNewer }
        return bulletin
    }

    func add(_ data: Data, at date: Date = .now) throws(PackageError) {
        let bulletin = try check(data, at: date)
        // Only expired bulletins make space. The user decides about the others.
        if items.count >= Self.limit, !items.contains(where: { $0.id == bulletin.id }) {
            guard let old = items.last(where: { $0.bulletin.isExpired(at: date) }) else { throw .noSpace }
            remove(old.id)
        }
        do {
            try FileManager.default.createDirectory(at: root.appending(path: "Versions"), withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
            var place = root
            var flags = URLResourceValues()
            flags.isExcludedFromBackup = true
            try place.setResourceValues(flags)
            try data.write(to: last(bulletin.id), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            try data.write(to: root.appending(path: bulletin.id + ".json"), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch { throw .storage }
        refresh()
    }

    func remove(_ id: String) {
        guard let item = items.first(where: { $0.id == id }) else { return }
        try? FileManager.default.removeItem(at: item.file)
        refresh()
    }
}
