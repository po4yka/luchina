import Foundation
@testable import Luchina
import Testing

private typealias Item = ScannedRoom.Item
private typealias Surface = ScannedRoom.Surface

private func piece(_ kind: Item.Kind, _ x: Double, _ y: Double, width: Double = 1, depth: Double = 0.4, height: Double = 2, angle: Double = 0) -> Item {
    Item(kind: kind, center: FloorPoint(x: x, y: y), elevation: height / 2, width: width, height: height, depth: depth, angle: angle)
}

private func opening(_ kind: Surface.Kind, _ x: Double, _ y: Double) -> Surface {
    Surface(kind: kind, center: FloorPoint(x: x, y: y), elevation: 1, width: 1, height: 2, angle: 0)
}

private func shape(_ x: Double, _ y: Double, angle: Double = 0, width: Double = 2, depth: Double = 1) -> FloorRectangle {
    FloorRectangle(center: FloorPoint(x: x, y: y), angle: angle, width: width, depth: depth)
}

/// The rules use only the furniture and the openings, so the outline has no effect.
private func room(_ items: [Item], _ openings: [Surface] = []) throws -> ScannedRoom {
    let corners = [(0.0, 0.0), (9, 0), (9, 9), (0, 9)].map { FloorPoint(x: $0, y: $1) }
    var room = try #require(ScannedRoom(drawing: corners))
    room.items = items
    room.surfaces += openings
    return room
}

private func topics(_ items: [Item], _ openings: [Surface] = []) throws -> [QuakeTopic] {
    try room(items, openings).quakeFindings.map(\.topic)
}

struct QuakeRuleTests {
    @Test func `rectangles measure the shortest gap at any angle`() {
        let first = shape(0, 0)
        #expect(abs(first.distance(to: shape(3, 0)) - 1) < 1e-9)
        #expect(abs(first.distance(to: shape(3, 0, angle: .pi / 2)) - 1.5) < 1e-9)
        #expect(first.distance(to: shape(0, 0, angle: .pi / 4, width: 8, depth: 0)) == 0)
        // The bounding boxes overlap, but the shapes do not.
        let diagonal = shape(1.6, 1.1, angle: -.pi / 4, depth: 0)
        #expect(first.distance(to: diagonal) > 0)
        #expect(abs(first.distance(to: diagonal) - diagonal.distance(to: first)) < 1e-9)
    }

    @Test func `only tall storage needs a look`() throws {
        #expect(try topics([piece(.storage, 0, 0, height: QuakeLimits.tall)]) == [.tall])
        #expect(try topics([piece(.storage, 0, 0, height: QuakeLimits.tall - 0.01)]).isEmpty)
        #expect(try topics([piece(.refrigerator, 0, 0, height: 0.8)]) == [.fridge])
        #expect(try topics([piece(.television, 0, 0, height: 0.7)]) == [.television])
    }

    @Test func `a cupboard that hangs over a bed is in the list`() throws {
        let cupboard = Item(kind: .storage, center: FloorPoint(x: 0, y: 0), elevation: 1.9, width: 1, height: 0.7, depth: 0.35, angle: 0)
        let bed = piece(.bed, 0, 0.8, width: 1.5, depth: 2, height: 0.5)
        #expect(try topics([cupboard, bed]) == [.tall, .bedTall])
    }

    @Test func `a bed or a seat near a window is in the list`() throws {
        let window = opening(.window, 0, 0)
        // The near side of the bed is 0.9 m and 1.1 m from the window.
        #expect(try topics([piece(.bed, 0, 1.9, width: 1.5, depth: 2, height: 0.5)], [window]) == [.bedWindow])
        #expect(try topics([piece(.bed, 0, 2.1, width: 1.5, depth: 2, height: 0.5)], [window]).isEmpty)
        #expect(try topics([piece(.sofa, 0, 0.5, depth: 0.8, height: 0.8)], [window]) == [.seatWindow])
        #expect(try topics([piece(.bed, 0, 1.5, width: 1.5, depth: 2, height: 0.5)], [opening(.door, 0, 0)]).isEmpty)
    }

