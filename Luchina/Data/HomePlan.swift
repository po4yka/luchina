import Foundation

/// The rooms of one floor on a plan, and what the user marked on it. The app does not calculate a route from these data.
struct HomePlan: Codable, Equatable, Sendable {
    /// The place of one room on the plan and its ways out.
    struct Place: Codable, Equatable, Sendable {
        let room: UUID
        /// The smallest `x` and `y` of the turned room on the plan, in metres.
        var position = FloorPoint(x: 0, y: 0)
        /// Quarter turns clockwise.
        var turns = 0
        var ways: [Way] = []
    }

    /// A way out that the user selected. The app does not check it.
    struct Way: Identifiable, Codable, Equatable, Sendable {
        var id = UUID()
        /// A door, a window or an opening of the room. No value for a way that only the note describes.
        var opening: UUID?
        var note = ""
    }

    struct Mark: Identifiable, Codable, Equatable, Sendable {
        enum Kind: String, Codable, CaseIterable, Sendable { case exit, extinguisher, gas, water, electricity }

        var id = UUID()
        var kind: Kind
        /// No value for a place outside the drawn rooms. The note then tells where it is.
        var room: UUID?
        /// In the points of the room, so a mark moves with its room.
        var spot = FloorPoint(x: 0, y: 0)
        var note = ""
    }

    static let noteLimit = 200
    static let markLimit = 100
    /// Each opening of a room and one more way in words.
    static let wayLimit = ScannedRoom.partLimit + 1
    static let gap = 1.0
    /// A row of the largest number of the largest rooms fits. A larger number shows a damaged file.
    static let reach = 20000.0

    var places: [Place] = []
    var marks: [Mark] = []
    /// A meeting point of the family plan. Another iPhone can remove it from the plan.
    var meeting: UUID?

    var valid: Bool {
        func fits(_ point: FloorPoint) -> Bool { point.x.isFinite && point.y.isFinite && abs(point.x) <= Self.reach && abs(point.y) <= Self.reach }
        func named(_ note: String, or known: Bool) -> Bool { note.count <= Self.noteLimit && (known || !note.trimmed.isEmpty) }
        func fits(_ place: Place) -> Bool {
            let openings = place.ways.compactMap(\.opening)
            guard fits(place.position), (0 ... 3).contains(place.turns), place.ways.count <= Self.wayLimit else { return false }
            guard Set(place.ways.map(\.id)).count == place.ways.count, Set(openings).count == openings.count else { return false }
            return place.ways.allSatisfy { named($0.note, or: $0.opening != nil) }
        }
        guard places.count <= ScannedRoom.countLimit, Set(places.map(\.room)).count == places.count, places.allSatisfy(fits) else { return false }
        guard marks.count <= Self.markLimit, Set(marks.map(\.id)).count == marks.count else { return false }
        return marks.allSatisfy { fits($0.spot) && named($0.note, or: $0.room != nil) }
    }

    /// Removes what belongs to a missing room or door, and gives each new room a free place.
    /// Rooms of one scan keep their positions to each other.
    func completed(with rooms: [ScannedRoom]) -> HomePlan {
        var plan = self
        let known = Dictionary(rooms.map { ($0.id, $0) }) { first, _ in first }
        plan.places.removeAll { known[$0.room] == nil }
        for index in plan.places.indices {
            let openings = Set(known[plan.places[index].room]?.openings.map(\.id) ?? [])
            plan.places[index].ways.removeAll { $0.opening.map { !openings.contains($0) } ?? false }
        }
        plan.marks.removeAll { $0.room.map { known[$0] == nil } ?? false }
        let placed = Set(plan.places.map(\.room))
        var new = rooms.filter { !placed.contains($0.id) }
        while let first = new.first {
            let group = new.filter { $0.id == first.id || ($0.space != nil && $0.space == first.space) }
            new.removeAll { room in group.contains { $0.id == room.id } }
            let left = group.map(\.origin.x).min() ?? 0
            let top = group.map(\.origin.y).min() ?? 0
            let edges = plan.places.compactMap { place in known[place.room].map { place.box(of: $0) } }
            let start = FloorPoint(x: edges.map(\.end.x).max().map { $0 + Self.gap } ?? 0, y: edges.map(\.start.y).min() ?? 0)
            plan.places += group.map { room in
                let origin = room.space == nil ? FloorPoint(x: left, y: top) : room.origin
                return Place(room: room.id, position: (start + origin - FloorPoint(x: left, y: top)).rounded)
            }
        }
        return plan
    }

    func place(of room: UUID) -> Place? { places.first { $0.room == room } }
}

extension HomePlan.Place {
    /// From the points of the room to the points of the plan.
    func point(_ point: FloorPoint, in room: ScannedRoom) -> FloorPoint { position + turned(point, room.size) }

    /// From the points of the plan to the points of the room.
    func local(_ point: FloorPoint, in room: ScannedRoom) -> FloorPoint {
        let (p, size) = (point - position, room.size)
        return switch turns {
        case 1: FloorPoint(x: p.y, y: size.y - p.x)
        case 2: FloorPoint(x: size.x - p.x, y: size.y - p.y)
        case 3: FloorPoint(x: size.x - p.y, y: p.x)
        default: p
        }
    }

