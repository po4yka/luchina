import Foundation
import simd

private extension SceneProfile {
    static let pedestal = SceneProfile([
        [0, 0.92], [0.06, 1], [0.15, 0.98], [0.21, 0.68], [0.29, 0.46], [0.44, 0.32],
        [0.66, 0.3], [0.77, 0.37], [0.89, 0.7], [0.94, 0.87], [1, 0.87]
    ])
    static let lampShade = SceneProfile([[0, 0.96], [0.04, 1], [0.91, 0.7], [1, 0.65]])
    static let spire = SceneProfile([
        [0, 1], [0.07, 1], [0.1, 0.9], [0.21, 0.79], [0.36, 0.71], [0.52, 0.61],
        [0.67, 0.46], [0.79, 0.28], [0.89, 0.13], [0.96, 0.09], [1, 0.09]
    ])
    static let treeCrown = SceneProfile([
        [0, 0.33], [0.05, 0.65], [0.16, 0.91], [0.3, 1], [0.51, 0.98],
        [0.72, 0.86], [0.88, 0.65], [0.96, 0.4], [1, 0.11]
    ])
    static let fountainBowl = SceneProfile([
        [0, 0.88], [0.09, 0.94], [0.24, 0.94], [0.25, 0.87], [0.58, 0.9],
        [0.68, 0.98], [0.78, 1], [0.91, 1], [1, 0.97], [1, 0.88], [0.89, 0.85], [0.5, 0.79]
    ], hollow: true)
    static let basinEdge = SceneProfile([
        [0, 0.98], [0.35, 1], [0.8, 1], [1, 0.97], [1, 0.91], [0, 0.91]
    ], hollow: true)
}

extension SceneDrawing {
    /// A folding model reveals the rooms. The furniture stays fixed as the section moves.
    mutating func apartment(_ t: Float) {
        let fold = easedPhase(t, start: 0, end: 0.66)
        let cut = easedPhase(t, start: 0.43, end: 1)
        contact([0, -0.002, 0], width: 4.72, depth: 3.15)
        box([0, 0.08, 0], [3.92, 0.16, 2.56], .slate, radius: 0.065)
        box([0, 0.17, 0], [3.8, 0.045, 2.4], .sand, radius: 0.02)
        for i in -3 ... 3 {
            box([0, 0.193, Float(i) * 0.278], [3.66, 0.002, 0.008], .wood)
        }
        box([0, 0.91, -1.15], [3.8, 1.46, 0.1], .porcelain)
        box([-0.37, 0.82, -0.48], [0.08, 1.27, 1.24], .porcelain)
        box([-0.37, 0.82, 0.94], [0.08, 1.27, 0.32], .porcelain)
        interiorDoor(easedPhase(t, start: 0.57, end: 1))
        // A contrasting cap keeps the section planes distinct from door openings.
        let height = 1.42 - 1.31 * cut
        let edge: SceneTint = cut > 0 ? .amber : .slate
        for x: Float in [-1.85, 1.85] {
            box([x, 0.19 + height / 2, 0], [0.1, height, 2.21], .porcelain)
            box([x, 0.2 + height, 0], [0.104, 0.023, 2.21], edge)
        }
        box([0, 0.19 + height / 2, 1.15], [3.8, height, 0.1], .porcelain)
        box([0, 0.2 + height, 1.15], [3.8, 0.023, 0.104], edge)
        facade(height: height)
        foldingRoof(fold)
        bedroom()
        livingRoom()
    }

