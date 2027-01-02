import CryptoKit
import Foundation
@testable import Luchina
import Testing
import UIKit

private func bytes(_ count: Int, _ seed: UInt8 = 1) -> Data {
    Data((0 ..< count).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ $0 >> 8) &+ seed })
}

private let part = "tiles/a.bin"

@MainActor private final class Fixture {
    let root = URL.temporaryDirectory.appending(path: "packages-\(UUID().uuidString.lowercased())")
    let settings: UserDefaults
    let server: PackageServer
    let folder: PackageFolder
    private(set) var store: PackageStore
    private var sent = 0

    init(space: Int64? = nil, background: Bool = false) throws {
        settings = try #require(UserDefaults(suiteName: root.lastPathComponent))
        server = try PackageServer()
        folder = PackageFolder(root: root, trust: PackageTrust(keys: [TestPackage.publicKey], server: URL(string: server.address)))
        store = Self.store(folder, settings, space, background)
    }

    isolated deinit {
        store.disconnect()
        settings.removePersistentDomain(forName: root.lastPathComponent)
        try? FileManager.default.removeItem(at: root)
    }

    static func store(_ folder: PackageFolder, _ settings: UserDefaults, _ space: Int64? = nil, _ background: Bool = false) -> PackageStore {
        var free: (@Sendable () -> Int64)?
        if let space { free = { space } }
        return PackageStore(folder: folder, settings: settings, space: free, configuration: { background ? .background(withIdentifier: $0) : .default })
    }

    func restart() {
        store.disconnect()
        store = Self.store(folder, settings)
    }

    func install(_ package: TestPackage) async throws {
        server.publish(package)
        await store.checkForPackages()
        try #require(store.offers[package.id]?.version == package.version)
        store.start(package.id)
        try await wait { self.store.installed[package.id]?.manifest.version == package.version }
        #expect(store.transfers[package.id] == nil)
    }

    func runningTasks() async -> [URLSessionTask] { await store.tasks().filter { ![.canceling, .completed].contains($0.state) } }

