import Network
import SwiftUI

/// Offers the permitted books and the bulletins to all iPhones on the same network, from Start to Stop or to the background.
@Observable @MainActor
final class BookSharing {
    enum State: Equatable {
        case off, starting, on
        case failed(refused: Bool)
    }

    /// Why the app stopped the sharing without the user.
    enum Interruption: Equatable { case background, network, content }

    /// What shows that this iPhone is still in the same network.
    struct NetworkMark: Equatable, Sendable {
        var connected: Bool
        var gateways: Set<String>

        /// Many routers use the same link-local address, so it proves nothing if there is another one.
        var routable: Set<String> { gateways.filter { !$0.lowercased().hasPrefix("fe80") } }

        /// A second address of the same router can appear later.
        func isSame(as other: Self) -> Bool {
            let (mine, others) = routable.isEmpty || other.routable.isEmpty ? (gateways, other.gateways) : (routable, other.routable)
            return connected == other.connected && (mine.isEmpty || others.isEmpty || !mine.isDisjoint(with: others))
        }
    }

    static let shared = BookSharing()

    private(set) var state = State.off
    /// The random name on both screens. It does not identify this iPhone.
    private(set) var name = ""
    private(set) var list = PublicList(books: [], bulletins: [])
    private(set) var connections = 0
    /// The user must see that the sharing ended.
    var interruption: Interruption?
    @ObservationIgnored private var server: ShareServer?
    @ObservationIgnored private var background: Task<Void, Never>?
    @ObservationIgnored private var events: AsyncStream<ShareServer.Event>.Continuation?
    @ObservationIgnored private var monitor: NWPathMonitor?
    @ObservationIgnored private var network: NetworkMark?

    var isOn: Bool { state == .on || state == .starting }

    init() {
        background = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification).map({ _ in () }) {
                self?.interrupt(.background)
            }
        }
    }

    func start(books: [InstalledPackage] = PackageStore.shared.shareable, bulletins: [BulletinStore.Item] = BulletinStore.shared.items, routes: [ShareRoute] = [.books]) {
        guard !isOn, let (source, list) = try? ShareSource.open(books: books, bulletins: bulletins), !list.books.isEmpty || !list.bulletins.isEmpty else { return }
        interruption = nil
        self.list = list
        // No characters that look like others.
        name = String((0 ..< 5).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement() ?? "A" })
        state = .starting
        KeepAwake.set(true, for: self)
        let (events, report) = AsyncStream.makeStream(of: ShareServer.Event.self)
        let server = ShareServer(source: source, access: .everyone) { report.yield($0) }
        self.server = server
        self.events = report
        watchNetwork()
        Task { [name] in await server.start(routes, name: name) }
        Task { [weak self, weak server] in
            for await event in events {
                guard let self, let server, self.server === server else { return }
                self.handle(event)
            }
        }
    }

    private func handle(_ event: ShareServer.Event) {
        switch event {
        case .ready: state = .on
        // The listener can report a lost network before the path does.
        case .failed where state == .on: interrupt(.network)
        case let .failed(refused):
            stop()
            state = .failed(refused: refused)
        case let .connections(count): connections = count
        case .sent: break
        case .unreadable: interrupt(.content)
        }
    }

    /// The user chose the people of this network, not of the next one.
    private func watchNetwork() {
        let monitor = NWPathMonitor(requiredInterfaceType: .wifi)
        monitor.pathUpdateHandler = { [weak self] path in
            let mark = NetworkMark(connected: path.status == .satisfied, gateways: Set(path.gateways.map { "\($0)" }))
            MainActor.assumeIsolated { self?.update(mark) }
        }
        monitor.start(queue: .main)
        self.monitor = monitor
    }

    func update(_ mark: NetworkMark) {
        guard isOn else { return }
        if let network, !network.isSame(as: mark) { return interrupt(.network) }
        if network?.routable.isEmpty != false { network = mark }
    }

    /// Stops if an offered item changed or is gone. A new item does not change the offer.
    func check(books: [InstalledPackage], bulletins: [BulletinStore.Item]) {
        guard isOn, let now = try? ShareSource.open(books: books, bulletins: bulletins).list else { return }
        if !list.books.allSatisfy(now.books.contains) || !list.bulletins.allSatisfy({ item in bulletins.contains { $0.id == item.id && $0.bulletin.version == item.version } }) {
            interrupt(.content)
        }
    }

    func stop() {
        let server = server
        self.server = nil
        Task { await server?.stop() }
        events?.finish()
        monitor?.cancel()
        (events, monitor, network) = (nil, nil, nil)
        state = .off
        connections = 0
        list = PublicList(books: [], bulletins: [])
        KeepAwake.set(false, for: self)
    }

    func interrupt(_ reason: Interruption) {
        guard isOn else { return }
        stop()
        interruption = reason
    }
}