    /// Wait until the roof clears the opening. Only the leaf swings into the living room.
    private mutating func interiorDoor(_ opening: Float) {
        let pivot = V3(-0.342, 0.728, 0.18)
        let swing = simd_quatf(angle: 1.46 * opening, axis: [0, 1, 0])
        func point(_ offset: V3) -> V3 { pivot + swing.act(offset) }
        for z: Float in [0.145, 0.775] {
            box([-0.37, 0.743, z], [0.112, 1.104, 0.046], .wood, radius: 0.008)
        }
        box([-0.37, 1.267, 0.46], [0.113, 0.056, 0.604], .wood, radius: 0.008)
        box([-0.37, 0.201, 0.46], [0.106, 0.014, 0.59], .brass)
        for y: Float in [-0.37, 0.37] {
            cylinder(pivot + [0, y, 0], radius: 0.029, height: 0.127, .brass)
        }
        box(point([0, 0, 0.28]), [0.046, 1.018, 0.56], .wood, radius: 0.009, rotation: swing)
        for side: Float in [-1, 1] {
            box(point([side * 0.023, 0.228, 0.28]), [0.012, 0.402, 0.403], .sand,
                radius: 0.005, rotation: swing)
            let handle = point([side * 0.063, -0.071, 0.476])
            rod(point([0, -0.071, 0.476]), handle, radius: 0.019, .brass)
            rod(handle, point([side * 0.063, -0.071, 0.37]), radius: 0.019, .brass)
        }
    }

    /// Cut the facade at the same height as its wall. Keep hidden details inside the wall.
    private mutating func facade(height: Float) {
        for side in [false, true] {
            let turn = simd_quatf(angle: side ? .pi / 2 : 0, axis: [0, 1, 0])
            let origin: V3 = side ? [1.9, 0.19, 0] : [0, 0.19, 1.2]
            func panel(_ x: Float, _ width: Float, _ bottom: Float, _ top: Float, _ depth: Float, _ tint: SceneTint) {
                let h = max(0.002, min(height, top) - bottom)
                let local: V3 = [x, min(height, bottom) + h / 2, height <= bottom ? -0.05 : depth / 2]
                box(origin + turn.act(local), [width, h, depth], tint, rotation: turn)
            }
            for x: Float in side ? [-0.29] : [-1.12, 1.12] {
                panel(x, 1.03, 0.424, 1.202, 0.022, .slate)
                panel(x, 0.929, 0.482, 1.15, 0.029, .sky)
                panel(x, 0.046, 0.46, 1.17, 0.045, .porcelain)
                panel(x, 0.94, 0.914, 0.952, 0.045, .porcelain)
                panel(x, 1.11, 0.4, 0.457, 0.099, .wood)
            }
            if !side {
                panel(0, 0.586, 0, 1.19, 0.026, .slate)
                panel(0, 0.488, 0, 1.138, 0.044, .wood)
                panel(0, 0.321, 0.745, 1.033, 0.052, .sky)
                panel(0.152, 0.107, 0.5, 0.548, 0.098, .brass)
            }
        }
        box([0, 0.134, 1.257], [0.728, 0.112, 0.176], .silver, radius: 0.021)
    }

    private func easedPhase(_ t: Float, start: Float, end: Float) -> Float {
        let x = min(1, max(0, (t - start) / (end - start)))
        return x * x * (3 - 2 * x)
    }

    /// Each pair of panels shares a ridge. Changing the angle keeps the hinges together.
    private mutating func foldingRoof(_ fold: Float) {
        let angle = 1.37 * fold
        let run = 0.315 * cos(angle)
        let rise = 0.315 * sin(angle)
        for i in 0 ..< 8 {
            let even = i.isMultiple(of: 2)
            let center: V3 = [0, 1.665 + rise / 2, -1.26 + (Float(i) + 0.5) * run]
            let hinge = simd_quatf(angle: even ? -angle : angle, axis: [1, 0, 0])
            box(center, [3.93, 0.038, 0.314], .blue, radius: 0.011, rotation: hinge)
            let seam = center + hinge.act([0, 0, 0.1575])
            rod(seam - [1.985, 0, 0], seam + [1.985, 0, 0], radius: 0.026, .slate)
        }
    }