    func content(_ id: String = "map.test", _ path: String = part) throws -> Data {
        try Data(contentsOf: #require(store.installed[id]?.url(path)))
    }

    func wait(_ limit: Duration = .seconds(20), location: SourceLocation = #_sourceLocation, _ condition: () -> Bool) async throws {
        let end = ContinuousClock.now + limit
        while !condition() {
            let inTime = ContinuousClock.now < end
            try #require(inTime, "\(store.transfers)", sourceLocation: location)
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    func feed(_ paths: [String], until total: Int64, location: SourceLocation = #_sourceLocation) async throws {
        try await wait(location: location) {
            sent += 10_000
            paths.forEach { server.hold($0, sent) }
            return store.transfers["map.test"]?.total ?? 0 > total
        }
    }

    func fails(_ error: PackageError, _ id: String = "map.test", location: SourceLocation = #_sourceLocation) async throws {
        try await wait(location: location) { self.store.transfers[id]?.state == .failed(error) }
    }
}

@Suite struct PackageFormatTests {
    private let keys = [Data(base64Encoded: TestPackage.publicKey) ?? Data()]

    private func result(_ package: TestPackage, key: Curve25519.Signing.PrivateKey = TestPackage.key, app: String = "0.6.0") throws -> PackageError? {
        let signed = try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed(key)))
        do throws(PackageError) { _ = try signed.open(keys: keys, app: app) } catch { return error }
        return nil
    }

    @Test func `a valid manifest opens and each unsafe value is refused`() throws {
        let good = TestPackage(files: [part: bytes(10), "b.json": bytes(20)])
        #expect(try result(good) == nil)
        func file(_ path: String, size: Int = 1, hash: String = String(repeating: "a", count: 64)) -> [String: any Sendable] {
            ["path": path, "size": size, "sha256": hash]
        }
        func files(_ list: [String: any Sendable]...) -> [String: any Sendable] {
            ["files": list, "size": list.reduce(0) { $0 + ($1["size"] as? Int ?? 0) }]
        }
        let changes: [[String: any Sendable]] = [
            files(file("../a")), files(file("a/../b")), files(file("/a")), files(file("a//b")), files(file("a/")), files(file("")),
            files(file(".hidden")), files(file("a\\b")), files(file("a\u{0}b")), files(file("café")), files(file("a:b")),
            files(file(String(repeating: "a", count: 201))), files(file("1/2/3/4/5/6/7/8/9")),
            files(file("a"), file("a")), files(file("a"), file("A")), files(file("a"), file("a/b")), files(file("a/b/c"), file("A")),
            files(file("a", size: 0)), files(file("a", size: -1)), files(file("a", size: 2_000_000_000_000)),
            files(file("a", hash: "AB")), files(), ["files": [file("a")], "size": 2],
            ["files": (0 ... 1000).map { file("f\($0)") }, "size": 1001],
            ["id": "../x"], ["id": "Map"], ["id": ""], ["version": 0], ["type": "other"], ["minimumApp": "1"], ["name": ["ru": "x"]],
            ["published": "2026-13-01"], ["source": "http://example.com"], ["license": ""], ["attribution": ""], ["regions": ["Georgia"]],
        ]
        for change in changes {
            var package = good
            package.changes = change
            #expect(try result(package) == .invalid, "\(change)")
        }
        for change in [["format": 2], ["minimumApp": "0.10.0"], ["minimumApp": "1.0.0", "type": "later"]] as [[String: any Sendable]] {
            var package = good
            package.changes = change
            #expect(try result(package) == .needsNewerApp, "\(change)")
        }
    }

    @Test func `only the exact bytes with a trusted signature open`() throws {
        let package = TestPackage(files: [part: bytes(10)])
        #expect(try result(package, key: .init()) == .untrusted)
        let signed = try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed()))
        var changed = signed.manifest
        changed.append(UInt8(ascii: " "))
        #expect(throws: PackageError.untrusted) { try SignedPackage(manifest: changed, signature: signed.signature).open(keys: keys, app: "0.6.0") }
        #expect(throws: PackageError.untrusted) { try SignedPackage(manifest: signed.manifest, signature: Data()).open(keys: keys, app: "0.6.0") }
        #expect(throws: PackageError.untrusted) { try signed.open(keys: [], app: "0.6.0") }
        #expect(!PackageTrust(keys: [], server: URL(string: "https://example.com")).canDownload)
        #expect(PackageTrust(server: URL(string: "https://example.com")).keys.allSatisfy { (try? Curve25519.Signing.PublicKey(rawRepresentation: $0)) != nil })
        #expect(PackageTrust().canDownload && PackageTrust().keys.count == PackageTrust.keys.count && PackageTrust.server?.scheme == "https")
        let next = Curve25519.Signing.PrivateKey()
        #expect(throws: Never.self) { try signed.open(keys: [next.publicKey.rawRepresentation] + keys, app: "0.6.0") }
    }

    @Test func `the hash of a large file needs little memory`() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(FileManager.default.createFile(atPath: url.path, contents: nil))
        let file = try FileHandle(forWritingTo: url)
        try file.truncate(atOffset: 1 << 30)
        try file.close()
        func memory() -> UInt64 {
            var info = task_vm_info_data_t()
            var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
            _ = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
            }
            return UInt64(info.ledger_phys_footprint_peak)
        }
        let before = memory()
        #expect(try packageHash(url).size == 1 << 30)
        #expect(memory() - before < 100 << 20)
    }
}

@Suite(.serialized) @MainActor struct PackageDownloadTests {
    @Test func `a package installs and works without the server`() async throws {
        let test = try Fixture()
        let package = TestPackage(files: [part: bytes(300_000), "style.json": bytes(50)])
        try await test.install(package)
        test.server.stop()
        test.restart()
        #expect(try test.content() == package.files[part])
        #expect(test.store.installed["map.test"]?.url("other") == nil)
        #expect(try test.root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        await test.store.checkForPackages()
        #expect(test.store.check == .failed(.server))
        #expect(!test.store.installed.isEmpty)
        await test.store.remove("map.test").value
        #expect(test.store.installed.isEmpty)
        #expect(try FileManager.default.subpathsOfDirectory(atPath: test.root.path).sorted() == ["Installed", "Staging", "Versions", "Versions/map.test.json"])
    }

    @Test func `the check starts no download and shows only trusted packages`() async throws {
        let test = try Fixture()
        test.server.publish(TestPackage(id: "good", files: [part: bytes(10)]))
        test.server.publish(TestPackage(id: "bad-key", files: [part: bytes(10)]), key: .init())
        test.server.publish(TestPackage(id: "real", files: [part: bytes(10)]), as: "another-id")
        test.server.publish(TestPackage(id: "later", files: [part: bytes(10)], changes: ["minimumApp": "99.0.0"]))
        #expect(test.server.requests.isEmpty)
        await test.store.checkForPackages()
        #expect(test.store.available.map(\.id) == ["good"])
        #expect(test.store.refused == 2 && test.store.needNewerApp == 1)
        #expect(test.server.requests.map(\.path) == ["/catalog.json"])
        test.server.set("/catalog.json", Data(count: PackageCatalog.sizeLimit + 1))
        await test.store.checkForPackages()
        #expect(test.store.check == .failed(.invalid))
    }

