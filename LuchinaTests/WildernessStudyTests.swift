#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct WildernessStudyTests {
    private func parts(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [SceneDrawing.Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    @Test(arguments: VisualScene.outdoorGroups.flatMap(\.scenes).filter { $0.comparison != nil })
    func alternateMotionKeepsEachShadowOnItsSupport(_ scene: VisualScene) {
        // The renderer reuses the same shadow entities for both conditions, in both directions.
        let planes = scene.drawing(at: 0, alternate: true).contacts.map(\.center.y)
        #expect(planes.count == scene.drawing(at: 0).contacts.count)
        for i in (0 ... 32).reversed() {
            let other = scene.drawing(at: Float(i) / 32, alternate: true)
            #expect(other.contacts.map(\.center.y) == planes)
            #expect(other.contacts.allSatisfy { $0.width > 0 && $0.depth > 0 && (0 ... 1).contains($0.strength) })
        }
    }

    @Test func rainStaysOutsideTheFlyAndLandsBeyondTheMat() {
        let model = SceneDrawing()
        for hit: Float in [0.19, 0.49, 0.79] {
            var last = model.flyDrop(-1, hit: hit)
            for i in -99 ... 190 {
                let p = model.flyDrop(Float(i) / 100, hit: hit)
                #expect(p.x >= last.x && p.y <= last.y + 0.00001)
                #expect(simd_distance(last, p) < 0.04)
                if i < 0 {
                    #expect(p.x == hit)
                } else if p.x <= 1.44 {
                    #expect(abs(p.y + 0.75 * p.x - 1.73) < 0.0001)
                } else {
                    #expect(p.y < 0.651)
                }
                last = p
            }
            #expect(last.x > 1.44 && last.x < 2.335 && abs(last.y - 0.041) < 0.0001)
            #expect(last == model.flyDrop(2, hit: hit))
        }
    }

    @Test func theSnowCutOpensFromTheFrontUnderAFixedRoof() throws {
        let start = parts(.snowTrench, 0, true)
        let end = parts(.snowTrench, 1, true)
        let roof = try #require(start.firstIndex { $0.tint == .porcelain && $0.size.x == 3.3 })
        #expect(end[roof].center == start[roof].center)
        let middle = parts(.snowTrench, 0.5, true).filter { $0.size.x == 2.624 }
        #expect(middle.count == 8)
        #expect(try #require(middle.first).size.y < 0.08)
        #expect(try #require(middle.last).size.y > 0.99)
        #expect(!parts(.snowTrench, 1).contains { $0.size.x == 3.3 })
    }

    @Test func theCupDropsOnlyAfterTheGripOpens() throws {
        func cup(_ t: Float, _ loose: Bool) throws -> V3 {
            try #require(parts(.shelterWatch, t, loose).first { $0.tint == .gold && $0.size.y == 0.194 }).center
        }
        #expect(try cup(0.43, true).y > 0.9)
        #expect(try cup(0.81, true).y < cup(0.69, true).y)
        #expect(try abs(cup(1, true).y - 0.192) < 0.0001)
        #expect(try cup(1, false).y > 0.9)
    }

    @Test func aDroppedCallLeavesOnlyTheIdentityAndNumber() {
        for cut in [true, false] {
            let fields = parts(.trailContact, 1, cut).filter { $0.tint == .blue && $0.size.z == 0.102 }
            #expect(fields.count == (cut ? 2 : 5))
        }
    }

    @Test func theQuietIntervalHasNoMarksAndOnlyTheCursorMoves() {
        for torch in [false, true] {
            let start = parts(.signalCadence, 0, torch)
            let end = parts(.signalCadence, 1, torch)
            let bars = start.filter { $0.tint == .porcelain }
            #expect(bars.filter { $0.center.x < -0.72 }.count == 6)
            #expect(bars.filter { $0.center.x > 0.72 }.count == 6)
            #expect(bars.count == 12)
            #expect(zip(start, end).filter { $0.center != $1.center }.count == 1)
        }
    }

    @Test func visibilityOfTheCallDependsOnTheReturnTimeAndTheReport() {
        #expect(!parts(.trailReturn, 1).contains { $0.tint == .clay })
        #expect(!parts(.trailReturn, 0.4, true).contains { $0.tint == .clay })
        #expect(parts(.trailReturn, 1, true).contains { $0.tint == .clay })
        #expect(!parts(.signalReport, 0.74).contains { $0.size.x == 0.904 })
        #expect(parts(.signalReport, 0.81).contains { $0.size.x == 0.904 })
    }

    @Test func onlyTheEmergencyExampleExtendsTheAntenna() throws {
        func height(_ t: Float, alternate: Bool) throws -> Float {
            try #require(parts(.beaconSky, t, alternate).first {
                $0.tint == .graphite && abs($0.size.y - 0.887) < 0.001
            }).center.y
        }
        #expect(try height(1, alternate: true) == height(0, alternate: true))
        #expect(try height(1, alternate: false) > height(0, alternate: false) + 0.4)
    }
}
#endif