    @Test func `tall furniture can reach a bed in front of it or beside it`() throws {
        let cupboard = piece(.storage, 0, 0)
        let front = piece(.bed, 0, 3.1, width: 1.5, depth: 2, height: 0.5)
        let far = piece(.bed, 0, 3.3, width: 1.5, depth: 2, height: 0.5)
        let beside = piece(.sofa, 1.4, 0, width: 0.8, depth: 0.8, height: 0.8)
        #expect(try topics([cupboard, front]) == [.tall, .bedTall])
        #expect(try topics([cupboard, far]) == [.tall])
        #expect(try topics([cupboard, beside]) == [.tall, .seatTall])
        #expect(try topics([piece(.storage, 0, 0, height: 0.9), front]).isEmpty)
        // The turned cupboard now has its narrow side to the bed.
        #expect(try topics([piece(.storage, 0, 0, angle: .pi / 2), front]) == [.tall])
    }

    @Test func `furniture that can reach a door is in the list once`() throws {
        let doors = [opening(.door, 0, 2), opening(.door, 0, -2)]
        #expect(try topics([piece(.refrigerator, 0, 0, width: 0.6, depth: 0.6, height: 1.8)], doors) == [.fridge, .door])
        #expect(try topics([piece(.storage, 0, 0)], [opening(.door, 0, 3)]) == [.tall])
        #expect(try topics([piece(.storage, 0, 0)], [opening(.window, 0, 2)]) == [.tall])
    }

    @Test func `all seats near a window give one line with the smallest gap`() throws {
        let chairs = [piece(.chair, 0, 0.6, depth: 0.4, height: 0.9), piece(.chair, 1, 1, depth: 0.4, height: 0.9), piece(.chair, 0, 5, depth: 0.4, height: 0.9)]
        let found = try room(chairs, [opening(.window, 0, 0), opening(.window, 0, -3)]).quakeFindings
        #expect(found.map(\.topic) == [.seatWindow])
        #expect(found.first?.items == chairs.prefix(2).map(\.id))
        guard case let .gap(gap) = found.first?.measure else { Issue.record("No gap"); return }
        #expect(abs(gap - 0.4) < 1e-9)
    }

    @Test func `the sample walk gives the expected lines`() throws {
        let rooms = ScannedRoom.samples
        #expect(rooms.count == 2)
        // The storage cannot reach the sofa or the door.
        #expect(rooms[0].quakeFindings.map(\.topic) == [.tall, .television])
        #expect(rooms[1].quakeFindings.isEmpty)
    }
}

struct QuakePlanTests {
    @Test func `the plan keeps the check with its room`() throws {
        var plan = Household()
        var room = try #require(ScannedRoom.samples.first)
        var check = QuakeCheck()
        check.set(.done, for: room.quakeFindings[0].id, room: room)
        room.quake = check
        plan.saveRoom(room)
        plan.quakeRooms = [QuakeRoom(name: "Bedroom")]
        let copy = try JSONDecoder().decode(PlanSnapshot.self, from: JSONEncoder().encode(PlanSnapshot(plan: plan))).plan
        #expect(copy == plan)
        #expect(copy.room(room.id)?.quake?.items(room).first?.mark == .done)
    }

