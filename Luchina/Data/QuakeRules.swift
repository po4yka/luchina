import Foundation
import simd

/// A rectangle on the floor in metres.
struct FloorRectangle: Equatable {
    let center: SIMD2<Double>
    /// The direction of the width.
    let axis: SIMD2<Double>
    let width: Double
    let depth: Double

    init(center: FloorPoint, angle: Double, width: Double, depth: Double) {
        self.center = [center.x, center.y]
        axis = [cos(angle), sin(angle)]
        self.width = width
        self.depth = depth
    }

    private init(_ source: Self, width: Double, depth: Double) {
        center = source.center
        axis = source.axis
        self.width = width
        self.depth = depth
    }

    func expanded(width: Double, depth: Double) -> Self { Self(self, width: self.width + 2 * width, depth: self.depth + 2 * depth) }

    var corners: [SIMD2<Double>] {
        let across = axis * (width / 2)
        let along = SIMD2(-axis.y, axis.x) * (depth / 2)
        return [center + across + along, center - across + along, center - across - along, center + across - along]
    }

    /// The shortest distance between two rectangles. It is zero if they touch.
    func distance(to other: Self) -> Double {
        let mine = corners, theirs = other.corners
        if Self.overlap(mine, theirs, axes: [axis, SIMD2(-axis.y, axis.x), other.axis, SIMD2(-other.axis.y, other.axis.x)]) { return 0 }
        return min(Self.nearest(mine, theirs), Self.nearest(theirs, mine))
    }

    private static func overlap(_ first: [SIMD2<Double>], _ second: [SIMD2<Double>], axes: [SIMD2<Double>]) -> Bool {
        axes.allSatisfy { axis in
            let a = first.map { simd_dot($0, axis) }, b = second.map { simd_dot($0, axis) }
            guard let aMin = a.min(), let aMax = a.max(), let bMin = b.min(), let bMax = b.max() else { return false }
            return aMin <= bMax && bMin <= aMax
        }
    }

    private static func nearest(_ points: [SIMD2<Double>], _ shape: [SIMD2<Double>]) -> Double {
        var result = Double.infinity
        for point in points {
            for index in shape.indices {
                let start = shape[index], edge = shape[(index + 1) % shape.count] - start
                let length = simd_length_squared(edge)
                let part = length > 0 ? min(1, max(0, simd_dot(point - start, edge) / length)) : 0
                result = min(result, simd_distance(point, start + edge * part))
            }
        }
        return result
    }
}

/// These limits select the things to look at. They have no source and are not safety limits.
/// A thing outside a limit is not safe because of that.
enum QuakeLimits {
    /// The top of the furniture above the floor. A cupboard that hangs on the wall counts too.
    static let tall = 1.2
    static let window = 1.0
    /// Furniture can also move or tip to the side.
    static let side = 0.5
}

/// One thing that a rule found in a scanned room.
struct QuakeFinding: Equatable, Identifiable {
    /// The sizes for the reason in the list.
    enum Measure: Equatable { case size(width: Double, top: Double), gap(Double), none }

    let topic: QuakeTopic
    /// The furniture in the scan.
    let items: [UUID]
    let measure: Measure

    var id: String { ([topic.rawValue] + items.map(\.uuidString).sorted()).joined(separator: ":") }
}

extension ScannedRoom {
    /// The things to look at. An empty list does not mean that the room is safe.
    var quakeFindings: [QuakeFinding] {
        let tall = items.filter { [.storage, .refrigerator].contains($0.kind) && $0.top >= QuakeLimits.tall }
        let windows = surfaces.filter { $0.kind == .window }
        let exits = surfaces.filter { [.door, .opening].contains($0.kind) }
        let beds = items.filter { $0.kind == .bed }
        // Chairs move often, so all seats together give one line.
        let seats = items.filter { [.sofa, .chair].contains($0.kind) }

        func one(_ topic: QuakeTopic, _ item: Item) -> QuakeFinding { QuakeFinding(topic: topic, items: [item.id], measure: item.quakeSize) }
        func window(_ topic: QuakeTopic, _ group: [Item]) -> QuakeFinding? {
            let near = group.compactMap { item -> (id: UUID, gap: Double)? in
                guard let gap = windows.map({ $0.floor.distance(to: item.floor) }).min(), gap <= QuakeLimits.window else { return nil }
                return (item.id, gap)
            }
            guard let gap = near.map(\.gap).min() else { return nil }
            return QuakeFinding(topic: topic, items: near.map(\.id), measure: .gap(gap))
        }

        var result = tall.filter { $0.kind == .storage }.map { one(.tall, $0) }
        result += items.filter { $0.kind == .refrigerator }.map { one(.fridge, $0) }
        result += items.filter { $0.kind == .television }.map { QuakeFinding(topic: .television, items: [$0.id], measure: .none) }
        result += beds.compactMap { window(.bedWindow, [$0]) }
        for piece in tall {
            let reach = piece.quakeReach
            if beds.contains(where: { reach.distance(to: $0.floor) == 0 }) { result.append(one(.bedTall, piece)) }
        }
        if let line = window(.seatWindow, seats) { result.append(line) }
        for piece in tall {
            let reach = piece.quakeReach
            if seats.contains(where: { reach.distance(to: $0.floor) == 0 }) { result.append(one(.seatTall, piece)) }
        }
        result += tall.filter { piece in exits.contains { piece.quakeReach.distance(to: $0.floor) == 0 } }.map { one(.door, $0) }
        return result
    }
}

private extension ScannedRoom.Surface {
    var floor: FloorRectangle { FloorRectangle(center: center, angle: angle, width: width, depth: 0) }
}

private extension ScannedRoom.Item {
    var floor: FloorRectangle { FloorRectangle(center: center, angle: angle, width: width, depth: depth) }

    /// The floor that furniture can cover if it falls forward or back, with a margin at its sides.
    /// The scan does not say which side is the front.
    var quakeReach: FloorRectangle { floor.expanded(width: QuakeLimits.side, depth: height) }

    var top: Double { elevation + height / 2 }

    var quakeSize: QuakeFinding.Measure { .size(width: width, top: top) }
}
