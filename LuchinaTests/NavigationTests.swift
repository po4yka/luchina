import CoreLocation
import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private func point(_ latitude: Double, _ longitude: Double) -> CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

/// A position on a flat grid in meters near the synthetic point 42, 1.
private func at(_ north: Double, _ east: Double) -> CLLocationCoordinate2D { point(42 + north / 111_195, 1 + east / (111_195 * cos(42 * .pi / 180))) }

private let begin = Date(timeIntervalSince1970: 1_800_000_000)

private func fix(_ place: CLLocationCoordinate2D, _ second: Double, accuracy: Double = 8, speed: Double? = nil) -> Fix {
    Fix(latitude: place.latitude, longitude: place.longitude, accuracy: accuracy, speed: speed, date: begin + second)
}

struct AddressTests {
    private func index() throws -> AddressIndex { try #require(try SavedArea(package(["addresses.sqlite": sample("andorra-addresses", "sqlite")], regions: ["AD"])).addresses) }
    private let center = point(42.507, 1.525)

    /// `test_address_tool.py` reads the same file, so the words in the index and in the search are the same.
    @Test func wordsAreTheSameAsInTheTool() throws {
        for (text, words) in try JSONDecoder().decode([String: [String]].self, from: sample("address-words", "json")) {
            #expect(text.addressWords == words, "\(text)")
        }
    }

    @Test func findsStreetsAndHouses() throws {
        let index = try index()
        #expect(index.date == "2026-12-25" && index.streetCount == 214 && index.houseCount == 182)
        let street = try #require(try index.find("av meritxell andorra", from: center).first)
        #expect(street.street.name == "Avinguda Meritxell" && street.house == nil && street.missing == nil)
        let houses = try index.houses(of: street.street)
        #expect(houses.count == street.street.houseCount && houses.count == 34)
        let house = try #require(houses.last)
        for text in ["Avinguda Meritxell \(house.number)", "\(house.number), avinguda MERITXELL", "meritxell \(house.number) AD500 Andorra la Vella"] {
            let hit = try #require(try index.find(text, from: center).first)
            #expect(hit.street == street.street && hit.house == house, "\(text)")
        }
        // The street is there, but the data does not have this house.
        let missing = try #require(try index.find("Avinguda Meritxell 9999", from: center).first { $0.street == street.street })
        #expect(missing.house == nil && missing.missing == "9999")
        #expect(missing.coordinate.latitude == street.street.coordinate.latitude)
    }

    @Test func searchUsesOtherLanguagesAndNeverFails() throws {
        let index = try index()
        #expect(try index.find("Андорра-ла-Велья", from: center).contains { $0.street.isPlace && $0.street.name == "Andorra la Vella" })
        #expect(try index.find("puente de paris", from: center).first?.street.name(.spanish) == "Puente de París")
        for text in ["", " ", "12", "\"", "a* OR NEAR(", "'; DROP TABLE words; --", String(repeating: "a ", count: 500), "zzzz", "🏠"] { _ = try index.find(text, from: center) }
        #expect(try index.find("zzzz", from: center).isEmpty)
        #expect(try index.find("c", from: center, limit: 50).count == 50)
        // The nearest street is first.
        let meters = try index.find("carrer", from: center).map(\.meters)
        #expect(meters == meters.sorted())
    }

    @Test func readsANumberAndALetter() {
        let found = AddressIndex.readings(["Main", "12", "a"])
        #expect(found.contains { $0.number == "12a" && $0.words == ["main"] })
        #expect(found.last?.number == nil && found.last?.words == ["main", "12", "a"])
    }

    /// An older package has no addresses. A damaged file must not stop the map.
    @Test func aMapOpensWithoutAddresses() throws {
        let old = try SavedArea(package([:], regions: ["AD"]))
        #expect(old.addresses == nil && !old.addressesFailed)
        let data = try sample("andorra-addresses", "sqlite")
        let new = try SavedArea(package(["addresses.sqlite": data], regions: ["AD"]))
        #expect(new.addresses?.streetCount == 214 && !new.addressesFailed)
        for bad in [Data("text".utf8), data.prefix(4096), data.prefix(data.count / 2)] {
            let area = try SavedArea(package(["addresses.sqlite": Data(bad)], regions: ["AD"]))
            if let addresses = area.addresses {
                // The first page can be correct. Then the search reports the error.
                #expect(throws: (any Error).self) { for word in ["carrer", "avinguda", "andorra"] { for hit in try addresses.find(word, from: center) { _ = try addresses.houses(of: hit.street) } } }
            } else { #expect(area.addressesFailed) }
        }
    }
}

struct GuidanceTests {
    /// 500 m to the north, then 300 m to the east, then 200 m to the north.
    private static let corners = [at(0, 0), at(500, 0), at(500, 300), at(700, 300)]
    private let route = Route(meters: 1000, seconds: 720, line: GuidanceTests.corners, steps: [
        .init(id: 0, turn: .start, streets: ["A"], meters: 500, seconds: 360, point: 0), .init(id: 1, turn: .right, streets: ["B"], meters: 300, seconds: 216, point: 1),
        .init(id: 2, turn: .left, streets: [], meters: 200, seconds: 144, point: 2), .init(id: 3, turn: .end, streets: [], meters: 0, seconds: 0, point: 3),
    ], startGap: 0, endGap: 0, side: .right)

    @Test func measuresTheLine() throws {
        let line = PathLine(Self.corners)
        #expect(abs(line.length - 1000) < 3)
        let match = try #require(line.match(at(250, 20)))
        #expect(abs(match.along - 250) < 1 && abs(match.deviation - 20) < 1)
        #expect(abs(at(0, 0).bearing(to: at(0, 10)) - 90) < 0.1 && abs(at(0, 0).bearing(to: at(-10, 0)) - 180) < 0.1)
        #expect(PathLine([]).match(at(0, 0)) == nil)
    }

    @Test func announcesEachTurnTwiceAndTheEnd() {
        var guide = RouteGuide(route: route, mode: .walking)
        #expect(guide.nextStep == 1)
        var events: [RouteGuide.Event] = []
        let way = stride(from: 0.0, through: 500, by: 5).map { at($0, 2) } + stride(from: 5.0, through: 300, by: 5).map { at(500, $0) } + stride(from: 505.0, through: 700, by: 5).map { at($0, 300) }
        for (index, place) in way.enumerated() {
            events += guide.update(fix(place, Double(index) * 4))
            if index == 50 { #expect(abs(guide.remaining - 750) < 5 && abs(guide.metersToNext - 250) < 5 && abs(guide.remainingSeconds - 540) < 10) }
        }
        let turns = events.compactMap { event -> String? in if case let .turn(step, _, isNow) = event { "\(step)\(isNow)" } else { nil } }
        #expect(turns == ["1false", "1true", "2false", "2true"])
        #expect(events.last == .arrived && guide.hasArrived && guide.nextStep == nil)
        #expect(!events.contains(.left))
    }

    /// One wrong position is not a deviation, and neither is a position with a large error.
    @Test func onlySomeWrongPositionsAreADeviation() {
        var guide = RouteGuide(route: route, mode: .walking)
        #expect(guide.update(fix(at(100, 0), 0)).isEmpty)
        #expect(guide.update(fix(at(105, 200), 2)).isEmpty)
        #expect(guide.update(fix(at(110, 0), 4)).isEmpty)
        #expect(guide.update(fix(at(115, 300), 6, accuracy: 200)).isEmpty)
        let events = (0 ..< 5).map { guide.update(fix(at(120, -60 - Double($0)), 10 + Double($0) * 2)) }
        #expect(events.flatMap { $0 } == [.left] && guide.follower.isOff)
        #expect(guide.update(fix(at(150, 0), 30)).first == .returned)
        #expect(!guide.follower.isOff)
        // An older position moves nothing.
        let along = guide.follower.along
        #expect(guide.update(fix(at(300, 0), 20)).isEmpty && guide.follower.along == along)
    }

    /// The same street there and back: the position must stay on the first half.
    @Test func followsALineThatUsesOneStreetTwice() {
        var follower = LineFollower(line: PathLine([at(0, 0), at(1000, 0), at(0, 1)]), limit: 30)
        for step in 0 ... 50 { follower.update(fix(at(Double(step) * 10, 0.5), Double(step) * 8)) }
        #expect(abs(follower.along - 500) < 15)
    }

    @Test func leadsBackAlongATrackWithAGap() throws {
        let parts = [[at(0, 0), at(200, 0)], [at(300, 0), at(500, 0)]]
        var guide = try #require(TrackGuide(parts))
        #expect(guide.gaps.count == 1)
        #expect(guide.update(fix(at(500, 0), 0)).isEmpty)
        #expect(abs(guide.remaining - 500) < 2)
        #expect(abs(try #require(guide.bearing) - 180) < 1)
        var events: [TrackGuide.Event] = []
        for step in 1 ... 20 { events += guide.update(fix(at(500 - Double(step) * 10, 0), Double(step) * 8)) }
        #expect(events == [.gap])
        events = guide.update(fix(at(260, 0), 180))
        #expect(events.isEmpty && guide.isInGap)
        for step in 0 ..< 4 { events += guide.update(fix(at(150, 80), 200 + Double(step) * 3)) }
        let deviation = try #require(guide.deviation)
        #expect(events == [.left] && abs(deviation - 80) < 1)
        // After a deviation, the arrow leads to the track.
        #expect(abs(try #require(guide.bearing) - 270) < 2)
        #expect(guide.update(fix(at(100, 0), 240)) == [.returned])
        #expect(guide.update(fix(at(5, 0), 300)) == [.arrived] && !guide.isInGap)
        #expect(TrackGuide([]) == nil && TrackGuide([[at(0, 0)]]) == nil)
    }

    /// The line of a gap is straight, and the real way can be far from it.
    @Test func aGapHasNoDeviation() throws {
        var guide = try #require(TrackGuide([[at(0, 0), at(200, 0)], [at(600, 0), at(800, 0)]]))
        for step in 0 ... 20 { _ = guide.update(fix(at(800 - Double(step) * 10, 0), Double(step) * 8)) }
        var events: [TrackGuide.Event] = []
        for step in 0 ..< 10 { events += guide.update(fix(at(500 - Double(step) * 10, 100), 200 + Double(step) * 8)) }
        #expect(events.isEmpty && guide.isInGap && !guide.isOff)
        // The arrow shows the next recorded point.
        #expect(try #require(guide.target).meters(to: at(200, 0)) < 2)
        #expect(guide.update(fix(at(190, 0), 400)).isEmpty && !guide.isInGap)
    }

    /// Two parts of a sharp turn are 12 m from each other. The second one is nearer because of an error of the position.
    @Test func aSharpTurnDoesNotSkipTheWay() {
        var follower = LineFollower(line: PathLine([at(0, 0), at(60, 0), at(60, 12), at(0, 12)]), limit: 30)
        for step in 0 ... 10 { follower.update(fix(at(Double(step), step == 10 ? 8 : 0), Double(step))) }
        #expect(follower.along < 50)
    }

    /// The first positions are at the start of a round trip, and its end is at the same place.
    @Test func aRoundTripDoesNotEndAtOnce() throws {
        var guide = try #require(TrackGuide([[at(0, 0), at(300, 0), at(300, 300), at(0, 300), at(0, 5)]]))
        #expect(guide.update(fix(at(0, 3), 0)).isEmpty && guide.remaining > 1000)
    }
}

@MainActor @Suite(.serialized) struct TrackTests {
    private let store = TrackStore(folder: URL.temporaryDirectory.appending(path: "tracks-\(UUID().uuidString)"))
    private let key = Curve25519.KeyAgreement.PrivateKey()

    private func clean() { try? FileManager.default.removeItem(at: store.folder) }

    private func navigator(_ name: String) throws -> Navigator { Navigator(store: store, settings: try #require(UserDefaults(suiteName: name)), usesFeed: false) }

    @Test func aPersonWhoStandsStillMakesNoDistance() {
        var filter = TrackFilter()
        #expect(filter.add(fix(at(0, 0), 0))?.startsPart == true)
        #expect((1 ..< 30).allSatisfy { filter.add(fix(at(Double($0 % 3), 0), Double($0))) == nil })
        #expect(filter.add(fix(at(20, 0), 31, accuracy: 90)) == nil)
        #expect(filter.add(fix(at(20, 0), 32))?.startsPart == false)
        // No position for more than one minute.
        #expect(filter.add(fix(at(400, 0), 120))?.startsPart == true)
        #expect(abs(filter.meters - 20) < 1)
    }

    @Test func aTrackOpensOnlyWithTheKeyAndSurvivesASuddenEnd() throws {
        defer { clean() }
        let id = UUID()
        let points = (0 ..< 5).map { TrackPoint(fix(at(Double($0) * 10, 0), Double($0)), startsPart: $0 == 0) }
        var writer = try store.write(id, key.publicKey)
        try writer.append(points)
        writer.close()
        let url = store.folder.appending(path: id.uuidString + ".track")
        // The app stopped in the middle of a record.
        let file = try FileHandle(forWritingTo: url)
        try file.seekToEnd()
        try file.write(contentsOf: Data([2, 200, 0, 0, 0, 1, 2, 3]))
        try file.close()
        #expect(try store.read(id, key).points == points)
        writer = try store.write(id, key.publicKey)
        try writer.append([TrackPoint(fix(at(90, 0), 90), startsPart: true)])
        writer.close()
        let track = try store.read(id, key)
        #expect(track.parts.map(\.count) == [5, 1] && abs(track.meters - 40) < 1)
        #expect(throws: (any Error).self) { try store.read(id, Curve25519.KeyAgreement.PrivateKey()) }
        // The position is not readable in the file.
        let data = try Data(contentsOf: url)
        #expect(withUnsafeBytes(of: points[0].latitude.bitPattern.littleEndian) { data.range(of: Data($0)) } == nil)
        #expect(try store.folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        // A changed byte is an error and not a wrong way.
        var changed = data
        changed[changed.count - 5] ^= 1
        try changed.write(to: url)
        #expect(throws: (any Error).self) { try store.read(id, key) }
    }

    @Test func theTrackKeyComesFromTheKeyOfThePlan() throws {
        let plan = SymmetricKey(size: .bits256)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
        let keys = [plan, plan, SymmetricKey(size: .bits256)].map { Vault(context: ModelContext(container), key: $0).trackKey?.rawRepresentation }
        #expect(keys[0] != nil && keys[0] == keys[1] && keys[0] != keys[2])
        #expect(keys[0] != plan.withUnsafeBytes { Data($0) })
    }

    @Test func recordsThroughALockAndLeadsBack() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let navigator = try navigator(name)
        navigator.record(key: key)
        for step in 0 ..< 10 { navigator.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
        #expect(navigator.recorded?.count == 10)
        navigator.lock()
        // The recording continues, but its line is not in the memory.
        #expect(navigator.recording != nil && navigator.recorded == nil && navigator.tracks == nil)
        for step in 10 ..< 20 { navigator.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
        #expect(navigator.recorded == nil)
        await navigator.load(key)
        #expect(navigator.recorded?.count == 20 && navigator.tracks?.isEmpty == true)
        var said: [String] = []
        navigator.onSay = { said.append($0) }
        #expect(await navigator.goBack(key: key, AppLocale(language: .english, region: "GB")))
        #expect(navigator.recording == nil && navigator.back != nil)
        navigator.receive(fix(at(190, 0), 200))
        for step in 0 ..< 4 { navigator.receive(fix(at(120, 90), 210 + Double(step) * 3)) }
        #expect(said.count == 1 && said[0].contains("West"), "\(said)")
        navigator.checkAge(begin + 300)
        #expect(navigator.problem == .lost && said.count == 2)
        navigator.receive(fix(at(5, 0), 400))
        #expect(navigator.problem == nil && navigator.back?.hasArrived == true)
        navigator.stopBack()
        #expect(!navigator.isActive && navigator.fix == nil)
        let id = try #require(navigator.tracks?.first?.id)
        try navigator.remove(id)
        #expect(navigator.tracks?.isEmpty == true && store.ids.isEmpty)
    }

    /// The read of the files takes some time, and the plan can lock in this time.
    @Test func aLockStopsAReadThatRuns() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let navigator = try navigator(name)
        navigator.record(key: key)
        for step in 0 ..< 10 { navigator.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
        let load = Task { await navigator.load(key) }
        await Task.yield()
        navigator.lock()
        await load.value
        #expect(navigator.tracks == nil && navigator.recorded == nil)
        let back = Task { await navigator.goBack(key: key, AppLocale(language: .english, region: "GB")) }
        await Task.yield()
        navigator.lock()
        #expect(await !back.value && navigator.back == nil && navigator.tracks == nil)
    }

    @Test func aTrackInUseCannotBeDeleted() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let navigator = try navigator(name)
        navigator.record(key: key)
        for step in 0 ..< 10 { navigator.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
        await navigator.stopRecording(key: key)
        let track = try #require(navigator.tracks?.first)
        navigator.shown = track
        navigator.record(track, key: key)
        #expect(navigator.tracks?.isEmpty == true && navigator.shown == nil)
        #expect(throws: TrackError.self) { try navigator.remove(track.id) }
        #expect(await navigator.goBack(key: key, AppLocale(language: .english, region: "GB")))
        navigator.shown = navigator.tracks?.first
        try navigator.remove(track.id)
        #expect(navigator.back == nil && navigator.shown == nil && !navigator.isActive && store.ids.isEmpty)
    }

    /// The screen locks during the way back. The voice continues, and a lock inside the open app ends everything private.
    @Test func theWayBackContinuesOnALockedIPhone() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let navigator = try navigator(name)
        navigator.record(key: key)
        for step in 0 ..< 20 { navigator.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
        #expect(await navigator.goBack(key: key, AppLocale(language: .english, region: "GB")))
        var said: [String] = []
        navigator.onSay = { said.append($0) }
        navigator.receive(fix(at(190, 0), 200))
        navigator.enterBackground()
        navigator.lock()
        #expect(navigator.back != nil && navigator.tracks == nil && navigator.recorded == nil)
        for step in 0 ..< 4 { navigator.receive(fix(at(120, 90), 210 + Double(step) * 3)) }
        #expect(said.count == 1)
        navigator.enterForeground()
        navigator.lock()
        #expect(navigator.back == nil && !navigator.isActive)
    }

    @Test func lowPowerModeKeepsFewerPoints() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let navigator = try navigator(name)
        navigator.powerChanged(true)
        navigator.record(key: key)
        for step in 0 ..< 21 { navigator.receive(fix(at(Double(step) * 10.5, 0), Double(step) * 5)) }
        #expect(navigator.savesPower && navigator.recorded?.count == 11)
        navigator.powerChanged(false)
        for step in 21 ..< 26 { navigator.receive(fix(at(Double(step) * 10.5, 0), Double(step) * 5)) }
        #expect(navigator.recorded?.count == 16)
        // No position for two minutes, as in a tunnel.
        navigator.receive(fix(at(900, 0), 260))
        #expect(navigator.recorded?.last?.startsPart == true)
        await navigator.stopRecording(key: key)
        #expect(!navigator.isActive && navigator.tracks?.first?.parts.count == 2)
    }

    /// The app asks only for the position during its use. `audio` and `location` are its only background modes.
    @Test func theAppHasOnlyTheNecessaryBackgroundModes() {
        #expect(Set(Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []) == ["audio", "location"])
        #expect(Bundle.main.object(forInfoDictionaryKey: "NSLocationAlwaysAndWhenInUseUsageDescription") == nil)
    }

    @Test func aRestartOffersTheTrackAgain() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        do {
            let first = try navigator(name)
            first.record(key: key)
            for step in 0 ..< 12 { first.receive(fix(at(Double(step) * 10, 0), Double(step) * 5)) }
            first.enterBackground()
        }
        let second = try navigator(name)
        #expect(second.recording == nil && second.interrupted != nil)
        await second.load(key)
        let track = try #require(second.tracks?.first { $0.id == second.interrupted })
        #expect(track.points.count == 12)
        second.record(track, key: key)
        second.receive(fix(at(500, 0), 3000))
        #expect(second.interrupted == nil && second.recorded?.last?.startsPart == true)
        await second.stopRecording(key: key)
        #expect(second.tracks?.first?.parts.count == 2)
        #expect(try navigator(name).interrupted == nil)
    }

    /// The position of a private place ends with the lock. A public one continues.
    @Test(arguments: [true, false]) func guidesAlongARouteAndFindsANewOne(isPrivate: Bool) async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let roads = try (sample("andorra-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data
        let area = try SavedArea(package(["routes.tar": roads], regions: ["AD"]))
        let (start, end) = (point(42.5063, 1.5218), point(42.5086, 1.5394))
        let route = try await RouteEngine.shared.route(in: #require(area.routes), from: start, to: end, by: .walking)
        let navigator = try navigator(name)
        var said: [String] = []
        navigator.onSay = { said.append($0) }
        navigator.follow(route, from: .device(GeoPoint(latitude: 42.5063, longitude: 1.5218, accuracy: 5, date: .now)), to: Destination(name: "Test", coordinate: end, isPrivate: isPrivate), by: .walking, in: area, AppLocale(language: .english, region: "GB"))
        let line = PathLine(route.line)
        for meters in stride(from: 0.0, through: 400, by: 10) { navigator.receive(fix(try #require(line.point(at: meters)), meters / 2)) }
        #expect(!said.isEmpty && navigator.drive?.guide.follower.isOff == false)
        // A street about 200 m south of the route.
        let away = point(42.5040, 1.5250)
        for step in 0 ..< 4 { navigator.receive(fix(away, 300 + Double(step) * 3)) }
        #expect(navigator.drive?.guide.follower.isOff == true && navigator.drive?.search == .running)
        let limit = ContinuousClock.now + .seconds(20)
        while navigator.drive?.search == .running, ContinuousClock.now < limit { try await Task.sleep(for: .milliseconds(50)) }
        #expect(navigator.drive?.search == Navigator.Drive.Search.none && navigator.drive?.guide.follower.isOff == false)
        #expect(navigator.drive?.guide.route.line.first.map { $0.meters(to: away) < 100 } == true && said.last?.hasPrefix("New route") == true)
        navigator.lock()
        #expect((navigator.drive == nil) == isPrivate)
        navigator.stopDrive()
        await RouteEngine.shared.close()
    }

    /// A family status can contain a position. Each route to it or from it ends when the iPhone locks, also in the background. The track continues.
    @Test func aLockEndsTheWayToAPersonButNotToAMeetingPoint() async throws {
        let name = "navigator-\(UUID().uuidString)"
        defer { clean(); UserDefaults().removePersistentDomain(forName: name) }
        let roads = try (sample("andorra-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data
        let area = try SavedArea(package(["routes.tar": roads], regions: ["AD"]))
        let (start, end) = (point(42.5063, 1.5218), point(42.5086, 1.5394))
        let route = try await RouteEngine.shared.route(in: #require(area.routes), from: start, to: end, by: .walking)
        let navigator = try navigator(name)
        let app = AppLocale(language: .english, region: "GB")
        let here = MapModel.Origin.device(GeoPoint(latitude: start.latitude, longitude: start.longitude, accuracy: 5, date: .now))
        navigator.record(key: key)

        func continues(from origin: MapModel.Origin, to destination: Destination) -> Bool {
            navigator.follow(route, from: origin, to: destination, by: .walking, in: area, app)
            navigator.enterBackground()
            navigator.lock()
            navigator.enterForeground()
            return navigator.drive != nil
        }
        #expect(!continues(from: here, to: Destination(name: "Person", coordinate: end, isPrivate: true)))
        #expect(!continues(from: .point(start), to: Destination(name: "Hospital", coordinate: end)))
        #expect(continues(from: here, to: Destination(name: "Meeting point", coordinate: end, isPrivate: true, isMeetingPoint: true)))
        #expect(continues(from: here, to: Destination(name: "Hospital", coordinate: end)))
        #expect(navigator.recording != nil)

        // The position of the iPhone replaces a start that the user selected. Then the guidance is no longer bound to this point.
        navigator.follow(route, from: .point(start), to: Destination(name: "Hospital", coordinate: end), by: .walking, in: area, app)
        navigator.receive(fix(point(42.5040, 1.5250), 10))
        #expect(navigator.drive?.search == .running)
        let limit = ContinuousClock.now + .seconds(20)
        while navigator.drive?.search == .running, ContinuousClock.now < limit { try await Task.sleep(for: .milliseconds(50)) }
        #expect(navigator.drive?.guide.route.line.first.map { $0.meters(to: start) > 100 } == true)
        navigator.enterBackground()
        navigator.lock()
        #expect(navigator.drive != nil)
        navigator.stopDrive()
        await RouteEngine.shared.close()
    }
}
