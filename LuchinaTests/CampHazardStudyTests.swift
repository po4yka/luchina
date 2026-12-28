#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct CampHazardStudyTests {
    private let up = V3(0, 1, 0)
    private let tolerance: Float = 0.0001

    @Test func waterLeavesTheRimAndReachesEveryCoalBeforeItLooksWet() throws {
        let initial = VisualScene.emberSoak.drawing(at: 0).parts
        let coals = initial.filter { $0.tint == .ink }
        let blade = try #require(initial.first { $0.tint == .aluminum && $0.size.x == 0.351 })
        try #require(coals.count == 7)
        var reached = Set<Int>()
        for frame in 0 ... 100 {
            let parts = VisualScene.emberSoak.drawing(at: Float(frame) / 100).parts.filter(\.visible)
            #expect(parts.contains { $0.center == blade.center && $0.size == blade.size })
            let stream = parts.filter { $0.tint == .water && $0.shape == .cylinder }
            if let first = stream.first, let last = stream.last {
                let pail = try #require(parts.first { $0.tint == .blue })
                let lip = pail.center + pail.rotation.act([0, pail.size.y / 2, pail.size.z / 2])
                let start = first.center - first.rotation.act(up) * (first.size.y / 2)
                #expect(simd_distance(lip, start) < tolerance)
                let impact = last.center + last.rotation.act(up) * (last.size.y / 2)
                for (i, coal) in coals.enumerated() {
                    let local = abs(coal.rotation.inverse.act(impact - coal.center))
                    if local.x < coal.size.x / 2 && local.z < coal.size.z / 2 {
                        reached.insert(i)
                    }
                }
            }
            let wet = parts.filter { $0.tint == .water && $0.shape == .ball }
            #expect(wet.allSatisfy { patch in reached.contains { coals[$0].center.x == patch.center.x } })
            if frame == 0 { #expect(wet.isEmpty) }
            if frame == 100 { #expect(stream.isEmpty && wet.count == coals.count) }
        }
        #expect(reached.count == 7)
    }

    @Test func onlyBeadsThatTouchTheCardMoveAndTheSeamRemainsOccupied() throws {
        let initial = VisualScene.beadSweep.drawing(at: 0).parts.filter { $0.tint == .silver }
        let seam = try #require(initial.last)
        try #require(initial.count == 6)
        for frame in 0 ... 80 {
            let parts = VisualScene.beadSweep.drawing(at: Float(frame) / 80).parts.filter(\.visible)
            let beads = parts.filter { $0.tint == .silver }
            let card = try #require(parts.first { $0.tint == .sand })
            #expect(beads.last?.center == seam.center)
            if frame <= 44 {
                for (start, bead) in zip(initial, beads).dropLast() {
                    let local = card.rotation.inverse.act(bead.center - card.center)
                    let gap = local.x - (card.size.x + bead.size.x) / 2
                    #expect(bead.center.x >= start.center.x && bead.center.z == start.center.z)
                    #expect(gap >= -tolerance)
                    if bead.center.x > start.center.x || frame == 44 { #expect(abs(gap) < tolerance) }
                }
            }
            let glint = parts.filter { $0.tint == .gold && $0.center.x == seam.center.x }
            let lens = try #require(parts.first { $0.tint == .gold && $0.center.x < 0 })
            #expect(!glint.isEmpty == (abs(lens.center.z - seam.center.z) < 0.092))
        }
    }

    @Test func theJambAndFlueAxisStayFixedWhileTheFanSlows() throws {
        func fan(_ t: Float) throws -> V3 {
            let parts = VisualScene.airIntakes.drawing(at: t).parts
            return try #require(parts.first { $0.tint == .gold && $0.shape == .ball }).center
        }
        let early = try fan(0.2), running = try fan(0.4), stopped = try fan(0.84), end = try fan(1)
        #expect(early != running && stopped == end)
        for frame in 0 ... 40 {
            let parts = VisualScene.airIntakes.drawing(at: Float(frame) / 40).parts
            let door = try #require(parts.first { $0.tint == .wood && $0.size.y == 1.85 })
            let glass = try #require(parts.first { $0.tint == .glass })
            let plate = try #require(parts.first { $0.tint == .amber })
            let jamb = door.center - door.rotation.act([door.size.x / 2, 0, 0])
            let hinge = glass.center + glass.rotation.act([0.606, 0, 0])
            #expect(simd_distance(jamb, [-1.583, 1.009, 0.074]) < tolerance)
            #expect(simd_distance(hinge, [0.782, 1.069, 0.065]) < tolerance)
            #expect(plate.center == [1.355, 1.273, 0])
            if frame == 0 { #expect(abs(plate.rotation.act(up).y) < tolerance) }
            if frame == 40 {
                #expect(door.rotation.act([1, 0, 0]).z == 0 && glass.rotation.act([1, 0, 0]).z == 0)
                #expect(plate.rotation.act(up).y == 1)
            }
        }
    }

    @Test func theMarkerClearsEachRiserAndStaysBetweenTheWaterAndTheAttic() throws {
        var last = V3(-1.18, 0.392, 0.14)
        var visited = Set<Int>()
        for frame in 0 ... 160 {
            let parts = VisualScene.floodFloors.drawing(at: Float(frame) / 160).parts
            let base = try #require(parts.first { $0.tint == .ink })
            let cap = try #require(parts.first { $0.tint == .gold })
            let water = try #require(parts.first { $0.tint == .water })
            let ceiling = try #require(parts.first { $0.tint == .leather })
            let foot = base.center - up * (base.size.y / 2)
            #expect(foot.x >= last.x && foot.y >= last.y - tolerance)
            #expect(foot.y > water.center.y + water.size.y / 2)
            #expect(cap.center.y + cap.size.y / 2 < ceiling.center.y - ceiling.size.y / 2)
            let treads = parts.filter { $0.tint == .teal }
            for (i, tread) in treads.enumerated() {
                if abs(foot.x - tread.center.x) < (base.size.x + tread.size.x) / 2 {
                    let gap = foot.y - tread.center.y - tread.size.y / 2
                    #expect(gap >= -tolerance)
                    if abs(gap) < tolerance { visited.insert(i) }
                }
            }
            last = foot
        }
        #expect(visited.count == 8)
        #expect(simd_distance(last, [1.08, 1.764, 0.14]) < tolerance)
    }
}
#endif
