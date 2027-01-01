import Foundation

struct FloorPoint: Codable, Hashable, Sendable {
    var x: Double
    var y: Double

    static func + (left: Self, right: Self) -> Self { Self(x: left.x + right.x, y: left.y + right.y) }
    static func - (left: Self, right: Self) -> Self { Self(x: left.x - right.x, y: left.y - right.y) }
    static func * (left: Self, right: Double) -> Self { Self(x: left.x * right, y: left.y * right) }

    var length: Double { hypot(x, y) }

    func rotated(_ angle: Double) -> Self { Self(x: x * cos(angle) - y * sin(angle), y: x * sin(angle) + y * cos(angle)) }

    var rounded: Self { Self(x: x.millimetres, y: y.millimetres) }
}

extension Double {
    fileprivate var millimetres: Double { (self * 1000).rounded() / 1000 }
}

struct ScannedRoom: Identifiable, Codable, Equatable, Sendable {
    enum Source: String, Codable, Sendable { case scan, drawing }

    enum Use: String, Codable, CaseIterable, Sendable {
        case livingRoom, bedroom, kitchen, bathroom, diningRoom, hall, other
    }

    struct Surface: Identifiable, Codable, Equatable, Sendable {
        enum Kind: String, Codable, CaseIterable, Sendable { case wall, door, window, opening }

        var id = UUID()
        var kind: Kind
        var center: FloorPoint
        var elevation: Double
        var width: Double
        var height: Double
        var angle: Double
        var wall: UUID?

        var ends: (start: FloorPoint, end: FloorPoint) {
            let half = FloorPoint(x: width / 2, y: 0).rotated(angle)
            return (center - half, center + half)
        }
    }

    struct Item: Identifiable, Codable, Equatable, Sendable {
        enum Kind: String, Codable, CaseIterable, Sendable {
            case bathtub, bed, chair, dishwasher, fireplace, oven, refrigerator, sink, sofa, stairs, storage, stove, table, television, toilet, washerDryer
        }

        var id = UUID()
        var kind: Kind
        var center: FloorPoint
        var elevation: Double
        var width: Double
        var height: Double
        var depth: Double
        var angle: Double

        var corners: [FloorPoint] {
            [(-1.0, -1.0), (1, -1), (1, 1), (-1, 1)].map { center + FloorPoint(x: width / 2 * $0, y: depth / 2 * $1).rotated(angle) }
        }
    }

    static let countLimit = 60
    static let partLimit = 300
    static let nameLimit = 100
    static let sizeLimit = 200.0
    static let drawnHeight = 2.5

    private(set) var id = UUID()
    var name = ""
    var use: Use?
    private(set) var source: Source
    var date: Date
    private(set) var outline: [FloorPoint]
    var surfaces: [Surface]
    var items: [Item] = []
    private(set) var space: UUID?
    private(set) var origin = FloorPoint(x: 0, y: 0)
    var quake: QuakeCheck?

    var walls: [Surface] { surfaces.filter { $0.kind == .wall } }
    var openings: [Surface] { surfaces.filter { $0.kind != .wall } }
    var size: FloorPoint { FloorPoint(x: outline.map(\.x).max() ?? 0, y: outline.map(\.y).max() ?? 0) }
    var area: Double { Self.area(outline) }

    var valid: Bool {
        func fits(_ values: Double...) -> Bool { values.allSatisfy { $0.isFinite && abs($0) <= Self.sizeLimit } }
        let walls = Set(walls.map(\.id))
        return name.count <= Self.nameLimit && (3 ... Self.partLimit).contains(outline.count) && outline.allSatisfy { fits($0.x, $0.y) } && area > 0 &&
            origin.x.isFinite && origin.y.isFinite && surfaces.count <= Self.partLimit && items.count <= Self.partLimit &&
            Set(surfaces.map(\.id)).count == surfaces.count && Set(items.map(\.id)).count == items.count &&
            surfaces.allSatisfy { part in
                fits(part.center.x, part.center.y, part.elevation, part.width, part.height, part.angle) && part.width > 0 && part.height >= 0 &&
                    (part.wall.map(walls.contains) ?? true)
            } &&
            items.allSatisfy { part in
                fits(part.center.x, part.center.y, part.elevation, part.width, part.height, part.depth, part.angle) &&
                    part.width >= 0 && part.height >= 0 && part.depth >= 0
            }
    }

