#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct MountainHazardStudyTests {
    private typealias Part = SceneDrawing.Part

    private func frame(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    private func jackets(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [V3] {
        frame(scene, t, alternate).filter { $0.shape == .turned(.jacket) }.map(\.center)
    }

    @Test func theSnowCrossesTheFootOfTheSlopeBeforeItComesToRest() throws {
        let waiting = jackets(.secondSlab, 0)
        try #require(waiting.count == 1)
        var lastZ: Float = -2
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let parts = frame(.snowRunout, t)
            let front = try #require(parts.filter { $0.size.x == 0.327 }.map(\.center.z).max())
            #expect(front >= lastZ)
            if i == 0 { #expect(front < 0) }
            lastZ = front
            #expect(jackets(.secondSlab, t) == waiting)
        }
        #expect(lastZ > 1)
        let approach = try #require(jackets(.secondSlab, 1, true).first)
        #expect(approach.x < waiting[0].x - 0.9)
    }

    @Test func shovelClearsBothSidesBeforeSendingSnowDownhill() throws {
        func blocks(_ t: Float) -> [V3] {
            frame(.shovelRamp, t).filter { $0.size.x == 0.572 }.map(\.center)
        }
        let start = blocks(0)
        let side = blocks(0.64)
        let end = blocks(1)
        try #require(start.count == 3 && side.count == 3 && end.count == 3)
        #expect(side[0].z > start[0].z + 1)
        #expect(side[1].z < start[1].z - 1)
        #expect(side[2] == start[2])
        #expect(end[2].x > side[2].x + 2)
        let roof = try #require(frame(.shovelRamp, 0).first { $0.size.x == 1.697 })
        for i in 0 ... 30 {
            #expect(frame(.shovelRamp, Float(i) / 30).contains { $0.size == roof.size && $0.center == roof.center })
        }
    }

    @Test func theInfantHasDifferentProportionsAndTheCoverLeavesTheFaceOpen() throws {
        func headToChest(_ infant: Bool) throws -> Float {
            let parts = frame(.breathingAccess, 1, infant)
            let head = try #require(parts.first { $0.shape == .ball && $0.tint == .skin })
            let coat = try #require(parts.first { $0.tint == .blue && $0.shape == .turned(.jacket) })
            return head.size.x / coat.size.y
        }
        let adult = try headToChest(false)
        let infant = try headToChest(true)
        #expect(infant > 1.5 * adult)
        for i in 0 ... 24 {
            let parts = frame(.snowInsulation, Float(i) / 24)
            let nose = try #require(parts.first { $0.tint == .skin && $0.size.x == 0.079 })
            let cover = parts.filter { $0.tint == .gold || $0.tint == .teal }
            for layer in cover {
                let gap = abs(layer.center - nose.center) - (layer.size + nose.size) / 2
                #expect(gap.max() > 0)
            }
        }
    }

    @Test func theBankClimbHasOnePlantedFootWhileTheFlowDescends() throws {
        var lastHeight: Float = -1
        var lastFlow: Float = 1
        for i in 0 ... 48 {
            let parts = frame(.debrisAscent, Float(i) / 48)
            let boots = parts.filter { $0.tint == .rubber }
            try #require(boots.count == 2)
            let clearances = boots.map { boot in
                let sole = boot.center - boot.rotation.act([0, boot.size.y / 2, 0])
                return sole.y - sole.x * (1.056 / 1.849)
            }
            #expect(clearances.contains { abs($0) < 0.0001 })
            #expect(clearances.allSatisfy { $0 > -0.0001 })
            let body = try #require(parts.first { $0.shape == .turned(.jacket) })
            let flow = try #require(parts.first { $0.tint == .clay && $0.size.x == 1.183 })
            #expect(body.center.y >= lastHeight - 0.02)
            #expect(flow.center.y <= lastFlow)
            lastHeight = body.center.y
            lastFlow = flow.center.y
        }
        #expect(lastHeight > 1.4)
        #expect(lastFlow < 0.13)
    }

    @Test func theVehicleDoesNotApproachTheBridgeOrCrossTheMud() throws {
        for alternate in [false, true] {
            let origin = try #require(frame(.debrisBridge, 0, alternate).first { $0.tint == .blue })
            for i in 0 ... 20 {
                let parts = frame(.debrisBridge, Float(i) / 20, alternate)
                let car = try #require(parts.first { $0.tint == .blue })
                #expect(car.center == origin.center)
                #expect(car.center.x + car.size.x / 2 < -0.76)
                let mud = try #require(parts.first { $0.tint == .clay && $0.size.x == 1.183 })
                if alternate {
                    #expect(mud.center.z + mud.size.z / 2 > 0.46)
                } else {
                    #expect(mud.center.z + mud.size.z / 2 < 0)
                }
            }
        }
    }

    @Test func groupSeparationIncreasesWithDistanceFromTheFence() throws {
        let start = jackets(.thunderSeparation, 0)
        let end = jackets(.thunderSeparation, 1)
        try #require(start.count == 3 && end.count == 3)
        for i in 0 ..< 3 {
            #expect(end[i].z > start[i].z + 0.8)
            for j in 0 ..< i {
                #expect(simd_distance(end[i], end[j]) > simd_distance(start[i], start[j]) + 0.8)
            }
        }
    }

    @Test func theOpenBoatHasALoweredAnchorAndTheCabinHasNoAnchorSequence() throws {
        let crouching = try #require(jackets(.thunderBoat, 1).first)
        let inside = try #require(jackets(.thunderBoat, 1, true).first)
        #expect(crouching.y < inside.y - 0.21)
        #expect(inside.x < -0.431)
        for alt in [false, true] {
            let end = frame(.thunderBoat, 1, alt)
            let surface = try #require(end.first { $0.tint == .glass && $0.size.z == 1.79 })
            let hull = try #require(end.first { $0.tint == .blue && $0.size.x == 2.828 })
            #expect(hull.center.y - hull.size.y / 2 < surface.center.y)
            #expect(hull.center.y + hull.size.y / 2 >= surface.center.y)
            let anchors = end.filter { $0.tint == .graphite && $0.center.y < -0.67 }
            #expect(anchors.isEmpty == alt)
            #expect(end.contains { $0.size.x == 1.675 } == alt)
        }
    }

    @Test func aBlockedDescentKeepsThePersonAtTheSameHeightAndRetainsTheHelpSignal() throws {
        let first = try #require(jackets(.urgentDrop, 0, true).first)
        for i in 0 ... 20 {
            let t = Float(i) / 20
            #expect(jackets(.urgentDrop, t, true) == [first])
            for alternate in [false, true] {
                #expect(frame(.urgentDrop, t, alternate).contains { $0.tint == .teal && $0.size.x == 0.515 })
            }
        }
        let end = try #require(jackets(.urgentDrop, 1).first)
        #expect(first.y - end.y > 1.2)
    }

    @Test func theDescentStartsImmediatelyOnlyInTheWorseningExample() throws {
        let start = try #require(jackets(.descentTiming, 0).first)
        let early = try #require(jackets(.descentTiming, 0.27).first)
        #expect(start.y - early.y > 0.25)
        #expect(jackets(.descentTiming, 0.46, true) == [start])
        #expect(jackets(.descentTiming, 1, true) == jackets(.descentTiming, 1))
    }
}
#endif
