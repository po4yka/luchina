import Foundation
@testable import Luchina
import PDFKit
import Testing
import UIKit

private let english = AppLocale(language: .english, region: "001")

private func near(_ a: FloorPoint, _ b: FloorPoint) -> Bool { (a - b).length < 0.002 }

private func rectangle(_ width: Double, _ length: Double, _ name: String = "") throws -> ScannedRoom {
    try #require(ScannedRoom(drawing: RoomEditor.Draft.rectangle(width, length), name: name))
}

@MainActor struct HomePlanTests {
    private func sample() -> Household {
        var plan = Household()
        plan.rooms = ScannedRoom.samples
        return plan
    }

    @Test func `a scan keeps the positions and a new room gets a free place`() throws {
        var plan = sample()
        let home = plan.homePlan
        #expect(home.places.map(\.position).map(\.x) == [0, 5])
        let drawn = try rectangle(2, 2)
        plan.updateHome { $0.places[0].position = FloorPoint(x: -3, y: 1) }
        plan.saveRoom(drawn)
        let place = try #require(plan.homePlan.place(of: drawn.id))
        // The two scanned rooms stay where the user put them.
        #expect(plan.homePlan.places[0].position == FloorPoint(x: -3, y: 1) && near(place.position, FloorPoint(x: 9, y: 0)))
        #expect(plan.valid)
    }

    @Test(arguments: 0 ... 3) func `a turned room converts points in both directions`(_ turns: Int) throws {
        let room = try rectangle(4, 3)
        let place = HomePlan.Place(room: room.id, position: FloorPoint(x: 10, y: 20), turns: turns)
        let box = place.box(of: room)
        #expect(near(box.end - box.start, turns % 2 == 0 ? FloorPoint(x: 4, y: 3) : FloorPoint(x: 3, y: 4)))
        for point in [FloorPoint(x: 0, y: 0), FloorPoint(x: 4, y: 0), FloorPoint(x: 1, y: 2.5)] {
            let result = place.point(point, in: room)
            #expect(near(place.local(result, in: room), point))
            #expect(result.x >= 10 && result.y >= 20 && result.x <= box.end.x + 0.001 && result.y <= box.end.y + 0.001)
        }
        // The other corners stay in their places after a new outline.
        var next = room
        let move = next.redraw([FloorPoint(x: -1, y: 0), FloorPoint(x: 4, y: 0), FloorPoint(x: 4, y: 3), FloorPoint(x: -1, y: 3)])
        let shift = try #require(move)
        var moved = place
        moved.follow(shift, from: room, to: next)
        #expect(near(moved.point(FloorPoint(x: 5, y: 3), in: next), place.point(FloorPoint(x: 4, y: 3), in: room)))
        var turned = place
        for _ in 0 ..< 4 { turned.turn(room) }
        #expect(near(turned.position, place.position) && turned.turns == turns)
    }

    @Test func `a room snaps only to a near wall`() throws {
        let room = try rectangle(2, 2)
        let other = (start: FloorPoint(x: 0, y: 0), end: FloorPoint(x: 5, y: 4))
        var place = HomePlan.Place(room: room.id, position: FloorPoint(x: 5.15, y: 1))
        #expect(near(place.snapped(room, to: [other]), FloorPoint(x: 5, y: 1)))
        place.position = FloorPoint(x: 5.4, y: 1)
        #expect(near(place.snapped(room, to: [other]), FloorPoint(x: 5.4, y: 1)))
    }

    @Test func `a room without two different ways is listed`() throws {
        var plan = sample()
        #expect(plan.roomsWithoutSecondWay.count == 2)
        let openings = try #require(plan.rooms?[0].openings)
        plan.updateHome { $0.places[0].ways = [HomePlan.Way(opening: openings[0].id)] }
        #expect(plan.roomsWithoutSecondWay.count == 2 && plan.homePlan.places[0].missingWays(english) == "No second way out is marked.")
        // The same door is not a second way.
        var twice = plan
        twice.updateHome { $0.places[0].ways.append(HomePlan.Way(opening: openings[0].id)) }
        #expect(!twice.valid)
        plan.updateHome { $0.places[0].ways.append(HomePlan.Way(note: "Balcony")) }
        #expect(plan.valid && plan.roomsWithoutSecondWay.map(\.id) == [plan.rooms?[1].id])
        let names = plan.homePlan.places[0].wayNames(in: plan.rooms![0], english)
        #expect(names.count == 2 && names[0].hasPrefix("1 · ") && names[1] == "Balcony")
        plan.rooms?[0].surfaces.removeAll { $0.id == openings[0].id }
        #expect(plan.roomsWithoutSecondWay.count == 2)
    }

