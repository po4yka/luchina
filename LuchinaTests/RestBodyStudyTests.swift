#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct RestBodyStudyTests {
    private typealias Part = SceneDrawing.Part
    private let foot = V3(0.181, 0.398, 0.058)
    private let pelvis = V3(0.515, 0.302, 0.368)

    @Test(arguments: [VisualScene.supportedRest, .cabinMobility, .shelteredHead, .dustCloth, .mealAtRest])
    func thePelvisStaysFixedAndTheElbowsHaveTwoRigidLinks(_ scene: VisualScene) throws {
        for other in [false, true] {
            let initial = scene.drawing(at: 0, alternate: other).parts
            let origin = try #require(initial.first { $0.size == pelvis }).center
            for i in 0 ... 50 {
                let pose = scene.drawing(at: Float(i) / 50, alternate: other).parts
                #expect(pose.first { $0.size == pelvis }?.center == origin)
                let upper = pose.filter { $0.shape == .turned(.sleeve) && $0.size.x == AdultFigure.sleeve }
                let forearm = pose.filter { $0.shape == .turned(.forearm) && $0.size.x == AdultFigure.forearmWidth }
                #expect(upper.count == 2 && upper.allSatisfy { abs($0.size.y - AdultFigure.upperArm - 0.123) < 0.0001 })
                #expect(forearm.count == 2 && forearm.allSatisfy { abs($0.size.y - AdultFigure.forearm - 0.041) < 0.0001 })
            }
        }
    }

    @Test func theTwoSectionsReturnToTheirOwnRails() throws {
        func depths(_ t: Float) throws -> [Float] {
            let sections = VisualScene.ribReturn.drawing(at: t).parts.filter { $0.size.z == 0.451 }
            try #require(sections.count == 2)
            #expect(sections.allSatisfy { abs($0.center.y - $0.size.y / 2 - 0.094) < 0.0001 })
            return sections.map { $0.size.y }
        }
        let start = try depths(0)
        let child = try depths(0.25)
        let middle = try depths(0.5)
        let adolescent = try depths(0.72)
        #expect(abs(child[0] / start[0] - 2.0 / 3.0) < 0.0001 && child[1] == start[1])
        #expect(adolescent[0] == start[0] && adolescent[1] < start[1])
        #expect(middle == [child[0], adolescent[1]])
        #expect(VisualScene.ribReturn.drawing(at: 0.5).parts.allSatisfy { $0.tint != .water || !$0.visible })
        #expect(try depths(1) == start)
        #expect(VisualScene.ribReturn.drawing(at: 1).parts.filter { $0.tint == .water && $0.visible }.count == 2)
    }

    @Test func bothRestingPositionsHaveSoleHipAndBackSupport() throws {
        for chair in [false, true] {
            let parts = VisualScene.supportedRest.drawing(at: 0.5, alternate: chair).parts.filter(\.visible)
            let hip = try #require(parts.first { $0.size == pelvis })
            let back = try #require(parts.first { $0.size == [0.93, 1.021, 0.075] })
            let soles = parts.filter { $0.size == foot }
            #expect(soles.count == 2 && soles.allSatisfy { abs($0.center.y - $0.size.z / 2 - 0.09) < 0.0001 })
            #expect(abs(hip.center.y - hip.size.y / 2 - (chair ? 0.601 : 0.09)) < 0.0001)
            #expect(abs(hip.center.z - 0.2095 - back.center.z - back.size.z / 2) < 0.0001)
        }
    }

    @Test func theSeatCarriesTheHipsWhileTheFeetLiftInTurn() throws {
        var lifted = Set<Int>()
        for i in 0 ... 80 {
            let pose = VisualScene.cabinMobility.drawing(at: Float(i) / 80).parts
            let feet = pose.filter { $0.size == foot }
            try #require(feet.count == 2)
            #expect(abs(min(feet[0].center.y, feet[1].center.y) - 0.119) < 0.0001)
            for (index, foot) in feet.enumerated() where foot.center.y > 0.15 {
                lifted.insert(index)
                #expect(foot.center.z + 0.2 < 0.806)
            }
        }
        #expect(lifted == [0, 1])
        let end = VisualScene.cabinMobility.drawing(at: 1).parts
        let palms = end.filter { $0.shape == .turned(.palm) }
        #expect(palms.count == 2 && palms.allSatisfy {
            abs(abs($0.center.x) - 0.19) < 0.0001 && abs($0.center.y - 0.907) < 0.0001
        })
    }

    @Test(arguments: [VisualScene.biteLocations, .hipLandmarks, .stillSurvey])
    func theReferenceMovesWithoutAWeightBearingTest(_ scene: VisualScene) throws {
        let start = scene.drawing(at: 0).parts
        for i in 0 ... 40 {
            let pose = scene.drawing(at: Float(i) / 40).parts
            let reference = pose.filter { $0.visible && $0.tint == .gold && $0.size.x == 0.058 }
            #expect(reference.count == 1)
            for index in pose.indices where pose[index].size == pelvis || pose[index].size == foot {
                #expect(pose[index].center == start[index].center)
            }
        }
    }

    @Test func theTrayStaysOnTheTableAndEachSipEndsInAPause() throws {
        func tray(_ t: Float, _ other: Bool) throws -> V3 {
            let parts = VisualScene.mealAtRest.drawing(at: t, alternate: other).parts
            return try #require(parts.first { $0.size == [0.521, 0.042, 0.558] }).center
        }
        let start = try tray(0, false)
        for i in 0 ... 32 {
            let t = Float(i) / 32
            let current = try tray(t, false)
            #expect(try tray(t, true) == current)
            #expect(abs(current.y - 0.021 - 1.048) < 0.0001)
            #expect(current.x - 0.261 >= -1.048 && current.x + 0.261 <= 0.062)
        }
        #expect(try tray(1, false).x > start.x + 0.5)
        func level(_ t: Float, _ smaller: Bool) throws -> Float {
            let parts = VisualScene.mealAtRest.drawing(at: t, alternate: smaller).parts
            return try #require(parts.first { $0.tint == .sky && $0.size.y == 0.008 }).center.y
        }
        for smaller in [false, true] {
            let levels = try [Float(0), 0.52, 0.6, 0.75, 0.84, 1].map { try level($0, smaller) }
            #expect(levels[0] > levels[1] && levels[1] == levels[2])
            #expect(levels[2] > levels[3] && levels[3] == levels[4])
            #expect(levels[4] > levels[5])
        }
        #expect(try level(1, true) > level(1, false))
    }
}
#endif
