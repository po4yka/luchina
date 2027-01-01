import CoreLocation
import Foundation

/// One measured position.
struct Fix: Equatable, Sendable {
    /// A worse position cannot tell if a person is on the way.
    static let goodAccuracy = 50.0

    let latitude: Double
    let longitude: Double
    let accuracy: Double
    var speed: Double?
    let date: Date

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
    var isGood: Bool { accuracy <= Self.goodAccuracy }
    var point: GeoPoint { GeoPoint(latitude: latitude, longitude: longitude, accuracy: accuracy.rounded(.up), date: date) }
}

extension CLLocationCoordinate2D {
    /// The direction to the other point in degrees from north.
    func bearing(to other: Self) -> Double {
        let (a, b) = (latitude * .pi / 180, other.latitude * .pi / 180)
        let turn = (other.longitude - longitude) * .pi / 180
        let angle = atan2(sin(turn) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(turn)) * 180 / .pi
        return angle < 0 ? angle + 360 : angle
    }
}

/// A line on the ground with the distance of each point from the start.
struct PathLine: Sendable {
    struct Match: Equatable, Sendable {
        /// The distance from the start of the line.
        let along: Double
        /// The distance between the position and the line.
        let deviation: Double
    }

    let points: [CLLocationCoordinate2D]
    let distances: [Double]
    var length: Double { distances.last ?? 0 }

    init(_ points: [CLLocationCoordinate2D]) {
        self.points = points
        var (sum, distances) = (0.0, [Double]())
        distances.reserveCapacity(points.count)
        for index in points.indices {
            if index > 0 { sum += points[index - 1].meters(to: points[index]) }
            distances.append(sum)
        }
        self.distances = distances
    }

    /// The nearest point of the line between two distances from its start.
    func match(_ place: CLLocationCoordinate2D, in range: ClosedRange<Double>? = nil) -> Match? {
        guard let first = points.first else { return nil }
        guard points.count > 1 else { return Match(along: 0, deviation: first.meters(to: place)) }
        let range = range ?? 0 ... length
        // A flat plane around the position. The error is less than one meter for the distances that matter.
        let height = 111_195.0
        let width = height * cos(place.latitude * .pi / 180)
        func flat(_ point: CLLocationCoordinate2D) -> (x: Double, y: Double) {
            var east = point.longitude - place.longitude
            if east > 180 { east -= 360 } else if east < -180 { east += 360 }
            return (east * width, (point.latitude - place.latitude) * height)
        }
        var best: Match?
        var index = max(1, segment(at: range.lowerBound))
        while index < points.count, distances[index - 1] <= range.upperBound {
            let (a, b) = (flat(points[index - 1]), flat(points[index]))
            let (x, y) = (b.x - a.x, b.y - a.y)
            let square = x * x + y * y
            let share = square == 0 ? 0 : min(1, max(0, -(a.x * x + a.y * y) / square))
            let deviation = hypot(a.x + share * x, a.y + share * y)
            if deviation < best?.deviation ?? .infinity {
                best = Match(along: distances[index - 1] + share * (distances[index] - distances[index - 1]), deviation: deviation)
            }
            index += 1
        }
        return best
    }

    /// The number of the first point that is not before this distance.
    private func segment(at along: Double) -> Int {
        var (low, high) = (0, max(0, distances.count - 1))
        while low < high {
            let middle = (low + high) / 2
            if distances[middle] < along { low = middle + 1 } else { high = middle }
        }
        return low
    }

    func point(at along: Double) -> CLLocationCoordinate2D? {
        guard let last = points.last else { return nil }
        let index = segment(at: along)
        guard index > 0 else { return points.first }
        guard along < length else { return last }
        let (a, b) = (points[index - 1], points[index])
        let size = distances[index] - distances[index - 1]
        let share = size == 0 ? 0 : (along - distances[index - 1]) / size
        return .init(latitude: a.latitude + share * (b.latitude - a.latitude), longitude: a.longitude + share * (b.longitude - a.longitude))
    }
}

/// Follows a position along a line. It does not jump to another part of the line that crosses or touches the same road.
struct LineFollower: Sendable {
    let line: PathLine
    /// A person is off the line after this distance. A less accurate position needs more.
    let limit: Double
    private(set) var match: PathLine.Match?
    private(set) var isOff = false
    private var last: Fix?
    private var offSince: (date: Date, count: Int)?

