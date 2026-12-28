import Foundation
import simd

private extension SceneProfile {
    static let packBase = SceneProfile([
        [0, 0.85], [0.05, 0.92], [0.22, 0.99], [0.4, 1], [0.71, 0.99], [0.95, 0.95], [1, 0.87]
    ])
    static let elasticPocket = SceneProfile([
        [0, 0.51], [0.05, 0.74], [0.16, 0.94], [0.4, 1], [0.72, 0.96], [0.87, 0.86],
        [0.89, 0.93], [0.95, 0.95], [1, 0.87]
    ])
    static let canteen = SceneProfile([
        [0, 0.91], [0.035, 1], [0.12, 1], [0.16, 0.94], [0.2, 1], [0.29, 1], [0.32, 0.96],
        [0.59, 0.96], [0.63, 1], [0.71, 1], [0.75, 0.95], [0.79, 1], [0.84, 0.98],
        [0.88, 0.9], [0.92, 0.72], [0.96, 0.49], [1, 0.46]
    ])
    static let torchGrip = SceneProfile([
        [0, 0.76], [0.02, 0.96], [0.11, 0.96], [0.13, 0.84], [0.18, 0.98],
        [0.26, 0.98], [0.28, 0.85], [0.31, 0.98], [0.39, 0.98], [0.41, 0.85],
        [0.44, 0.98], [0.52, 0.98], [0.54, 0.85], [0.57, 0.98], [0.65, 0.98],
        [0.69, 0.88], [0.95, 0.88], [1, 1]
    ])
    static let torchBezel = SceneProfile([
        [0, 0.71], [0.11, 0.88], [0.39, 1], [0.5, 1], [0.55, 0.94], [0.62, 1],
        [0.88, 1], [0.97, 0.97], [1, 0.9]
    ])
}

extension SceneDrawing {
    /// Three examples from the bag guide. The cutaway leaves the tops of the items visible.
    mutating func backpack(_ t: Float) {
        // The front and back have different heights. The bag is open at the top.
        contact([0, 0, 0.035], width: 2.58, depth: 1.68)
        turned([0, 0.189, 0], [2.08, 0.368, 1.24], .packBase, .leather)
        box([0, 0.805, -0.39], [1.79, 1.37, 0.21], .teal, radius: 0.103)
        box([0, 0.4, 0], [1.62, 0.4, 0.58], .ink, radius: 0.06)
        box([0, 1.464, -0.39], [1.79, 0.08, 0.18], .rubber, radius: 0.037)
        for side: Float in [-1, 1] {
            let x = 0.877 * side
            box([x, 0.745, 0], [0.175, 1.2, 0.765], .teal, radius: 0.086)
            rod([x, 1.207, 0.37], [x, 1.464, -0.39], radius: 0.051, .rubber)
            turned([side * 0.996, 0.548, 0], [0.408, 0.82, 0.86], .elasticPocket, .fabric)
            turned([side * 0.996, 0.921, 0], [0.401, 0.089, 0.869], .packBase, .rubber)
            turned([side * 0.996, 0.593, 0], [0.427, 0.123, 0.874], .packBase, .teal)
            box([side * 1.195, 0.592, 0], [0.052, 0.144, 0.17], .leather, radius: 0.025)
            box([0.338 * side, 0.87, 0], [0.024, 0.54, 0.56], .slate, radius: 0.01)
            rod([0.338 * side, 1.14, -0.272], [0.338 * side, 1.14, 0.263], radius: 0.021, .sand)
            rod([0.2 * side, 1.48, -0.4], [0.17 * side, 1.67, -0.4], radius: 0.045, .ink)
            shoulderStrap(side: side)
        }
        rod([-0.18, 1.67, -0.4], [0.18, 1.67, -0.4], radius: 0.063, .leather)
        let opening = min(1, min(t / 0.16, (1 - t) / 0.16))
        openFront(opening * opening * (3 - 2 * opening))

        // First move each item above its compartment. Only then lower it through the opening.
        let bottle = packingPosition(t, start: 0, side: -1)
        let radio = packingPosition(t, start: 0.3, side: 0)
        let torch = packingPosition(t, start: 0.6, side: 1)
        waterBottle(bottle)
        let stow = min(1, max(0, (t - 0.17) / 0.13))
        portableRadio(radio, stow: stow * stow * (3 - 2 * stow))
        flashlight(torch)
        for item in [bottle, radio, torch] {
            let seating = max(0, 1 - (item.y - 0.6) / 0.84)
            contact([item.x, 0.601, item.z], width: item.x == 0 ? 0.68 : 0.47, depth: 0.485,
                    strength: 0.45 * seating)
        }
    }