    @Test func `a removed room or meeting point leaves no data`() throws {
        var plan = sample()
        let point = MeetingPoint(name: "Gate")
        plan.points = [point]
        let id = try #require(plan.rooms?.first?.id)
        plan.updateHome {
            $0.meeting = point.id
            $0.marks = [HomePlan.Mark(kind: .gas, room: id), HomePlan.Mark(kind: .water, note: "Stairwell")]
        }
        #expect(plan.homeMeeting == point)
        plan.points = []
        #expect(plan.valid && plan.homeMeeting == nil)
        plan.removeRoom(id)
        #expect(plan.home?.marks.map(\.kind) == [.water] && plan.home?.places.count == 1)
        plan.removeRoom(plan.rooms![0].id)
        plan.updateHome { $0 = HomePlan() }
        #expect(plan.rooms == nil && plan.home == nil)
    }

    @Test func `the plan stays in the envelope and away from the exchange`() throws {
        var plan = sample()
        plan.updateHome { $0.marks = [HomePlan.Mark(kind: .gas, note: "Synthetic shutoff")] }
        let saved = try JSONEncoder().encode(PlanSnapshot(plan: plan))
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: saved).plan == plan)
        #expect(try !String(decoding: JSONEncoder().encode(Agreement(plan)), as: UTF8.self).contains("Synthetic shutoff"))
        // A change of the home does not ask the family to confirm the plan again.
        var next = plan
        next.updateHome { $0.marks = [] }
        next.updateRevision(from: plan)
        #expect(next.revision == plan.revision)
        plan.updateHome { $0.marks = [HomePlan.Mark(kind: .gas)] }
        #expect(!plan.valid)
    }

    @Test func `an editor draft moves the marks with the walls`() throws {
        var plan = Household()
        let room = try rectangle(4, 3)
        plan.saveRoom(room)
        plan.updateHome { $0.marks = [HomePlan.Mark(kind: .exit, room: room.id, spot: FloorPoint(x: 1, y: 1))] }
        var draft = RoomEditor.Draft(room, in: plan)
        draft.redraw([FloorPoint(x: -2, y: 0), FloorPoint(x: 4, y: 0), FloorPoint(x: 4, y: 3), FloorPoint(x: -2, y: 3)])
        draft.save(in: &plan)
        #expect(plan.valid && plan.home?.marks[0].spot == FloorPoint(x: 3, y: 1) && plan.home?.places[0].position == FloorPoint(x: -2, y: 0))
        let new = try #require(RoomEditor.Draft.new(in: plan))
        new.save(in: &plan)
        #expect(plan.rooms?.count == 2 && plan.home?.places.count == 2)
    }

    @Test func `a door points out of the room`() throws {
        let room = ScannedRoom.samples[0]
        for part in room.openings {
            #expect(!room.contains(part.center + room.outward(part) * 0.2))
        }
        let window = try #require(room.surfaces.first { $0.kind == .window })
        #expect(near(room.outward(window), FloorPoint(x: 0, y: -1)))
    }

    @Test func `the text gives the places that the drawing shows`() throws {
        var plan = sample()
        let rooms = try #require(plan.rooms)
        #expect(plan.neighbours(of: rooms[0].id).map(\.side) == [.right] && plan.neighbours(of: rooms[1].id).map(\.side) == [.left])
        let window = try #require(rooms[0].surfaces.first { $0.kind == .window })
        var place = try #require(plan.homePlan.place(of: rooms[0].id))
        #expect(place.side(of: window, in: rooms[0]) == .top)
        place.turns = 1
        #expect(place.side(of: window, in: rooms[0]) == .right)
        let mark = HomePlan.Mark(kind: .gas, room: rooms[0].id, spot: window.center, note: "Panel")
        #expect(plan.location(of: mark, english).contains("Window, at the top — Panel"))
        plan.updateHome { $0.places[1].position = FloorPoint(x: 9, y: 0) }
        #expect(plan.neighbours(of: rooms[0].id).isEmpty)
    }

    @Test func `all openings of a room can be ways out`() throws {
        var plan = Household()
        var room = try rectangle(9, 9)
        for index in 0 ..< 8 { room.surfaces.append(ScannedRoom.opening(.window, on: room.walls[index % 4], distance: 2, width: 0.5)) }
        plan.saveRoom(room)
        plan.updateHome { $0.places[0].ways = room.openings.map { HomePlan.Way(opening: $0.id) } + [HomePlan.Way(note: "Balcony")] }
        #expect(plan.valid && plan.home?.places[0].ways.count == 9)
    }

    @Test func `paper without notes has no words of the user about a way out`() throws {
        var plan = sample()
        plan.updateHome { $0.places[0].ways = [HomePlan.Way(note: "Key under the pot")] }
        var selection = HomePaper.Selection(language: .english)
        #expect(HomePaper(plan: plan, selection: selection, app: english).blocks[0].lines[0].contains("Key under the pot"))
        selection.notes = false
        let paper = HomePaper(plan: plan, selection: selection, app: english)
        #expect(paper.blocks[0].lines[0].contains("Another way out") && !paper.blocks[0].lines[0].contains("Key"))
        #expect(PDFDocument(data: paper.pdf())?.string?.contains("Key under") == false)
    }

    @Test(arguments: AppLanguage.allCases) func `the paper has the selected data and no claim of safety`(_ language: AppLanguage) throws {
        var plan = sample()
        plan.rooms?[1].name = "Synthetic bedroom"
        let point = MeetingPoint(name: "Gate", latitude: 41.7, longitude: 44.8)
        plan.points = [point]
        plan.updateHome {
            $0.meeting = point.id
            $0.marks = [HomePlan.Mark(kind: .gas, note: "Behind the panel"), HomePlan.Mark(kind: .exit, note: "Front")]
        }
        var selection = HomePaper.Selection(language: language)
        func text(_ data: Data) throws -> String { try #require(PDFDocument(data: data)?.string) }
        let full = try text(HomePaper(plan: plan, selection: selection, app: english).pdf())
        #expect(full.contains("Synthetic bedroom") && full.contains("Behind the panel") && full.contains("Gate") && !full.contains("41"))
        (selection.shutoffs, selection.notes, selection.meeting, selection.ways) = (false, false, false, false)
        let small = HomePaper(plan: plan, selection: selection, app: english)
        let short = try text(small.pdf())
        #expect(short.contains("Synthetic bedroom") && !short.contains("Behind the panel") && !short.contains("Gate") && !short.contains("Front"))
        #expect(small.blocks[0].lines.allSatisfy { !$0.contains(" — ") })
    }

    @Test func `each mark has its own symbol on paper`() throws {
        // The tests draw each page, because an empty symbol gives no error.
        let pages = try HomePlan.Mark.Kind.allCases.map { kind -> Data in
            var plan = Household()
            let room = try rectangle(4, 3)
            plan.saveRoom(room)
            plan.updateHome { $0.marks = [HomePlan.Mark(kind: kind, room: room.id, spot: FloorPoint(x: 1, y: 1))] }
            let drawing = HomeDrawing(plan, colors: .print)
            let size = CGSize(width: 300, height: 300)
            let pdf = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: size)).pdfData { context in
                context.beginPage()
                drawing.draw(in: CGRect(origin: .zero, size: size), context.cgContext)
            }
            let page = try #require(PDFDocument(data: pdf)?.page(at: 0))
            return try #require(page.thumbnail(of: CGSize(width: 900, height: 900), for: .mediaBox).pngData())
        }
        #expect(Set(pages).count == HomePlan.Mark.Kind.allCases.count)
    }

    @Test func `a long plan continues on the next page`() throws {
        var plan = Household()
        for index in 1 ... 60 { try plan.saveRoom(rectangle(3, 3, "Synthetic room \(index)")) }
        #expect(plan.valid)
        let document = try #require(PDFDocument(data: HomePaper(plan: plan, selection: HomePaper.Selection(language: .english), app: english).pdf()))
        #expect(document.pageCount > 1 && document.string?.contains("Synthetic room 60") == true)
    }
}