    @Test func `a search package needs its model and its values and is no language model`() async throws {
        let test = try Fixture()
        let files = [MeaningModel.file: bytes(10), MeaningModel.vectorFile: bytes(10)]
        for name in files.keys {
            let part = TestPackage(id: "search.test", type: "search", files: files.filter { $0.key != name })
            #expect(throws: (any Error).self) { try PackageManifest.read(part.manifest, app: "9.0.0") }
        }
        try await test.install(TestPackage(id: "search.test", type: "search", files: files))
        #expect(test.store.installed["search.test"] != nil && AnswerModels.installed(test.store.installed.values) == nil)
    }

    @Test func `a screen offers the speech package of its language`() async throws {
        let test = try Fixture()
        let files = [SpeechModels.model: bytes(10), SpeechModels.voiceDetector: bytes(10)]
        test.server.publish(TestPackage(id: "speech.ka-hy", type: "speech", files: files, changes: ["languages": ["ka", "hy"]]))
        test.server.publish(TestPackage(id: "speech.pl", type: "speech", files: files, changes: ["languages": ["pl"]]))
        #expect(SpeechModels.hasRows(for: "ka", in: test.store) && !SpeechModels.hasRows(for: "zz", in: test.store))
        #expect(Set(AppLanguage.allCases.map(\.rawValue)).isSubset(of: SpeechModels.languages))
        #expect(SpeechModels.offer(for: "ka", in: test.store) == nil && test.server.requests.isEmpty)
        await test.store.checkForPackages()
        let offer = try #require(SpeechModels.offer(for: "ka", in: test.store))
        #expect(offer.id == "speech.ka-hy" && SpeechModels.offer(for: "ru", in: test.store) == nil)
        try await test.install(TestPackage(id: "speech.ka-hy", type: "speech", files: files, changes: ["languages": ["ka", "hy"]]))
        #expect(SpeechModels.package(for: "ka", in: test.store.installed.values)?.id == offer.id)
        #expect(SpeechModels.offer(for: "ka", in: test.store) == nil)
    }