    static func area(_ outline: [FloorPoint]) -> Double {
        abs(zip(outline, outline.dropFirst() + outline.prefix(1)).reduce(0) { $0 + $1.0.x * $1.1.y - $1.1.x * $1.0.y }) / 2
    }
}

struct RoomParts: Sendable {
    struct Part: Sendable {
        enum Kind: Sendable, Equatable { case floor, surface(ScannedRoom.Surface.Kind), item(ScannedRoom.Item.Kind) }

        var id = UUID()
        var kind: Kind
        var x: Double
        var y: Double
        var z: Double
        var width: Double
        var height: Double
        var depth: Double
        var angle: Double
        var parent: UUID?
    }

    var use: ScannedRoom.Use?
    var floor: [FloorPoint] = []
    var parts: [Part]

    fileprivate var walls: [Part] { parts.filter { $0.kind == .surface(.wall) } }

    fileprivate var ground: Double {
        parts.first { $0.kind == .floor }?.y ?? walls.map { $0.y - $0.height / 2 }.min() ?? 0
    }

    fileprivate var outline: [FloorPoint] {
        if ScannedRoom.area(floor) > 0 { return floor }
        let corners = Self.hull(walls.flatMap { wall in
            let half = FloorPoint(x: wall.width / 2, y: 0).rotated(wall.angle)
            let center = FloorPoint(x: wall.x, y: wall.z)
            return [(center - half).rounded, (center + half).rounded]
        })
        return corners.enumerated().filter { index, corner in (corner - corners[(index + 1) % corners.count]).length > 0.02 }.map(\.element)
    }

    static func hull(_ points: [FloorPoint]) -> [FloorPoint] {
        let sorted = Set(points).sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        guard sorted.count > 2 else { return sorted }
        func half(_ points: [FloorPoint]) -> [FloorPoint] {
            var result: [FloorPoint] = []
            for point in points {
                while result.count > 1 {
                    let (a, b) = (result[result.count - 2], result[result.count - 1])
                    guard (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x) <= 0 else { break }
                    result.removeLast()
                }
                result.append(point)
            }
            return result.dropLast()
        }
        return half(sorted) + half(sorted.reversed())
    }
}

extension ScannedRoom {
    static func rooms(from walk: [RoomParts], at date: Date = .now) -> [ScannedRoom] {
        let space = UUID()
        let longest = walk.flatMap(\.walls).max { $0.width < $1.width }
        let turn = longest.map { -$0.angle.remainder(dividingBy: .pi / 2) } ?? 0
        return walk.compactMap { ScannedRoom($0, turn: turn, space: space, date: date) }
    }