    private func packingPosition(_ t: Float, start: Float, side: Float) -> V3 {
        let phase = min(1, max(0, (t - start) / 0.4))
        let offset = min(1, phase / 0.4)
        let slide = offset * offset * (3 - 2 * offset)
        let drop = side == 0 ? phase : max(0, (phase - 0.4) / 0.6)
        let height: Float = side == 0 ? 1.81 : 1.55
        let lift: Float = side == 0 ? 0 : 0.09 * sin(.pi * slide)
        let y = height + (0.6 - height) * drop * drop * (3 - 2 * drop)
        return [side * (1.43 - 0.87 * slide), y + lift, 0.16 * (1 - slide)]
    }

    private mutating func shoulderStrap(side: Float) {
        let x = side * 0.48
        let joints: [V3] = [[x, 1.4, -0.45], [x, 1.29, -0.72], [x, 0.82, -0.85],
                            [x, 0.36, -0.73], [side * 0.69, 0.25, -0.44]]
        for (a, b) in zip(joints, joints.dropFirst()) {
            let pivot = simd_quatf(from: [0, 1, 0], to: simd_normalize(a - b))
            box((a + b) / 2, [0.214, simd_distance(a, b) + 0.064, 0.106], .fabric,
                radius: 0.05, rotation: pivot)
        }
        box([x, 0.51, -0.77], [0.25, 0.123, 0.15], .aluminum, radius: 0.025)
        box([x, 0.51, -0.849], [0.144, 0.054, 0.032], .rubber, radius: 0.014)
    }

    /// Fold the front down along the bottom seam to expose the three compartments.
    private mutating func openFront(_ opening: Float) {
        let seam = V3(0, 0.26, 0.478)
        let fold = simd_quatf(angle: 0.79 * opening, axis: [1, 0, 0])
        func panel(_ p: V3, _ size: V3, _ tint: SceneTint, radius: Float, twist: Float = 0) {
            let rotation = fold * simd_quatf(angle: twist, axis: [0, 0, 1])
            box(seam + fold.act(p - seam), size, tint, radius: radius, rotation: rotation)
        }
        panel([0, 0.712, 0.37], [1.72, 1.051, 0.244], .teal, radius: 0.118)
        panel([0, 1.207, 0.37], [1.79, 0.077, 0.175], .rubber, radius: 0.037)
        panel([0, 0.582, 0.531], [1.56, 0.85, 0.374], .blue, radius: 0.183)
        panel([0, 0.849, 0.64], [1.442, 0.262, 0.196], .teal, radius: 0.094)
        panel([0, 0.769, 0.732], [1.254, 0.041, 0.035], .ink, radius: 0.016)
        panel([0.245, 0.719, 0.768], [0.061, 0.148, 0.043], .brass, radius: 0.02, twist: 0.32)
        for x: Float in [-0.45, 0.45] {
            panel([x, 0.581, 0.733], [0.119, 0.578, 0.038], .leather, radius: 0.017)
            panel([x, 0.568, 0.764], [0.19, 0.168, 0.069], .brass, radius: 0.026)
            panel([x, 0.568, 0.798], [0.117, 0.073, 0.017], .ink, radius: 0.008)
            panel([x, 0.586, 0.808], [0.025, 0.1, 0.016], .brass, radius: 0.007)
        }
        panel([0, 0.516, 0.726], [0.258, 0.258, 0.04], .sand, radius: 0.019, twist: .pi / 4)
        for x: Float in [-0.036, 0.036] {
            panel([x, 0.516, 0.746], [0.026, 0.114, 0.015], .leather, radius: 0.006)
        }
    }

