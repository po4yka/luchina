import Foundation
import simd

extension SceneDrawing {
    /// Three examples from the bag guide. The cutaway leaves the tops of the items visible.
    mutating func backpack(_ t: Float) {
        // The front and back have different heights. The bag is open at the top.
        box([0, 0.14, 0], [1.86, 0.26, 0.94], .graphite, radius: 0.1)
        box([0, 0.8, -0.39], [1.84, 1.42, 0.18], .teal, radius: 0.08)
        box([0, 0.67, 0.37], [1.84, 1.16, 0.2], .teal, radius: 0.09)
        box([0, 0.4, 0], [1.62, 0.4, 0.58], .ink, radius: 0.06)
        box([0, 1.24, 0.37], [1.8, 0.065, 0.16], .graphite, radius: 0.03)
        box([0, 1.49, -0.39], [1.8, 0.07, 0.15], .graphite, radius: 0.03)
        for side: Float in [-1, 1] {
            box([0.87 * side, 0.77, 0], [0.16, 1.27, 0.77], .teal, radius: 0.075)
            box([0.95 * side, 0.46, 0], [0.24, 0.64, 0.65], .slate, radius: 0.11)
            box([0.97 * side, 0.72, 0], [0.22, 0.08, 0.64], .graphite, radius: 0.035)
            box([0.338 * side, 0.87, 0], [0.024, 0.54, 0.56], .slate, radius: 0.01)
            rod([0.2 * side, 1.48, -0.4], [0.17 * side, 1.67, -0.4], radius: 0.045, .ink)
            shoulderStrap(side: side)
        }
        rod([-0.17, 1.67, -0.4], [0.17, 1.67, -0.4], radius: 0.06, .graphite)
        frontPocket()

        // First move each item above its compartment. Only then lower it through the opening.
        let bottle = packingPosition(t, start: 0, side: -1)
        let radio = packingPosition(t, start: 0.3, side: 0)
        let torch = packingPosition(t, start: 0.6, side: 1)
        waterBottle(bottle)
        portableRadio(radio)
        flashlight(torch)
    }

    private func packingPosition(_ t: Float, start: Float, side: Float) -> V3 {
        let phase = min(1, max(0, (t - start) / 0.4))
        let offset = min(1, phase / 0.4)
        let slide = offset * offset * (3 - 2 * offset)
        let drop = side == 0 ? phase : max(0, (phase - 0.4) / 0.6)
        let height: Float = side == 0 ? 1.81 : 1.55
        let lift: Float = side == 0 ? 0 : 0.09 * sin(.pi * slide)
        let y = height + (0.6 - height) * drop * drop * (3 - 2 * drop)
        return [side * (1.43 - 0.87 * slide), y + lift, 0]
    }

    private mutating func shoulderStrap(side: Float) {
        let x = side * 0.48
        let joints: [V3] = [[x, 1.4, -0.45], [x, 1.29, -0.72], [x, 0.82, -0.85],
                            [x, 0.36, -0.73], [side * 0.69, 0.25, -0.44]]
        for (a, b) in zip(joints, joints.dropFirst()) {
            rod(a, b, radius: 0.072, .graphite)
            ball(b, [0.146, 0.146, 0.146], .graphite)
        }
        box([x, 0.51, -0.77], [0.19, 0.12, 0.18], .silver, radius: 0.026)
    }

    private mutating func frontPocket() {
        box([0, 0.57, 0.5], [1.38, 0.79, 0.33], .blue, radius: 0.15)
        box([0, 0.8, 0.659], [1.16, 0.033, 0.026], .ink, radius: 0.01)
        box([0.28, 0.76, 0.686], [0.049, 0.11, 0.029], .gold, radius: 0.014)
        for x: Float in [-0.45, 0.45] {
            box([x, 0.52, 0.669], [0.098, 0.5, 0.024], .graphite, radius: 0.01)
            box([x, 0.57, 0.7], [0.165, 0.14, 0.058], .ink, radius: 0.018)
            box([x, 0.57, 0.732], [0.093, 0.035, 0.01], .silver)
        }
        box([0, 0.55, 0.671], [0.24, 0.24, 0.036], .sand, radius: 0.017,
            rotation: simd_quatf(angle: .pi / 4, axis: [0, 0, 1]))
        for x: Float in [-0.036, 0.036] {
            box([x, 0.55, 0.691], [0.018, 0.105, 0.01], .wood)
        }
    }

    private mutating func waterBottle(_ p: V3) {
        cylinder(p + [0, 0.37, 0], radius: 0.197, height: 0.74, .water)
        ball(p + [0, 0.735, 0], [0.395, 0.25, 0.395], .water)
        cylinder(p + [0, 0.38, 0], radius: 0.202, height: 0.23, .porcelain)
        for y: Float in [0.08, 0.16, 0.58, 0.66] {
            cylinder(p + [0, y, 0], radius: 0.203, height: 0.022, .sky)
        }
        cylinder(p + [0, 0.862, 0], radius: 0.094, height: 0.12, .sky)
        cylinder(p + [0, 0.95, 0], radius: 0.12, height: 0.1, .amber)
    }

    private mutating func portableRadio(_ p: V3) {
        box(p + [0, 0.39, 0], [0.59, 0.78, 0.295], .clay, radius: 0.065)
        box(p + [0, 0.603, 0.148], [0.48, 0.162, 0.024], .ink, radius: 0.011)
        box(p + [0, 0.608, 0.164], [0.42, 0.019, 0.012], .silver)
        box(p + [0.061, 0.602, 0.174], [0.022, 0.126, 0.011], .gold)
        for i in 0 ..< 7 {
            let y = 0.104 + Float(i) * 0.053
            box(p + [0, y, 0.15], [0.427, 0.022, 0.024], .graphite, radius: 0.01)
        }
        cylinder(p + [-0.18, 0.816, 0], radius: 0.068, height: 0.08, .graphite)
        cylinder(p + [0.19, 0.836, 0], radius: 0.031, height: 0.12, .silver)
    }

    private mutating func flashlight(_ p: V3) {
        cylinder(p + [0, 0.38, 0], radius: 0.128, height: 0.76, .graphite)
        for i in 0 ..< 5 {
            cylinder(p + [0, 0.1 + Float(i) * 0.086, 0], radius: 0.138, height: 0.033, .slate)
        }
        ball(p + [0, 0.604, 0.123], [0.12, 0.12, 0.045], .amber)
        cylinder(p + [0, 0.772, 0], radius: 0.165, height: 0.09, .silver)
        cylinder(p + [0, 0.896, 0], radius: 0.191, height: 0.164, .graphite)
        cylinder(p + [0, 0.974, 0], radius: 0.163, height: 0.02, .porcelain)
        cylinder(p + [0, 0.986, 0], radius: 0.052, height: 0.012, .gold)
    }
}
