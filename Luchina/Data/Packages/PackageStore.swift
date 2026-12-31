import Foundation

/// Installs and updates public packages. `docs/PACKAGES.md` describes the steps and the recovery.
@Observable @MainActor
final class PackageStore {
    enum State: Equatable {
        case downloading, paused, checking
        case failed(PackageError)
    }

    struct Transfer: Equatable {
        let manifest: PackageManifest
        var state: State
        var received: [String: Int64]

        var total: Int64 { received.values.reduce(0, +) }
    }

    struct Unfinished: Identifiable, Equatable {
        let manifest: PackageManifest
        let received: Int64
        var id: String { manifest.id }
    }

    enum Check: Equatable {
        case none, running, done
        case failed(PackageError)
    }

    static let shared = PackageStore()
    static let reserve: Int64 = 200_000_000
    /// The first session never uses mobile data. The second one can.
    nonisolated static let sessions = ["packages.wifi", "packages.any"].map { (Bundle.main.bundleIdentifier ?? "Luchina") + "." + $0 }
    private static let cellularKey = "packagesCellular"

    private(set) var installed: [String: InstalledPackage] = [:]
    /// Packages on this iPhone that the app cannot use, for example after the removal of a key.
    private(set) var unreadable: Set<String> = []
    private(set) var transfers: [String: Transfer] = [:]
    /// Books that an iPhone nearby did not send completely. They use space until the user continues or removes them.
    private(set) var unfinished: [Unfinished] = []
    private(set) var offers: [String: PackageManifest] = [:]
    /// Entries of the last catalog that the app does not offer.
    private(set) var refused = 0
    private(set) var needNewerApp = 0
    private(set) var check = Check.none
    private(set) var cellular: Bool
    /// Changes when the guides can have changed. A view reads it to update its list.
    private(set) var guideRevision = 0

    let trust: PackageTrust
    @ObservationIgnored private let folder: PackageFolder
    @ObservationIgnored private let settings: UserDefaults
    @ObservationIgnored private let space: @Sendable () -> Int64
    @ObservationIgnored private var sessions: [URLSession] = []
    /// The highest version that was installed, also after a removal.
    @ObservationIgnored private var last: [String: Int] = [:]
    @ObservationIgnored private var catalog: [String: SignedPackage] = [:]
    @ObservationIgnored private var work: [String: Task<Void, Never>] = [:]
    /// Files that continue from saved data. The data can be unusable, so one new attempt is permitted.
    @ObservationIgnored private var resumed: Set<String> = []
    /// Requests that make sure that the server answers before a file continues. The user does not wait for them to pause or cancel.
    @ObservationIgnored private var checks: [String: Task<PackageError?, Never>] = [:]
    @ObservationIgnored private var delivered: Set<String> = []
    @ObservationIgnored private var connected = false
    @ObservationIgnored private var receiving: String?
    @ObservationIgnored private var listener: Task<Void, Never>?

    init(folder: PackageFolder = .main, settings: UserDefaults = .standard, space: (@Sendable () -> Int64)? = nil,
         configuration: (String) -> URLSessionConfiguration = { .background(withIdentifier: $0) }) {
        self.folder = folder
        self.settings = settings
        self.space = space ?? { folder.freeSpace }
        trust = folder.trust
        cellular = settings.bool(forKey: Self.cellularKey)
        // A failure here shows again as a storage error when the user starts a download.
        try? folder.prepare()
        folder.cleanUp()
        refresh()
        guard trust.canDownload else {
            // An earlier version of the app can have left transfers.
            if folder.hasStaging { Self.sessions.forEach { URLSession(configuration: configuration($0)).invalidateAndCancel() } }
            return
        }
        let (events, report) = AsyncStream.makeStream(of: PackageTransfers.Event.self)
        let receiver = PackageTransfers(folder: folder, report: report)
        sessions = Self.sessions.enumerated().map { index, id in
            let setup = Self.limit(configuration(folder.root.lastPathComponent == "Packages" ? id : id + "." + folder.root.lastPathComponent), cellular: index == 1)
            setup.isDiscretionary = false
            setup.sessionSendsLaunchEvents = true
            return URLSession(configuration: setup, delegate: receiver, delegateQueue: nil)
        }
        listener = Task { [weak self] in
            await self?.reconnect()
            for await event in events { self?.handle(event) }
        }
    }

