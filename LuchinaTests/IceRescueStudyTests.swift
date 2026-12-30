import simd
@testable import Luchina
import Testing

@Suite struct IceRescueStudyTests {
    @Test func walkingShadowsFollowTheBankAndFadeWithFootClearance() {
        for i in 0 ... 32 {
            let pose = VisualScene.bankWait.drawing(at: Float(i) / 32)
            let shadows = pose.contacts.filter { $0.width == 0.558 && $0.depth == 0.268 }
            #expect(shadows.count == 2)
            #expect(shadows.allSatisfy { abs($0.center.y - 0.185) < 0.0001 && $0.strength > 0 })
            #expect(shadows.contains { $0.strength == 0.56 })
        }
    }

    private typealias Part = SceneDrawing.Part

    private func pose(_ scene: VisualScene, _ t: Float, alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    private func jacket(_ parts: [Part]) throws -> Part {
        try #require(parts.first { $0.shape == .turned(.jacket) && $0.tint == .teal })
    }

    @Test func faceStaysAboveWaterAsHipsRiseAndLimbsOpen() throws {
        for scene in [VisualScene.coldGasp, .coldRecline, .floatFirst, .iceScull, .iceVoice, .bankVoice] {
            let start = pose(scene, 0, alternate: scene == .iceVoice)
            let finish = pose(scene, 1, alternate: scene == .iceVoice)
            let firstHip = try #require(start.last { $0.tint == .graphite && $0.size.x == 0.515 })
            let lastHip = try #require(finish.last { $0.tint == .graphite && $0.size.x == 0.515 })
            #expect(lastHip.center.y > firstHip.center.y + 0.43)
            for i in 0 ... 32 {
                let parts = pose(scene, Float(i) / 32, alternate: scene == .iceVoice)
                let face = try #require(parts.last { $0.shape == .turned(.face) })
                for feature in [V3(0, -0.077, 0.152), V3(0, -0.033, 0.174)] {
                    #expect((face.center + face.rotation.act(feature)).y > 0)
                }
                let thighs = parts.filter { $0.shape == .turned(.trousers) }.suffix(2)
                #expect(thighs.allSatisfy { abs($0.size.y - 0.721) < 0.0001 })
            }
        }
    }

    @Test func theCallerStaysOnTheBankWhileThePersonSlidesOutOrFloats() throws {
        func hip(_ t: Float, _ floating: Bool) throws -> V3 {
            let parts = pose(.iceVoice, t, alternate: floating)
            #expect(!parts.contains { $0.tint == .sand && $0.center.y < -1 })
            let hips = parts.filter { $0.tint == .graphite && $0.size.x == 0.515 }
            try #require(hips.count == 2)
            #expect(hips[0].center.x < -3.02)
            return hips[1].center
        }
        for floating in [false, true] {
            let start = try hip(0, floating)
            #expect(try hip(0.22, floating) == start)
            let end = try hip(1, floating)
            #expect(floating ? end.x > 0 : end.x < -1)
            #expect(end.y > start.y + 0.43)
        }
    }

    @Test func theBankCallerNeverSuggestsStandingOnAnUnknownBottom() throws {
        for other in [false, true] {
            for i in 0 ... 24 {
                let parts = pose(.bankVoice, Float(i) / 24, alternate: other)
                #expect(!parts.contains { $0.tint == .sand && $0.center.y < -1 })
                let shoes = parts.filter { $0.shape == .turned(.outsole) }
                try #require(shoes.count == 4)
                #expect(shoes.prefix(2).allSatisfy { $0.center.x + $0.size.y / 2 < -0.7 })
                #expect(shoes.suffix(2).allSatisfy { $0.center.y < 0.22 })
                let hip = try #require(parts.last { $0.tint == .graphite && $0.size.x == 0.515 })
                #expect(hip.center.x > 0.5)
                let helper = try #require(parts.first { $0.shape == .turned(.jacket) && $0.tint == .blue })
                #expect(helper.center.x < -0.7)
            }
        }
        let clear = try jacket(pose(.iceVoice, 1))
        let broken = try jacket(pose(.iceVoice, 1, alternate: true))
        #expect(clear.center.x < -1.6 && broken.center.x > -0.3)
    }

    @Test func theMouthIsLowWithoutAWaveOrForwardProgress() throws {
        for i in 0 ... 24 {
            let parts = pose(.lowHead, Float(i) / 24)
            let face = try #require(parts.first { $0.shape == .turned(.face) })
            let mouth = face.center + face.rotation.act([0, -0.077, 0.152])
            #expect(mouth.y > 0 && mouth.y < 0.044)
            let palms = parts.filter { $0.shape == .turned(.palm) }
            #expect(palms.count == 2 && palms.allSatisfy { $0.center.y < 0 })
            #expect(abs(face.center.z) < 0.02)
        }
    }

    @Test func theRiverCarriesTheFeetFirstAboveTheBed() throws {
        for scene in [VisualScene.feetDownstream, .riverDrift] {
            var previous: Float = -2
            for i in 0 ... 24 {
                let parts = pose(scene, Float(i) / 24)
                let head = try #require(parts.first { $0.shape == .turned(.face) })
                let shoes = parts.filter { $0.shape == .turned(.outsole) }
                #expect(head.center.x > previous)
                #expect(shoes.count == 2 && shoes.allSatisfy {
                    $0.center.x > head.center.x + 1.72 && $0.center.y > 0.98
                })
                previous = head.center.x
            }
        }
    }

    @Test func theFloeMovesWithBothFeetNearItsCentre() throws {
        for i in 0 ... 18 {
            let parts = pose(.floeSignal, Float(i) / 18)
            let cover = try #require(parts.first { $0.size.x == 2.421 })
            let shoes = parts.filter { $0.tint == .rubber }
            #expect(shoes.count == 2 && shoes.allSatisfy {
                abs($0.center.x - cover.center.x) < 0.16 && abs($0.center.z) < 0.18 &&
                abs($0.center.y - $0.size.y / 2 - cover.center.y - cover.size.y / 2) < 0.0001
            })
        }
    }

    @Test func theBeltReleasesBeforeTheSideWindowDrops() throws {
        let start = pose(.sideWindow, 0)
        let open = pose(.sideWindow, 0.31)
        let end = pose(.sideWindow, 1)
        let clasp = try #require(start.first { $0.tint == .aluminum })
        let released = try #require(open.first { $0.tint == .aluminum })
        let pane = try #require(start.first { $0.tint == .glass })
        let still = try #require(open.first { $0.tint == .glass })
        let lowered = try #require(end.first { $0.tint == .glass })
        #expect(released.center.y > clasp.center.y + 0.271)
        #expect(still.center == pane.center)
        #expect(lowered.center.y + lowered.size.y / 2 < 0)
    }

    @Test func supportSettlesOnlyAfterTheHandsReachIt() throws {
        let first = try jacket(pose(.coldSupport, 0))
        let board = try #require(pose(.coldSupport, 0).first { $0.tint == .amber && $0.size.x == 1.37 })
        for i in 0 ... 20 {
            let t = Float(i) / 20
            let parts = pose(.coldSupport, t)
            let raft = try #require(parts.first { $0.size == board.size })
            let swimmer = try jacket(parts)
            if t <= 0.5 {
                #expect(raft.center == board.center)
            } else {
                #expect(raft.center.y < board.center.y)
                #expect(swimmer.center.y > first.center.y)
            }
            let call = pose(.coldSupport, t, alternate: true)
            #expect(!call.contains { $0.size == board.size })
        }
    }

    @Test func reversedLoadSeparatesThePoleFromTheHelpersHands() throws {
        for scene in [VisualScene.iceReach, .bankReach] {
            func farHandGap(_ parts: [Part]) throws -> Float {
                let pole = try #require(parts.first { $0.shape == .cylinder && $0.size.y > 1.9 })
                let end = pole.center - pole.rotation.act([0, pole.size.y / 2, 0])
                let palms = parts.filter { $0.shape == .turned(.palm) && $0.center.x < 0 }
                try #require(palms.count == 2)
                return end.x - (try #require(palms.map(\.center.x).max()))
            }
            let pull = pose(scene, 1)
            let release = pose(scene, 1, alternate: true)
            let pullGap = try farHandGap(pull)
            let releaseGap = try farHandGap(release)
            #expect(pullGap < 0 && releaseGap > 0.27)
            let feet = pull.filter { $0.shape == .turned(.outsole) && $0.center.y > 0 }
            try #require(feet.count == 2)
            #expect(feet.allSatisfy { $0.center.x + $0.size.y / 2 < -0.7 })
            let near = try jacket(pull), far = try jacket(release)
            #expect(near.center.x < far.center.x - 0.9)
        }
    }

    @Test func freeEndLandsBeyondThePersonAndSlackComesOutBeforeTravel() throws {
        for scene in [VisualScene.bankCast, .iceCast] {
            let landing = pose(scene, 0.46)
            let end = try #require(landing.first { $0.tint == .amber && $0.size.x == 0.208 })
            let origin = try jacket(landing)
            #expect(end.center.x > origin.center.x + 0.71)
            for t: Float in [0.46, 0.53, 0.73, 0.81, 0.93, 1] {
                let parts = pose(scene, t)
                let body = try jacket(parts)
                let lines = parts.filter { $0.shape == .cylinder && $0.tint == .amber && $0.size.x == 0.042 }
                let cross = try #require(lines.dropLast().last)
                if t >= 0.6 {
                    let local = body.rotation.inverse.act(cross.center - body.center)
                    #expect(local.y < 0.17 && local.y > 0.065)
                    #expect(local.z > body.size.z / 2)
                }
                if t <= 0.81 { #expect(body.center.x == origin.center.x) }
                if t > 0.81 { #expect(body.center.x < origin.center.x) }
                let ring = pose(scene, t, alternate: true)
                #expect(!ring.contains { $0.size == end.size })
            }
        }
    }

    @Test func theBrokenEdgeDoesNotSupportTheSlideOrTheRoll() throws {
        let intact = try jacket(pose(.iceLip, 1))
        let broken = try jacket(pose(.iceLip, 1, alternate: true))
        #expect(intact.center.x < -1.6 && intact.center.y > 0.31)
        #expect(broken.center.x > -0.3 && broken.center.y < 0)
        var lastX: Float = 2
        for i in 0 ... 40 {
            let body = try jacket(pose(.iceRoll, Float(i) / 40))
            #expect(body.center.x <= lastX && body.center.y < 0.59)
            #expect(abs(body.rotation.act([0, 1, 0]).y) < 0.0001)
            lastX = body.center.x
        }
    }

    @Test func waitingStopsBeforeALiftAndDryCoverDependsOnBreathing() throws {
        for scene in [VisualScene.bankWait, .iceWait] {
            for i in 0 ... 20 {
                let parts = pose(scene, Float(i) / 20)
                let body = try jacket(parts)
                let float = try #require(parts.first { $0.tint == .amber && $0.size.z == 1.236 })
                let head = try #require(parts.first { $0.shape == .turned(.face) })
                let mouth = head.center + head.rotation.act([0, -0.077, 0.152])
                #expect(mouth.y > 0.1 && float.center.y < body.center.y)
                #expect(abs(float.center.x - body.center.x) < 0.25)
                #expect(body.center.x > -0.32 && body.center.y < 0.08)
            }
        }
        let cover = try #require(pose(.bankLayers, 0.74).first { $0.tint == .amber && $0.size.z == 0.815 })
        #expect(cover.center.x < -0.33)
        let absent = pose(.iceAftercare, 1, alternate: true)
        let breathing = pose(.iceAftercare, 1)
        #expect(!absent.contains { $0.size.z == 0.815 })
        for state in [absent, breathing] {
            #expect(state.contains { $0.tint == .teal && $0.size.y == 0.108 })
        }
    }
}