    private mutating func waterBottle(_ p: V3) {
        cylinder(p + [0, 0.017, 0], radius: 0.183, height: 0.034, .water)
        turned(p + [0, 0.446, 0], [0.41, 0.85, 0.41], .canteen, .water)
        cylinder(p + [0, 0.406, 0], radius: 0.202, height: 0.245, .porcelain)
        ball(p + [0, 0.404, 0.196], [0.129, 0.129, 0.036], .blue)
        cylinder(p + [0, 0.88, 0], radius: 0.099, height: 0.113, .sky)
        cylinder(p + [0, 0.899, 0], radius: 0.128, height: 0.027, .porcelain)
        turned(p + [0, 0.966, 0], [0.25, 0.096, 0.25], .packBase, .amber)
    }

    private mutating func portableRadio(_ p: V3, stow: Float) {
        box(p + [0, 0.39, 0], [0.59, 0.78, 0.295], .leather, radius: 0.065)
        box(p + [0, 0.391, 0.122], [0.547, 0.73, 0.066], .clay, radius: 0.032)
        box(p + [0, 0.603, 0.148], [0.48, 0.162, 0.024], .ink, radius: 0.011)
        box(p + [0, 0.608, 0.164], [0.42, 0.019, 0.012], .silver)
        box(p + [0.061, 0.602, 0.174], [0.022, 0.126, 0.011], .gold)
        rod(p + [0, 0.281, 0.15], p + [0, 0.281, 0.172], radius: 0.206, .ink)
        for i in -3 ... 3 {
            let y = Float(i) * 0.054
            let chord = 2 * sqrt(0.039 - y * y)
            box(p + [0, 0.281 + y, 0.18], [chord, 0.022, 0.021], .silver, radius: 0.01)
        }
        cylinder(p + [-0.18, 0.816, 0], radius: 0.068, height: 0.08, .rubber)
        cylinder(p + [0.19, 0.811, 0], radius: 0.048, height: 0.075, .graphite)
        // The thin section retracts first. Both sections are down before the radio descends.
        let outer = 0.035 + 0.126 * min(1, 2 * (1 - stow))
        let inner = 0.024 + 0.124 * max(0, 1 - 2 * stow)
        let shaft = p + [0.19, 0.845, 0]
        cylinder(shaft + [0, outer / 2, 0], radius: 0.028, height: outer, .aluminum)
        cylinder(shaft + [0, outer, 0], radius: 0.032, height: 0.024, .brass)
        cylinder(shaft + [0, outer + inner / 2, 0], radius: 0.016, height: inner, .silver)
        ball(shaft + [0, outer + inner, 0], [0.049, 0.049, 0.049], .graphite)
    }

    private mutating func flashlight(_ p: V3) {
        turned(p + [0, 0.373, 0], [0.293, 0.746, 0.293], .torchGrip, .rubber)
        ball(p + [0, 0.603, 0.129], [0.134, 0.134, 0.052], .amber)
        cylinder(p + [0, 0.734, 0], radius: 0.149, height: 0.053, .brass)
        turned(p + [0, 0.865, 0], [0.401, 0.232, 0.401], .torchBezel, .graphite)
        cylinder(p + [0, 0.98, 0], radius: 0.16, height: 0.024, .aluminum)
        cylinder(p + [0, 0.994, 0], radius: 0.077, height: 0.021, .gold)
    }
}