    /// Stops the use of the sessions. The transfers of a background session continue.
    func disconnect() {
        listener?.cancel()
        sessions.forEach { $0.finishTasksAndInvalidate() }
    }

    private static func limit(_ setup: URLSessionConfiguration, cellular: Bool) -> URLSessionConfiguration {
        setup.allowsCellularAccess = cellular
        setup.allowsExpensiveNetworkAccess = cellular
        setup.allowsConstrainedNetworkAccess = cellular
        setup.httpShouldSetCookies = false
        setup.urlCache = nil
        setup.requestCachePolicy = .reloadIgnoringLocalCacheData
        return setup
    }

    var freeSpace: Int64 { space() }

    /// Whether each session can use mobile data or another expensive network.
    var connectionLimits: [Bool] {
        sessions.map { $0.configuration.allowsCellularAccess || $0.configuration.allowsExpensiveNetworkAccess || $0.configuration.allowsConstrainedNetworkAccess }
    }

    // MARK: Catalog

    func checkForPackages() async {
        guard let server = trust.server, trust.canDownload, check != .running else { return }
        check = .running
        do {
            let found = try await Self.catalog(server, cellular: cellular)
            catalog = [:]
            offers = [:]
            (refused, needNewerApp) = (0, 0)
            for (id, package) in found.packages {
                do throws(PackageError) {
                    let manifest = try package.open(keys: trust.keys, app: trust.app)
                    guard manifest.id == id else { throw .otherPackage }
                    catalog[id] = package
                    offers[id] = manifest
                } catch .needsNewerApp {
                    needNewerApp += 1
                } catch {
                    refused += 1
                }
            }
            last = offers.keys.reduce(into: [:]) { $0[$1] = folder.lastVersion($1) }
            check = .done
        } catch {
            check = .failed(error)
        }
    }