    private mutating func bedroom() {
        contact([-1.19, 0.196, -0.28], width: 1.46, depth: 2.19)
        box([-1.19, 0.32, -0.28], [0.93, 0.26, 1.5], .wood, radius: 0.06)
        box([-1.19, 0.568, -1.033], [1.02, 0.745, 0.102], .wood, radius: 0.049)
        box([-1.19, 0.53, -0.28], [0.92, 0.18, 1.48], .porcelain, radius: 0.065)
        box([-1.19, 0.615, -0.045], [0.942, 0.126, 1.03], .sky, radius: 0.055)
        box([-1.19, 0.66, 0.284], [0.95, 0.07, 0.261], .fabric, radius: 0.029)
        for z: Float in [0.203, 0.365] {
            box([-1.19, 0.696, z], [0.915, 0.008, 0.024], .sand)
        }
        for x: Float in [-1.4, -0.98] {
            ball([x, 0.686, -0.799], [0.44, 0.208, 0.378], .bone,
                 rotation: simd_quatf(angle: 0.24, axis: [1, 0, 0]))
        }
        box([-1.18, 1.258, -1.08], [0.708, 0.45, 0.046], .wood)
        box([-1.18, 1.258, -1.055], [0.61, 0.36, 0.023], .sky)
        ball([-1.064, 1.314, -1.042], [0.152, 0.152, 0.021], .gold)
        ball([-1.28, 1.173, -1.041], [0.399, 0.182, 0.025], .sage)
        ball([-1.046, 1.134, -1.038], [0.334, 0.112, 0.024], .teal)
        box([-1.16, 0.213, 0.762], [1.11, 0.038, 0.336], .fabric, radius: 0.017)
        turned([-0.57, 0.504, -0.885], [0.227, 0.62, 0.227], .pedestal, .brass)
        turned([-0.57, 0.905, -0.885], [0.277, 0.234, 0.277], .lampShade, .bone)
    }

    private mutating func livingRoom() {
        contact([0.674, 0.196, -0.79], width: 2.66, depth: 1.07)
        box([0.43, 0.45, -0.89], [1.33, 0.51, 0.4], .teal, radius: 0.024)
        box([0.43, 0.73, -0.89], [1.36, 0.063, 0.43], .porcelain, radius: 0.025)
        for x: Float in [0, 0.43, 0.86] {
            box([x, 0.445, -0.685], [0.406, 0.46, 0.053], .teal, radius: 0.022)
            box([x, 0.597, -0.644], [0.181, 0.032, 0.04], .brass)
            box([x, 1.22, -0.974], [0.41, 0.384, 0.237], .sand, radius: 0.025)
            box([x, 1.095, -0.854], [0.154, 0.031, 0.037], .wood)
        }
        box([0.04, 0.762, -0.89], [0.36, 0.013, 0.27], .slate)
        rod([0.04, 0.76, -1.02], [0.04, 0.919, -1.02], radius: 0.019, .aluminum)
        rod([0.04, 0.919, -1.02], [0.04, 0.919, -0.91], radius: 0.019, .aluminum)
        box([0.795, 0.764, -0.89], [0.506, 0.023, 0.313], .graphite, radius: 0.01)
        for x: Float in [0.678, 0.912] {
            cylinder([x, 0.78, -0.89], radius: 0.093, height: 0.012, .slate)
        }
        box([1.46, 0.75, -0.804], [0.543, 1.11, 0.53], .silver, radius: 0.054)
        box([1.46, 0.99, -0.534], [0.518, 0.017, 0.022], .graphite)
        box([1.3, 0.786, -0.515], [0.039, 0.25, 0.048], .graphite, radius: 0.017)
        box([0.86, 0.207, 0.34], [1.61, 0.028, 1.34], .teal, radius: 0.013)
        box([0.86, 0.224, 0.34], [1.52, 0.022, 1.22], .sage, radius: 0.01)
        contact([0.58, 0.237, 0.31], width: 0.824, depth: 0.824)
        turned([0.58, 0.38, 0.31], [0.451, 0.29, 0.451], .pedestal, .wood)
        cylinder([0.58, 0.54, 0.31], radius: 0.34, height: 0.064, .bone)
        let angle = simd_quatf(angle: 0.36, axis: [0, 1, 0])
        box([0.523, 0.59, 0.331], [0.179, 0.036, 0.25], .sand, radius: 0.014, rotation: angle)
        box([0.523, 0.613, 0.331], [0.19, 0.011, 0.259], .blue, rotation: angle)
        cylinder([0.728, 0.624, 0.236], radius: 0.066, height: 0.104, .clay)
        cylinder([0.728, 0.676, 0.236], radius: 0.051, height: 0.006, .leather)
        contact([1.338, 0.237, 0.339], width: 0.915, depth: 1.61)
        box([1.599, 0.566, 0.361], [0.195, 0.689, 1.246], .clay, radius: 0.094)
        for z: Float in [-0.2, 0.92] {
            box([1.382, 0.466, z], [0.526, 0.431, 0.146], .clay, radius: 0.069)
        }
        for z: Float in [0.117, 0.603] {
            box([1.352, 0.417, z], [0.491, 0.36, 0.487], .clay, radius: 0.089)
            box([1.417, 0.7, z], [0.165, 0.326, 0.426], .sand, radius: 0.08,
                rotation: simd_quatf(angle: -0.21, axis: [0, 0, 1]))
        }
    }