    init(line: PathLine, limit: Double) { (self.line, self.limit) = (line, limit) }

    var along: Double { match?.along ?? 0 }
    var remaining: Double { max(0, line.length - along) }

    /// Returns false if the position is too inaccurate to use.
    @discardableResult
    mutating func update(_ fix: Fix) -> Bool {
        guard fix.isGood, last.map({ fix.date > $0.date }) ?? true else { return false }
        let allowed = max(limit, fix.accuracy * 1.5)
        let next: PathLine.Match?
        if let match, let last {
            // The fastest legal drive moves about 50 m in one second.
            let reach = 100 + 50 * min(120, fix.date.timeIntervalSince(last.date))
            let time = fix.date.timeIntervalSince(last.date)
            // At a sharp turn, a later part of the line can be next to this one. The likely part of the line counts first.
            let step = last.coordinate.meters(to: fix.coordinate) * 1.5
            let likely = time <= 10 ? line.match(fix.coordinate, in: max(0, match.along - 30) ... match.along + 30 + step) : nil
            let near = if let likely, likely.deviation <= allowed { likely as PathLine.Match? } else { line.match(fix.coordinate, in: max(0, match.along - 100) ... match.along + reach) }
            if let near, near.deviation <= allowed {
                next = near
            } else {
                // The user can come back at another part of the line.
                let any = line.match(fix.coordinate)
                next = if let any, any.deviation <= allowed { any } else { near ?? any }
            }
        } else {
            // The end of a round trip is next to its start, so the start counts first.
            let near = line.match(fix.coordinate, in: 0 ... 200)
            next = if let near, near.deviation <= allowed { near } else { line.match(fix.coordinate) }
        }
        guard let next else { return false }
        last = fix
        if next.deviation <= allowed {
            (match, isOff, offSince) = (next, false, nil)
        } else {
            // One wrong position between two buildings is not a deviation.
            offSince = offSince.map { ($0.date, $0.count + 1) } ?? (fix.date, 1)
            if let offSince, offSince.count >= 3, fix.date.timeIntervalSince(offSince.date) >= 4 { isOff = true }
            match = PathLine.Match(along: isOff ? next.along : match?.along ?? next.along, deviation: next.deviation)
        }
        return true
    }
}

/// The state of a person on a calculated route.
struct RouteGuide: Sendable {
    enum Event: Equatable, Sendable {
        /// The number of the step, the distance to it, and if the turn is now.
        case turn(step: Int, meters: Double, isNow: Bool)
        case left, returned, arrived
    }

    let route: Route
    let mode: RouteMode
    private(set) var follower: LineFollower
    private(set) var hasArrived = false
    /// The distance of each turn from the start of the line.
    private let turns: [Double]
    /// How many of the two announcements of each step are done.
    private var announced: [Int]

    init(route: Route, mode: RouteMode) {
        (self.route, self.mode) = (route, mode)
        let line = PathLine(route.line)
        follower = LineFollower(line: line, limit: mode == .walking ? 30 : 40)
        turns = route.steps.map { line.distances.indices.contains($0.point) ? line.distances[$0.point] : line.length }
        announced = Array(repeating: 0, count: route.steps.count)
    }

    /// The step that the person does next. A person who did not move yet sees the first turn and not the start.
    var nextStep: Int? {
        guard !hasArrived else { return nil }
        return route.steps.indices.first { $0 > 0 && turns[$0] > follower.along + 1 } ?? route.steps.indices.last
    }

    var metersToNext: Double { nextStep.map { max(0, turns[$0] - follower.along) } ?? 0 }
    var remaining: Double { follower.remaining }

    /// The rest of the current step and all later steps, without stops.
    var remainingSeconds: Double {
        guard let next = nextStep else { return 0 }
        let later = route.steps[next...].reduce(0) { $0 + $1.seconds }
        let (step, start) = (route.steps[max(0, next - 1)], turns[max(0, next - 1)])
        let size = turns[next] - start
        return later + (size > 0 ? step.seconds * min(1, metersToNext / size) : 0)
    }