    private nonisolated static func catalog(_ server: URL, cellular: Bool) async throws(PackageError) -> PackageCatalog {
        let setup = await limit(.ephemeral, cellular: cellular)
        setup.timeoutIntervalForRequest = 20
        let session = URLSession(configuration: setup)
        defer { session.invalidateAndCancel() }
        var data = Data()
        do {
            let (bytes, response) = try await session.bytes(from: server.appending(path: "catalog.json"))
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw PackageError.server }
            for try await byte in bytes {
                data.append(byte)
                if data.count > PackageCatalog.sizeLimit { throw PackageError.invalid }
            }
        } catch {
            throw error as? PackageError ?? PackageError(transfer: error)
        }
        guard let catalog = try? JSONDecoder().decode(PackageCatalog.self, from: data) else { throw .invalid }
        guard catalog.format == 1 else { throw .needsNewerApp }
        return catalog
    }

    /// Packages that are new or have a higher version than the installed one. An older version than a removed one is not available.
    var available: [PackageManifest] {
        offers.values.filter { $0.version >= last[$0.id] ?? 0 && $0.version > installed[$0.id]?.manifest.version ?? 0 && $0.version > transfers[$0.id]?.manifest.version ?? 0 }
    }

    // MARK: Actions

    /// Starts a new download or continues a stopped one. The calls for one package run in order.
    @discardableResult func start(_ id: String) -> Task<Void, Never> { enqueue(id) { await $0.begin(id) } }

    @discardableResult func pause(_ id: String) -> Task<Void, Never> {
        checks[id]?.cancel()
        return enqueue(id) { await $0.stop(id, nil) }
    }

    /// Low power mode stops the downloads. The user can continue each one.
    func pauseAll() {
        for (id, transfer) in transfers where transfer.state == .downloading { pause(id) }
    }

    /// Deletes the received files. The installed version stays.
    @discardableResult func cancel(_ id: String) -> Task<Void, Never> {
        checks[id]?.cancel()
        return enqueue(id) { store in
            await store.halt(id)
            store.transfers[id] = nil
            try? store.folder.discard(id)
            store.refresh()
        }
    }

    @discardableResult func remove(_ id: String) -> Task<Void, Never> {
        checks[id]?.cancel()
        return enqueue(id) { store in
            await store.halt(id)
            store.transfers[id] = nil
            try? store.folder.discard(id)
            try? store.folder.remove(id)
            store.refresh()
        }
    }

    /// Removes the unreadable files only. An installed version that works stays.
    @discardableResult func removeUnreadable(_ id: String) -> Task<Void, Never> { installed[id] == nil ? remove(id) : cancel(id) }

    /// Moves active downloads to the session with the new permission.
    func setCellular(_ allowed: Bool) {
        guard allowed != cellular else { return }
        cellular = allowed
        settings.set(allowed, forKey: Self.cellularKey)
        for id in transfers.filter({ $0.value.state == .downloading }).keys {
            checks[id]?.cancel()
            enqueue(id) { store in
                guard store.transfers[id]?.state == .downloading else { return }
                await store.halt(id)
                await store.begin(id)
            }
        }
    }

    /// Installs a package whose files come from an iPhone nearby or from a folder. The checks are the same as for a download.
    /// `fetch` writes the complete file and can continue an incomplete one. A failure keeps the received files.
    func add(_ package: SignedPackage, fetch: @escaping @Sendable (PackageManifest.File, URL) async throws -> Void) async throws {
        let manifest = try package.open(keys: trust.keys, app: trust.app)
        guard manifest.canBeShared else { throw ShareError.notPermitted }
        let id = manifest.id
        let (results, report) = AsyncStream.makeStream(of: Result<Void, any Error>.self)
        enqueue(id) { store in
            do {
                store.receiving = id
                try await store.receive(package, fetch)
                report.yield(.success(()))
            } catch { report.yield(.failure(error)) }
            store.receiving = nil
            store.refresh()
            report.finish()
        }
        for await result in results { return try result.get() }
        throw CancellationError()
    }

    private func receive(_ package: SignedPackage, _ fetch: @Sendable (PackageManifest.File, URL) async throws -> Void) async throws {
        let folder = folder
        try folder.prepare()
        let id = try package.open(keys: trust.keys, app: trust.app).id
        guard transfers[id]?.state != .checking else { throw PackageError.storage }
        // An older offer must not delete the files of a newer version.
        if let staged = try? folder.stagedPackage(id)?.open(keys: trust.keys, app: trust.app), let offered = try? package.open(keys: trust.keys, app: trust.app),
           staged.version > offered.version { throw PackageError.notNewer }
        await halt(id)
        let manifest = try folder.stage(package, for: id)
        // The user can continue with a download if there is a server.
        folder.setStop(.init(error: nil, received: 0), id)
        if transfers[id] != nil { transfers[id] = Transfer(manifest: manifest, state: .paused, received: [:]) }
        let missing = folder.missing(manifest)
        guard freeSpace >= missing.reduce(0, { $0 + $1.size }) + Self.reserve else { throw PackageError.noSpace }
        for file in missing {
            let partial = folder.partialFile(id, manifest.version, file.path)
            try await fetch(file, partial)
            try folder.receive(partial, id: id, version: manifest.version, path: file.path)
        }
        try await Task.detached(priority: .userInitiated) { try folder.install(id) }.value
        transfers[id] = nil
    }

    /// The books that the user can give to another person.
    var shareable: [InstalledPackage] { installed.values.filter(\.manifest.canBeShared) }

    /// Reads the installed packages again.
    func refresh() {
        let found = folder.installed()
        if installed.filter({ $0.value.manifest.type == .guides }) != found.packages.filter({ $0.value.manifest.type == .guides }) { reloadGuides() }
        installed = found.packages
        unreadable = found.unreadable.union(folder.unreadableStaging())
        unfinished = folder.unfinished().filter { receiving != $0.manifest.id && transfers[$0.manifest.id] == nil }.map { Unfinished(manifest: $0.manifest, received: $0.received) }
        #if DEBUG && targetEnvironment(simulator)
        if settings.bool(forKey: "simulateUnfinishedBook"), let manifest = try? PackageManifest.read(Data(#"{"format":1,"id":"book.synthetic","type":"book","version":1,"minimumApp":"0.1.0","name":{"en":"Synthetic book with a long title","ru":"Учебная книга с длинным названием"},"published":"2026-12-26","license":"CC0-1.0","attribution":"Synthetic data","source":"https://example.com/","size":5000000000,"files":[{"path":"book.zim","size":5000000000,"sha256":"0000000000000000000000000000000000000000000000000000000000000000"}]}"#.utf8), app: trust.app) {
            unfinished = [Unfinished(manifest: manifest, received: 2_500_000_000)]
        }
        #endif
        if !connected, !sessions.isEmpty { Task { await reconnect() } }
    }

    private func reloadGuides() {
        GuideLibrary.reload()
        guideRevision += 1
    }

    @discardableResult
    private func enqueue(_ id: String, _ action: @escaping @MainActor (PackageStore) async -> Void) -> Task<Void, Never> {
        let earlier = work[id]
        let task = Task {
            await earlier?.value
            await action(self)
        }
        work[id] = task
        return task
    }

    // MARK: Transfers

    private func begin(_ id: String) async {
        guard trust.canDownload else { return }
        // A second tap can run after the installation.
        if transfers[id] == nil, let offer = offers[id], installed[id]?.manifest == offer { return }
        // A later start replaces the running tasks. Without this, two tasks would write one file.
        await halt(id)
        let staged = folder.stagedPackage(id)
        let stagedVersion = transfers[id]?.manifest.version ?? 0
        guard let package = catalog[id].flatMap({ (offers[id]?.version ?? 0) >= stagedVersion ? $0 : nil }) ?? staged else { return }
        let earlier = package == staged ? transfers[id]?.received ?? [:] : [:]
        let manifest: PackageManifest
        do {
            manifest = try folder.stage(package, for: id)
        } catch {
            if let known = offers[id] ?? transfers[id]?.manifest { transfers[id] = Transfer(manifest: known, state: .failed(reason(error)), received: [:]) }
            return
        }
        let missing = folder.missing(manifest)
        transfers[id] = Transfer(manifest: manifest, state: .downloading, received: earlier.merging(complete(manifest, missing)) { $1 })
        if missing.isEmpty {
            folder.setStop(nil, id)
            return await install(id)
        }
        let needed = transfers.values.filter { $0.state == .downloading }.reduce(0) { $0 + max(0, $1.manifest.size - $1.total) }
        guard freeSpace >= needed + Self.reserve else { return await stop(id, .noSpace) }
        if let file = missing.first(where: { folder.hasResume(id, manifest.version, $0.path) }), let url = address(manifest, file) {
            // The data for a continuation works only once. If the server then does not answer, iOS deletes the received part.
            let cellular = cellular
            let check = Task { await Self.answer(url, file, cellular: cellular) }
            checks[id] = check
            let error = await check.value
            checks[id] = nil
            // Only an action that then stops or starts the download again cancels the check.
            if check.isCancelled { return }
            if let error { return await stop(id, error) }
        }
        folder.setStop(nil, id)
        missing.forEach { launch(manifest, $0) }
    }

    /// Asks for the last byte of the file. The result is nil if the server sends it.
    private nonisolated static func answer(_ url: URL, _ file: PackageManifest.File, cellular: Bool) async -> PackageError? {
        let setup = await limit(.ephemeral, cellular: cellular)
        setup.timeoutIntervalForRequest = 20
        let session = URLSession(configuration: setup)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: url)
        request.setValue("bytes=\(file.size - 1)-", forHTTPHeaderField: "Range")
        do {
            // This does not read the body, because a server without ranges sends the full file.
            let (_, response) = try await session.bytes(for: request)
            return [200, 206].contains((response as? HTTPURLResponse)?.statusCode) ? nil : .server
        } catch {
            return PackageError(transfer: error)
        }
    }

    private func address(_ manifest: PackageManifest, _ file: PackageManifest.File) -> URL? {
        trust.server?.appending(path: "\(manifest.id)/\(manifest.version)/\(file.path)")
    }

    private func complete(_ manifest: PackageManifest, _ missing: [PackageManifest.File]) -> [String: Int64] {
        let open = Set(missing.map(\.path))
        return manifest.files.reduce(into: [:]) { if !open.contains($1.path) { $0[$1.path] = $1.size } }
    }

    private func launch(_ manifest: PackageManifest, _ file: PackageManifest.File) {
        guard let url = address(manifest, file) else { return }
        let session = sessions[cellular ? 1 : 0]
        let task: URLSessionDownloadTask
        if let data = folder.takeResume(id: manifest.id, version: manifest.version, path: file.path) {
            resumed.insert(manifest.id + "/" + file.path)
            task = session.downloadTask(withResumeData: data)
        } else {
            task = session.downloadTask(with: url)
        }
        task.taskDescription = PackageTask(manifest, file).description
        task.countOfBytesClientExpectsToReceive = file.size
        task.resume()
    }

    func tasks() async -> [URLSessionTask] {
        var all: [URLSessionTask] = []
        for session in sessions { all += await session.allTasks }
        return all
    }

    /// Stops the tasks and keeps the received parts.
    private func halt(_ id: String) async {
        // First, so an event that arrives now cannot start one of these files again.
        resumed = resumed.filter { !$0.hasPrefix(id + "/") }
        for task in await tasks() {
            guard let file = PackageTask(task), file.id == id else { continue }
            if let data = await (task as? URLSessionDownloadTask)?.cancelByProducingResumeData() {
                folder.saveResume(data, id: id, version: file.version, path: file.path)
            }
        }
        // Without this data, the received part of the file is lost.
        guard var transfer = transfers[id] else { return }
        for file in folder.missing(transfer.manifest) where !folder.hasResume(id, transfer.manifest.version, file.path) {
            transfer.received[file.path] = nil
        }
        transfers[id] = transfer
    }

    private func stop(_ id: String, _ error: PackageError?) async {
        guard let transfer = transfers[id], transfer.state != .checking || error != nil else { return }
        transfers[id]?.state = error.map(State.failed) ?? .paused
        // Before the first `await`, so a late event cannot start or install anything.
        folder.setStop(.init(error: error, received: transfer.total), id)
        await halt(id)
        folder.setStop(.init(error: error, received: transfers[id]?.total ?? 0), id)
    }

    private func install(_ id: String) async {
        guard let manifest = transfers[id]?.manifest else { return }
        transfers[id]?.state = .checking
        await halt(id)
        let folder = folder
        let result = await Task.detached(priority: .userInitiated) { Result { try folder.install(id) } }.value
        // The withdrawals can be in effect even if a later step failed.
        if manifest.type == .guides { reloadGuides() }
        switch result {
        case .success:
            transfers[id] = nil
            refresh()
        case let .failure(error):
            transfers[id]?.received = complete(manifest, folder.missing(manifest))
            await stop(id, reason(error))
        }
    }

    private func reason(_ error: any Error) -> PackageError {
        if let error = error as? PackageError, error != .storage { return error }
        return freeSpace < Self.reserve ? .noSpace : .storage
    }

    private func handle(_ event: PackageTransfers.Event) {
        switch event {
        case let .delivered(id):
            delivered.insert(id)
        case let .progress(file, bytes):
            guard isCurrent(file), transfers[file.id]?.state == .downloading else { return }
            transfers[file.id]?.received[file.path] = bytes
        case let .finished(file):
            guard isCurrent(file), let manifest = transfers[file.id]?.manifest else { return }
            transfers[file.id]?.received[file.path] = file.size
            guard transfers[file.id]?.total == manifest.size, folder.stop(file.id) == nil, folder.missing(manifest).isEmpty else { return }
            enqueue(file.id) { store in
                guard store.isCurrent(file), store.folder.stop(file.id) == nil, store.transfers[file.id]?.state != .checking else { return }
                await store.install(file.id)
            }
        case let .failed(file, error):
            guard isCurrent(file), folder.stop(file.id) == nil, let manifest = transfers[file.id]?.manifest else { return }
            if resumed.remove(file.id + "/" + file.path) != nil, let error, [.server, .storage, .damaged].contains(error),
               let entry = manifest.files.first(where: { $0.path == file.path }) {
                _ = folder.takeResume(id: file.id, version: file.version, path: file.path)
                launch(manifest, entry)
                return
            }
            let reason = error.map(reason)
            enqueue(file.id) { store in
                guard store.isCurrent(file), store.folder.stop(file.id) == nil else { return }
                await store.stop(file.id, reason)
            }
        }
    }

    private func isCurrent(_ file: PackageTask) -> Bool { transfers[file.id]?.manifest.version == file.version }

    /// Finds the state after a start of the app. The system can have continued or stopped each transfer.
    private func reconnect() async {
        // Before the first unlock, the app cannot read what to continue. `refresh` tries again.
        guard !connected, folder.canReadStaging else { return }
        connected = true
        let staged = Dictionary(uniqueKeysWithValues: folder.stagedManifests().map { ($0.id, $0) })
        var running: [String: [String: Int64]] = [:]
        var wrongSession: Set<String> = []
        for (index, session) in sessions.enumerated() {
            for task in await session.allTasks {
                guard let file = PackageTask(task), staged[file.id]?.version == file.version else { task.cancel(); continue }
                running[file.id, default: [:]][file.path] = task.countOfBytesReceived
                if index != (cellular ? 1 : 0) { wrongSession.insert(file.id) }
            }
        }
        for (id, manifest) in staged where transfers[id] == nil {
            let missing = folder.missing(manifest)
            var transfer = Transfer(manifest: manifest, state: .paused, received: complete(manifest, missing))
            if let stop = folder.stop(id) {
                if let error = stop.error { transfer.state = .failed(error) }
                // The parts of incomplete files have no separate record.
                if let first = missing.first { transfer.received[first.path] = max(0, stop.received - transfer.total) }
                // The app ended before it stopped all tasks.
                if running[id] != nil { enqueue(id) { await $0.halt(id) } }
            } else if let parts = running[id] {
                transfer.state = .downloading
                transfer.received.merge(parts) { $1 }
                // The app ended while it started the files or moved them to the other session.
                if wrongSession.contains(id) || missing.contains(where: { parts[$0.path] == nil }) { enqueue(id) { await $0.begin(id) } }
            }
            transfers[id] = transfer
            if missing.isEmpty, folder.stop(id) == nil { enqueue(id) { await $0.install(id) } }
        }
    }

    /// The system can suspend the app when this function returns.
    nonisolated func finishBackgroundWork(_ session: String) async {
        guard await !sessions.isEmpty else { return }
        while await !takeDelivered(session), !Task.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
        for task in await work.values { await task.value }
    }

    private func takeDelivered(_ session: String) -> Bool { delivered.remove(session) != nil }
}