    /// Two local landmarks on a fictional block. The pins change emphasis in place.
    mutating func meeting(_ t: Float) {
        contact([0, -0.002, 0], width: 4.89, depth: 3.21)
        box([0, 0.089, 0], [4.03, 0.178, 2.6], .slate, radius: 0.088)
        for side: Float in [-1, 1] {
            box([side * 1.166, 0.204, 0], [1.653, 0.064, 2.548], .sand, radius: 0.029)
            box([side * 0.375, 0.221, -0.531], [0.08, 0.047, 1.44], .bone, radius: 0.018)
            box([side * 0.375, 0.221, 0.944], [0.08, 0.047, 0.617], .bone, radius: 0.018)
        }
        for z: Float in [-1.05, -0.58, -0.11, 0.91] {
            box([0, 0.181, z], [0.027, 0.006, 0.224], .porcelain)
        }
        for i in 0 ..< 5 {
            box([-0.24 + Float(i) * 0.12, 0.181, 0.411], [0.064, 0.006, 0.32], .porcelain)
        }
        // The raised pin and the edge of its own landmark share the same emphasis.
        let primary = 1 - easedPhase(t, start: 0.54, end: 1)
        let alternate = easedPhase(t, start: 0, end: 0.46)
        clockTower(emphasis: primary)
        fountain(emphasis: alternate)
        shop()
        streetTree([-1.702, 0.236, 0.786], height: 0.868)
        streetTree([-0.579, 0.236, -1.043], height: 1.017)
        streetTree([1.754, 0.236, 0.013], height: 0.791)
        box([-1.129, 0.273, 1.09], [0.692, 0.074, 0.229], .wood, radius: 0.024)
        for x: Float in [-1.34, -1.129, -0.918] {
            ball([x, 0.345, 1.09], [0.261, 0.24, 0.219], .sage)
        }
        // Let the reader see both points together in the middle position.
        marker(at: [-0.537, 0.236, 0.426], alternate: false, lift: primary)
        marker(at: [1.732, 0.236, 0.731], alternate: true, lift: alternate)
    }

    private mutating func streetTree(_ p: V3, height: Float) {
        contact(p + [0, 0.002, 0], width: 0.66, depth: 0.61)
        cylinder(p + [0, 0.018, 0], radius: 0.171, height: 0.036, .sage)
        cylinder(p + [0, height * 0.24, 0], radius: 0.047, height: height * 0.48, .wood)
        rod(p + [0, height * 0.27, 0], p + [-0.127, height * 0.43, 0.074], radius: 0.03, .wood)
        turned(p + [0.042, height * 0.689, -0.027], [0.373, height * 0.622, 0.389], .treeCrown, .sage)
        turned(p + [-0.107, height * 0.565, 0.073], [0.282, height * 0.401, 0.306], .treeCrown, .teal)
    }

