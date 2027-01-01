import CoreLocation
import CryptoKit
import Foundation
@testable import Luchina
import MapLibre
import SwiftData
import SwiftUI
import Testing

private func point(_ latitude: Double, _ longitude: Double) -> CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

private let capital = point(42.5063, 1.5218)
private let escaldes = point(42.5086, 1.5394)
private let encamp = point(42.5347, 1.5801)

/// The road tiles of Andorra from `scripts/build-routes.py`.
private func tiles() throws -> Data { try (sample("andorra-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data }

/// The engine is one for the app, so the tests use it one after the other.
@Suite(.serialized) struct RouteTests {
    private func file(_ data: Data) throws -> RouteTiles {
        let url = URL.temporaryDirectory.appending(path: "routes \(UUID().uuidString).tar")
        try data.write(to: url)
        let (size, sha256) = try packageHash(url)
        return RouteTiles(url: url, size: size, sha256: sha256)
    }

    /// The road from the capital to Encamp and on to Pas de la Casa is the CG-2. Its two parts have about 7 km and 21 km.
    @Test func routesFollowKnownRoads() async throws {
        let road = try file(tiles())
        defer { try? FileManager.default.removeItem(at: road.url) }
        let walk = try await RouteEngine.shared.route(in: road, from: capital, to: escaldes, by: .walking)
        #expect((1500 ... 1900).contains(walk.meters) && (15 * 60 ... 25 * 60).contains(walk.seconds))
        #expect(walk.steps.contains { $0.streets.contains("Avinguda Carlemany") })
        #expect(walk.steps.first?.turn == .start && walk.steps.last?.turn == .end)
        #expect(walk.startGap < 20 && walk.endGap < 20)
        // The line on the map starts and ends at the points and has the length of the route.
        #expect(try #require(walk.line.first).meters(to: capital) < 20 && #require(walk.line.last).meters(to: escaldes) < 20)
        let length = zip(walk.line, walk.line.dropFirst()).map { $0.meters(to: $1) }.reduce(0, +)
        #expect(abs(length - walk.meters) < 50)
        let drive = try await RouteEngine.shared.route(in: road, from: capital, to: encamp, by: .driving)
        #expect((6000 ... 7500).contains(drive.meters) && drive.seconds < 15 * 60)
        let pass = try await RouteEngine.shared.route(in: road, from: encamp, to: point(42.5424, 1.7335), by: .driving)
        #expect((21000 ... 25000).contains(pass.meters))
        #expect(pass.steps.contains { $0.streets.contains("CG-2") })
        // The sum of the steps is the length of the route, also with the roundabouts.
        #expect(abs(pass.steps.map(\.meters).reduce(0, +) - pass.meters) < 100)
        #expect(pass.steps.contains { if case .roundabout(_?) = $0.turn { true } else { false } })
        await RouteEngine.shared.close()
    }

    /// Each pair has a short way that is closed to cars, so a car needs a much longer way.
    @Test func carsFollowOneWayStreetsAndAvoidStairs() async throws {
        let road = try file(tiles())
        defer { try? FileManager.default.removeItem(at: road.url) }
        // Against the direction of Carrer Josep Viladomat.
        let (end, start) = (point(42.5110782, 1.5399383), point(42.5106467, 1.5411686))
        let walk = try await RouteEngine.shared.route(in: road, from: end, to: start, by: .walking)
        let drive = try await RouteEngine.shared.route(in: road, from: end, to: start, by: .driving)
        #expect(walk.meters < 150 && drive.meters > 3000)
        // The stairs with the number 28833468 in OpenStreetMap.
        let (top, bottom) = (point(42.544615, 1.518785), point(42.5442591, 1.521391))
        let climb = try await RouteEngine.shared.route(in: road, from: top, to: bottom, by: .walking)
        let around = try await RouteEngine.shared.route(in: road, from: top, to: bottom, by: .driving)
        #expect(climb.meters < 300 && climb.steps.contains { $0.turn == .stairs })
        #expect(around.meters > 2500 && !around.steps.contains { $0.turn == .stairs })
        await RouteEngine.shared.close()
    }

    /// An address in the setup could start a request for road tiles or for statistics.
    @Test func setupHasNoServer() throws {
        let data = try RouteEngine.setup(URL(filePath: "/a b/routes.tar"))
        let setup = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let files = try #require(setup["mjolnir"] as? [String: Any])
        #expect(files["tile_extract"] as? String == "/a b/routes.tar" && files["tile_url"] == nil && files["tile_dir"] == nil)
        #expect(files["max_cache_size"] as? Int == 64_000_000)
        #expect((setup["statsd"] as? [String: Any])?["host"] == nil)
        #expect(!String(decoding: data, as: UTF8.self).contains("http:") && !String(decoding: data, as: UTF8.self).contains("https:"))
    }

    @Test func eachFailureHasItsOwnReason() async throws {
        let road = try file(tiles())
        defer { try? FileManager.default.removeItem(at: road.url) }
        let mountain = point(42.592, 1.445)
        await #expect(throws: RouteError.noRoute) { try await RouteEngine.shared.route(in: road, from: capital, to: mountain, by: .walking) }
        await #expect(throws: RouteError.noRoad) { try await RouteEngine.shared.route(in: road, from: capital, to: mountain, by: .driving) }
        await #expect(throws: RouteError.samePoint) { try await RouteEngine.shared.route(in: road, from: capital, to: capital, by: .walking) }
        // One changed byte in the middle of a tile. The library reads such a file without a check.
        var changed = try tiles()
        changed[changed.count / 2] ^= 0xFF
        for data in [Data(), Data(count: 4096), changed] {
            let copy = try file(data)
            let damaged = RouteTiles(url: copy.url, size: road.size, sha256: road.sha256)
            await #expect(throws: RouteError.failed) { try await RouteEngine.shared.route(in: damaged, from: capital, to: escaldes, by: .walking) }
            try FileManager.default.removeItem(at: damaged.url)
        }
        await RouteEngine.shared.close()
    }

    @Test @MainActor func modelFindsAndForgetsARoute() async throws {
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        await model.open([try package(["routes.tar": tiles()], regions: ["AD"])])
        model.center = capital
        model.go(to: Destination(name: "Escaldes", coordinate: escaldes))
        // The start does not move with the map.
        #expect(model.origin == .point(capital))
        await model.findRoute()
        guard case let .found(route) = model.route else { Issue.record("No route"); return }
        #expect(route.meters > 1000)
        // Encamp is in the road data, but it is not in the saved map.
        model.go(to: Destination(name: nil, coordinate: encamp))
        await model.findRoute()
        if case .failed(.outside) = model.route {} else { Issue.record("The end is outside the map") }
        // A route to the selected point starts from the middle of the map.
        model.origin = .point(escaldes)
        model.go(to: Destination(name: nil, coordinate: escaldes))
        #expect(model.origin == .point(capital))
        model.removeRoute()
        #expect(model.routeQuery == nil)
        await model.open([])
        #expect(model.destination == nil)
    }

    /// The sample has the roads of Alderney with traffic on the left side.
    @Test func routesKeepToTheLeftSide() async throws {
        let roads = try (sample("alderney-routes.tar", "xz") as NSData).decompressed(using: .lzma) as Data
        let side = Data(#"{"format": 1, "side": "left"}"#.utf8)
        let area = try SavedArea(package(["routes.tar": roads, "roads.json": side], regions: ["GG"]))
        let tiles = try #require(area.routes)
        #expect(tiles.side == .left && !area.routesRefused)
        // Victoria Street is open to cars only from the first point to the second one.
        let (top, end) = (point(49.71635, -2.20325), point(49.71395, -2.20540))
        let down = try await RouteEngine.shared.route(in: tiles, from: top, to: end, by: .driving)
        let up = try await RouteEngine.shared.route(in: tiles, from: end, to: top, by: .driving)
        let walk = try await RouteEngine.shared.route(in: tiles, from: end, to: top, by: .walking)
        #expect((290 ... 340).contains(down.meters) && up.meters > 500 && walk.meters < 340)
        #expect(down.side == .left && up.steps.contains { $0.streets.contains("High Street") })
        #expect(Route.Turn.roundabout(exit: 2).symbol(.left) != Route.Turn.roundabout(exit: 2).symbol(.right))
        await RouteEngine.shared.close()
    }

    /// The facts about the roads must agree with the country.
    @Test(arguments: [(["GB"], #"{"format": 1, "side": "left"}"#, TrafficSide.left), (["GB"], #"{"format": 1, "side": "right"}"#, nil), (["GB"], "{}", nil), (["GB"], "text", nil),
                      (["AD"], #"{"format": 1, "side": "right"}"#, .right), (["AD"], #"{"format": 1, "side": "left"}"#, nil), (["FR", "GB"], #"{"format": 1, "side": "left"}"#, nil)] as [([String], String, TrafficSide?)])
    func factsConfirmTheSide(regions: [String], facts: String, side: TrafficSide?) throws {
        let area = try SavedArea(package(["routes.tar": Data("a".utf8), "roads.json": Data(facts.utf8)], regions: regions))
        #expect(area.routes?.side == side && area.routesRefused == (side == nil))
    }

    /// An older package has no facts about the side. The roads in it assume traffic on the right side.
    @Test(arguments: [(["AD"], true), (["FR", "ES"], true), (["GE"], true), (["GB"], false), (["JP"], false), (["FR", "GB"], false), (["XX"], false), (["EU"], false), ([], false), (nil, false)] as [([String]?, Bool)])
    func routesNeedTrafficOnTheRightSide(regions: [String]?, isRight: Bool) throws {
        let area = try SavedArea(package(["routes.tar": Data("a".utf8)], regions: regions))
        #expect((area.routes != nil) == isRight && area.routesRefused == !isRight)
    }

    @Test @MainActor func aLockRemovesOnlyAPrivateRoute() throws {
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        model.go(to: Destination(name: "Escaldes", coordinate: escaldes))
        model.forgetPrivateRoute()
        #expect(model.destination != nil)
        model.go(to: Destination(name: "Home", coordinate: escaldes, isPrivate: true))
        model.forgetPrivateRoute()
        #expect(model.destination == nil)
    }

    /// Another person must not see where the user wanted to go, also if the place is public.
    @Test @MainActor func theQuickCloseLeavesNothingOnTheMap() throws {
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        model.mark(Destination(name: "Person", coordinate: encamp, isPrivate: true))
        model.show(escaldes)
        model.origin = .point(encamp)
        model.go(to: Destination(name: "Shelter", coordinate: escaldes))
        let openings = model.openings
        model.forgetAll()
        #expect(model.marked == nil && model.destination == nil && model.address == nil && model.selected == nil && model.origin == .center && !model.follows)
        #expect(model.openings > openings)
        guard case .none = model.route, case .area = model.command?.action else { return #expect(Bool(false), "The map still shows the route.") }
    }

    /// The line of the route and the position of the map tell where the meeting point is, also after the user removes the route.
    @Test(arguments: [true, false]) @MainActor func aLockForgetsThePositionOfAPrivateRoute(isRemoved: Bool) async throws {
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let model = MapModel(settings: settings)
        await model.open([try package(["routes.tar": tiles()], regions: ["AD"])])
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Canvas(model: model))
        window.isHidden = false
        defer { window.isHidden = true }
        func find(_ view: UIView) -> MLNMapView? { view as? MLNMapView ?? view.subviews.lazy.compactMap(find).first }
        func wait(_ condition: () -> Bool) async throws {
            let end = ContinuousClock.now + .seconds(20)
            while !condition(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        }
        let root = try #require(window.rootViewController)
        try await wait { model.isDrawn }
        let map = try #require(find(root.view))
        let middle = try #require(model.area).header.center

        // The position after a public route stays.
        model.center = capital
        model.go(to: Destination(name: "Escaldes", coordinate: escaldes))
        await model.findRoute()
        model.showRoute()
        try await wait { map.centerCoordinate.meters(to: middle) > 300 && model.center != nil }
        model.forgetPrivateRoute()
        #expect(model.command != nil && model.destination != nil)

        model.go(to: Destination(name: "Test", coordinate: escaldes, isPrivate: true))
        await model.findRoute()
        guard case let .found(route) = model.route else { Issue.record("No route"); return }
        #expect(route.line.count > 1)
        model.showRoute()
        try await Task.sleep(for: .seconds(1))
        #expect(map.centerCoordinate.meters(to: middle) > 300)
        if isRemoved { model.removeRoute() }
        model.forgetPrivateRoute()
        if case .fit = model.command?.action { Issue.record("The line of the route stays in the memory") }
        #expect(model.origin == .center)
        try await wait { map.centerCoordinate.meters(to: middle) < 50 }
        #expect(map.centerCoordinate.meters(to: middle) < 50)
        #expect(model.start.meters(to: middle) < 50)
    }

    private struct Canvas: View {
        let model: MapModel
        var body: some View {
            if case let .ready(area, glyphs) = model.state {
                MapCanvas(area: area, glyphs: glyphs, model: model, pins: [], destination: nil, line: []) { _ in }
            }
        }
    }

    /// The list of places and the map both open this screen.
    @Test @MainActor func aLockClosesOnlyAPrivateRoute() async throws {
        let session = Session()
        let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
        await session.unlock(.suggested) { _ in vault }
        let name = "map-\(UUID().uuidString)"
        let settings = try #require(UserDefaults(suiteName: name))
        defer { settings.removePersistentDomain(forName: name) }
        let area = try SavedArea(package(["routes.tar": tiles()], regions: ["AD"]))
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        var closed: [String] = []
        let windows = [true, false].map { isPrivate in
            let window = UIWindow(windowScene: scene)
            let destination = Destination(name: "Home", coordinate: escaldes, isPrivate: isPrivate)
            let view = RouteView(model: MapModel(settings: settings), area: area, destination: destination) { closed.append(isPrivate ? "private" : "public") }
            window.rootViewController = UIHostingController(rootView: NavigationStack { view }.environment(session))
            window.isHidden = false
            return window
        }
        defer { windows.forEach { $0.isHidden = true } }
        try await Task.sleep(for: .milliseconds(300))
        #expect(closed.isEmpty)
        // The rhythm for CPR hides the plan, and its guide must stay open above the route.
        session.hide()
        try await Task.sleep(for: .milliseconds(300))
        #expect(closed.isEmpty)
        session.lock()
        let end = ContinuousClock.now + .seconds(10)
        while closed.isEmpty, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
        #expect(closed == ["private"])
    }

    @Test func linesAreDecoded() {
        // The example of the format with six decimal places.
        #expect(RouteEngine.points("_izlhA~rlgdF_{geC~ywl@_kwzCn`{nI").map { [$0.latitude, $0.longitude] } == [[38.5, -120.2], [40.7, -120.95], [43.252, -126.453]])
        #expect(RouteEngine.points("").isEmpty && RouteEngine.points("_").isEmpty && RouteEngine.points("\u{1}~~~~~~~~~~~~~~~~").isEmpty)
    }
}
