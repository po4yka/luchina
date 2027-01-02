import CoreLocation
import Foundation
import RouteLibrary

enum RouteMode: String, CaseIterable, Sendable {
    case walking = "pedestrian"
    case driving = "auto"
}

enum RouteError: Error, Equatable {
    case outside
    case noRoad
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
        var point = 0
    }

    let meters: Double
    let seconds: Double
    let line: [CLLocationCoordinate2D]
    let steps: [Step]
    let startGap: Double
    let endGap: Double
    var side = TrafficSide.right
}

enum TrafficSide: String, Decodable, Sendable { case left, right }

struct RouteTiles: Equatable, Sendable {
    private struct Facts: Decodable {
        let format: Int
        let side: TrafficSide
    }

    let url: URL
    let size: Int64
    let sha256: String
    var side = TrafficSide.right

    private static let leftSide = Set("""
    GB IE MT CY IM JE GG ZA NA BW ZW ZM MZ MW TZ KE UG LS SZ MU SC SH JP TH MY SG ID BN TL IN PK BD LK NP BT MV HK MO \
    AU NZ PG SB FJ TO WS KI TV NR CK NU TK NF PN CX CC GY SR JM BS BB TT LC VC GD DM AG KN AI MS KY TC VG VI BM FK IO GS
    """.split(separator: " ").map(String.init))

    static func side(of regions: [String]?) -> TrafficSide? {
        guard let regions, !regions.isEmpty else { return nil }
        let known = Set(Locale.Region.isoRegions.filter(\.subRegions.isEmpty).map(\.identifier))
        guard regions.allSatisfy(known.contains) else { return nil }
        let left = regions.filter(leftSide.contains).count
        return left == 0 ? .right : left == regions.count ? .left : nil
    }

    static func side(of regions: [String]?, facts: Data?) -> TrafficSide? {
        guard let side = side(of: regions) else { return nil }
        guard let facts else { return side == .right ? .right : nil }
        guard let facts = try? JSONDecoder().decode(Facts.self, from: facts), facts.format == 1, facts.side == side else { return nil }
        return side
    }
}

actor RouteEngine {
    static let shared = RouteEngine()
    private static let roadLimit = 1000
    private var open: (tiles: RouteTiles, engine: UnsafeMutableRawPointer)?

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

    static func setup(_ tiles: URL) throws -> Data {
        guard let url = Bundle.main.url(forResource: "routes", withExtension: "json"),
              var setup = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any],
              var files = setup["mjolnir"] as? [String: Any] else { throw RouteError.failed }
        files["tile_extract"] = tiles.path
        setup["mjolnir"] = files
        return try JSONSerialization.data(withJSONObject: setup)
    }

    private static func linkTimeZones() throws {
        guard let zones = Bundle.main.url(forResource: "TimeZones", withExtension: nil) else { throw RouteError.failed }
        let link = URL.libraryDirectory.appending(path: "tzdata")
        try? FileManager.default.removeItem(at: link)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: zones)
    }

    private struct Failure: Decodable {
        let code: Int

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
        let directions_type = "maneuvers"
    }

    private static func request(_ start: CLLocationCoordinate2D, _ end: CLLocationCoordinate2D, _ mode: RouteMode) throws -> String {
        let points = [start, end].map { Request.Point(lat: $0.latitude, lon: $0.longitude) }
        return try String(decoding: JSONEncoder().encode(Request(locations: points, costing: mode.rawValue)), as: UTF8.self)
    }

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
                var point = min(max(first + (step.begin_shape_index ?? 0), steps.last?.point ?? 0), max(0, line.count - 1))
                if step.type == 26 { turn = .roundabout(exit: step.roundabout_exit_count) }
                if step.type == 27, let entry = steps.last, case .roundabout = entry.turn {
                    (turn, meters, seconds, point) = (entry.turn, meters + entry.meters, seconds + entry.seconds, entry.point)
                    steps.removeLast()
                }
                steps.append(.init(id: steps.count, turn: turn, streets: step.street_names ?? [], meters: meters, seconds: seconds, point: point))
            }
        }
        guard let first = line.first, let last = line.last, line.allSatisfy(CLLocationCoordinate2DIsValid) else { throw RouteError.failed }
        return Route(meters: trip.summary.length * 1000, seconds: trip.summary.time, line: line, steps: steps,
                     startGap: start.meters(to: first), endGap: last.meters(to: end), side: side)
    }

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