    private mutating func clockTower(emphasis: Float) {
        let p: V3 = [-1.234, 0.236, -0.397]
        contact(p + [0, 0.002, 0], width: 1.57, depth: 1.59, strength: 0.42)
        box(p + [0, 0.062, 0], [1.025, 0.124, 1.04], .wood, radius: 0.033)
        box(p + [0, 0.932, 0], [0.854, 1.651, 0.835], .clay, radius: 0.036)
        box(p + [0, 0.062, 0.599], [0.586, 0.124, 0.223], .bone, radius: 0.026)
        box(p + [0, 0.031, 0.783], [0.705, 0.062, 0.199], .wood, radius: 0.017)
        box(p + [0, 0.063, 0.83], [0.693, 0.016, 0.076], .brass, radius: 0.007)
        box(p + [0, 0.074, 0.83], [0.024 + 0.669 * emphasis, 0.008, 0.076], .amber)
        for x: Float in [-0.391, 0.391] {
            for z: Float in [-0.384, 0.384] {
                box(p + [x, 0.55, z], [0.111, 0.889, 0.111], .wood, radius: 0.016)
            }
        }
        for side in [false, true] {
            let turn = simd_quatf(angle: side ? .pi / 2 : 0, axis: [0, 1, 0])
            let lintel = p + turn.act([0, 0.67, 0.423])
            let forward = turn.act(V3(0, 0, 1))
            rod(lintel, lintel + forward * 0.04, radius: 0.229, .sand)
            rod(lintel, lintel + forward * 0.049, radius: 0.174, .ink)
            box(lintel + forward * 0.017 - [0, 0.271, 0], [0.457, 0.552, 0.047], .sand, rotation: turn)
            box(lintel + forward * 0.032 - [0, 0.271, 0], [0.348, 0.552, 0.041], .ink, rotation: turn)
            box(lintel + forward * 0.053 - [0, 0.188, 0], [0.024, 0.703, 0.02], .brass, rotation: turn)
        }
        box(p + [0, 1.022, 0], [0.924, 0.077, 0.93], .sand, radius: 0.03)
        box(p + [0, 1.781, 0], [0.975, 0.102, 0.95], .slate, radius: 0.045)
        turned(p + [0, 2.087, 0], [0.913, 0.521, 0.913], .spire, .blue)
        cylinder(p + [0, 2.385, 0], radius: 0.024, height: 0.125, .brass)
        ball(p + [0, 2.457, 0], [0.137, 0.137, 0.137], .gold)
        for side: V3 in [[0, 0, 1], [1, 0, 0]] {
            let face = p + [0, 1.393, 0] + side * 0.442
            let horizontal: V3 = [side.z, 0, -side.x]
            rod(face - side * 0.037, face + side * 0.011, radius: 0.315, .graphite)
            rod(face, face + side * 0.021, radius: 0.292, .brass)
            rod(face, face + side * 0.031, radius: 0.262, .bone)
            let center = face + side * 0.044
            for axis in [horizontal, -horizontal, V3(0, 1, 0), V3(0, -1, 0)] {
                rod(center + axis * 0.201, center + axis * 0.243, radius: 0.014, .graphite)
            }
            rod(center, center - horizontal * 0.115 + [0, 0.078, 0], radius: 0.019, .ink)
            rod(center, center + horizontal * 0.147 + [0, 0.125, 0], radius: 0.015, .ink)
            ball(center, [0.057, 0.057, 0.057], .amber)
        }
    }

