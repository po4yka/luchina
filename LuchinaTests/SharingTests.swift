import CryptoKit
import Foundation
@testable import Luchina
import Network
import Synchronization
import Testing
import WiFiAware

private func bytes(_ count: Int, _ seed: UInt8 = 1) -> Data { Data((0 ..< count).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ $0 >> 8) &+ seed }) }
private let testKeys = [Data(base64Encoded: TestPackage.publicKey) ?? Data()]

private func temporary() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

private func book(_ id: String = "book.test", version: Int = 1, _ changes: [String: any Sendable] = ["redistribution": true]) -> TestPackage {
    TestPackage(id: id, version: version, type: "book", files: ["book.zim": bytes(700_000), "extra/a.bin": bytes(300)], changes: changes)
}

/// One iPhone with its own package folder.
@MainActor private final class Phone {
    let root: URL
    let folder: PackageFolder
    let store: PackageStore

    init() throws {
        root = try temporary()
        folder = PackageFolder(root: root.appending(path: "Packages"), trust: PackageTrust(keys: [TestPackage.publicKey], server: nil, app: "1.0.0"))
        store = PackageStore(folder: folder, settings: UserDefaults(suiteName: UUID().uuidString) ?? .standard, space: { 1_000_000_000 })
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func signed(_ package: TestPackage, _ key: Curve25519.Signing.PrivateKey = TestPackage.key) throws -> SignedPackage {
        try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed(key)))
    }

    func install(_ package: TestPackage) async throws {
        try await store.add(signed(package)) { file, target in try package.files[file.path]?.write(to: target) }
    }

    func content(_ id: String, _ path: String) throws -> Data { try Data(contentsOf: #require(store.installed[id]?.url(path))) }
}

/// A server without a search. A test connects to its port.
private func serve(_ source: ShareSource, _ access: ShareAccess = .everyone, idle: Duration = .seconds(10)) async throws -> (server: ShareServer, port: NWEndpoint.Port) {
    let server = ShareServer(source: source, access: access, idle: idle) { _ in }
    await server.start([.books], name: UUID().uuidString)
    let end = ContinuousClock.now + .seconds(10)
    while ContinuousClock.now < end {
        if let port = await server.port, port.rawValue != 0 { return (server, port) }
        try await Task.sleep(for: .milliseconds(20))
    }
    throw ShareError.noNetwork
}

@MainActor private func wait(_ done: @MainActor () -> Bool) async throws {
    let end = ContinuousClock.now + .seconds(10)
    while !done() {
        guard ContinuousClock.now < end else { throw ShareError.interrupted }
        try await Task.sleep(for: .milliseconds(10))
    }
}

private func connection(_ port: NWEndpoint.Port) -> NWConnection { NWConnection(host: "127.0.0.1", port: port, using: .tcp) }
private func client(_ port: NWEndpoint.Port, _ access: ShareAccess = .everyone) async throws -> ShareClient { try await .connect(connection(port), access, patience: .seconds(5)) }

@Suite struct ShareRuleTests {
    /// It stays correct after `LUCHINA_WIFI_AWARE` changes. A simulator never supports Wi-Fi Aware.
    @Test func `Wi-Fi Aware is off without its services or its hardware`() {
        let declared = Bundle.main.object(forInfoDictionaryKey: "WiFiAwareServices") != nil
        let hardware = WACapabilities.supportedFeatures.contains(.wifiAware)
        #expect(ShareRoute.supportsAware == (declared && hardware))
        #expect(ShareRoute.forFiles == (declared && hardware ? [.files, .aware] : [.files]))
        #if targetEnvironment(simulator)
        #expect(!hardware)
        #endif
    }

    @Test func `the source gives only its own files and complete ranges`() throws {
        let source = try ShareSource(list: ["a"], files: ["book.a": ["Files/book.zim": .init(url: URL(filePath: "/none"), size: 100)]])
        #expect(source.file("book.a", "Files/book.zim", from: 0, count: 100) != nil)
        #expect(source.file("book.a", "Files/book.zim", from: 99, count: 1) != nil)
        for path in ["../Plan.store", "Files/../Files/book.zim", "/Files/book.zim", "files/book.zim", "Files//book.zim", "Files/book.zim/", "Files/book.zim\0", "", "%46iles/book.zim"] {
            #expect(source.file("book.a", path, from: 0, count: 1) == nil)
        }
        #expect(source.file("book.b", "Files/book.zim", from: 0, count: 1) == nil)
        for (from, count) in [(-1, 1), (0, 0), (0, -1), (0, 101), (100, 1), (101, 1), (Int64.max, 1), (Int64.min, 1), (1, Int.max), (0, ShareRequest.blockSize + 1)] as [(Int64, Int)] {
            #expect(source.file("book.a", "Files/book.zim", from: from, count: count) == nil)
        }
    }

    @Test @MainActor func `only a signed permission offers a book`() async throws {
        let phone = try Phone()
        try await phone.install(book())
        #expect(phone.store.shareable.map(\.id) == ["book.test"])
        for changes in [[:], ["redistribution": false]] as [[String: any Sendable]] {
            await #expect(throws: ShareError.notPermitted) { try await phone.install(book("book.closed", changes)) }
        }
        // A map with the permission is not a book.
        await #expect(throws: ShareError.notPermitted) {
            try await phone.install(TestPackage(files: ["a.bin": bytes(10)], changes: ["redistribution": true]))
        }
        // The app installs other packages from the server, but it does not offer them.
        let closed = InstalledPackage(manifest: try phone.signed(book("book.closed", [:])).open(keys: testKeys, app: "1.0.0"), folder: phone.root)
        let (_, list) = try ShareSource.open(books: Array(phone.store.installed.values) + [closed], bulletins: [])
        #expect(list.books.map(\.id) == ["book.test"] && list.valid)
    }

    @Test func `only an address of a local network is accepted`() throws {
        func subnet(_ interface: String, _ address: String, _ mask: String) throws -> LocalLink.Subnet {
            if let address = IPv4Address(address), let mask = IPv4Address(mask) { return .init(interface: interface, address: address.rawValue, mask: mask.rawValue) }
            return try .init(interface: interface, address: #require(IPv6Address(address)).rawValue, mask: #require(IPv6Address(mask)).rawValue)
        }
        let link = try LocalLink(subnets: [subnet("en0", "192.168.1.20", "255.255.255.0"), subnet("en0", "2001:db8:1:2::20", "ffff:ffff:ffff:ffff::"), subnet("en0", "10.0.0.1", "0.0.0.0"), subnet("lo0", "127.0.0.1", "255.0.0.0"), subnet("en2", "172.16.0.1", "255.255.0.0")])
        func accepts(_ host: String, _ interfaces: [String] = ["en0"]) -> Bool { link.contains(.hostPort(host: .init(host), port: 80), through: interfaces) }
        for host in ["192.168.1.7", "192.168.1.20", "2001:db8:1:2::7", "fe80::7", "::ffff:192.168.1.7"] { #expect(accepts(host), "\(host)") }
        // A VPN, a public address and a name.
        for host in ["10.8.0.2", "192.168.2.7", "203.0.113.5", "2001:db8:1:3::7", "2001:db8:9::1", "::ffff:203.0.113.5", "example.com"] { #expect(!accepts(host), "\(host)") }
        // The same addresses through a tunnel, another interface or an unknown path.
        for path in [["utun3"], ["en0", "utun3"], ["en2"], []] { #expect(!accepts("192.168.1.7", path), "\(path)") }
        #expect(!accepts("fe80::7", ["utun3"]) && accepts("192.168.1.20", ["en0", "lo0"]))
        #expect(LocalLink.current.contains(.hostPort(host: "127.0.0.1", port: 80), through: ["lo0"]))
        #expect(LocalLink.current.subnets.allSatisfy { !$0.interface.hasPrefix("utun") })
    }

    @Test func `the list has no private data`() throws {
        let list = PublicList(books: [.init(id: "book.a", version: 1, size: 10)], bulletins: [])
        let fields = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(list)) as? [String: Any])
        #expect(Set(fields.keys) == ["format", "books", "bulletins"])
        #expect(!PublicList(books: [.init(id: "../a", version: 1, size: 10)], bulletins: []).valid)
        #expect(!PublicList(books: [.init(id: "a", version: 1, size: 2_000_000)], bulletins: []).valid)
    }

    @Test(arguments: [
        ("map.pmtiles", "map.pmtiles"), ("../../Plan.store", "Plan.store"), (".hidden", "hidden"), ("a/b\\c:d", "abcd"), ("", "file"), (" .. ", "file"),
        ("photo\u{202E}gpj.exe", "photogpj.exe"), ("line\nbreak\0.txt", "linebreak.txt"),
    ]) func `a file name is safe`(_ text: String, _ name: String) {
        #expect(FileOffer.safeName(text) == name)
        #expect(FileOffer.safeName(name) == name)
    }

    @Test func `a long file name keeps its type`() {
        let name = FileOffer.safeName(String(repeating: "я", count: 400) + ".zip")
        #expect(name.hasSuffix(".zip") && name.count <= 120 && name.utf8.count <= 240 && FileOffer.safeName(name) == name)
    }
}

@Suite(.serialized) @MainActor struct ShareConnectionTests {
    @Test func `a book goes to another iPhone and is checked there`() async throws {
        let (first, second) = try (Phone(), Phone())
        try await first.install(book())
        let (source, list) = try ShareSource.open(books: first.store.shareable, bulletins: [])
        let (server, port) = try await serve(source)
        let reader = try await client(port)
        #expect(try await reader.list(PublicList.self) == list)
        let entry = list.books[0]
        let package = try await JSONDecoder().decode(SignedPackage.self, from: reader.data("book.book.test", PublicList.description, size: entry.size))
        try await second.store.add(package) { file, target in
            try await reader.fetch("book.book.test", "Files/" + file.path, size: file.size, to: target, protection: .none) { _ in }
        }
        #expect(try second.content("book.test", "book.zim") == bytes(700_000) && second.content("book.test", "extra/a.bin") == bytes(300))
        // The second iPhone can pass it on, because the signed description came with it.
        #expect(second.store.shareable.count == 1)
        reader.close()
        await server.stop()
    }

    @Test func `an interrupted book continues and damaged data is refused`() async throws {
        let (first, second) = try (Phone(), Phone())
        let package = book()
        try await first.install(package)
        let signed = try first.signed(package)
        let half = bytes(700_000).prefix(300_000)
        await #expect(throws: ShareError.interrupted) {
            try await second.store.add(signed) { _, target in
                try half.write(to: target)
                throw ShareError.interrupted
            }
        }
        #expect(second.store.installed.isEmpty)
        let (source, _) = try ShareSource.open(books: first.store.shareable, bulletins: [])
        let (server, port) = try await serve(source)
        let reader = try await client(port)
        let starts = Starts()
        try await second.store.add(signed) { file, target in
            try await reader.fetch("book.book.test", "Files/" + file.path, size: file.size, to: target, protection: .none) { starts.add(file.path, $0) }
        }
        #expect(await starts.first["book.zim"] == 300_000)
        #expect(try second.content("book.test", "book.zim") == bytes(700_000))
        reader.close()
        await server.stop()

        let third = try Phone()
        await #expect(throws: PackageError.damaged) {
            try await third.store.add(signed) { file, target in try Data(count: Int(file.size)).write(to: target) }
        }
        #expect(third.store.installed.isEmpty)
        let foreign = try third.signed(package, Curve25519.Signing.PrivateKey())
        await #expect(throws: PackageError.untrusted) { try await third.store.add(foreign) { _, _ in } }
        await #expect(throws: PackageError.notNewer) { try await second.store.add(signed) { _, _ in } }
    }

    private actor Starts {
        private(set) var first: [String: Int64] = [:]
        nonisolated func add(_ path: String, _ bytes: Int64) { Task { await set(path, bytes) } }
        private func set(_ path: String, _ bytes: Int64) { first[path] = min(first[path] ?? .max, bytes) }
    }

    @Test func `wrong requests end the connection`() async throws {
        let root = try temporary()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appending(path: "a")
        try bytes(1000).write(to: file)
        try Data("private".utf8).write(to: root.appending(path: "secret"))
        let source = try ShareSource(list: ["x"], files: ["item": ["a": .init(url: file, size: 1000)]])
        let (server, port) = try await serve(source)
        let bad: [Data] = try [
            JSONEncoder().encode(ShareRequest.read(item: "item", path: "../secret", from: 0, count: 7)),
            JSONEncoder().encode(ShareRequest.read(item: "item", path: "a", from: 999, count: 2)),
            JSONEncoder().encode(ShareRequest.read(item: "item", path: "a", from: -1, count: 1)),
            JSONEncoder().encode(ShareRequest.read(item: "other", path: "a", from: 0, count: 1)),
            Data("GET /secret HTTP/1.1\r\n\r\n".utf8), Data("{}".utf8), Data([0]),
        ]
        for request in bad {
            let channel = ShareChannel(connection(port))
            try await channel.open()
            try await channel.send(request)
            #expect(try await channel.receive(limit: 1000) == ShareReply.refused)
            channel.close()
        }
        // A frame that is too large gets no answer.
        let channel = ShareChannel(connection(port))
        try await channel.open()
        try await channel.send(Data(count: 100_000))
        await #expect(throws: ShareError.self) { try await channel.receive(limit: 1000) }
        // The server still works.
        let reader = try await client(port)
        #expect(try await reader.data("item", "a", size: 1000) == bytes(1000))
        reader.close()
        await server.stop()
    }

    @Test func `many or silent connections do not stop the server`() async throws {
        let source = try ShareSource(list: ["x"], files: [:])
        let (server, port) = try await serve(source, idle: .seconds(1))
        var open: [ShareChannel] = []
        for _ in 0 ..< 20 {
            let channel = ShareChannel(connection(port))
            try? await channel.open()
            open.append(channel)
        }
        // The silent connections end after the time limit, so a new reader gets a place.
        let end = ContinuousClock.now + .seconds(15)
        var list: [String]?
        while list == nil, ContinuousClock.now < end {
            if let reader = try? await client(port) {
                list = try? await reader.list([String].self)
                reader.close()
            }
            if list == nil { try await Task.sleep(for: .milliseconds(200)) }
        }
        #expect(list == ["x"])
        open.forEach { $0.close() }
        await server.stop()
        await #expect(throws: (any Error).self) { try await client(port).list([String].self) }
    }

    @Test func `a fifth connection is refused and the others continue`() async throws {
        let (server, port) = try await serve(try ShareSource(list: ["x"], files: [:]))
        var readers: [ShareClient] = []
        for _ in 0 ..< ShareServer.connectionLimit {
            let reader = try await client(port)
            #expect(try await reader.list([String].self) == ["x"])
            readers.append(reader)
        }
        await #expect(throws: (any Error).self) { try await client(port).list([String].self) }
        for reader in readers { #expect(try await reader.list([String].self) == ["x"]) }
        readers[0].close()
        // A free place works again.
        let end = ContinuousClock.now + .seconds(10)
        var list: [String]?
        while list == nil, ContinuousClock.now < end {
            list = try? await client(port).list([String].self)
            if list == nil { try await Task.sleep(for: .milliseconds(100)) }
        }
        #expect(list == ["x"])
        readers.forEach { $0.close() }
        await server.stop()
    }

    @Test func `silent connections do not keep a reader out`() async throws {
        let counts = Mutex<[Int]>([])
        let server = ShareServer(source: try ShareSource(list: ["x"], files: [:]), access: .everyone) { event in
            if case let .connections(count) = event { counts.withLock { $0.append(count) } }
        }
        await server.start([.books], name: UUID().uuidString)
        let end = ContinuousClock.now + .seconds(10)
        while await server.port?.rawValue ?? 0 == 0, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        let port = try #require(await server.port)
        var silent: [ShareClient] = []
        for _ in 0 ..< ShareServer.silentLimit + 2 { silent.append(try await client(port)) }
        try await Task.sleep(for: .milliseconds(200))
        #expect(counts.withLock { $0.isEmpty })
        let reader = try await client(port)
        #expect(try await reader.list([String].self) == ["x"])
        #expect(counts.withLock { $0 } == [1])
        silent.forEach { $0.close() }
        reader.close()
        await server.stop()
    }

    @Test func `a change of the network or of a book stops the sharing`() async throws {
        let phone = try Phone()
        try await phone.install(book())
        let sharing = BookSharing()
        func start() {
            sharing.start(books: phone.store.shareable, bulletins: [], routes: [.books])
            #expect(sharing.isOn && sharing.interruption == nil)
        }
        let home = BookSharing.NetworkMark(connected: true, gateways: ["192.168.1.1"])
        let away: [BookSharing.NetworkMark] = [.init(connected: false, gateways: []), .init(connected: true, gateways: ["10.0.0.1"])]
        // The real path of this Mac must not decide the test.
        for mark in away {
            #expect(!home.isSame(as: mark))
            start()
            sharing.update(home)
            if sharing.isOn { sharing.update(mark) }
            #expect(!sharing.isOn && sharing.interruption == .network)
        }
        #expect(home.isSame(as: .init(connected: true, gateways: ["192.168.1.1", "fe80::1"])))
        // The link-local address of two routers is often the same.
        let (first, second) = (BookSharing.NetworkMark(connected: true, gateways: ["192.168.1.1", "fe80::1"]), BookSharing.NetworkMark(connected: true, gateways: ["10.0.0.1", "fe80::1"]))
        #expect(!first.isSame(as: second) && BookSharing.NetworkMark(connected: true, gateways: ["fe80::1"]).isSame(as: first))
        start()
        sharing.check(books: phone.store.shareable, bulletins: [])
        #expect(sharing.isOn)
        try await phone.install(book(version: 2))
        sharing.check(books: phone.store.shareable, bulletins: [])
        #expect(!sharing.isOn && sharing.interruption == .content)
        start()
        sharing.check(books: [], bulletins: [])
        #expect(sharing.interruption == .content)
    }

    @Test func `an incomplete book is visible, keeps a newer version and can be removed`() async throws {
        let phone = try Phone()
        let newer = try phone.signed(book(version: 3))
        await #expect(throws: ShareError.interrupted) {
            try await phone.store.add(newer) { _, target in
                try bytes(1000).write(to: target)
                throw ShareError.interrupted
            }
        }
        #expect(phone.store.unfinished.map(\.manifest.version) == [3] && phone.store.unfinished[0].received == 1000)
        let older = try phone.signed(book(version: 2))
        await #expect(throws: PackageError.notNewer) { try await phone.store.add(older) { _, _ in } }
        #expect(phone.store.unfinished.map(\.received) == [1000])
        await phone.store.cancel("book.test").value
        #expect(phone.store.unfinished.isEmpty && !phone.folder.hasStaging)
    }

    @Test func `a private file needs the correct key`() async throws {
        let root = try temporary()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appending(path: "source")
        let content = bytes(500_000)
        try content.write(to: file)
        let hash = try packageHash(file)
        let offer = FileOffer(name: "map.bin", size: hash.size, sha256: hash.sha256)
        let (sender, receiver, stranger) = (DeviceKeys(), DeviceKeys(), DeviceKeys())
        let source = try ShareSource(list: [offer], files: [offer.id: ["file": .init(url: file, size: offer.size)]])
        let (server, port) = try await serve(source, .trusted(own: sender.link, peer: receiver.open.link))
        await #expect(throws: (any Error).self) { try await client(port, .trusted(own: stranger.link, peer: sender.open.link)) }
        await #expect(throws: (any Error).self) { try await client(port, .trusted(own: receiver.link, peer: stranger.open.link)) }
        let plain = ShareChannel(connection(port))
        try await plain.open()
        try await plain.send(JSONEncoder().encode(ShareRequest.list))
        await #expect(throws: ShareError.self) { try await plain.receive(limit: 100_000) }

        let files = ReceivedFiles(root: root.appending(path: "Received"))
        try files.begin(offer, from: UUID())
        // The first connection ended after 200,000 bytes. A new one continues.
        try content.prefix(200_000).write(to: files.part(offer))
        #expect(files.received(offer) == 200_000 && !files.isComplete(offer))
        let reader = try await client(port, .trusted(own: receiver.link, peer: sender.open.link))
        #expect(try await reader.list([FileOffer].self) == [offer])
        try await reader.fetch(offer.id, "file", size: offer.size, to: files.part(offer), protection: .none) { _ in }
        try files.finish(offer)
        #expect(files.isComplete(offer) && files.file(offer).lastPathComponent == "map.bin")
        #expect(try Data(contentsOf: files.file(offer)) == content && files.items().map(\.offer) == [offer])
        try files.remove(offer.id)
        #expect(files.items().isEmpty)
        try files.remove("../..")
        reader.close()
        await server.stop()
    }

    /// iOS ends a Wi-Fi Aware listener after a time. A local listener takes its place here.
    @Test func `an ended Wi-Fi Aware listener starts again and accepts a transfer`() async throws {
        let blocker = try NWListener(using: .tcp)
        blocker.newConnectionHandler = { $0.cancel() }
        blocker.start(queue: .global())
        defer { blocker.cancel() }
        try await wait { blocker.port?.rawValue ?? 0 != 0 }
        let used = try #require(blocker.port)
        let starts = Mutex(0)
        let events = Mutex<[ShareServer.Event]>([])
        let (own, peer) = (DeviceKeys(), DeviceKeys())
        let server = try ShareServer(source: ShareSource(list: ["a"], files: [:]), access: .trusted(own: own.link, peer: peer.open.link), restart: .milliseconds(50), make: { _, _ in
            switch starts.withLock({ $0 += 1; return $0 }) {
            case 1: throw ShareError.noNetwork
            // The port is not free, so this listener fails after its start.
            case 2: try NWListener(using: .tcp, on: used)
            default: try NWListener(using: .tcp)
            }
        }, report: { event in events.withLock { $0.append(event) } })
        await server.start([.aware], name: "test")
        try await wait { events.withLock { $0.contains { if case .ready = $0 { true } else { false } } } }
        #expect(starts.withLock { $0 } == 3)
        #expect(events.withLock { $0.count { if case .failed(refused: false) = $0 { true } else { false } } } == 2)
        let port = try #require(await server.port)
        let reader = try await client(port, .trusted(own: peer.link, peer: own.open.link))
        #expect(try await reader.list([String].self) == ["a"])
        reader.close()
        await server.stop()
    }

    @Test func `a Wi-Fi Aware problem does not hide the local network`() async throws {
        let starts = Mutex(0)
        let failures = Mutex(0)
        let server = try ShareServer(source: ShareSource(list: ["a"], files: [:]), access: .everyone, restart: .milliseconds(20), make: { route, _ in
            guard route == .aware else { return try NWListener(using: .tcp) }
            starts.withLock { $0 += 1 }
            throw ShareError.noNetwork
        }, report: { if case .failed = $0 { failures.withLock { $0 += 1 } } })
        await server.start([.files, .aware], name: "test")
        try await wait { starts.withLock { $0 } >= 4 }
        #expect(failures.withLock { $0 } == 0)
        await server.stop()
        let count = starts.withLock { $0 }
        try await Task.sleep(for: .milliseconds(150))
        #expect(starts.withLock { $0 } == count)
    }

    @Test func `the search starts only Wi-Fi Aware again and stops`() async throws {
        var starts: [ShareRoute: Int] = [:]
        var problem: Bool?
        let search = ShareSearch(restart: .milliseconds(20)) { route in
            starts[route, default: 0] += 1
            throw ShareError.noNetwork
        }
        search.start([.files, .aware]) { _ in } onProblem: { problem = $0 }
        #expect(problem == false)
        try await wait { starts[.aware] ?? 0 >= 4 }
        #expect(starts[.files] == 1)
        search.stop()
        let count = starts[.aware]
        try await Task.sleep(for: .milliseconds(150))
        #expect(starts[.aware] == count)
    }

    @Test func `a Wi-Fi Aware search that fails after its start begins again`() async throws {
        var starts = 0
        var problems: [Bool?] = []
        let search = ShareSearch(restart: .milliseconds(20)) { _ in
            starts += 1
            // Bonjour refuses the first name.
            return NWBrowser(for: .bonjour(type: starts == 1 ? "wrong" : "_luchina-file._tcp", domain: "local."), using: .tcp)
        }
        search.start([.aware]) { _ in } onProblem: { problems.append($0) }
        try await wait { starts == 2 && problems.last == .some(nil) }
        #expect(problems.first == .some(false))
        search.stop()
    }

    @Test func `a part from another file is deleted`() throws {
        let root = try temporary()
        defer { try? FileManager.default.removeItem(at: root) }
        let files = ReceivedFiles(root: root)
        let offer = FileOffer(name: "a", size: 10, sha256: String(repeating: "0", count: 64))
        try files.begin(offer, from: UUID())
        try bytes(10).write(to: files.part(offer))
        #expect(throws: ShareError.damaged) { try files.finish(offer) }
        #expect(files.received(offer) == 0 && !files.isComplete(offer))
        #expect(throws: ShareError.damaged) { try files.begin(FileOffer(name: "../a", size: 1, sha256: offer.sha256), from: UUID()) }
    }

    @Test func `sharing starts and stops only with something to share`() async throws {
        let phone = try Phone()
        let sharing = BookSharing()
        sharing.start(books: [], bulletins: [], routes: [.books])
        #expect(sharing.state == .off)
        try await phone.install(book())
        sharing.start(books: phone.store.shareable, bulletins: [], routes: [.books])
        #expect(sharing.isOn && sharing.name.count == 5 && sharing.list.books.count == 1)
        sharing.interrupt(.background)
        #expect(sharing.state == .off && sharing.interruption == .background && sharing.list.books.isEmpty)
        sharing.interrupt(.network)
        #expect(sharing.interruption == .background)
    }

    @Test func `a book folder from a drive is checked`() async throws {
        let (first, second) = try (Phone(), Phone())
        try await first.install(book())
        let copy = try BookFolder.copy(of: #require(first.store.installed["book.test"]))
        defer { try? FileManager.default.removeItem(at: copy) }
        #expect(copy.lastPathComponent == "book.test-1")
        // A link in the folder must not reach another file.
        let extra = copy.appending(path: "Files/extra/a.bin")
        let saved = try Data(contentsOf: extra)
        try FileManager.default.removeItem(at: extra)
        let outside = try temporary().appending(path: "outside")
        try saved.write(to: outside)
        try FileManager.default.createSymbolicLink(at: extra, withDestinationURL: outside)
        await #expect(throws: ShareError.damaged) { try await BookFolder.add(copy, to: second.store) }
        try FileManager.default.removeItem(at: extra)
        try saved.write(to: extra)
        try await BookFolder.add(copy, to: second.store)
        #expect(try second.content("book.test", "extra/a.bin") == bytes(300))
        await #expect(throws: ShareError.damaged) { try await BookFolder.add(outside.deletingLastPathComponent(), to: second.store) }
    }
}

@Suite @MainActor struct BulletinTests {
    private func bulletin(_ changes: [String: any Sendable] = [:], key: Curve25519.Signing.PrivateKey = TestPackage.key, prefix: String = "Luchina bulletin 1\n") throws -> Data {
        let fields: [String: Any] = [
            "format": 1, "id": "water.test", "version": 1, "title": ["en": "Synthetic water notice", "ru": "Учебное сообщение"],
            "text": ["en": "This is a test.", "ru": "Это проверка."], "published": "2027-01-10", "expires": "2027-01-20",
            "source": "Synthetic source", "link": "https://example.com/water",
        ]
        let data = try JSONSerialization.data(withJSONObject: fields.merging(changes) { $1 }, options: .sortedKeys)
        return try JSONEncoder().encode(SignedBulletin(bulletin: data, signature: key.signature(for: Data(prefix.utf8) + data)))
    }

    private let day = Date(timeIntervalSince1970: 1_799_971_200) // 15 January 2027

    private func store() throws -> (BulletinStore, URL) {
        let root = try temporary()
        return (BulletinStore(root: root.appending(path: "Bulletins"), keys: testKeys), root)
    }

    @Test func `a signed bulletin is saved and stays readable after a new start`() throws {
        let (store, root) = try store()
        defer { try? FileManager.default.removeItem(at: root) }
        try store.add(bulletin(), at: day)
        let item = try #require(store.items.first)
        #expect(item.bulletin.text(AppLocale(language: .russian, region: "GE")) == "Это проверка.")
        #expect(item.bulletin.text(AppLocale(language: .georgian, region: "GE")) == "This is a test.")
        #expect(BulletinStore(root: root.appending(path: "Bulletins"), keys: testKeys).items == store.items)
        #expect(BulletinStore(root: root.appending(path: "Bulletins"), keys: []).items.isEmpty)
        #expect(throws: PackageError.notNewer) { try store.add(bulletin(), at: day) }
        try store.add(bulletin(["version": 2]), at: day)
        #expect(store.items.map(\.bulletin.version) == [2])
        #expect(throws: PackageError.notNewer) { try store.add(bulletin(), at: day) }
        store.remove("water.test")
        #expect(store.items.isEmpty)
        // An older text does not come back, also after a new start. The same version can.
        let again = BulletinStore(root: root.appending(path: "Bulletins"), keys: testKeys)
        #expect(throws: PackageError.notNewer) { try again.add(bulletin(), at: day) }
        try again.add(bulletin(["version": 2]), at: day)
        #expect(again.items.count == 1)
    }

    @Test func `the last day is valid and the next one is not`() throws {
        let value = try SignedBulletin.read(bulletin()).open(keys: testKeys)
        #expect(!value.isExpired(at: Date(timeIntervalSince1970: 1_800_489_599)) && value.isExpired(at: Date(timeIntervalSince1970: 1_800_489_600)))
        let (store, root) = try store()
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(throws: PackageError.invalid) { try store.add(bulletin(), at: day.addingTimeInterval(30 * 86400)) }
        // An expired bulletin does not go to other iPhones.
        try store.add(bulletin(["published": "2026-01-01", "expires": "2026-01-02"]), at: Date(timeIntervalSince1970: 1_767_225_600))
        #expect(store.items.count == 1)
        #expect(try ShareSource.open(books: [], bulletins: store.items).list.bulletins.isEmpty)
    }

    @Test func `a changed or foreign bulletin is refused`() throws {
        #expect(throws: PackageError.untrusted) { try SignedBulletin.read(bulletin(key: .init())).open(keys: testKeys) }
        // The signature of a package does not work for a bulletin.
        #expect(throws: PackageError.untrusted) { try SignedBulletin.read(bulletin(prefix: "Luchina package 1\n")).open(keys: testKeys) }
        #expect(throws: PackageError.needsNewerApp) { try SignedBulletin.read(bulletin(["format": 2])).open(keys: testKeys) }
        #expect(throws: PackageError.invalid) { try SignedBulletin.read(Data(count: 200_000)) }
        let changes: [[String: any Sendable]] = [
            ["id": "../a"], ["version": 0], ["title": ["ru": "a"]], ["text": ["en": " ", "ru": "a"]], ["text": ["en": "a"]], ["published": "2027-01-21"], ["published": "2027-02-30"],
            ["expires": "2029-01-01"], ["expires": "soon"], ["source": ""], ["link": "http://example.com/"], ["link": "tel:112"],
            ["text": ["en": String(repeating: "a", count: 2001), "ru": "a"]], ["title": ["en": String(repeating: "a", count: 121), "ru": "a"]],
        ]
        for change in changes { #expect(throws: PackageError.invalid, "\(change)") { try SignedBulletin.read(bulletin(change)).open(keys: testKeys) } }
    }
}
