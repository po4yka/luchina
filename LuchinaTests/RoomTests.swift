import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing

private let english = AppLocale(language: .english, region: "001")
private let square = [FloorPoint(x: 0, y: 0), FloorPoint(x: 4, y: 0), FloorPoint(x: 4, y: 3), FloorPoint(x: 0, y: 3)]

struct RoomTests {
    @Test func `a walk through two rooms keeps their sizes and positions`() throws {
        let rooms = ScannedRoom.samples
        try #require(rooms.count == 2)
        let (living, bedroom) = (rooms[0], rooms[1])
        #expect(rooms.allSatisfy { $0.valid && $0.source == .scan } && living.space != nil && living.space == bedroom.space)
        #expect(abs(living.area - 20) < 0.01 && abs(bedroom.area - 12) < 0.01)
        #expect((living.size - FloorPoint(x: 5, y: 4)).length < 0.01 && (bedroom.size - FloorPoint(x: 3, y: 4)).length < 0.01)
        #expect((bedroom.origin - living.origin - FloorPoint(x: 5, y: 0)).length < 0.01)
        #expect(living.walls.count == 4 && living.openings.count == 3 && living.items.map(\.kind) == [.sofa, .storage, .television])
        // The floor is below the start of the camera, but the heights start at the floor.
        let window = try #require(living.surfaces.first { $0.kind == .window })
        #expect(abs(window.elevation - 1.5) < 0.01 && window.wall == living.walls.first?.id)
        #expect((window.center - FloorPoint(x: 2, y: 0)).length < 0.01)
        let storage = try #require(living.items.first { $0.kind == .storage })
        #expect(storage.corners.contains { ($0 - FloorPoint(x: 4.8, y: 0.2)).length < 0.01 })
    }

    @Test func `a scan without a floor uses the walls, and a scan without walls gives no room`() throws {
        var parts = RoomParts.sampleWalk[0]
        parts.floor = []
        parts.parts.removeAll { $0.kind == .floor }
        let room = try #require(ScannedRoom.rooms(from: [parts]).first)
        #expect(abs(room.area - 20) < 0.01 && room.outline.count == 4)
        parts.parts.removeAll { $0.kind == .surface(.wall) }
        #expect(ScannedRoom.rooms(from: [parts]).isEmpty)
        var damaged = RoomParts.sampleWalk[0]
        damaged.parts[1].width = .infinity
        #expect(ScannedRoom.rooms(from: [damaged]).isEmpty)
    }

    @Test func `an unknown wall does not reject a room`() throws {
        var parts = RoomParts.sampleWalk[1]
        for index in parts.parts.indices where parts.parts[index].kind == .surface(.door) { parts.parts[index].parent = UUID() }
        let room = try #require(ScannedRoom.rooms(from: [parts]).first)
        #expect(room.openings.map(\.wall) == [nil])
    }

    @Test func `a drawing makes walls and its doors move with them`() throws {
        var room = try #require(ScannedRoom(drawing: square.map { $0 + FloorPoint(x: 7, y: 7) }))
        #expect(room.source == .drawing && room.walls.count == 4 && abs(room.area - 12) < 0.001 && room.outline == square)
        room.surfaces.append(ScannedRoom.opening(.door, on: room.walls[0], distance: 1, width: 0.9))
        room.surfaces.append(ScannedRoom.opening(.window, on: room.walls[1], distance: 9, width: 1))
        #expect((room.openings[1].center - FloorPoint(x: 4, y: 2.5)).length < 0.001)
        let (door, window) = (room.openings[0].id, room.openings[1].id)
        // The right wall moves, and a new corner on the left moves the start of the room.
        let shift = room.redraw([FloorPoint(x: -1, y: 0), FloorPoint(x: 3, y: 0), FloorPoint(x: 3, y: 3), FloorPoint(x: -1, y: 3)])
        #expect(shift == FloorPoint(x: -1, y: 0) && room.openings.map(\.id) == [door, window])
        #expect(room.openings[0].center == FloorPoint(x: 2, y: 0) && room.openings[0].wall == room.walls[0].id && room.valid)
        #expect(room.openings[1].center == FloorPoint(x: 4, y: 2.5) && room.openings[1].wall == room.walls[1].id)
        // A new corner divides the wall below the door. The door goes to the nearest part.
        let corners = [FloorPoint(x: 0, y: 0), FloorPoint(x: 2, y: 0), FloorPoint(x: 4, y: 0), FloorPoint(x: 4, y: 3), FloorPoint(x: 0, y: 3)]
        _ = room.redraw(corners)
        #expect(room.openings.map(\.id) == [door, window] && room.valid && abs(room.openings[0].center.y) < 0.001)
        // The right wall is now shorter than the window.
        _ = room.redraw([corners[0], corners[1], corners[2], FloorPoint(x: 4, y: 0.5), corners[4]])
        #expect(room.openings.map(\.id) == [door])
        var scanned = try #require(ScannedRoom.samples.first)
        #expect(scanned.redraw(square) == nil)
    }

    @Test(arguments: [
        [(0, 0), (4, 0)], [(0, 0), (4, 0), (8, 0)], [(0, 0), (4, 3), (4, 0), (0, 3)], [(0, 0), (4, 0), (4, 0), (0, 3)],
        [(0, 0), (4, 0), (2, 0), (2, 3)], [(0, 0), (4, 0), (4, 4), (2, 0), (0, 4)], [(0, 0), (900, 0), (0, 3)],
    ]) func `impossible outlines make no room`(_ corners: [(Double, Double)]) {
        #expect(ScannedRoom(drawing: corners.map { FloorPoint(x: $0.0, y: $0.1) }) == nil)
    }

