import CoreLocation
import Foundation
import Valhalla
import ValhallaConfigModels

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
    }

    let meters: Double
    let seconds: Double
    let line: [CLLocationCoordinate2D]
    let steps: [Step]
    /// The distances in a straight line from the start to the road, and from the road to the end.
    let startGap: Double
    let endGap: Double
}

/// Finds routes with the `routes.tar` file of a map package. The file has the tiles of Valhalla, and the engine reads no other data.
actor RouteEngine {
    static let shared = RouteEngine()
    /// A person sees a longer distance to the nearest road as an error of the data.
    private static let roadLimit = 1000
    private var open: (url: URL, engine: Valhalla)?

    /// The engine keeps the file open, so close it before the package is removed.
    func close() {
        open?.engine.close()
        open = nil
    }

    func route(in tiles: URL, from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D, by mode: RouteMode) throws(RouteError) -> Route {
        guard start.meters(to: end) >= 1 else { throw .samePoint }
        do {
            let engine = try engine(tiles)
            let answer = try engine.route(rawRequest: Self.request(start, end, mode))
            return try Self.route(Data(answer.utf8), start, end)
        } catch let ValhallaError.valhallaError(code, _) {
            // https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/#http-status-codes-and-conditions
            switch code {
            case 171: throw .noRoad
            case 170, 441, 442, 443: throw .noRoute
            case 154: throw .tooFar
            default: throw .failed
            }
        } catch {
            throw .failed
        }
    }

    private func engine(_ tiles: URL) throws -> Valhalla {
        if let open, open.url == tiles { return open.engine }
        close()
        // The engine ignores a damaged file, and then it finds no road at all.
        let file = try FileHandle(forReadingFrom: tiles)
        defer { try? file.close() }
        let start = try file.read(upToCount: 512) ?? Data()
        guard start.count == 512, start[257 ..< 262] == Data("ustar".utf8), try file.seekToEnd() % 512 == 0 else { throw RouteError.failed }
        let engine = try Valhalla(Self.setup(tiles), configName: "routes.json")
        open = (tiles, engine)
        return engine
    }

    /// The default values of the library have no address of a server.
    static func setup(_ tiles: URL) throws -> ValhallaConfig { try ValhallaConfig(tileExtractTar: tiles) }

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
            struct Maneuver: Decodable { let type: Int, length: Double, street_names: [String]?, roundabout_exit_count: Int? }
            struct Leg: Decodable { let shape: String, maneuvers: [Maneuver] }
            let summary: Summary
            let legs: [Leg]
        }

        let trip: Trip
    }

    static func route(_ data: Data, _ start: CLLocationCoordinate2D, _ end: CLLocationCoordinate2D) throws -> Route {
        let trip = try JSONDecoder().decode(Answer.self, from: data).trip
        let line = trip.legs.flatMap { points($0.shape) }
        // The map stops the app if a coordinate is not valid.
        guard let first = line.first, let last = line.last, line.allSatisfy(CLLocationCoordinate2DIsValid) else { throw RouteError.failed }
        var steps: [Route.Step] = []
        for step in trip.legs.flatMap(\.maneuvers) {
            var (turn, meters) = (turn(step.type), step.length * 1000)
            if step.type == 26 { turn = .roundabout(exit: step.roundabout_exit_count) }
            // The way into a roundabout and the way out of it are one step for a person.
            if step.type == 27, let entry = steps.last, case .roundabout = entry.turn {
                (turn, meters) = (entry.turn, meters + entry.meters)
                steps.removeLast()
            }
            steps.append(.init(id: steps.count, turn: turn, streets: step.street_names ?? [], meters: meters))
        }
        return Route(meters: trip.summary.length * 1000, seconds: trip.summary.time, line: line, steps: steps,
                     startGap: start.meters(to: first), endGap: last.meters(to: end))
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