/// Gets books and bulletins from one iPhone nearby.
@Observable @MainActor
final class BookReceiver {
    struct Offer: Identifiable, Equatable {
        enum State: Equatable { case ready, waiting, receiving(Int64), installed, failed(String) }
        let package: SignedPackage
        let manifest: PackageManifest
        var state: State
        var id: String { manifest.id }
    }

    enum Problem: Equatable { case refusedAccess, noNetwork }

    private(set) var hosts: [ShareHost] = []
    private(set) var host: ShareHost?
    private(set) var loading = false
    private(set) var offers: [Offer] = []
    private(set) var bulletins: [Data] = []
    /// Entries without a correct signature, without the permission or for a later app.
    private(set) var refused = 0
    private(set) var problem: Problem?
    /// The selected iPhone did not answer. Only another selection changes this.
    private(set) var unreachable = false
    private(set) var searching = false
    @ObservationIgnored private let packages: PackageStore
    @ObservationIgnored private let news: BulletinStore
    @ObservationIgnored private let search = ShareSearch()
    @ObservationIgnored private var client: ShareClient?
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var retry: Duration

    init(packages: PackageStore = .shared, news: BulletinStore = .shared, retry: Duration = .seconds(2)) {
        self.packages = packages
        self.news = news
        self.retry = retry
    }

    func start() {
        guard !searching else { return }
        searching = true
        problem = nil
        search.start([.books]) { [weak self] in self?.hosts = $0.filter { $0.name != BookSharing.shared.name || !BookSharing.shared.isOn } } onProblem: { [weak self] in
            self?.problem = $0.map { $0 ? .refusedAccess : .noNetwork }
        }
    }

    func stop() {
        search.stop()
        work?.cancel()
        client?.close()
        (client, work, host, hosts, searching, loading) = (nil, nil, nil, [], false, false)
        (offers, bulletins, refused, unreachable) = ([], [], 0, false)
        KeepAwake.set(false, for: self)
    }

    /// Reads the list of the selected iPhone and checks each signature.
    func open(_ host: ShareHost) {
        work?.cancel()
        client?.close()
        self.host = host
        (offers, bulletins, refused, unreachable, loading) = ([], [], 0, false, true)
        work = Task {
            do { try await load(host) } catch { if !Task.isCancelled { unreachable = true } }
            if self.host == host { loading = false }
        }
    }

    private func load(_ host: ShareHost) async throws {
        let client = try await connect(host)
        let list = try await client.list(PublicList.self)
        guard list.valid else { throw ShareError.damaged }
        for entry in list.books {
            let data = try await client.data("book." + entry.id, PublicList.description, size: entry.size)
            guard !Task.isCancelled else { return }
            guard let package = try? JSONDecoder().decode(SignedPackage.self, from: data), let manifest = try? package.open(keys: packages.trust.keys, app: packages.trust.app),
                  manifest.id == entry.id, manifest.canBeShared else {
                refused += 1
                continue
            }
            let known = packages.installed[manifest.id]?.manifest.version ?? 0
            offers.append(Offer(package: package, manifest: manifest, state: known >= manifest.version ? .installed : .ready))
        }
        for entry in list.bulletins {
            let data = try await client.data(PublicList.bulletinItem, entry.id, size: entry.size)
            guard !Task.isCancelled else { return }
            do { if try news.check(data).id == entry.id { bulletins.append(data) } } catch PackageError.notNewer {} catch { refused += 1 }
        }
    }

