import Foundation

struct InstalledPackage: Identifiable, Equatable, Sendable {
    let manifest: PackageManifest
    let folder: URL

    var id: String { manifest.id }

    /// The place of a file, or nil if the manifest does not contain it.
    func url(_ path: String) -> URL? {
        manifest.files.contains { $0.path == path } ? folder.appending(path: "Files/" + path) : nil
    }
}

/// The versions of guides that a signed list or the bundled list withdraws.
struct GuideWithdrawals: Codable, Equatable, Sendable {
    struct Entry: Codable, Equatable, Sendable {
        let id: String
        let versions: [Int]
    }

    let format: Int
    let withdrawn: [Entry]

    static func read(_ data: Data) throws -> Self {
        let list = try JSONDecoder().decode(Self.self, from: data)
        guard list.format == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return list
    }

    func contains(_ id: String, _ version: Int) -> Bool {
        withdrawn.contains { $0.id == id && $0.versions.contains(version) }
    }

    /// Never removes an entry.
    func adding(_ other: Self) -> Self {
        let all = (withdrawn + other.withdrawn).reduce(into: [String: Set<Int>]()) { $0[$1.id, default: []].formUnion($1.versions) }
        return Self(format: 1, withdrawn: all.sorted { $0.key < $1.key }.map { Entry(id: $0.key, versions: $0.value.sorted()) })
    }
}

/// The files of all packages. Each function leaves a state from which the next start can continue.
struct PackageFolder: Sendable {
    static let main: PackageFolder = {
        #if DEBUG && targetEnvironment(simulator)
        // UI tests use their own folder, temporary key and local server.
        let options = UserDefaults.standard
        if let name = options.string(forKey: "packageTest"), PackageManifest.isID(name),
           let key = options.string(forKey: "packageKey"), let server = options.string(forKey: "packageServer") {
            return PackageFolder(root: .cachesDirectory.appending(path: "PackageTests/\(name)"), trust: PackageTrust(keys: [key], server: URL(string: server)))
        }
        #endif
        return PackageFolder(trust: PackageTrust())
    }()

    /// Why a transfer does not run. Without an error, the user paused it.
    struct Stop: Codable, Equatable {
        var error: PackageError?
        var received: Int64
    }

    let root: URL
    let trust: PackageTrust

    init(root: URL = .applicationSupportDirectory.appending(path: "Packages"), trust: PackageTrust) {
        self.root = root.standardizedFileURL
        self.trust = trust
    }

    private var files: FileManager { .default }
    private var installedRoot: URL { root.appending(path: "Installed") }
    private var stagingRoot: URL { root.appending(path: "Staging") }
    private var versionsRoot: URL { root.appending(path: "Versions") }
    /// Two copies, because one damaged file must not hide all guides.
    var withdrawalLists: [URL] { ["Withdrawals.json", "Withdrawals-copy.json"].map { root.appending(path: $0) } }

    private func staged(_ id: String, _ version: Int) -> URL { stagingRoot.appending(path: "\(id)/\(version)") }
    func stagedFile(_ id: String, _ version: Int, _ path: String) -> URL { staged(id, version).appending(path: "Files/" + path) }
    private func stopFile(_ id: String) -> URL { stagingRoot.appending(path: "\(id)/stopped.json") }
    private func resumeFile(_ id: String, _ version: Int, _ path: String) -> URL {
        stagingRoot.appending(path: "\(id)/resume-\(version)-" + path.replacing("/", with: ":"))
    }

    private func names(_ folder: URL) -> [String] { (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] }