    @Test func `a damaged file keeps the installed version and only this file loads again`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(files: [part: bytes(1000), "b.bin": bytes(1000, 5)]))
        let update = TestPackage(version: 2, files: [part: bytes(1000, 2), "b.bin": bytes(1000, 6)])
        test.server.publish(update)
        test.server.set("/map.test/2/\(part)", bytes(1000, 9))
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.fails(.damaged)
        #expect(try test.content() == bytes(1000))
        for (data, error) in [(bytes(2000), PackageError.damaged), (bytes(10), .damaged), (nil, .server)] as [(Data?, PackageError)] {
            test.server.set("/map.test/2/\(part)", data)
            await test.store.start("map.test").value
            try await test.fails(error)
            #expect(try test.content() == bytes(1000))
        }
        test.server.set("/map.test/2/\(part)", update.files[part])
        test.store.start("map.test")
        try await test.wait { test.store.installed["map.test"]?.manifest.version == 2 }
        #expect(try test.content() == bytes(1000, 2))
        #expect(test.server.requests.count { $0.path == "/map.test/2/b.bin" } == 1)
        #expect(!FileManager.default.fileExists(atPath: test.root.appending(path: "Installed/map.test/1").path))
    }

    @Test func `an older package and another ID never replace the installed version`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(version: 2, files: [part: bytes(100)]))
        test.server.publish(TestPackage(version: 1, files: [part: bytes(100, 7)]))
        await test.store.checkForPackages()
        #expect(test.store.available.isEmpty)
        await test.store.start("map.test").value
        #expect(test.store.transfers["map.test"]?.state == .failed(.notNewer))
        let other = try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(TestPackage(id: "other", version: 9, files: [part: bytes(1)]).signed()))
        #expect(throws: PackageError.otherPackage) { try test.folder.stage(other, for: "map.test") }
        #expect(try test.content() == bytes(100))
    }

    @Test func `without free space nothing downloads`() async throws {
        let test = try Fixture(space: PackageStore.reserve + 99)
        test.server.publish(TestPackage(files: [part: bytes(100)]))
        await test.store.checkForPackages()
        await test.store.start("map.test").value
        #expect(test.store.transfers["map.test"]?.state == .failed(.noSpace))
        #expect(test.server.requests.map(\.path) == ["/catalog.json"])
    }

    @Test(arguments: [false, true]) func `a paused download continues, also after a restart`(restart: Bool) async throws {
        let test = try Fixture()
        let data = bytes(3_000_000)
        let path = "/map.test/1/\(part)"
        test.server.publish(TestPackage(files: [part: data]))
        test.server.hold(path, 1_500_000)
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.wait { test.store.transfers["map.test"]?.total ?? 0 > 1_000_000 }
        await test.store.pause("map.test").value
        #expect(test.store.transfers["map.test"]?.state == .paused)
        if restart {
            test.restart()
            try await test.wait { test.store.transfers["map.test"]?.state == .paused }
            #expect(test.store.transfers["map.test"]?.total ?? 0 > 1_000_000)
        }
        test.server.hold(path, nil)
        #expect(test.store.installed.isEmpty)
        test.store.start("map.test")
        try await test.wait { !test.store.installed.isEmpty }
        #expect(try test.content() == data)
        #expect(test.server.requests.last?.range ?? 0 > 0, "\(test.server.requests)")
    }

    @Test func `a file that changed during a pause does not install`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(files: [part: bytes(100)]))
        let path = "/map.test/2/\(part)"
        test.server.publish(TestPackage(version: 2, files: [part: bytes(3_000_000)]))
        test.server.hold(path, 1_500_000)
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.wait { test.store.transfers["map.test"]?.total ?? 0 > 1_000_000 }
        await test.store.pause("map.test").value
        test.server.set(path, bytes(3_000_000, 3))
        test.server.hold(path, nil)
        test.store.start("map.test")
        try await test.fails(.damaged)
        #expect(try test.content() == bytes(100))
        try await test.install(TestPackage(version: 3, files: [part: bytes(200)]))
    }

    @Test(arguments: ["damaged", "<plist version=\"1.0\"><dict/></plist>"])
    func `unusable resume data starts the file again`(text: String) async throws {
        let test = try Fixture()
        let package = TestPackage(files: [part: bytes(1000)])
        test.server.publish(package)
        test.server.hold("/map.test/1/\(part)", 10)
        await test.store.checkForPackages()
        await test.store.start("map.test").value
        await test.store.pause("map.test").value
        test.folder.saveResume(Data(text.utf8), id: "map.test", version: 1, path: part)
        test.server.hold("/map.test/1/\(part)", nil)
        test.store.start("map.test")
        try await test.wait { !test.store.installed.isEmpty }
        #expect(try test.content() == package.files[part])
    }

    @Test func `cancel removes the received files and keeps the installed version`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(files: [part: bytes(100)]))
        test.server.publish(TestPackage(version: 2, files: [part: bytes(3_000_000)]))
        test.server.hold("/map.test/2/\(part)", 100_000)
        await test.store.checkForPackages()
        await test.store.start("map.test").value
        #expect(test.store.transfers["map.test"]?.state == .downloading)
        await test.store.cancel("map.test").value
        #expect(test.store.transfers.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: test.root.appending(path: "Staging").path).isEmpty)
        #expect(try test.content() == bytes(100))
    }

    @Test func `the permission for mobile data survives a restart and keeps the download`() async throws {
        let test = try Fixture()
        #expect(!test.store.cellular)
        #expect(test.store.connectionLimits == [false, true])
        test.server.publish(TestPackage(files: [part: bytes(3_000_000)]))
        test.server.hold("/map.test/1/\(part)", 1_500_000)
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.wait { test.store.transfers["map.test"]?.total ?? 0 > 1_000_000 }
        test.store.setCellular(true)
        test.server.hold("/map.test/1/\(part)", nil)
        try await test.wait { !test.store.installed.isEmpty }
        #expect(try test.content() == bytes(3_000_000))
        test.restart()
        #expect(test.store.cellular)
    }

    @Test func `each interrupted step continues at the next start`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(files: [part: bytes(100)]))
        let update = TestPackage(version: 2, files: [part: bytes(200), "b.bin": bytes(300)])
        let signed = try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(update.signed()))
        func place(_ path: String) throws {
            let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try #require(update.files[path]).write(to: file)
            try test.folder.receive(file, id: "map.test", version: 2, path: path)
        }

        _ = try test.folder.stage(signed, for: "map.test")
        try place(part)
        test.restart()
        try await test.wait { test.store.transfers["map.test"]?.state == .paused }
        #expect(test.store.transfers["map.test"]?.total == 200)
        #expect(try test.content() == bytes(100))

        try place("b.bin")
        test.restart()
        try await test.wait { test.store.installed["map.test"]?.manifest.version == 2 }

        let installed = test.root.appending(path: "Installed/map.test")
        try FileManager.default.copyItem(at: installed.appending(path: "2"), to: installed.appending(path: "1"))
        test.restart()
        #expect(try test.content() == bytes(200))
        #expect(try FileManager.default.contentsOfDirectory(atPath: installed.path) == ["2"])

        try Data().write(to: installed.appending(path: "2/package.json"))
        test.restart()
        #expect(test.store.installed.isEmpty && test.store.unreadable == ["map.test"])
        await test.store.remove("map.test").value
        #expect(test.store.unreadable.isEmpty)
    }
}