    @Test func `a plan without the new fields still opens`() throws {
        var plan = Household()
        plan.saveRoom(try #require(ScannedRoom.samples.first))
        let text = try String(decoding: JSONEncoder().encode(PlanSnapshot(plan: plan)), as: UTF8.self)
        #expect(!text.contains("quake"))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: Data(text.utf8)).plan == plan)
    }

    @Test @MainActor func `an open room editor does not erase the marks`() throws {
        var plan = Household()
        let room = try #require(ScannedRoom.samples.first)
        plan.saveRoom(room)
        var draft = RoomEditor.Draft(room, in: plan)
        draft.room.name = "Den"
        var check = QuakeCheck()
        check.set(.done, for: QuakeTopic.walls.rawValue, room: room)
        plan.rooms?[0].quake = check
        draft.save(in: &plan)
        #expect(plan.room(room.id)?.name == "Den")
        #expect(plan.room(room.id)?.quake == check)
    }

    @Test func `the plan refuses a damaged check`() {
        var plan = Household()
        plan.quakeRooms = [QuakeRoom(name: " ")]
        #expect(!plan.valid)
        plan.quakeRooms = [QuakeRoom(name: "Hall")]
        #expect(plan.valid)
        plan.quakeRooms?[0].check.answers = [.walls]
        #expect(!plan.valid)
    }

    @Test @MainActor func `each subject has text in each language`() {
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            for topic in QuakeTopic.allCases {
                #expect(!topic.advice(app).isEmpty && !topic.reason(app).isEmpty)
                if language != .english { #expect(topic.advice(app) != topic.advice(AppLocale(language: .english, region: "GE"))) }
            }
            let size = QuakeFinding(topic: .tall, items: [], measure: .size(width: 1, top: 2)).measure(app)
            #expect(size?.contains("%") == false && size?.contains("2") == true)
        }
    }
}

struct QuakeCheckTests {
    @Test func `an empty room still has the things that a scan cannot see`() throws {
        for plan in try [nil, room([])] {
            let items = QuakeCheck().items(plan)
            #expect(items.compactMap(\.topic) == [.pictures, .shelves, .hanging, .waterHeater, .walls])
            #expect(items.allSatisfy { $0.mark == .todo && $0.origin == .unseen })
        }
    }

    @Test func `answers give the same subjects as a scan`() throws {
        let cupboard = piece(.storage, 0, 0), bed = piece(.bed, 0, 2, width: 1.5, depth: 2, height: 0.5)
        let plan = try room([cupboard, bed], [opening(.window, 0, 3.5), opening(.door, 0, 1)])
        var manual = QuakeCheck()
        manual.answers = [.tall, .bedTall, .bedWindow, .door]
        #expect(Set(manual.items(nil).compactMap(\.topic)) == Set(QuakeCheck().items(plan).compactMap(\.topic)))
        // In a scanned room the user can add a second cupboard that the scan missed.
        manual.answers = [.tall]
        let both = manual.items(plan).filter { $0.topic == .tall }
        #expect(both.count == 2 && Set(both.map(\.id)).count == 2)
    }

    @Test func `an answer that returns starts as to do`() {
        var check = QuakeCheck()
        check.answers = [.bedWindow]
        check.set(.done, for: QuakeTopic.bedWindow.rawValue, room: nil)
        #expect(check.items(nil).first?.mark == .done)
        check.answers = []
        check.answers = [.bedWindow]
        #expect(check.items(nil).first?.mark == .todo)
    }

    @Test func `marks stay with their furniture and leave with it`() throws {
        let old = try room([piece(.storage, 0, 0), piece(.storage, 5, 5)])
        var check = QuakeCheck()
        check.set(.done, for: old.quakeFindings[0].id, room: old)
        check.set(.notApplicable, for: QuakeTopic.waterHeater.rawValue, room: old)
        #expect(check.items(old).map(\.mark) == [.done, .todo, .todo, .todo, .todo, .notApplicable, .todo])
        let new = try room([piece(.storage, 0, 0)])
        #expect(check.items(new).first?.mark == .todo)
        check.set(.done, for: QuakeTopic.walls.rawValue, room: new)
        #expect(check.marks.count == 2)
        check.set(.todo, for: QuakeTopic.walls.rawValue, room: new)
        #expect(check.marks == [QuakeTopic.waterHeater.rawValue: .notApplicable])
        check.set(.done, for: "unknown", room: new)
        #expect(check.marks.count == 1)
    }

    @Test func `own items have limits`() throws {
        var check = QuakeCheck()
        check.add("  ")
        #expect(check.own.isEmpty)
        check.add(String(repeating: "a", count: 500))
        #expect(check.own[0].text.count == QuakeCheck.textLimit)
        for _ in 0 ..< 60 { check.add("Fish tank") }
        #expect(check.own.count == QuakeCheck.ownLimit && check.valid)
        let id = check.own[0].id.uuidString
        check.set(.done, for: id, room: nil)
        let copy = try JSONDecoder().decode(QuakeCheck.self, from: JSONEncoder().encode(check))
        #expect(copy == check)
        check.removeOwn(id)
        #expect(check.marks.isEmpty && check.own.count == QuakeCheck.ownLimit - 1)
        check.answers = [.walls]
        #expect(!check.valid)
    }
}