    func prepare() throws {
        for folder in [installedRoot, stagingRoot, versionsRoot] {
            try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [
                .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication,
            ])
        }
        var root = root
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try root.setResourceValues(flags)
    }

    // MARK: Installed packages

    /// The highest version that has a trusted signature and complete files.
    func installed(_ id: String) -> InstalledPackage? {
        names(installedRoot.appending(path: id)).compactMap(Int.init).sorted(by: >).lazy.compactMap { version in
            let folder = installedRoot.appending(path: "\(id)/\(version)")
            guard let manifest = try? open(folder), manifest.id == id, manifest.version == version,
                  manifest.files.allSatisfy({ size(folder.appending(path: "Files/" + $0.path)) == $0.size }) else { return nil }
            return InstalledPackage(manifest: manifest, folder: folder)
        }.first
    }

    /// `unreadable` contains the packages that the app cannot use. The user can remove them.
    func installed() -> (packages: [String: InstalledPackage], unreadable: Set<String>) {
        let ids = names(installedRoot).filter { PackageManifest.isID($0) && !names(installedRoot.appending(path: $0)).isEmpty }
        let packages = Dictionary(uniqueKeysWithValues: ids.compactMap { id in installed(id).map { (id, $0) } })
        return (packages, Set(ids).subtracting(packages.keys))
    }

    /// Only for small files. It checks the hash each time.
    func data(_ package: InstalledPackage, _ file: PackageManifest.File) -> Data? {
        guard let url = package.url(file.path), (try? packageHash(url).sha256) == file.sha256 else { return nil }
        return try? Data(contentsOf: url)
    }

    func remove(_ id: String) throws {
        let folder = installedRoot.appending(path: id)
        if files.fileExists(atPath: folder.path) { try files.removeItem(at: folder) }
    }

    /// The highest version that was on this iPhone, also after its removal. The signature stays with it,
    /// so a version from a key that the app no longer trusts cannot block later packages.
    func lastVersion(_ id: String) -> Int? {
        guard let manifest = try? read(versionsRoot.appending(path: id + ".json")), manifest.id == id else { return nil }
        return manifest.version
    }

    private func open(_ folder: URL) throws -> PackageManifest { try read(folder.appending(path: "package.json")) }

    private func read(_ file: URL) throws -> PackageManifest {
        try JSONDecoder().decode(SignedPackage.self, from: Data(contentsOf: file)).open(keys: trust.keys, app: trust.app)
    }

    private func size(_ url: URL) -> Int64? {
        guard let attributes = try? files.attributesOfItem(atPath: url.path),
              attributes[.type] as? FileAttributeType == .typeRegular else { return nil }
        return (attributes[.size] as? NSNumber)?.int64Value
    }

    // MARK: Staging

    /// Checks the manifest and keeps the files that an earlier attempt received for the same manifest.
    func stage(_ package: SignedPackage, for id: String) throws -> PackageManifest {
        let manifest = try package.open(keys: trust.keys, app: trust.app)
        try check(manifest, for: id)
        let folder = staged(id, manifest.version)
        let isNew = stagedPackage(id) != package
        if isNew { try discard(id) }
        // An interrupted `discard` can leave the description without the folders.
        for file in manifest.files {
            try files.createDirectory(at: stagedFile(id, manifest.version, file.path).deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        if isNew {
            // This file is last: without it, the staged folder is not valid.
            try JSONEncoder().encode(package).write(to: folder.appending(path: "package.json"), options: .atomic)
        }
        return manifest
    }

    private func check(_ manifest: PackageManifest, for id: String) throws(PackageError) {
        guard manifest.id == id else { throw .otherPackage }
        if let current = installed(id), current.manifest.version >= manifest.version { throw .notNewer }
        if let last = lastVersion(id), last > manifest.version { throw .notNewer }
    }

    func stagedPackage(_ id: String) -> SignedPackage? {
        names(stagingRoot.appending(path: id)).compactMap(Int.init).max().flatMap {
            try? JSONDecoder().decode(SignedPackage.self, from: Data(contentsOf: staged(id, $0).appending(path: "package.json")))
        }
    }

    func stagedManifests() -> [PackageManifest] {
        names(stagingRoot).compactMap { id in
            guard let manifest = try? stagedPackage(id)?.open(keys: trust.keys, app: trust.app), manifest.id == id else { return nil }
            return manifest
        }
    }

    /// False before the first unlock of the iPhone after a restart.
    var canReadStaging: Bool {
        names(stagingRoot).allSatisfy { id in
            names(stagingRoot.appending(path: id)).compactMap(Int.init).allSatisfy { version in
                let file = staged(id, version).appending(path: "package.json")
                return !files.fileExists(atPath: file.path) || (try? Data(contentsOf: file)) != nil
            }
        }
    }

    var hasStaging: Bool { !names(stagingRoot).isEmpty }

    func unreadableStaging() -> Set<String> {
        let ids = names(stagingRoot).filter { id in names(stagingRoot.appending(path: id)).contains { Int($0) != nil } }
        return Set(ids).subtracting(stagedManifests().map(\.id))
    }

    func missing(_ manifest: PackageManifest) -> [PackageManifest.File] {
        manifest.files.filter { size(stagedFile(manifest.id, manifest.version, $0.path)) != $0.size }
    }

    /// Moves a received file. The folder exists only while this version is staged.
    func receive(_ file: URL, id: String, version: Int, path: String) throws {
        let target = stagedFile(id, version, path)
        // The installation can check a complete file at this moment. A second copy must not replace it.
        if let present = size(target), present == size(file) { return }
        try? files.removeItem(at: target)
        try files.moveItem(at: file, to: target)
        try files.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: target.path)
    }

    func discard(_ id: String) throws {
        let folder = stagingRoot.appending(path: id)
        if files.fileExists(atPath: folder.path) { try files.removeItem(at: folder) }
    }

    func stop(_ id: String) -> Stop? {
        (try? Data(contentsOf: stopFile(id))).flatMap { try? JSONDecoder().decode(Stop.self, from: $0) }
    }

    func setStop(_ stop: Stop?, _ id: String) {
        // A lost note shows the transfer as paused. It cannot start or install anything.
        guard let stop else { try? files.removeItem(at: stopFile(id)); return }
        try? JSONEncoder().encode(stop).write(to: stopFile(id), options: .atomic)
    }

    func saveResume(_ data: Data, id: String, version: Int, path: String) {
        // Without this file, the transfer starts this file again.
        try? data.write(to: resumeFile(id, version, path), options: .atomic)
    }

    func hasResume(_ id: String, _ version: Int, _ path: String) -> Bool { size(resumeFile(id, version, path)) != nil }

    /// The incomplete file from an iPhone nearby. It stays for the next connection.
    func partialFile(_ id: String, _ version: Int, _ path: String) -> URL {
        stagingRoot.appending(path: "\(id)/nearby-\(version)-" + path.replacing("/", with: ":"))
    }

    /// Incomplete packages from an iPhone nearby or a folder, with the bytes that are here.
    func unfinished() -> [(manifest: PackageManifest, received: Int64)] {
        stagedManifests().compactMap { manifest in
            let partial = manifest.files.reduce(Int64(0)) { $0 + (size(partialFile(manifest.id, manifest.version, $1.path)) ?? 0) }
            let missing = missing(manifest)
            let received = manifest.size - missing.reduce(0) { $0 + $1.size } + partial
            return received > 0 ? (manifest, received) : nil
        }
    }

    /// The data works only once.
    func takeResume(id: String, version: Int, path: String) -> Data? {
        let url = resumeFile(id, version, path)
        defer { try? files.removeItem(at: url) }
        // URLSession raises an exception, which ends the app, if the data is not a property list with a dictionary.
        guard let data = try? Data(contentsOf: url),
              (try? PropertyListSerialization.propertyList(from: data, format: nil)) is [String: Any] else { return nil }
        return data
    }

    // MARK: Installation

    /// Checks all staged files, saves the withdrawals and activates the version. `docs/PACKAGES.md` numbers these steps.
    func install(_ id: String) throws {
        guard let package = stagedPackage(id) else { throw PackageError.storage }
        let manifest = try package.open(keys: trust.keys, app: trust.app)
        try check(manifest, for: id)
        var damaged = false
        for file in manifest.files {
            let url = stagedFile(id, manifest.version, file.path)
            // A read error is not damage. It stops the installation and keeps the file.
            guard try packageHash(url) == (file.size, file.sha256) else {
                try? files.removeItem(at: url)
                damaged = true
                continue
            }
            try synchronize(url)
        }
        if damaged { throw PackageError.damaged }
        try checkTiles(manifest)
        try synchronize(staged(id, manifest.version).appending(path: "package.json"))
        if manifest.type == .guides { try addWithdrawals(manifest) }
        try JSONEncoder().encode(package).write(to: versionsRoot.appending(path: id + ".json"), options: .atomic)
        try activate(manifest)
        // An unreadable version can have a higher number, for example after the removal of a key.
        let folder = installedRoot.appending(path: id)
        for version in names(folder).compactMap(Int.init) where version != manifest.version {
            try? files.removeItem(at: folder.appending(path: "\(version)"))
        }
        try? discard(id)
    }

    /// A signed version with tiles that the map refuses must not replace a version that works.
    private func checkTiles(_ manifest: PackageManifest) throws {
        let (path, tiles): (String, TileHeader.Tiles)
        switch manifest.type {
        case .map: (path, tiles) = (TileCheck.mapPath, .vector)
        case .images: (path, tiles) = (SavedImages.tilesPath, .webP)
        default: return
        }
        guard manifest.files.contains(where: { $0.path == path }) else { throw PackageError.invalid }
        _ = try TileCheck.open(stagedFile(manifest.id, manifest.version, path), tiles)
    }

    /// The rename must not reach the disk before the data.
    private func synchronize(_ url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        try handle.synchronize()
    }

    private func addWithdrawals(_ manifest: PackageManifest) throws {
        guard manifest.files.contains(where: { $0.path == "withdrawals.json" }) else { return }
        let data = try Data(contentsOf: stagedFile(manifest.id, manifest.version, "withdrawals.json"))
        guard let added = try? GuideWithdrawals.read(data) else { throw PackageError.invalid }
        // An unreadable saved list stops the installation. A new list without its entries would show withdrawn guides.
        let list = try JSONEncoder().encode(savedWithdrawals()?.adding(added) ?? added)
        for url in withdrawalLists { try list.write(to: url, options: [.atomic, .noFileProtection]) }
    }

    /// Nil if no signed update withdrew a guide. An error if a list exists but no copy is readable.
    func savedWithdrawals() throws -> GuideWithdrawals? {
        var list: GuideWithdrawals?
        var failure: (any Error)?
        for url in withdrawalLists {
            do {
                let copy = try GuideWithdrawals.read(Data(contentsOf: url))
                list = list?.adding(copy) ?? copy
            } catch CocoaError.fileReadNoSuchFile {
                continue
            } catch {
                failure = error
            }
        }
        if list == nil, let failure { throw failure }
        return list
    }

    private func activate(_ manifest: PackageManifest) throws {
        let folder = installedRoot.appending(path: manifest.id)
        let target = folder.appending(path: "\(manifest.version)")
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        // `check` found no usable package in this version, so only an unreadable one can be here.
        if files.fileExists(atPath: target.path) { try files.removeItem(at: target) }
        try files.moveItem(at: staged(manifest.id, manifest.version), to: target)
    }

    /// Deletes earlier versions and the remains of interrupted steps. It keeps everything that it cannot read.
    /// Call it only before the first transfer, because a new staged folder is empty for a moment.
    func cleanUp() {
        for (id, package) in installed().packages {
            for version in names(installedRoot.appending(path: id)).compactMap(Int.init) where version < package.manifest.version {
                try? files.removeItem(at: installedRoot.appending(path: "\(id)/\(version)"))
            }
        }
        for id in names(stagingRoot) where names(stagingRoot.appending(path: id)).compactMap(Int.init).allSatisfy({ version in
            !files.fileExists(atPath: staged(id, version).appending(path: "package.json").path)
        }) {
            try? files.removeItem(at: stagingRoot.appending(path: id))
        }
    }

    /// The system can free this space for a download that the user requested.
    var freeSpace: Int64 {
        // A new URL, because a URL keeps the values that it read before.
        (try? URL(filePath: root.path).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage) ?? 0
    }
}
