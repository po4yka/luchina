import CoreLocation
import Foundation
import RouteLibrary

enum RouteMode: String, CaseIterable, Sendable {
    case walking = "pedestrian"
    case driving = "auto"
}

enum RouteError: Error, Equatable {
    /// The start or the end is not in the saved area.
    case outside
    /// No road or path is near the start or the end.
    case noRoad
    /// The roads in the saved area do not connect the two points.
    case noRoute
    case tooFar
    case samePoint
    case failed
}

struct Route: Sendable {
    enum Turn: Equatable, Sendable { case start, straight, slightRight, right, sharpRight, uTurn, sharpLeft, left, slightLeft, roundabout(exit: Int?), ferry, stairs, end }

    struct Step: Identifiable, Sendable {
        let id: Int
        let turn: Turn
        let streets: [String]
        let meters: Double
        var seconds = 0.0
        /// The number of the point of `line` where the step starts.
        var point = 0
    }

    let meters: Double
    let seconds: Double
    let line: [CLLocationCoordinate2D]
    let steps: [Step]
    /// The distances in a straight line from the start to the road, and from the road to the end.
    let startGap: Double
    let endGap: Double
    /// Cars go around a roundabout clockwise only if the traffic is on the left side.
    var side = TrafficSide.right
}

enum TrafficSide: String, Decodable, Sendable { case left, right }

/// The road tiles of an installed map. The engine trusts the offsets in this file, so the file must have the size and the hash of the signed manifest.
struct RouteTiles: Equatable, Sendable {
    /// `roads.json` of the package. `scripts/build-routes.py` writes it after it checks the side at each crossing.
    private struct Facts: Decodable {
        let format: Int
        let side: TrafficSide
    }

    let url: URL
    let size: Int64
    let sha256: String
    var side = TrafficSide.right

    /// Countries and territories with traffic on the left side. `scripts/build-routes.py` has the same list.
    private static let leftSide = Set("""
    GB IE MT CY IM JE GG ZA NA BW ZW ZM MZ MW TZ KE UG LS SZ MU SC SH JP TH MY SG ID BN TL IN PK BD LK NP BT MV HK MO \
    AU NZ PG SB FJ TO WS KI TV NR CK NU TK NF PN CX CC GY SR JM BS BB TT LC VC GD DM AG KN AI MS KY TC VG VI BM FK IO GS
    """.split(separator: " ").map(String.init))

    /// The side of an area, or `nil` if a country is unknown or if the countries have different sides.
    /// Then the map gives no routes, because a wrong side can lead a person into the opposite traffic.
    static func side(of regions: [String]?) -> TrafficSide? {
        guard let regions, !regions.isEmpty else { return nil }
        // A group such as EU has countries with both sides.
        let known = Set(Locale.Region.isoRegions.filter(\.subRegions.isEmpty).map(\.identifier))
        guard regions.allSatisfy(known.contains) else { return nil }
        let left = regions.filter(leftSide.contains).count
        return left == 0 ? .right : left == regions.count ? .left : nil
    }

    /// The side of the area if the road tiles have the same side. Earlier packages have no facts, and their tiles always have the right side.
    static func side(of regions: [String]?, facts: Data?) -> TrafficSide? {
        guard let side = side(of: regions) else { return nil }
        guard let facts else { return side == .right ? .right : nil }
        guard let facts = try? JSONDecoder().decode(Facts.self, from: facts), facts.format == 1, facts.side == side else { return nil }
        return side
    }
}

