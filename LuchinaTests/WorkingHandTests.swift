#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct WorkingHandTests {
    @Test func bothHandsPreserveBoneLengthsAndNailOrientation() {
        let scale: Float = 0.67
        for step in 0 ... 40 {
            let t = Float(step) / 40
            let actions: [HandAction] = [.palm(curl: t, spread: 1 - t), .index(bend: t),
                                         .pinch(gap: scale * 0.19, open: t), .grip(radius: 0.11, open: t)]
            for action in actions {
                let right = WorkingHand(action, scale: scale)
                let left = WorkingHand(action, side: -1, scale: scale)
                for i in 0 ... 4 {
                    let row = right.joints[i]
                    #expect(left.joints[i] == row.map { $0 * V3(1, 1, -1) })
                    for j in 0 ... 2 {
                        let length = simd_distance(row[j], row[j + 1])
                        #expect(abs(length - WorkingHand.lengths[i][j] * scale) < 0.00001)
                    }
                    #expect(abs(simd_length(right.nails[i]) - 1) < 0.00001)
                    #expect(abs(simd_dot(right.nails[i], row[3] - row[2])) < 0.00001)
                }
            }
        }
    }

    @Test func padsMeetOppositeFacesWithoutChangingTheObject() {
        let scale: Float = 0.52
        for side: Float in [-1, 1] {
            for gap: Float in [0.01, 0.09, 0.19] {
                var last: Float = 0
                for step in 0 ... 20 {
                    let pose = HandAction.pinch(gap: gap * scale, open: Float(step) / 20)
                    let hand = WorkingHand(pose, side: side, scale: scale)
                    let index = -side * hand.joints[0][3].z / scale - 0.060
                    let thumb = side * hand.joints[4][3].z / scale - 0.067
                    if step == 0 {
                        #expect(abs(index - gap / 2) < 0.00001)
                        #expect(abs(thumb - gap / 2) < 0.00001)
                    }
                    #expect(index + thumb > last)
                    last = index + thumb
                }
            }
        }
    }

    @Test func closedFingersTouchTheHandleWithoutCrossingItsAxis() {
        for radius: Float in [0.10, 0.14, 0.19] {
            let hand = WorkingHand(.grip(radius: radius, open: 0))
            for (i, row) in hand.joints.enumerated() {
                var gap = Float.infinity
                for j in 0 ... 2 {
                    let p = row[j] * V3(1, 1, 0)
                    let segment = (row[j + 1] - row[j]) * V3(1, 1, 0)
                    let t = max(0, min(1, -simd_dot(p, segment) / simd_length_squared(segment)))
                    let width = WorkingHand.widths[i] - Float(j) * 0.006
                    gap = min(gap, simd_length(p + t * segment) - radius - width / 2)
                }
                #expect(abs(gap) < 0.00001)
            }
        }
    }

    private func parts(_ scene: VisualScene, _ t: Float, _ other: Bool = false) -> [SceneDrawing.Part] {
        scene.drawing(at: t, alternate: other).parts.filter(\.visible)
    }

    @Test func onlyAnExposedObjectLeavesTheLip() throws {
        func object(_ t: Float, _ other: Bool = false) -> V3? {
            parts(.visibleAtLip, t, other).first { $0.tint == .amber && $0.size == [0.045, 0.055, 0.041] }?.center
        }
        let initial = try #require(object(0))
        #expect(object(0.30) == initial)
        let away = try #require(object(0.55))
        #expect(away.y > initial.y + 0.30)
        for i in 0 ... 40 { #expect(object(Float(i) / 40, true) == nil) }
    }

    @Test func theHandStaysClearOfTheEye() throws {
        let end = V3(-0.10, 0.335, 0.283)
        for i in 0 ... 40 {
            let sample = parts(.protectEye, Float(i) / 40)
            let object = try #require(sample.first { $0.tint == .amber })
            #expect(simd_distance(object.center, end) < 0.00001)
            let tips = sample.filter { $0.tint == .nail }
            #expect(tips.count == 5)
            let view = SceneViewpoint.overview(.protectEye)
            let right = simd_normalize(simd_cross([0, 1, 0], view.direction))
            // A gap in depth must also be visible in the initial projection.
            #expect(tips.allSatisfy { simd_dot($0.center - end, right) > 0.06 })
        }
    }

    @Test func theRingSlidesOnlyAfterThePinchAndLeavesTheOtherHandStill() throws {
        func ring(_ t: Float) -> [V3] { parts(.freeFinger, t).filter { $0.tint == .brass }.map(\.center) }
        let start = ring(0)
        #expect(start.count == 32)
        #expect(ring(0.31) == start)
        let end = ring(0.85)
        let shift = try #require(end.first) - (try #require(start.first))
        #expect(shift.x < -0.5)
        for other in [false, true] {
            let before = parts(.freeFinger, 0, other).filter { $0.tint == .nail }.map(\.center)
            let after = parts(.freeFinger, 1, other).filter { $0.tint == .nail }.map(\.center)
            #expect(before.count == 10)
            #expect(before.prefix(5) == after.prefix(5))
            #expect(before.suffix(5) != after.suffix(5))
        }
    }

    @Test func aHotReadingStopsTheSecondHand() {
        for other in [false, true] {
            for i in 0 ... 40 {
                let t = Float(i) / 40
                let nails = parts(.waterCheck, t, other).filter { $0.tint == .nail }
                #expect(nails.count == 10)
                if i == 12 { #expect(nails.prefix(5).contains { $0.center.y < 0.3195 }) }
                if other || t < 0.61 { #expect(nails.suffix(5).allSatisfy { $0.center.y > 0.3195 }) }
                if !other && i == 40 { #expect(nails.suffix(5).contains { $0.center.y < 0.3195 }) }
            }
        }
    }
}
#endif
