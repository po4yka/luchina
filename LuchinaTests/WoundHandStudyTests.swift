#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct WoundHandStudyTests {
    private typealias Part = SceneDrawing.Part

    private func parts(_ scene: VisualScene, _ t: Float, alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    private func runningWater(_ parts: [Part]) -> Bool {
        parts.contains { $0.tint == .water && $0.shape == .cylinder }
    }

    @Test func stingMovesAcrossTheSkinBeforeItLifts() throws {
        let start = parts(.stingClear, 0)
        let brush = parts(.stingClear, 0.54)
        let end = parts(.stingClear, 1)
        let a = try #require(start.first { $0.tint == .amber })
        let b = try #require(brush.first { $0.tint == .amber })
        let c = try #require(end.first { $0.tint == .amber })
        #expect(b.center.x < a.center.x - 0.1)
        #expect(b.center.y <= a.center.y)
        #expect(c.center.y > a.center.y + 0.1)
        #expect(start.first { $0.tint == .clay }?.center == end.first { $0.tint == .clay }?.center)
        for t: Float in [0, 0.4, 0.8, 1] {
            #expect(!parts(.stingClear, t, alternate: true).contains { $0.tint == .amber })
        }
    }

    @Test(arguments: [VisualScene.powderAway, .chemicalCall])
    func granulesClearTheForearmBeforeTheWaterStarts(_ scene: VisualScene) throws {
        let start = parts(scene, 0).filter { $0.tint == .amber }
        #expect(!start.isEmpty)
        #expect(start.allSatisfy { abs($0.center.z) < 0.15 })
        #expect(!runningWater(parts(scene, 0)))
        #expect(runningWater(parts(scene, 1)))
        for i in 0 ... 40 {
            let sample = parts(scene, Float(i) / 40)
            if runningWater(sample) {
                let grains = sample.filter { $0.tint == .amber }
                #expect(grains.count == start.count)
                #expect(grains.allSatisfy { $0.center.z > 0.3 && $0.center.y < 0.13 })
            }
        }
    }

    @Test func eyeHasNoDryParticlesOrGlovedFingers() {
        for t: Float in [0, 0.21, 0.47, 0.65, 0.93] {
            let eye = parts(.chemicalCall, t, alternate: true)
            #expect(!eye.contains { $0.tint == .amber || $0.tint == .nail })
            #expect(!eye.contains { $0.shape == .turned(.palm) })
            #expect(eye.contains { $0.tint == .ink && $0.shape == .ball })
            #expect(runningWater(eye) == (t > 0))
        }
        #expect(!runningWater(parts(.chemicalCall, 0.21)))
    }

    @Test func clothCompressesUnderThePalmWithoutSliding() throws {
        var previous: Float = .infinity
        for t: Float in [0.57, 0.68, 0.8, 0.87, 1] {
            let frame = parts(.bitePressure, t)
            let pad = try #require(frame.first { $0.tint == .porcelain && $0.size.x < 1 && $0.center.z == 0 })
            let palm = try #require(frame.first { $0.tint == .teal && $0.shape == .turned(.palm) })
            #expect(pad.size.y <= previous)
            #expect(abs(palm.center.z) < 0.05)
            #expect(abs(palm.center.y - palm.size.z / 2 - pad.center.y - pad.size.y / 2) < 0.001)
            previous = pad.size.y
        }
        #expect(previous < 0.05)
    }

    @Test func scratchAndBiteShareTheSameWash() {
        for t: Float in [0.27, 0.5, 0.65, 0.9] {
            let bite = parts(.biteWash, t)
            let scratch = parts(.biteWash, t, alternate: true)
            #expect(bite.filter { $0.tint == .clay }.count > 1)
            #expect(scratch.filter { $0.tint == .clay }.count == 1)
            #expect(runningWater(bite))
            for tint: SceneTint in [.water, .porcelain] {
                #expect(bite.filter { $0.tint == tint }.map(\.center) == scratch.filter { $0.tint == tint }.map(\.center))
            }
        }
    }

    @Test func dryingPadLiftsBeforeTheCleanDressingMovesIn() throws {
        func cloth(_ t: Float, _ tint: SceneTint) throws -> V3 {
            let part = try #require(parts(.biteDressing, t).first {
                $0.tint == tint && $0.size.x > 0.35 && $0.size.x < 0.46
            })
            return part.center
        }
        let touch = try cloth(0.2, .sky)
        let lift = try cloth(0.39, .sky)
        let cover = try cloth(0.94, .porcelain)
        #expect(touch.x == lift.x && touch.z == lift.z)
        #expect(lift.y > touch.y + 0.15)
        #expect(touch.x == cover.x && touch.z == cover.z)
        #expect(try cloth(0.39, .porcelain).x > 0.4)
        #expect(try cloth(0.81, .sky).x < -0.4)
    }

    @Test func filmEdgesRemainOnOppositeSidesAboveTheArmAxis() throws {
        for i in 0 ... 20 {
            let t = Float(i) / 20
            let sample = parts(.filmEdges, t)
            let axis = try #require(sample.first { $0.tint == .skin && $0.size.y > 1 })
            let edges = sample.filter { $0.tint == .teal && $0.shape == .cylinder }
            #expect(edges.count == 2)
            #expect(edges.allSatisfy { $0.center.y > axis.center.y })
            #expect(edges.contains { $0.center.z > 0.2 })
            #expect(edges.contains { $0.center.z < -0.2 })
            #expect(!parts(.filmEdges, t, alternate: true).contains { $0.tint == .glass || $0.tint == .teal })
        }
    }

    @Test func adhesiveOnlyAppearsAfterWashing() {
        let wash = parts(.waterproofPatch, 0.31)
        #expect(runningWater(wash))
        #expect(!wash.contains { $0.tint == .sand })
        let end = parts(.waterproofPatch, 1)
        #expect(!runningWater(end))
        let wings = end.filter { $0.tint == .sand && $0.center.z == 0 }
        #expect(wings.contains { $0.center.x < 0 })
        #expect(wings.contains { $0.center.x > 0 })
        #expect(wings.allSatisfy { abs($0.center.y - $0.size.y / 2 - 0.68) < 0.002 })
        for i in 0 ... 50 {
            let sample = parts(.waterproofPatch, Float(i) / 50)
            #expect(!runningWater(sample) || !sample.contains { $0.tint == .sand })
        }
    }
}
#endif