    private func turned(_ p: FloorPoint, _ size: FloorPoint) -> FloorPoint {
        switch turns {
        case 1: FloorPoint(x: size.y - p.y, y: p.x)
        case 2: FloorPoint(x: size.x - p.x, y: size.y - p.y)
        case 3: FloorPoint(x: p.y, y: size.x - p.x)
        default: p
        }
    }

    func box(of room: ScannedRoom) -> (start: FloorPoint, end: FloorPoint) {
        let size = turns % 2 == 0 ? room.size : FloorPoint(x: room.size.y, y: room.size.x)
        return (position, position + size)
    }

    /// Turns the room around its center.
    mutating func turn(_ room: ScannedRoom) {
        let old = box(of: room)
        turns = (turns + 1) % 4
        let new = box(of: room)
        position = (position + (old.end - old.start - (new.end - new.start)) * 0.5).rounded
    }

    /// Keeps the other corners in their places after the user moved a corner. `shift` comes from `ScannedRoom.redraw`.
    mutating func follow(_ shift: FloorPoint, from old: ScannedRoom, to new: ScannedRoom) {
        position = (point(shift, in: old) - turned(FloorPoint(x: 0, y: 0), new.size)).rounded
    }

    /// Moves the room to a side of another room if it is near.
    func snapped(_ room: ScannedRoom, to others: [(start: FloorPoint, end: FloorPoint)], within limit: Double = 0.2) -> FloorPoint {
        let box = box(of: room)
        func shift(_ path: KeyPath<FloorPoint, Double>) -> Double {
            let edges = others.flatMap { [$0.start[keyPath: path], $0.end[keyPath: path]] }
            let moves = edges.flatMap { [$0 - box.start[keyPath: path], $0 - box.end[keyPath: path]] }
            return moves.filter { abs($0) <= limit }.min { abs($0) < abs($1) } ?? 0
        }
        return (position + FloorPoint(x: shift(\.x), y: shift(\.y))).rounded
    }
}

/// A side of the plan as the user sees it.
enum PlanSide: CaseIterable, Sendable { case left, right, top, bottom }

extension HomePlan.Place {
    /// The side of the room where a wall, a door or a window is, with the turn of the room.
    func side(of part: ScannedRoom.Surface, in room: ScannedRoom) -> PlanSide {
        let out = point(part.center + room.outward(part), in: room) - point(part.center, in: room)
        if abs(out.x) > abs(out.y) { return out.x > 0 ? .right : .left }
        return out.y > 0 ? .bottom : .top
    }
}

extension ScannedRoom {
    /// The direction out of the room through one of its parts.
    func outward(_ part: Surface) -> FloorPoint {
        let normal = FloorPoint(x: 0, y: 1).rotated(part.angle)
        return contains(part.center + normal * 0.15) ? normal * -1 : normal
    }
}

extension Household {
    /// Rooms with a side next to a side of this room on the plan. It does not show that there is a door between them.
    func neighbours(of id: UUID) -> [(room: ScannedRoom, side: PlanSide)] {
        let home = homePlan
        guard let own = room(id), let box = home.place(of: id)?.box(of: own) else { return [] }
        return (rooms ?? []).filter { $0.id != id }.compactMap { room in
            guard let other = home.place(of: room.id)?.box(of: room) else { return nil }
            func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 0.25 }
            if min(box.end.y, other.end.y) - max(box.start.y, other.start.y) > 0.2 {
                if near(other.start.x, box.end.x) { return (room, .right) }
                if near(other.end.x, box.start.x) { return (room, .left) }
            }
            if min(box.end.x, other.end.x) - max(box.start.x, other.start.x) > 0.2 {
                if near(other.start.y, box.end.y) { return (room, .bottom) }
                if near(other.end.y, box.start.y) { return (room, .top) }
            }
            return nil
        }
    }

    var homeValid: Bool { home?.valid != false }

    /// The plan with a place for each room, also for a room that another tool saved.
    var homePlan: HomePlan { (home ?? HomePlan()).completed(with: rooms ?? []) }

    /// Changes the plan. An empty plan is not saved.
    mutating func updateHome(_ edit: (inout HomePlan) -> Void) {
        var plan = homePlan
        edit(&plan)
        plan = plan.completed(with: rooms ?? [])
        home = plan == HomePlan() ? nil : plan
    }

    /// The first selected meeting point that is still in the family plan.
    var homeMeeting: MeetingPoint? { home?.meeting.flatMap { id in points.first { $0.id == id } } }

    /// Rooms with fewer than two marked ways out. It is a list of missing entries, not an assessment of the home.
    var roomsWithoutSecondWay: [ScannedRoom] {
        let plan = homePlan
        return (rooms ?? []).filter { (plan.place(of: $0.id)?.ways.count ?? 0) < 2 }
    }
}