    private mutating func shop() {
        contact([1.176, 0.238, -0.787], width: 1.86, depth: 1.11)
        box([1.176, 0.668, -0.787], [1.25, 0.866, 0.675], .porcelain, radius: 0.026)
        box([1.176, 1.113, -0.787], [1.29, 0.09, 0.689], .wood, radius: 0.023)
        for side: Float in [-1, 1] {
            box([1.176, 1.191, -0.787 + 0.198 * side], [1.357, 0.092, 0.444], .slate, radius: 0.024,
                rotation: simd_quatf(angle: side * 0.392, axis: [1, 0, 0]))
        }
        box([1.176, 1.181, -0.787], [1.232, 0.101, 0.25], .wood)
        rod([0.497, 1.289, -0.787], [1.855, 1.289, -0.787], radius: 0.044, .graphite)
        box([1.544, 1.306, -0.932], [0.187, 0.314, 0.176], .clay, radius: 0.015)
        box([1.544, 1.469, -0.932], [0.231, 0.059, 0.228], .sand, radius: 0.014)
        box([1.5, 0.536, -0.44], [0.289, 0.6, 0.032], .wood)
        box([1.5, 0.671, -0.417], [0.209, 0.249, 0.022], .sky)
        box([0.944, 0.623, -0.44], [0.562, 0.424, 0.031], .blue)
        box([0.944, 0.623, -0.416], [0.029, 0.424, 0.024], .porcelain)
        box([0.944, 0.398, -0.406], [0.647, 0.043, 0.112], .wood)
        for i in 0 ..< 8 {
            box([0.658 + 0.148 * Float(i), 0.894, -0.338], [0.148, 0.07, 0.24],
                i.isMultiple(of: 2) ? .teal : .porcelain, radius: 0.021,
                rotation: simd_quatf(angle: 0.28, axis: [1, 0, 0]))
            ball([0.658 + 0.148 * Float(i), 0.83, -0.229], [0.148, 0.139, 0.057],
                 i.isMultiple(of: 2) ? .teal : .porcelain)
        }
    }

    private mutating func fountain(emphasis: Float) {
        let p: V3 = [0.952, 0.236, 0.544]
        contact(p + [0, 0.002, 0], width: 1.55, depth: 1.55)
        cylinder(p + [0, 0.032, 0], radius: 0.508, height: 0.064, .slate)
        turned(p + [0, 0.099, 0], [1.086, 0.198, 1.086], .fountainBowl, .bone)
        let rim = V3(1.093, 0.056, 1.093)
        turned(p + [0, 0.138 + 0.042 * emphasis, 0], rim, .basinEdge, emphasis > 0.5 ? .amber : .brass)
        cylinder(p + [0, 0.115, 0], radius: 0.462, height: 0.116, .water)
        turned(p + [0, 0.305, 0], [0.434, 0.49, 0.434], .pedestal, .porcelain)
        turned(p + [0, 0.548, 0], [0.441, 0.112, 0.441], .fountainBowl, .slate)
        cylinder(p + [0, 0.569, 0], radius: 0.19, height: 0.046, .water)
        ball(p + [0, 0.631, 0], [0.145, 0.224, 0.145], .sky)
        for direction: V3 in [[1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]] {
            var previous = p + [0, 0.635, 0]
            for i in 1 ... 6 {
                let u = Float(i) / 6
                let h = 0.635 + 0.28 * u - 0.747 * u * u
                let point = p + direction * (0.39 * u) + [0, h, 0]
                rod(previous, point, radius: 0.019, .sky)
                previous = point
            }
        }
    }

    private mutating func marker(at p: V3, alternate: Bool, lift: Float) {
        let color: SceneTint = lift > 0.5 ? .amber : .slate
        let top = p + [0, 0.5 + lift * 0.886, 0]
        let tilt = simd_quatf(angle: -0.73 + 0.34 * lift, axis: [1, 0, 0])
        contact(p + [0, 0.002, 0], width: 0.536, depth: 0.536)
        cylinder(p + [0, 0.022, 0], radius: 0.186, height: 0.044, .graphite)
        cylinder(p + [0, 0.055, 0], radius: 0.154, height: 0.033, color)
        rod(p, top, radius: 0.028, .graphite)
        cylinder(p + [0, 0.136, 0], radius: 0.064, height: 0.13, .brass)
        cylinder(p + [0, 0.212, 0], radius: 0.072, height: 0.029, .silver)
        let d = 0.326 + 0.158 * lift
        if alternate {
            box(top, [d, d, 0.196], color, radius: 0.072, rotation: tilt)
        } else {
            ball(top, [d, d, 0.196], color, rotation: tilt)
        }
        // The one and two raised dots are still legible without the accent color.
        for x: Float in alternate ? [-0.068, 0.068] : [0] {
            ball(top + tilt.act([x, 0, 0.102]), [0.105, 0.105, 0.05], .porcelain, rotation: tilt)
        }
    }
}