    private init?(_ parts: RoomParts, turn: Double, space: UUID, date: Date) {
        let corners = parts.outline.map { $0.rotated(turn) }
        guard let left = corners.map(\.x).min(), let top = corners.map(\.y).min() else { return nil }
        let origin = FloorPoint(x: left, y: top)
        let ground = parts.ground
        func place(_ part: RoomParts.Part) -> FloorPoint { (FloorPoint(x: part.x, y: part.z).rotated(turn) - origin).rounded }
        func angle(_ part: RoomParts.Part) -> Double { (part.angle + turn).remainder(dividingBy: 2 * .pi).millimetres }
        source = .scan
        use = parts.use
        self.date = date
        self.space = space
        self.origin = origin.rounded
        outline = corners.map { ($0 - origin).rounded }
        surfaces = parts.parts.compactMap { part in
            guard case let .surface(kind) = part.kind, part.width > 0 else { return nil }
            return Surface(id: part.id, kind: kind, center: place(part), elevation: (part.y - ground).millimetres, width: part.width.millimetres,
                           height: part.height.millimetres, angle: angle(part), wall: kind == .wall ? nil : part.parent)
        }
        items = parts.parts.compactMap { part in
            guard case let .item(kind) = part.kind else { return nil }
            return Item(id: part.id, kind: kind, center: place(part), elevation: (part.y - ground).millimetres, width: part.width.millimetres,
                        height: part.height.millimetres, depth: part.depth.millimetres, angle: angle(part))
        }
        let known = Set(walls.map(\.id))
        for index in surfaces.indices where !(surfaces[index].wall.map(known.contains) ?? true) { surfaces[index].wall = nil }
        guard valid else { return nil }
    }
}

extension ScannedRoom {
    init?(drawing outline: [FloorPoint], name: String = "", use: Use? = nil, at date: Date = .now) {
        guard Self.isSimple(outline) else { return nil }
        source = .drawing
        self.name = name
        self.use = use
        self.date = date
        self.outline = Self.normalized(outline)
        surfaces = Self.walls(around: self.outline)
        guard valid else { return nil }
    }

    private static func normalized(_ outline: [FloorPoint]) -> [FloorPoint] {
        let origin = FloorPoint(x: outline.map(\.x).min() ?? 0, y: outline.map(\.y).min() ?? 0)
        return outline.map { ($0 - origin).rounded }
    }

    private static func walls(around outline: [FloorPoint]) -> [Surface] {
        zip(outline, outline.dropFirst() + outline.prefix(1)).map { start, end in
            let side = end - start
            return Surface(kind: .wall, center: ((start + end) * 0.5).rounded, elevation: drawnHeight / 2, width: side.length.millimetres,
                           height: drawnHeight, angle: atan2(side.y, side.x))
        }
    }

    mutating func redraw(_ outline: [FloorPoint]) -> FloorPoint? {
        guard source == .drawing, Self.isSimple(outline) else { return nil }
        let shift = FloorPoint(x: outline.map(\.x).min() ?? 0, y: outline.map(\.y).min() ?? 0)
        var next = self
        next.outline = Self.normalized(outline)
        next.surfaces = Self.walls(around: next.outline)
        next.items = items.map { item in
            var item = item
            item.center = (item.center - shift).rounded
            return item
        }
        let (before, after) = (walls, next.walls)
        for old in openings {
            let center = old.center - shift
            let wall: Surface? = if before.count == after.count, let index = before.firstIndex(where: { $0.id == old.wall }) {
                after[index]
            } else {
                after.filter { $0.width >= old.width - 0.001 && $0.distance(to: center) < 0.5 }.min { $0.distance(to: center) < $1.distance(to: center) }
            }
            guard let wall, wall.width >= old.width - 0.001 else { continue }
            let along = (center - wall.ends.start).rotated(-wall.angle).x
            var part = Self.opening(old.kind, on: wall, distance: along, width: old.width, id: old.id)
            (part.height, part.elevation) = (old.height, old.elevation)
            next.surfaces.append(part)
        }
        guard next.valid else { return nil }
        self = next
        return shift
    }

    static func opening(_ kind: Surface.Kind, on wall: Surface, distance: Double, width: Double, id: UUID = UUID()) -> Surface {
        let width = min(max(width, 0.1), wall.width)
        let distance = min(max(distance, width / 2), wall.width - width / 2)
        let center = wall.ends.start + FloorPoint(x: distance, y: 0).rotated(wall.angle)
        let height = kind == .window ? 1.2 : 2.0
        return Surface(id: id, kind: kind, center: center.rounded, elevation: kind == .window ? 1.5 : height / 2, width: width.millimetres,
                       height: height, angle: wall.angle, wall: wall.id)
    }