    @Test @MainActor func `rooms are encrypted with the plan and old plans still open`() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: EncryptedPlan.self, StoredFile.self, configurations: config)
        let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
        var plan = Household()
        let old = try JSONEncoder().encode(PlanSnapshot(plan: plan))
        #expect(!String(decoding: old, as: UTF8.self).contains("rooms"))
        let previous = String(decoding: old, as: UTF8.self).replacingOccurrences(of: #""version":9"#, with: #""version":7"#)
        #expect(try JSONDecoder().decode(PlanSnapshot.self, from: Data(previous.utf8)).plan == plan)
        var room = ScannedRoom.samples[0]
        room.name = "Synthetic room"
        plan.saveRoom(room)
        try vault.write(plan)
        #expect(try vault.read() == plan)
        let payload = try #require(vault.context.fetch(FetchDescriptor<EncryptedPlan>()).first).payload
        #expect(payload.range(of: Data(room.name.utf8)) == nil)
        let backup = try PlanBackup(plan)
        #expect(try PlanBackup.open(backup.file, code: backup.recoveryCode).plan.rooms == [room])
        // An older app does not know the rooms, so it must not get them in an older envelope.
        let relabeled = try String(decoding: JSONEncoder().encode(PlanSnapshot(plan: plan)), as: UTF8.self).replacingOccurrences(of: #""version":9"#, with: #""version":7"#)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(PlanSnapshot.self, from: Data(relabeled.utf8)) }
    }

    @Test func `a damaged room does not enter the plan`() {
        var plan = Household()
        let room = ScannedRoom.samples[0]
        plan.rooms = [room, room]
        #expect(!plan.valid)
        plan.rooms = [room]
        #expect(plan.valid)
        plan.rooms?[0].items[0].width = .nan
        #expect(!plan.valid)
        plan.saveRoom(room)
        #expect(plan.valid && plan.room(room.id) == room)
        plan.removeRoom(room.id)
        #expect(plan.rooms == nil)
    }
}

@MainActor struct RoomScanTests {
    @Test func `without LiDAR the app does not ask for the camera`() async {
        let scan = RoomScan()
        await scan.open(supported: false) { Issue.record("The app asked for the camera"); return true }
        #expect(scan.stage == .unsupported)
        let refused = RoomScan()
        await refused.open(supported: true) { false }
        #expect(refused.stage == .denied && refused.rooms.isEmpty)
    }

    @Test func `the urgent guides stop the camera and keep the finished rooms`() async {
        let scan = RoomScan()
        await scan.open(supported: true) { true }
        scan.interrupt()
        #expect(scan.stage == .failed(.other) && scan.rooms.isEmpty)
        scan.again()
        scan.receive(RoomParts.sampleWalk[0])
        scan.interrupt()
        #expect(scan.stage == .failed(.other) && scan.rooms.count == 1)
        scan.receive(RoomParts.sampleWalk[1])
        scan.again()
        #expect(scan.stage == .scanning && scan.rooms.count == 1)
    }

    @Test func `an L-shaped room has its middle inside`() throws {
        let corners = [(0.0, 0.0), (1, 0), (1, 4), (5, 4), (5, 5), (0, 5)].map { FloorPoint(x: $0.0, y: $0.1) }
        let room = try #require(ScannedRoom(drawing: corners))
        #expect(!room.contains(room.size * 0.5) && room.contains(room.middle))
        #expect(room.spot(near: FloorPoint(x: 4, y: 1)) == nil && room.spot(near: FloorPoint(x: -0.2, y: 2)) == FloorPoint(x: 0, y: 2))
    }

    @Test func `the next room stays in the space of the walk until a failure`() async {
        let scan = RoomScan()
        await scan.open(supported: true) { true }
        scan.finishRoom()
        #expect(scan.stage == .processing)
        scan.receive(RoomParts.sampleWalk[0])
        #expect(scan.stage == .found && scan.rooms.count == 1)
        scan.nextRoom()
        scan.finishRoom()
        scan.receive(RoomParts.sampleWalk[1])
        scan.use = .kitchen
        #expect(scan.rooms.map(\.use) == [.livingRoom, .kitchen] && Set(scan.rooms.map(\.space)).count == 1)
        scan.again()
        #expect(scan.rooms.count == 1)
        scan.fail(.lost)
        #expect(scan.stage == .failed(.lost) && scan.rooms.count == 1)
        scan.again()
        scan.finishRoom()
        scan.receive(RoomParts.sampleWalk[1])
        #expect(scan.rooms.count == 2 && Set(scan.rooms.map(\.space)).count == 2)
        // A late answer of the camera changes nothing.
        scan.fail(.other)
        #expect(scan.stage == .found)
    }

    @Test func `an empty scan is a failure`() async {
        let scan = RoomScan()
        await scan.open(supported: true) { true }
        scan.finishRoom()
        scan.receive(RoomParts(parts: []))
        #expect(scan.stage == .failed(.empty))
    }

    @Test(arguments: AppLanguage.allCases) func `each part of a room has a name`(_ language: AppLanguage) {
        let app = AppLocale(language: language, region: "001")
        for names in [ScannedRoom.Item.Kind.allCases.map { $0.title(app) }, ScannedRoom.Use.allCases.map { $0.title(app) }] {
            #expect(names.allSatisfy { !$0.isEmpty } && Set(names).count == names.count)
        }
        #expect(ScannedRoom.samples[0].title(app) == ScannedRoom.Use.livingRoom.title(app))
    }
}