@Suite(.serialized) @MainActor struct GuideUpdateTests {
    private func list(_ id: String, _ versions: [Int]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["format": 1, "withdrawn": [["id": id, "versions": versions, "reason": "Test"]]])
    }

    private func library(_ test: Fixture) -> GuideLibrary {
        GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, packages: test.folder)
    }

    private func guides(_ test: Fixture) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: library(test).guides.map { ($0.id, $0.version) })
    }

    @Test func `a signed withdrawal stays in effect offline`() async throws {
        let test = try Fixture()
        #expect(guides(test)["meeting-point"] == 2)
        let revision = test.store.guideRevision
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list("meeting-point", [2])]))
        #expect(test.store.guideRevision > revision)
        test.server.stop()
        test.restart()
        #expect(guides(test)["meeting-point"] == nil)
        #expect(guides(test)["share-status"] == 2)
        #expect(library(test).withdrawals.contains("meeting-point", 2) && !library(test).withdrawals.contains("meeting-point", 3))
        await test.store.remove("guides").value
        test.restart()
        #expect(guides(test)["meeting-point"] == nil)
        for url in test.folder.withdrawalLists { try Data("{".utf8).write(to: url) }
        #expect(guides(test).isEmpty)
    }

    @Test func `an older or empty list removes no withdrawal`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list("meeting-point", [2])]))
        try await test.install(TestPackage(id: "guides", version: 2, type: "guides", files: ["withdrawals.json": list("share-status", [2])]))
        #expect(guides(test)["meeting-point"] == nil && guides(test)["share-status"] == nil)
        await test.store.remove("guides").value
        test.server.set("/catalog.json", nil)
        try await test.install(TestPackage(id: "guides", version: 3, type: "guides", files: ["withdrawals.json": list("other", [1])]))
        #expect(guides(test)["meeting-point"] == nil && guides(test)["share-status"] == nil)
        test.server.publish(TestPackage(id: "guides", version: 4, type: "guides", files: ["withdrawals.json": Data("{}".utf8)]))
        await test.store.checkForPackages()
        test.store.start("guides")
        try await test.fails(.invalid, "guides")
        #expect(test.store.installed["guides"]?.manifest.version == 3)
    }

    @Test func `a withdrawal ends when the app no longer trusts its key`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list("meeting-point", [2])]))
        let next = Curve25519.Signing.PrivateKey()
        let package = TestPackage(id: "guides", version: 2, type: "guides", files: ["withdrawals.json": try list("share-status", [2])])
        let signed = try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed(next)))
        func folder(_ keys: [Curve25519.Signing.PrivateKey]) -> PackageFolder {
            PackageFolder(root: test.root, trust: PackageTrust(keys: keys.map { $0.publicKey.rawRepresentation.base64EncodedString() }, server: nil))
        }
        func withdrawn(_ keys: [Curve25519.Signing.PrivateKey]) throws -> [String] {
            try folder(keys).savedWithdrawals()?.withdrawn.map(\.id) ?? []
        }
        #expect(try withdrawn([TestPackage.key]) == ["meeting-point"])
        #expect(try withdrawn([next]).isEmpty)
        let both = folder([TestPackage.key, next])
        _ = try both.stage(signed, for: "guides")
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try #require(package.files["withdrawals.json"]).write(to: file)
        try both.receive(file, id: "guides", version: 2, path: "withdrawals.json")
        try both.install("guides")
        #expect(try withdrawn([TestPackage.key, next]) == ["meeting-point", "share-status"])
        #expect(try withdrawn([next]) == ["share-status"])
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, packages: folder([next]))
        #expect(library.guides.contains { $0.id == "meeting-point" } && !library.guides.contains { $0.id == "share-status" })
    }

    @Test func `a changed saved list is damaged and the second copy stays in effect`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": list("meeting-point", [2])]))
        let lists = test.folder.withdrawalLists
        var saved = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: lists[0])) as? [[String: Any]])
        saved[0]["list"] = try list("share-status", [2]).base64EncodedString()
        let changed = try JSONSerialization.data(withJSONObject: saved)
        try changed.write(to: lists[0])
        #expect(guides(test)["meeting-point"] == nil && guides(test)["share-status"] == 2)
        try changed.write(to: lists[1])
        #expect(guides(test).isEmpty)
    }

    @Test func `a corrected guide replaces the withdrawn version`() async throws {
        let test = try Fixture()
        func update(_ id: String) throws -> Data {
            let file = try #require(GuideLibrary.bundledFiles[id])
            var guide = try #require(JSONSerialization.jsonObject(with: file) as? [String: Any])
            guide["version"] = 3
            return try JSONSerialization.data(withJSONObject: guide)
        }
        let corrected = try update("meeting-point")
        try await test.install(TestPackage(id: "guides", type: "guides", files: [
            "withdrawals.json": list("meeting-point", [2]), "Guides/meeting-point.json": corrected,
        ]))
        #expect(guides(test)["meeting-point"] == 3)
        try Data("{}".utf8).write(to: #require(test.store.installed["guides"]?.url("Guides/meeting-point.json")))
        #expect(guides(test)["meeting-point"] == nil)
    }
}

