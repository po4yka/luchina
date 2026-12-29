#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct HouseholdStudyTests {
    @Test func handwashingKeepsTheCleanOutletAboveTheWasteBucket() throws {
        for index in 0 ... 20 {
            let parts = VisualScene.washStation.drawing(at: Float(index) / 20).parts
            let container = try #require(parts.first { $0.tint == .graphite })
            let nozzle = try #require(parts.last { $0.tint == .silver })
            #expect(nozzle.center.y - nozzle.size.y / 2 > container.center.y + container.size.y / 2)
            let water = parts.filter { $0.visible && $0.tint == .water }
            #expect(water.count == (index > 4 ? 2 : 1))
            for part in water {
                #expect(abs(part.center.x - container.center.x) < 0.001)
                #expect(abs(part.center.z - container.center.z) < 0.001)
            }
        }
    }

    @Test func theSeatDescendsOnlyAfterBothLinersAreInPlace() throws {
        let end = VisualScene.linedBucket.drawing(at: 1).parts
        for index in 0 ... 20 {
            let parts = VisualScene.linedBucket.drawing(at: Float(index) / 20).parts
            let seat = try #require(parts.first { $0.tint == .porcelain })
            let bags = parts.filter { $0.tint == .teal || $0.tint == .sky }
            #expect(bags.count == 2)
            #expect(bags[0].size.x > bags[1].size.x)
            if seat.center.y < 0.8 {
                #expect(bags.map(\.center) == end.filter { $0.tint == .teal || $0.tint == .sky }.map(\.center))
            }
        }
    }

    @Test func hingesStayFixedAsTheOutsideAndInsideDoorsTurn() throws {
        func pins(_ t: Float) -> [V3] {
            VisualScene.spillExit.drawing(at: t).parts.filter {
                $0.tint == .brass && $0.shape == .cylinder
            }.map(\.center)
        }
        let start = pins(0)
        try #require(start.count == 6)
        for i in 1 ... 64 { #expect(pins(Float(i) / 64) == start) }
    }

    @Test func shardsStayBetweenTheFoldsAndClearTheOpenZip() throws {
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let parts = VisualScene.shardWrap.drawing(at: t).parts
            let sheet = try #require(parts.first { $0.tint == .porcelain && $0.size.x == 0.838 })
            let glass = parts.filter { $0.tint == .glass }
            let zip = parts.filter { $0.tint == .teal && $0.size.y == 0.037 }
            try #require(zip.count == 2 && glass.count == 3)
            #expect(!parts.contains { $0.visible && $0.tint == .skin })
            for fragment in glass {
                let delta = fragment.center - sheet.center
                #expect(abs(delta.x) < 0.15 && abs(delta.z) < 0.08)
                #expect(abs(delta.y - 0.044) < 0.0001)
            }
            if t > 0.42 {
                let folds = parts.filter { $0.tint == .fabric && $0.size.x == 0.41 }
                #expect(folds.count == 2 && folds.allSatisfy { $0.center.y > sheet.center.y + 0.09 })
            }
            if t > 0.55 && t < 0.72 {
                #expect(sheet.center.y > zip[0].center.y)
                #expect(abs(zip[0].center.z - zip[1].center.z) > sheet.size.z)
            }
            if t >= 0.91 {
                #expect(sheet.center.y < 0.06 && abs(sheet.center.z + 0.58) < 0.0001)
            }
        }
    }

    @Test(arguments: [false, true])
    func tapeLeavesTheFloorOnlyAfterTheTowelIsInTheBag(cards: Bool) throws {
        func heights(_ t: Float) throws -> V3 {
            let parts = VisualScene.beadLift.drawing(at: t, alternate: cards).parts
            let bead = try #require(parts.first { $0.tint == .silver && $0.size.x == 0.158 })
            let fleck = try #require(parts.first { $0.tint == .silver && $0.size.x == 0.072 })
            let tape = try #require(parts.first { $0.tint == .gold })
            return [bead.center.y, fleck.center.y, tape.center.y]
        }
        let carry = try heights(0.51), contact = try heights(0.69), raised = try heights(0.8)
        #expect(carry.x > 0.8 && carry.y == contact.y)
        #expect(contact.x < 0.18 && raised.x == contact.x && raised.y > 0.7)
        #expect(abs(raised.z - raised.y - 0.044) < 0.0001)
        #expect(abs(contact.z - contact.y - 0.044) < 0.0001)
    }

    @Test func coverPrecedesTheWaveAndTheRouteFollowsIt() throws {
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let parts = VisualScene.coverThenMove.drawing(at: t).parts
            let head = try #require(parts.first { $0.tint == .skin && $0.size.y == 0.362 })
            let wave = parts.filter { $0.visible && $0.tint == .gold && $0.size.x == 0.078 }
            let path = parts.filter { $0.visible && $0.tint == .teal && $0.size.x == 0.132 }
            if !wave.isEmpty {
                #expect(path.isEmpty)
                #expect(head.center.y < 0.23 && head.rotation.act([0, 0, 1]).y < -0.99)
            }
            if t <= 0.76 { #expect(path.isEmpty) }
            if t == 0.625 { #expect(wave.count == 3) }
            if t == 1 { #expect(path.count == 7) }
        }
    }

    @Test func coatAndBagMoveTogetherOnlyAfterTheDrop() throws {
        func pose(_ t: Float) throws -> V3 {
            let parts = VisualScene.dustyCoat.drawing(at: t).parts
            let coat = try #require(parts.first { $0.tint == .blue && $0.size.x == 0.341 })
            let head = try #require(parts.first { $0.tint == .skin && $0.size.y == 0.362 })
            let bag = try #require(parts.first { $0.tint == .slate && $0.size == V3(1.193, 0.028, 0.827) })
            #expect(coat.center.y + coat.size.y / 2 < head.center.y - 0.18)
            #expect(abs(coat.center.x + 0.174 - bag.center.x) < 0.0001)
            return [coat.center.x, coat.center.y, coat.center.z]
        }
        let start = try pose(0), release = try pose(0.56), inside = try pose(0.74), end = try pose(1)
        #expect(start.x == release.x && release.x == inside.x)
        #expect(release.y > 0.78 && inside.y < 0.47)
        #expect(end.x > inside.x + 1.5 && end.y == inside.y)
    }

    @Test func floodingKeepsTheResidentAboveTheBasement() throws {
        func height(_ scene: VisualScene, _ alternate: Bool) throws -> Float {
            let parts = scene.drawing(at: 1, alternate: alternate).parts
            let head = try #require(parts.first { $0.tint == .skin && $0.size.y > 0.16 })
            return head.center.y
        }
        let dry = try height(.dryRefuge, false), flooded = try height(.dryRefuge, true)
        let middle = try height(.innerShelter, false), basement = try height(.innerShelter, true)
        #expect(dry == basement && flooded == middle && flooded - dry > 1)
    }

    @Test func timeAloneCannotOpenTheExit() throws {
        func latch(_ t: Float, _ cleared: Bool) throws -> V3 {
            let parts = VisualScene.shelterWait.drawing(at: t, alternate: cleared).parts
            return try #require(parts.first { $0.shape == .ball && $0.tint == .brass }).center
        }
        let initial = try latch(0, false), waiting = try latch(1, false)
        let message = try latch(0.6, true), open = try latch(1, true)
        #expect(initial == waiting && waiting == message)
        #expect(open.z < message.z - 0.6)
    }

    @Test func theTruckMovesAwayWhileTheWheelTurnsAboutItsFixedHub() throws {
        var last: Float = 1
        for i in 0 ... 20 {
            let parts = VisualScene.wheelGap.drawing(at: Float(i) / 20).parts
            let truck = try #require(parts.first { $0.tint == .silver && $0.size.x == 0.716 })
            let hub = try #require(parts.first { $0.tint == .slate && $0.size.x == 0.487 })
            let rim = parts.filter { $0.tint == .rubber && $0.size.x == 0.094 }
            #expect(rim.count == 32)
            #expect(rim.allSatisfy { abs(simd_distance($0.center, hub.center) - 0.594) < 0.001 })
            #expect(truck.center.z <= last)
            last = truck.center.z
        }
        #expect(last < -1.4)
    }

    @Test func noWaterRunsWhenWashingIsNotPossible() {
        func water(_ alternate: Bool) -> Bool {
            VisualScene.washAfterDust.drawing(at: 0.9, alternate: alternate).parts.contains { $0.visible && $0.tint == .water }
        }
        #expect(water(false))
        #expect(!water(true))
    }

    /// The card for a fallen power line asks for 10 metres. A person 1.7 metres high gives the scale.
    @Test(arguments: [(VisualScene.reportWire, Float(0.062), Float(0.717 / 0.198)),
                      (.coastDamage, 0.044, 0.79 / 0.133), (.coastDebris, 0.044, 0.79 / 0.133)])
    func peopleStayTenMetresFromAFallenWire(_ scene: VisualScene, thickness: Float, heightPerHead: Float) throws {
        for frame in 0 ... 20 {
            let parts = scene.drawing(at: Float(frame) / 20).parts.filter(\.visible)
            let head = try #require(parts.filter { $0.tint == .skin }.max { $0.center.y < $1.center.y })
            let metre = head.size.x * heightPerHead / 1.7
            let wire = parts.filter { $0.tint == .ink && abs(min($0.size.x, $0.size.z) - thickness) < 0.0001 }
            #expect(wire.count >= 4)
            for part in wire {
                let gap = simd_distance(SIMD2(part.center.x, part.center.z), SIMD2(head.center.x, head.center.z))
                #expect(gap - part.size.y / 2 >= 10 * metre)
            }
        }
    }
}
#endif