    private func connect(_ host: ShareHost) async throws -> ShareClient {
        client?.close()
        let next = try await ShareClient.connect(host, .everyone)
        guard self.host == host, !Task.isCancelled else {
            next.close()
            throw CancellationError()
        }
        client = next
        return next
    }

    func saveBulletins() {
        bulletins.forEach { try? news.add($0) }
        bulletins = []
    }

    private func set(_ id: String, _ state: Offer.State) {
        guard let index = offers.firstIndex(where: { $0.id == id }) else { return }
        offers[index].state = state
    }

    /// The books of one iPhone arrive one after the other. A broken connection starts again from the last byte.
    func get(_ id: String, app: AppLocale) {
        guard let host, let offer = offers.first(where: { $0.id == id }), offer.state != .waiting else { return }
        if case .receiving = offer.state { return }
        set(id, .waiting)
        let earlier = work
        KeepAwake.set(true, for: self)
        work = Task {
            await withTaskCancellationHandler { await earlier?.value } onCancel: { earlier?.cancel() }
            guard !Task.isCancelled, self.host == host else { return }
            do {
                try await receive(offer, from: host)
                set(id, .installed)
            } catch {
                if !Task.isCancelled { set(id, .failed(error.shareText(app))) }
            }
            if !offers.contains(where: { $0.state == .waiting }) { KeepAwake.set(false, for: self) }
        }
    }

    private func receive(_ offer: Offer, from host: ShareHost) async throws {
        var left = 5
        while true {
            do {
                let client = if let client, left == 5 { client } else { try await connect(host) }
                let manifest = offer.manifest
                try await packages.add(offer.package) { [weak self] file, target in
                    let before = manifest.files.prefix { $0.path != file.path }.reduce(0) { $0 + $1.size }
                    try await client.fetch("book." + manifest.id, "Files/" + file.path, size: file.size, to: target, protection: .completeUntilFirstUserAuthentication) { bytes in
                        Task { @MainActor in self?.progress(manifest.id, before + bytes) }
                    }
                }
                return
            } catch ShareError.interrupted {
                left -= 1
                guard left > 0 else { throw ShareError.interrupted }
                try await Task.sleep(for: retry)
            }
        }
    }

    private func progress(_ id: String, _ bytes: Int64) {
        guard let state = offers.first(where: { $0.id == id })?.state else { return }
        switch state {
        case .waiting, .receiving: set(id, .receiving(bytes))
        default: break
        }
    }
}

extension Error {
    func shareText(_ app: AppLocale) -> String {
        switch self as? ShareError {
        case .interrupted: return app.text("The connection ended. The received part stays. Try again to continue.", table: "Sharing")
        case .refused: return app.text("The other iPhone does not offer this now.", table: "Sharing")
        case .damaged: return app.text("The data is damaged. Get it again.", table: "Sharing")
        case .noSpace: return app.text("There is not enough free space.", table: "Packages")
        case .notPermitted: return app.text("The signed description does not permit a copy.", table: "Sharing")
        case .storage: return app.text("The data was not saved. Check the free space.", table: "Sharing")
        case .noNetwork: return app.text("The local network is not available.", table: "Sharing")
        case .unreadable: return app.text("The file is empty or not readable. Check the drive and select the file again.", table: "Sharing")
        case .changed: return app.text("The other iPhone now offers another file. The received part stays.", table: "Sharing")
        case nil: break
        }
        switch self as? PackageError {
        case .untrusted: return app.text("No trusted key signed this.", table: "Sharing")
        case .noSpace: return app.text("There is not enough free space.", table: "Packages")
        case .notNewer: return app.text("This iPhone already has this version or a newer one.", table: "Sharing")
        case .needsNewerApp: return app.text("This needs a newer version of the app.", table: "Sharing")
        case .storage: return app.text("The data was not saved. Check the free space.", table: "Sharing")
        case .invalid, .otherPackage, .damaged, .offline, .server: return app.text("The data is damaged. Get it again.", table: "Sharing")
        case nil: return app.text("The data was not saved. Check the free space.", table: "Sharing")
        }
    }
}
