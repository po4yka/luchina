#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct SupportStudyTests {
    private typealias Part = SceneDrawing.Part

    private func parts(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    @Test(arguments: VisualScene.protectionGroups.flatMap(\.scenes))
    func supportsStayOnTheirPlanesWhenSeeking(_ scene: VisualScene) {
        let start = scene.drawing(at: 0).contacts.map(\.center.y)
        for alternate in scene.comparison == nil ? [false] : [false, true] {
            for n in (0 ... 20).reversed() {
                let pose = scene.drawing(at: Float(n) / 20, alternate: alternate)
                #expect(pose.contacts.map(\.center.y) == start)
                #expect(pose.contacts.allSatisfy { $0.width > 0 && $0.depth > 0 && (0 ... 1).contains($0.strength) })
            }
        }
    }

    @Test func belongingsLandBeforeTheCaseMoves() throws {
        for i in 0 ... 32 {
            let t = Float(i) / 32
            let frame = parts(.effectsCase, t)
            let base = try #require(frame.first { $0.tint == .leather && $0.size.x > 1.9 })
            let markerFront = try #require(frame.filter { $0.tint == .blue && $0.shape == .cylinder && $0.center.z < -1 }.map {
                $0.center.z + abs($0.rotation.act([0, $0.size.y / 2, 0]).z) + $0.size.x / 2
            }.max())
            #expect(markerFront < base.center.z - base.size.z / 2)
            let book = try #require(frame.first { $0.tint == .blue })
            #expect(abs(book.center.x - base.center.x - 0.519) < 0.0001)
            #expect(book.center.x + book.size.x / 2 < base.center.x + 0.891)
            if t <= 0.633 {
                #expect(base.center.x == -0.956)
            } else {
                #expect(abs(book.center.y - book.size.y / 2 - 0.126) < 0.0001)
            }
        }
    }

    @Test func theViewMarksMoveWhileTheBodyStaysOnTheFloor() {
        let start = parts(.visibleHands, 0)
        let hands = start.filter { $0.shape == .turned(.palm) }
        #expect(hands.count == 2)
        #expect(hands.allSatisfy { $0.center.y - $0.size.z / 2 < 0.008 && $0.center.y > $0.size.z / 2 })
        for i in 1 ... 20 {
            let pose = parts(.visibleHands, Float(i) / 20)
            for (a, b) in zip(start, pose) where a.tint != .amber {
                #expect(a.center == b.center && a.rotation.vector == b.rotation.vector)
            }
        }
    }

    @Test func theListenerAcceptsSilenceWithoutMovingCloser() {
        let pause = parts(.listeningPause, 0.5, true)
        // The amber cuffs stay visible even with no speech.
        func speechBars(_ pose: [Part]) -> Int {
            pose.filter { $0.tint == .amber && $0.shape == .ball && $0.size.x == 0.035 }.count
        }
        #expect(speechBars(pause) == 0)
        #expect(speechBars(parts(.listeningPause, 0.159, true)) == 3)
        for t: Float in [0.58, 0.79, 0.9, 1] {
            let frame = parts(.listeningPause, t, true)
            #expect(frame.map(\.center) == pause.map(\.center))
            #expect(frame.map { $0.rotation.vector } == pause.map { $0.rotation.vector })
        }
        #expect(speechBars(parts(.listeningPause, 0.79)) == 3)
    }

    @Test func onlyTheFingerprintReachesOneService() throws {
        for i in 0 ... 24 {
            let pose = parts(.imageFingerprint, Float(i) / 24)
            let tile = try #require(pose.first { $0.tint == .ink && $0.size.x == 0.915 })
            #expect(tile.center == [-1.59, 0.285, -0.184])
            let pattern = pose.filter { $0.tint == .blue && $0.size.x == 0.043 }
            #expect(pattern.count == 7)
            #expect(pattern.allSatisfy { $0.center.z < 0 })
            if i == 24 { #expect(pattern.allSatisfy { $0.center.x > 1.25 }) }
        }
    }

    @Test func theSecondPhoneAndTheLaterCheckAreDistinct() {
        func count(_ t: Float, later: Bool) -> Int {
            parts(.secondLine, t, later).filter { $0.size.x == 1.24 }.count
        }
        // The clock on the right has a hand in the same color as the first call.
        func callBars(_ t: Float, later: Bool) -> Int {
            parts(.secondLine, t, later).filter {
                $0.center.x < 0 && $0.tint == .clay && $0.size.x == 0.069
            }.count
        }
        #expect(callBars(0.74, later: false) == 7)
        #expect(callBars(0.45, later: true) == 7)
        #expect(callBars(0.46, later: true) == 0)
        #expect(!parts(.secondLine, 0.74, true).contains { $0.center.x < 0 && $0.tint == .clay })
        #expect(count(0.26, later: false) == 2)
        #expect(count(0.26, later: true) == 1)
        #expect(!parts(.secondLine, 0.477, true).contains { $0.tint == .teal })
        #expect(parts(.secondLine, 0.89, true).contains { $0.tint == .teal })
    }

    @Test func bothPhonesShowTheNoticeOrNeitherDoes() {
        for available in [true, false] {
            let waves = parts(.recordingNotice, 0.68, !available).filter { $0.tint == .clay && $0.size.x < 0.1 }
            #expect(waves.filter { $0.center.x < 0 }.count == (available ? 24 : 0))
            #expect(waves.filter { $0.center.x > 0 }.count == (available ? 24 : 0))
        }
    }
}
#endif