@Suite(.serialized) @MainActor struct PackageRecoveryTests {
    @Test(arguments: [("map", "map.pmtiles", "andorra", "andorra-images"), ("images", "images.pmtiles", "andorra-images", "andorra")])
    func `an update with refused tiles keeps the installed version`(type: String, path: String, good: String, bad: String) async throws {
        let test = try Fixture()
        let tiles = try sample(good, "pmtiles")
        try await test.install(TestPackage(type: type, files: [path: tiles]))
        for (version, files) in [(2, [path: try sample(bad, "pmtiles")]), (3, ["other.pmtiles": tiles])] {
            test.server.publish(TestPackage(version: version, type: type, files: files))
            await test.store.checkForPackages()
            await test.store.start("map.test").value
            try await test.fails(.invalid)
            #expect(test.store.transfers["map.test"]?.manifest.version == version)
            #expect(test.store.installed["map.test"]?.manifest.version == 1)
            #expect(try test.content("map.test", path) == tiles)
        }
    }

    @Test func `a broken staged update never removes the installed version`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(files: [part: bytes(100)]))
        let staged = test.root.appending(path: "Staging/map.test/2")
        try FileManager.default.createDirectory(at: staged, withIntermediateDirectories: true)
        try Data("{".utf8).write(to: staged.appending(path: "package.json"))
        test.restart()
        #expect(test.store.unreadable == ["map.test"])
        await test.store.removeUnreadable("map.test").value
        #expect(test.store.unreadable.isEmpty)
        #expect(try test.content() == bytes(100))
        try FileManager.default.createDirectory(at: staged, withIntermediateDirectories: true)
        test.restart()
        #expect(test.store.unreadable.isEmpty && !FileManager.default.fileExists(atPath: staged.path))
    }

    @Test func `a second copy does not replace a complete file`() async throws {
        let test = try Fixture()
        let package = TestPackage(files: [part: bytes(100)])
        _ = try test.folder.stage(JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed())), for: "map.test")
        for data in [bytes(100), bytes(100, 9)] {
            let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try data.write(to: file)
            try test.folder.receive(file, id: "map.test", version: 1, path: part)
        }
        try test.folder.install("map.test")
        test.store.refresh()
        #expect(try test.content() == bytes(100))
    }

    @Test func `an open guide keeps its content after an update`() throws {
        let app = AppLocale(language: .english, region: "001")
        let guide = try #require(Guide.catalog(app).first { $0.id == "meeting-point" })
        let place = OpenGuide(guide: guide, step: guide.steps.count - 1)
        #expect(place.guide.steps.map(\.text) == guide.steps.map(\.text) && place.id == guide.id)
    }
}

@Suite(.serialized) @MainActor struct PackageReviewTests {
    private func signed(_ package: TestPackage) throws -> SignedPackage {
        try JSONDecoder().decode(SignedPackage.self, from: JSONEncoder().encode(package.signed()))
    }

