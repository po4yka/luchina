#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct CurrentStudyTests {
    private typealias Part = SceneDrawing.Part

    private func find(_ parts: [Part], _ size: V3) throws -> Part {
        try #require(parts.first { $0.visible && simd_distance($0.size, size) < 0.0001 })
    }

    private func soles(_ parts: [Part]) -> [V3] {
        parts.filter { $0.visible && $0.shape == .turned(.outsole) }.map(\.center)
    }

    @Test func theWalkerAndTheStickSeparateOnlyInTheFasterLane() throws {
        for frame in 0 ... 20 {
            let t = Float(frame) / 20
            let base = VisualScene.riverPace.drawing(at: t).parts
            let fast = VisualScene.riverPace.drawing(at: t, alternate: true).parts
            let hips = try find(base, [0.176, 0.101, 0.142]).center
            let other = try find(fast, [0.176, 0.101, 0.142]).center
            let stick = try #require(base.first { $0.tint == .leather && $0.shape == .cylinder })
            let quicker = try #require(fast.first { $0.tint == .leather && $0.shape == .cylinder })
            #expect(hips == other && hips.z > 1)
            #expect(abs(stick.center.x - hips.x) < 0.0001)
            #expect(quicker.center.x + 0.0001 >= stick.center.x)
            if frame == 20 { #expect(quicker.center.x > hips.x + 1) }
        }
    }

    @Test func releaseSeparatesTheChestBuckleButLeavesTheBeltAndBeaconInPlace() throws {
        func buckles(_ parts: [Part]) -> [V3] {
            parts.filter { $0.size == [0.073, 0.084, 0.059] }.map(\.center)
        }
        let start = VisualScene.riverBuckles.drawing(at: 0).parts
        let finish = VisualScene.riverBuckles.drawing(at: 1).parts
        let closed = buckles(start), opened = buckles(finish)
        try #require(closed.count == 4 && opened.count == 4)
        #expect(closed[1] == opened[1] && closed[3] == opened[3])
        #expect(opened[0].x < closed[0].x && opened[2].x > closed[2].x)
        #expect(soles(start) == soles(finish))
        let beacon = try find(start, [0.114, 0.181, 0.07])
        let after = try find(finish, beacon.size)
        #expect(beacon.center == after.center)
    }

    @Test func thePoleTouchesTheBedBeforeTheFirstFootMovesAndStaysDuringTransfer() throws {
        var moved = false
        for frame in 0 ... 60 {
            let t = Float(frame) / 60
            let parts = VisualScene.riverPole.drawing(at: t).parts
            let pole = try find(parts, [0.048, 2.689, 0.048])
            let axis = pole.rotation.act([0, 1, 0])
            let tip = pole.center - axis * (pole.size.y / 2)
            let feet = soles(parts)
            try #require(feet.count == 2)
            #expect(tip.x < -1.2 && feet.allSatisfy { $0.z < tip.z })
            let span = axis * pole.size.y
            let horizontal = simd_length(V3(span.x, 0, span.z))
            #expect(span.x > 0 && span.z < 0)
            #expect(abs(span.y - horizontal) < 0.0001)
            #expect(feet.contains { abs($0.y - 0.029) < 0.0001 })
            if feet.contains(where: { $0.y > 0.030 }) {
                moved = true
                #expect(simd_distance(tip, [-1.228, 0, 0.581]) < 0.0001)
            }
            let palms = parts.filter { $0.size == [0.133, 0.131, 0.068] }
            try #require(palms.count == 2)
            for palm in palms {
                let ray = palm.rotation.act([0, 1, 0])
                let normal = palm.rotation.act([0, 0, 1])
                let grip = palm.center + ray * 0.07 + normal * 0.038
                #expect(simd_length(simd_cross(grip - tip, axis)) < 0.001)
            }
        }
        #expect(moved)
    }

    @Test(arguments: [false, true])
    func theRiverShuffleKeepsAPlantedFootAndReturnsOnlyOnTheRetreatBranch(_ retreat: Bool) throws {
        let start = soles(VisualScene.riverShuffle.drawing(at: 0).parts)
        var last = start
        for i in 1 ... 64 {
            let t = Float(i) / 64
            let feet = soles(VisualScene.riverShuffle.drawing(at: t, alternate: retreat).parts)
            try #require(feet.count == 2)
            #expect(feet.allSatisfy { $0.y <= 0.0551 })
            #expect(feet.contains { abs($0.y - 0.029) < 0.0001 })
            #expect(feet[1].x - feet[0].x > 0.502)
            last = feet
        }
        if retreat {
            #expect(last == start)
        } else {
            #expect(zip(last, start).allSatisfy { $0.x > $1.x && $0.z > $1.z })
        }
    }

    @Test func thePackStopsBeforeTheBodySlidesFree() throws {
        func pair(_ t: Float, _ snag: Bool) throws -> (pack: V3, hip: V3) {
            let parts = VisualScene.riverDrift.drawing(at: t, alternate: snag).parts
            let pack = try find(parts, [0.588, 0.86, 0.345])
            let hip = try find(parts, [0.515, 0.302, 0.368])
            return (pack.center, hip.center)
        }
        let caught = try pair(0.21, true)
        let open = try pair(0.698, true)
        let end = try pair(1, true)
        #expect(caught.pack == open.pack && open.pack == end.pack)
        #expect(open.hip == caught.hip && end.hip.x > open.hip.x + 1.3)
        let free = try pair(1, false)
        #expect(free.hip.z > caught.hip.z + 0.9)
        #expect(simd_distance(free.hip - free.pack, caught.hip - caught.pack) < 0.0001)
    }

    @Test func driftingAtTheSurfaceDoesNotPullTheFloatUnder() throws {
        var last: Float = 1
        for frame in 0 ... 24 {
            let parts = VisualScene.ripSurface.drawing(at: Float(frame) / 24).parts
            let float = try find(parts, [0.294, 0.306, 0.294])
            #expect(float.center.z < last && float.center.y == 0.071)
            last = float.center.z
        }
        #expect(last < -1.7)
    }

    @Test func deepWaterDoesNotAllowAnUnsupportedWalk() throws {
        for frame in 0 ... 21 {
            let t = Float(frame) / 21
            let shallow = soles(VisualScene.ripFooting.drawing(at: t).parts)
            let water = VisualScene.ripFooting.drawing(at: t, alternate: true)
            let deep = soles(water.parts)
            let contacts = water.contacts.filter { $0.width == 0.27 }
            #expect(contacts.count == 2)
            #expect(contacts.allSatisfy { $0.center.y == -2.628 && $0.strength == 0 })
            try #require(shallow.count == 2 && deep.count == 2)
            #expect(shallow.contains { abs($0.y + 1.325) < 0.0001 })
            #expect(deep.allSatisfy { $0.z < -0.6 && $0.y > -2.6 })
            if t == 1 { #expect(shallow.allSatisfy { $0.z > 0.8 }) }
        }
    }

    @Test func theSignalKeepsTheMouthClearWhileBothEarsTouchWater() throws {
        let parts = VisualScene.ripSignal.drawing(at: 0.91).parts
        let mouth = try find(parts, [0.059, 0.01, 0.011])
        let ears = parts.filter { $0.size == [0.05, 0.082, 0.052] }
        let hands = parts.filter { $0.size == [0.133, 0.131, 0.068] }
        #expect(ears.count == 2 && ears.allSatisfy { abs($0.center.y) < 0.026 })
        #expect(mouth.center.y > 0.09)
        #expect(hands.filter { $0.center.y > 0.6 }.count == 1)
    }

    @Test func barkAndFingertipsTravelTogetherAfterTheGrip() throws {
        var last: Float = -1
        for frame in 11 ... 20 {
            let parts = VisualScene.coastTimber.drawing(at: Float(frame) / 20).parts
            let trunk = try find(parts, [0.342, 2.27, 0.342])
            let joints = parts.filter { $0.tint == .skin && $0.size == V3(repeating: 0.03) }
            try #require(joints.count == 24)
            #expect(trunk.center.x > last && abs(trunk.center.y) < 0.025)
            for joint in joints {
                let r = joint.center - trunk.center
                #expect(abs(simd_length(SIMD2(r.y, r.z)) - 0.189) < 0.0001)
            }
            last = trunk.center.x
        }
    }

    @Test func theMooredHullStaysInPortWhileTheOccupantGoesUphill() throws {
        let hull = V3(0.851, 0.259, 0.624)
        let head = V3(0.133, 0.167, 0.146) * 0.731
        let started = VisualScene.coastVessel.drawing(at: 0, alternate: true).parts
        let ended = VisualScene.coastVessel.drawing(at: 1, alternate: true).parts
        let anchor = try find(started, hull)
        let moored = try find(ended, hull)
        let inland = try find(ended, head)
        let atSea = try find(VisualScene.coastVessel.drawing(at: 1).parts, hull)
        #expect(anchor.center.x == moored.center.x && moored.center.x < 0)
        #expect(inland.center.x > 2 && inland.center.y > 1.2)
        #expect(atSea.center.x < -2)
    }
}
#endif