    func contains(_ point: FloorPoint) -> Bool {
        zip(outline, outline.dropFirst() + outline.prefix(1)).reduce(false) { inside, side in
            let (a, b) = side
            guard (a.y > point.y) != (b.y > point.y), point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x else { return inside }
            return !inside
        }
    }

    var middle: FloorPoint {
        let center = size * 0.5
        if contains(center) { return center.rounded }
        let steps = stride(from: 0.1, to: 1, by: 0.1)
        let points = steps.flatMap { x in steps.map { FloorPoint(x: size.x * x, y: size.y * $0) } }
        return (points.filter(contains).min { ($0 - center).length < ($1 - center).length } ?? center).rounded
    }

    func spot(near point: FloorPoint) -> FloorPoint? {
        if contains(point) { return point.rounded }
        guard let wall = walls.min(by: { $0.distance(to: point) < $1.distance(to: point) }), wall.distance(to: point) < 0.4 else { return nil }
        let along = (point - wall.ends.start).rotated(-wall.angle).x
        return (wall.ends.start + FloorPoint(x: min(max(along, 0), wall.width), y: 0).rotated(wall.angle)).rounded
    }

    static func isSimple(_ outline: [FloorPoint]) -> Bool {
        guard outline.count >= 3, area(outline) > 0.01 else { return false }
        let sides = Array(zip(outline, outline.dropFirst() + outline.prefix(1)))
        func turn(_ a: FloorPoint, _ b: FloorPoint, _ c: FloorPoint) -> Double { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }
        func touches(_ p: FloorPoint, _ a: FloorPoint, _ b: FloorPoint) -> Bool {
            abs(turn(a, b, p)) < 1e-9 && p.x >= min(a.x, b.x) - 1e-9 && p.x <= max(a.x, b.x) + 1e-9 && p.y >= min(a.y, b.y) - 1e-9 && p.y <= max(a.y, b.y) + 1e-9
        }
        for (index, side) in sides.enumerated() {
            guard (side.1 - side.0).length > 0.01 else { return false }
            for (other, next) in sides.enumerated() where other > index {
                if other == index + 1 || (index == 0 && other == sides.count - 1) {
                    let (corner, a, b) = other == index + 1 ? (side.1, side.0, next.1) : (side.0, side.1, next.0)
                    if touches(a, corner, b) || touches(b, corner, a) { return false }
                } else if turn(side.0, side.1, next.0) * turn(side.0, side.1, next.1) < 0, turn(next.0, next.1, side.0) * turn(next.0, next.1, side.1) < 0 {
                    return false
                } else if touches(next.0, side.0, side.1) || touches(next.1, side.0, side.1) || touches(side.0, next.0, next.1) || touches(side.1, next.0, next.1) {
                    return false
                }
            }
        }
        return true
    }
}

extension ScannedRoom.Surface {
    func distance(to point: FloorPoint) -> Double {
        let along = (point - ends.start).rotated(-angle)
        return hypot(along.x - min(max(along.x, 0), width), along.y)
    }
}

extension Household {
    var roomsValid: Bool {
        let rooms = rooms ?? []
        return rooms.count <= ScannedRoom.countLimit && rooms.allSatisfy(\.valid) && Set(rooms.map(\.id)).count == rooms.count
    }

    func room(_ id: UUID) -> ScannedRoom? { rooms?.first { $0.id == id } }

    mutating func saveRoom(_ room: ScannedRoom) {
        if let index = rooms?.firstIndex(where: { $0.id == room.id }) { rooms?[index] = room } else { rooms = (rooms ?? []) + [room] }
    }

    mutating func removeRoom(_ id: UUID) {
        rooms?.removeAll { $0.id == id }
        if rooms?.isEmpty == true { rooms = nil }
        for index in belongings?.rooms.indices ?? 0 ..< 0 where belongings?.rooms[index].plan == id { belongings?.rooms[index].plan = nil }
        if home != nil { updateHome { _ in } }
    }
}