/// Finds routes with the `routes.tar` file of a map package. The file has the tiles of Valhalla, and the engine reads no other data.
actor RouteEngine {
    static let shared = RouteEngine()
    /// A person sees a longer distance to the nearest road as an error of the data.
    private static let roadLimit = 1000
    private var open: (tiles: RouteTiles, engine: UnsafeMutableRawPointer)?

    /// The engine keeps the file open, so close it before the package is removed.
    func close() {
        if let open { route_library_close(open.engine) }
        open = nil
    }

    func route(in tiles: RouteTiles, from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D, by mode: RouteMode) throws(RouteError) -> Route {
        guard start.meters(to: end) >= 1 else { throw .samePoint }
        do {
            guard let text = try route_library_route(engine(tiles), Self.request(start, end, mode)) else { throw RouteError.failed }
            defer { free(text) }
            let answer = Data(bytes: text, count: strlen(text))
            if let failure = try? JSONDecoder().decode(Failure.self, from: answer) { throw failure.error }
            return try Self.route(answer, start, end, side: tiles.side)
        } catch let error as RouteError {
            throw error
        } catch {
            throw .failed
        }
    }

    private func engine(_ tiles: RouteTiles) throws -> UnsafeMutableRawPointer {
        if let open, open.tiles == tiles { return open.engine }
        close()
        guard try packageHash(tiles.url) == (tiles.size, tiles.sha256) else { throw RouteError.failed }
        try Self.linkTimeZones()
        let setup = URL.temporaryDirectory.appending(path: "routes.json")
        try Self.setup(tiles.url).write(to: setup, options: .atomic)
        guard let engine = route_library_open(setup.path) else { throw RouteError.failed }
        open = (tiles, engine)
        return engine
    }

    /// `routes.json` has the default values of valhalla-mobile without servers and with less memory.
    static func setup(_ tiles: URL) throws -> Data {
        guard let url = Bundle.main.url(forResource: "routes", withExtension: "json"),
              var setup = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any],
              var files = setup["mjolnir"] as? [String: Any] else { throw RouteError.failed }
        files["tile_extract"] = tiles.path
        setup["mjolnir"] = files
        return try JSONSerialization.data(withJSONObject: setup)
    }

    /// The engine reads the time zones only from this folder. Without them it reports that no road is near.
    private static func linkTimeZones() throws {
        guard let zones = Bundle.main.url(forResource: "TimeZones", withExtension: nil) else { throw RouteError.failed }
        let link = URL.libraryDirectory.appending(path: "tzdata")
        // The folder of the app changes with each update.
        try? FileManager.default.removeItem(at: link)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: zones)
    }

    private struct Failure: Decodable {
        let code: Int

        /// https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/#http-status-codes-and-conditions
        var error: RouteError {
            switch code {
            case 171: .noRoad
            case 170, 441, 442, 443: .noRoute
            case 154: .tooFar
            default: .failed
            }
        }
    }

    private struct Request: Encodable {
        struct Point: Encodable {
            let lat: Double
            let lon: Double
            let search_cutoff = roadLimit
        }

        let locations: [Point]
        let costing: String
        let units = "kilometers"
        // The app has its own words for the turns, in each interface language.
        let directions_type = "maneuvers"
    }

    private static func request(_ start: CLLocationCoordinate2D, _ end: CLLocationCoordinate2D, _ mode: RouteMode) throws -> String {
        let points = [start, end].map { Request.Point(lat: $0.latitude, lon: $0.longitude) }
        return try String(decoding: JSONEncoder().encode(Request(locations: points, costing: mode.rawValue)), as: UTF8.self)
    }

    // MARK: Answer

    private struct Answer: Decodable {
        struct Trip: Decodable {
            struct Summary: Decodable { let length: Double, time: Double }
            struct Maneuver: Decodable { let type: Int, length: Double, time: Double?, begin_shape_index: Int?, street_names: [String]?, roundabout_exit_count: Int? }
            struct Leg: Decodable { let shape: String, maneuvers: [Maneuver] }
            let summary: Summary
            let legs: [Leg]
        }

        let trip: Trip
    }

    static func route(_ data: Data, _ start: CLLocationCoordinate2D, _ end: CLLocationCoordinate2D, side: TrafficSide = .right) throws -> Route {
        let trip = try JSONDecoder().decode(Answer.self, from: data).trip
        var line: [CLLocationCoordinate2D] = []
        var steps: [Route.Step] = []
        for leg in trip.legs {
            let first = line.count
            line += points(leg.shape)
            for step in leg.maneuvers {
                var (turn, meters, seconds) = (turn(step.type), step.length * 1000, step.time ?? 0)
                // The place of a turn must be in the line.
                var point = min(max(first + (step.begin_shape_index ?? 0), steps.last?.point ?? 0), max(0, line.count - 1))
                if step.type == 26 { turn = .roundabout(exit: step.roundabout_exit_count) }
                // The way into a roundabout and the way out of it are one step for a person.
                if step.type == 27, let entry = steps.last, case .roundabout = entry.turn {
                    (turn, meters, seconds, point) = (entry.turn, meters + entry.meters, seconds + entry.seconds, entry.point)
                    steps.removeLast()
                }
                steps.append(.init(id: steps.count, turn: turn, streets: step.street_names ?? [], meters: meters, seconds: seconds, point: point))
            }
        }
        // The map stops the app if a coordinate is not valid.
        guard let first = line.first, let last = line.last, line.allSatisfy(CLLocationCoordinate2DIsValid) else { throw RouteError.failed }
        return Route(meters: trip.summary.length * 1000, seconds: trip.summary.time, line: line, steps: steps,
                     startGap: start.meters(to: first), endGap: last.meters(to: end), side: side)
    }

    /// The types of https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/#trip-legs-and-maneuvers
    private static func turn(_ type: Int) -> Route.Turn {
        switch type {
        case 1 ... 3: .start
        case 4 ... 6: .end
        case 9, 18, 20, 23, 37: .slightRight
        case 10: .right
        case 11: .sharpRight
        case 12, 13: .uTurn
        case 14: .sharpLeft
        case 15: .left
        case 16, 19, 21, 24, 38: .slightLeft
        case 26, 27: .roundabout(exit: nil)
        case 28, 29: .ferry
        case 40: .stairs
        default: .straight
        }
    }

    /// Reads a line in the polyline format with six decimal places.
    static func points(_ text: String) -> [CLLocationCoordinate2D] {
        var bytes = text.utf8.makeIterator()
        func number() -> Int? {
            var (result, shift) = (0, 0)
            while let byte = bytes.next() {
                guard byte >= 63, shift < 60 else { return nil }
                result |= ((Int(byte) - 63) & 31) << shift
                shift += 5
                if byte < 95 { return result & 1 == 1 ? ~(result >> 1) : result >> 1 }
            }
            return nil
        }
        var (latitude, longitude) = (0, 0)
        var points: [CLLocationCoordinate2D] = []
        while let north = number(), let east = number() {
            latitude &+= north
            longitude &+= east
            points.append(.init(latitude: Double(latitude) / 1e6, longitude: Double(longitude) / 1e6))
        }
        return points
    }
}