    private func withdrawals(_ id: String) -> Data { Data(#"{"format":1,"withdrawn":[{"id":"\#(id)","versions":[2]}]}"#.utf8) }

    private func library(_ test: Fixture?) -> GuideLibrary {
        GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, packages: test?.folder)
    }

    private func remaining() -> Set<String> {
        Set(library(nil).guides.map(\.id)).subtracting(["meeting-point"])
    }

    @Test func `a start before the first unlock never opens the setup`() {
        let saved = AppLocale(language: .english, region: "GE")
        #expect(StartScreen(identifier: "", isReadable: false) == .waiting)
        #expect(StartScreen(identifier: "", isReadable: true) == .setup)
        for isReadable in [false, true] { #expect(StartScreen(identifier: saved.identifier, isReadable: isReadable) == .main(saved)) }
    }

    @Test(arguments: [UIApplication.protectedDataDidBecomeAvailableNotification, UIApplication.didBecomeActiveNotification], ["", "saved"])
    func `the wait for the first unlock always ends`(event: Notification.Name, value: String) throws {
        let name = UUID().uuidString
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let center = NotificationCenter()
        let saved = SavedSelection(isReadable: false, center: center, settings: settings)
        let app = AppLocale(language: .english, region: "GE")
        if !value.isEmpty { settings.set(app.identifier, forKey: "appLocale") }
        #expect(StartScreen(identifier: saved.identifier, isReadable: saved.isReadable) == .waiting)
        center.post(name: event, object: nil)
        #expect(StartScreen(identifier: saved.identifier, isReadable: saved.isReadable) == (value.isEmpty ? .setup : .main(app)))
        #expect(SavedSelection(isReadable: true, center: center, settings: settings).isReadable)
    }

    @Test func `a removed package does not return in an older version`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(version: 2, files: [part: bytes(100)]))
        await test.store.remove("map.test").value
        test.restart()
        test.server.publish(TestPackage(version: 1, files: [part: bytes(100, 7)]))
        await test.store.checkForPackages()
        #expect(test.store.available.isEmpty)
        await test.store.start("map.test").value
        #expect(test.store.transfers["map.test"]?.state == .failed(.notNewer))
        #expect(test.store.installed.isEmpty)
        try await test.install(TestPackage(version: 2, files: [part: bytes(100)]))
    }