    mutating func update(_ fix: Fix) -> [Event] {
        guard !hasArrived else { return [] }
        let wasOff = follower.isOff
        guard follower.update(fix) else { return [] }
        if follower.isOff { return wasOff ? [] : [.left] }
        var events: [Event] = wasOff ? [.returned] : []
        // A single position beside the line moves nothing.
        guard let match = follower.match, match.deviation <= max(follower.limit, fix.accuracy * 1.5) else { return events }
        if remaining <= (mode == .walking ? 15 : 25) {
            hasArrived = true
            return events + [.arrived]
        }
        guard let next = nextStep, next < route.steps.count - 1 || route.steps.count == 1 else { return events }
        let speed = max(fix.speed ?? 0, mode == .walking ? 1.2 : 8)
        let now = mode == .walking ? 15 : max(40, speed * 6)
        let early = mode == .walking ? 60 : max(200, speed * 25)
        let stage = metersToNext <= now ? 2 : metersToNext <= early ? 1 : 0
        if stage > announced[next] {
            announced[next] = stage
            events.append(.turn(step: next, meters: metersToNext, isNow: stage == 2))
        }
        return events
    }
}

/// The state of a person who goes back along a recorded track.
struct TrackGuide: Sendable {
    enum Event: Equatable, Sendable { case left, returned, gap, arrived }

    private(set) var follower: LineFollower
    private(set) var hasArrived = false
    /// The recorded parts in the order of the way back.
    let parts: [[CLLocationCoordinate2D]]
    /// The parts of the way without a recorded position, as distances from the start of the way back.
    let gaps: [ClosedRange<Double>]
    private var announcedGaps = 0
    private var announcedOff = false
    private(set) var position: CLLocationCoordinate2D?

    /// - Parameter parts: the recorded parts in the order of the recording.
    init?(_ parts: [[CLLocationCoordinate2D]]) {
        let back = parts.filter { !$0.isEmpty }.reversed().map { Array($0.reversed()) }
        let line = PathLine(back.flatMap(\.self))
        guard line.points.count > 1, line.length > 0 else { return nil }
        var (gaps, count) = ([ClosedRange<Double>](), 0)
        for part in back.dropLast() {
            count += part.count
            gaps.append(line.distances[count - 1] ... line.distances[count])
        }
        (self.gaps, self.parts) = (gaps, back)
        follower = LineFollower(line: line, limit: 30)
    }

    var remaining: Double { follower.remaining }
    var deviation: Double? { follower.match?.deviation }
    /// The person is in a part that the iPhone did not record.
    var isInGap: Bool { gaps.contains { $0.contains(follower.along) && $0.upperBound > $0.lowerBound && follower.along < $0.upperBound } }

    /// A gap has no known way, so nobody can leave it.
    var isOff: Bool { follower.isOff && !isInGap }

    /// The point to go to: the track itself after a deviation, the next recorded point in a gap, else a point that is some steps ahead.
    var target: CLLocationCoordinate2D? {
        if let gap = gaps.first(where: { $0.contains(follower.along) && follower.along < $0.upperBound }) { return follower.line.point(at: gap.upperBound) }
        return follower.line.point(at: follower.isOff ? follower.along : min(follower.line.length, follower.along + 25))
    }

    var bearing: Double? {
        guard let position, let target, position.meters(to: target) >= 1 else { return nil }
        return position.bearing(to: target)
    }

    mutating func update(_ fix: Fix) -> [Event] {
        guard !hasArrived else { return [] }
        guard follower.update(fix) else { return [] }
        position = fix.coordinate
        if isOff, !announcedOff {
            announcedOff = true
            return [.left]
        }
        if follower.isOff { return [] }
        var events: [Event] = announcedOff ? [.returned] : []
        announcedOff = false
        if remaining <= 15, (deviation ?? .infinity) <= 30 {
            hasArrived = true
            return events + [.arrived]
        }
        let passed = gaps.count { $0.lowerBound <= follower.along + 20 }
        if passed > announcedGaps {
            announcedGaps = passed
            if let gap = gaps.prefix(passed).last, follower.along < gap.upperBound { events.append(.gap) }
        }
        return events
    }
}