    @Test func `one damaged withdrawal file hides no other guide and loses no entry`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["withdrawals.json": withdrawals("meeting-point")]))
        let files = FileManager.default
        for name in try files.contentsOfDirectory(atPath: test.root.path) where name.hasPrefix("Withdrawals") {
            let url = test.root.appending(path: name)
            let good = try Data(contentsOf: url)
            for damaged in [Data(), Data("{".utf8), nil] {
                if let damaged { try damaged.write(to: url) } else { try files.removeItem(at: url) }
                #expect(Set(library(test).guides.map(\.id)) == remaining(), "\(name)")
            }
            try good.write(to: url)
        }
    }

    @Test func `a download continues after an interrupted cancel removed the folders`() async throws {
        let test = try Fixture()
        let package = TestPackage(files: [part: bytes(1000)])
        _ = try test.folder.stage(signed(package), for: "map.test")
        try FileManager.default.removeItem(at: test.root.appending(path: "Staging/map.test/1/Files"))
        test.restart()
        try await test.wait { test.store.transfers["map.test"]?.state == .paused }
        test.server.publish(package)
        test.store.start("map.test")
        try await test.wait { !test.store.installed.isEmpty }
    }

    @Test func `a failed activation keeps the installed version and the withdrawals`() async throws {
        let test = try Fixture()
        try await test.install(TestPackage(id: "guides", type: "guides", files: ["a.json": bytes(10)]))
        let installed = test.root.appending(path: "Installed/guides").path
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: installed)
        test.server.publish(TestPackage(id: "guides", version: 2, type: "guides", files: ["withdrawals.json": withdrawals("meeting-point")]))
        await test.store.checkForPackages()
        test.store.start("guides")
        try await test.fails(.storage, "guides")
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: installed)
        #expect(test.store.installed["guides"]?.manifest.version == 1)
        #expect(Set(library(test).guides.map(\.id)) == remaining())
        test.store.start("guides")
        try await test.wait { test.store.installed["guides"]?.manifest.version == 2 }
    }

    @Test func `a background download moves between the sessions with its received part`() async throws {
        let test = try Fixture(background: true)
        let path = "/map.test/1/\(part)"
        let data = bytes(6_000_000)
        test.server.publish(TestPackage(files: [part: data]))
        test.server.hold(path, 1)
        await test.store.checkForPackages()
        test.store.start("map.test")
        for (cellular, received) in [(true, 1_000_000), (false, 2_000_000)] as [(Bool, Int64)] {
            try await test.feed([path], until: received)
            test.store.setCellular(cellular)
            await test.store.start("map.test").value
            let tasks = await test.runningTasks()
            #expect(tasks.count == 1)
            for request in tasks.flatMap({ [$0.originalRequest, $0.currentRequest] }).compactMap(\.self) where cellular {
                #expect(request.allowsCellularAccess && request.allowsExpensiveNetworkAccess && request.allowsConstrainedNetworkAccess)
            }
        }
        test.server.hold(path, nil)
        try await test.wait { !test.store.installed.isEmpty }
        #expect(try test.content() == data)
        let starts = test.server.requests.filter { $0.path == path }.map { $0.range ?? 0 }.filter { $0 != data.count - 1 }
        #expect(starts.first == 0 && starts.count >= 3 && starts.dropFirst().allSatisfy { $0 > 0 } && starts == starts.sorted(), "\(starts)")
        #expect(starts.last ?? 0 >= 1_000_000, "\(starts)")
    }

    @Test(arguments: ["", "HTTP/1.1 503 Service Unavailable\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"])
    func `a bad connection keeps the received parts`(answer: String) async throws {
        let test = try Fixture(background: true)
        let path = "/map.test/1/\(part)"
        let data = bytes(6_000_000)
        test.server.publish(TestPackage(files: [part: data]))
        test.server.hold(path, 1)
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.feed([path], until: 3_000_000)
        await test.store.pause("map.test").value

        test.server.answer(path, answer)
        let earlier = test.server.requests.count
        test.store.start("map.test")
        try await test.wait { test.server.requests.count > earlier }
        let begin = ContinuousClock.now
        await test.store.pause("map.test").value
        #expect(ContinuousClock.now - begin < .seconds(5))
        test.store.start("map.test")
        try await test.wait(.seconds(40)) { test.store.transfers["map.test"]?.state == .failed(answer.isEmpty ? .offline : .server) }
        let kept = try #require(test.store.transfers["map.test"]?.total)

        test.server.answer(path, nil)
        test.server.hold(path, nil)
        let failed = test.server.requests.count
        test.store.start("map.test")
        try await test.wait { !test.store.installed.isEmpty }
        #expect(try test.content() == data)
        let starts = test.server.requests.dropFirst(failed).filter { $0.path == path }.map { $0.range ?? 0 }
        #expect(kept >= 2_000_000 && starts.allSatisfy { $0 >= 2_000_000 }, "\(kept) \(starts)")
    }

    @Test(arguments: [false, true, false, true, false, true]) func `cancel and remove stop a background download`(remove: Bool) async throws {
        let test = try Fixture(background: true)
        try await test.install(TestPackage(files: [part: bytes(100)]))
        test.server.publish(TestPackage(version: 2, files: [part: bytes(3_000_000), "b.bin": bytes(3_000_000)]))
        let paths = ["/map.test/2/\(part)", "/map.test/2/b.bin"]
        paths.forEach { test.server.hold($0, 1) }
        await test.store.checkForPackages()
        test.store.start("map.test")
        try await test.feed(paths, until: 1_000_000)
        await (remove ? test.store.remove("map.test") : test.store.cancel("map.test")).value
        paths.forEach { test.server.hold($0, nil) }
        #expect(await test.runningTasks().isEmpty)
        #expect(test.store.transfers.isEmpty && test.store.installed["map.test"]?.manifest.version == (remove ? nil : 1))
        #expect(try FileManager.default.subpathsOfDirectory(atPath: test.root.appending(path: "Staging").path) == [])
    }
}

@MainActor @Test func packagesOfOneCountryAreTogetherAndTheCountryOfTheUserIsFirst() throws {
    let app = AppLocale(language: .english, region: "GE")
    func manifest(_ id: String, _ regions: [String]?) throws -> PackageManifest {
        var changes: [String: any Sendable] = [:]
        if let regions { changes["regions"] = regions }
        return try PackageManifest.read(TestPackage(id: id, files: ["a": Data([1])], changes: changes).manifest, app: "9.0.0")
    }
    let all = try [manifest("map.armenia", ["AM"]), manifest("speech.a", nil), manifest("images.georgia", ["GE"]), manifest("map.cyprus", ["CY"]), manifest("map.georgia", ["GE"])]
    let groups = PackageGroup.all(all, app)
    #expect(groups.map(\.regions) == [["GE"], [], ["AM"], ["CY"]])
    #expect(Set(groups[0].manifests.map(\.id)) == ["images.georgia", "map.georgia"])
    #expect(all.filter { $0.matches(" армен ", AppLocale(language: .russian, region: "GE")) }.map(\.id) == ["map.armenia"])
    #expect(all.filter { $0.matches("", app) }.count == all.count)
    #expect(!all.contains { $0.matches("France", app) })
}
