import Foundation
import simd

extension SceneDrawing {
    /// A folding model reveals the rooms. The furniture stays fixed as the section moves.
    mutating func apartment(_ t: Float) {
        let fold = easedPhase(t, start: 0, end: 0.66)
        let cut = easedPhase(t, start: 0.43, end: 1)
        box([0, 0.08, 0], [3.92, 0.16, 2.56], .slate, radius: 0.065)
        box([0, 0.17, 0], [3.8, 0.045, 2.4], .sand, radius: 0.02)
        box([0, 0.91, -1.15], [3.8, 1.46, 0.1], .porcelain)
        box([-0.37, 0.82, -0.48], [0.08, 1.27, 1.24], .porcelain)
        box([-0.37, 0.82, 0.94], [0.08, 1.27, 0.32], .porcelain)
        // A contrasting cap keeps the section planes distinct from door openings.
        let height = 1.42 - 1.31 * cut
        let edge: SceneTint = cut > 0 ? .amber : .slate
        for x: Float in [-1.85, 1.85] {
            box([x, 0.19 + height / 2, 0], [0.1, height, 2.21], .porcelain)
            box([x, 0.2 + height, 0], [0.104, 0.023, 2.21], edge)
        }
        box([0, 0.19 + height / 2, 1.15], [3.8, height, 0.1], .porcelain)
        box([0, 0.2 + height, 1.15], [3.8, 0.023, 0.104], edge)
        for x: Float in [-1.12, 1.12] {
            box([x, 0.19 + height * 0.57, 1.209], [1.02, height * 0.51, 0.024], .blue)
            box([x, 0.19 + height * 0.57, 1.23], [0.035, height * 0.52, 0.025], .silver)
            box([x, 0.19 + height * 0.31, 1.24], [1.1, 0.033, 0.1], .slate)
        }
        box([0, 0.19 + height * 0.39, 1.21], [0.49, height * 0.78, 0.045], .wood)
        box([0.17, 0.19 + height * 0.39, 1.25], [0.09, 0.038, 0.045], .gold)
        foldingRoof(fold)
        bedroom()
        livingRoom()
    }

    private func easedPhase(_ t: Float, start: Float, end: Float) -> Float {
        let x = min(1, max(0, (t - start) / (end - start)))
        return x * x * (3 - 2 * x)
    }

    /// Each pair of panels shares a ridge. Changing the angle keeps the hinges together.
    private mutating func foldingRoof(_ fold: Float) {
        let angle = 1.37 * fold
        let run = 0.21 * cos(angle)
        let rise = 0.21 * sin(angle)
        for i in 0 ..< 12 {
            let even = i.isMultiple(of: 2)
            let center: V3 = [0, 1.665 + rise / 2, -1.26 + (Float(i) + 0.5) * run]
            let hinge = simd_quatf(angle: even ? -angle : angle, axis: [1, 0, 0])
            box(center, [3.93, 0.038, 0.209], even ? .blue : .slate, radius: 0.011, rotation: hinge)
        }
    }

    private mutating func bedroom() {
        box([-1.19, 0.32, -0.28], [0.93, 0.26, 1.5], .wood, radius: 0.06)
        box([-1.19, 0.53, -0.28], [0.92, 0.18, 1.48], .porcelain, radius: 0.065)
        box([-1.19, 0.615, -0.045], [0.942, 0.126, 1.03], .sky, radius: 0.055)
        box([-1.19, 0.66, 0.284], [0.95, 0.07, 0.226], .blue, radius: 0.029)
        for x: Float in [-1.4, -0.98] {
            box([x, 0.686, -0.799], [0.391, 0.15, 0.292], .porcelain, radius: 0.072)
        }
        box([-1.18, 1.134, -1.08], [0.682, 0.48, 0.036], .wood)
        box([-1.18, 1.134, -1.055], [0.59, 0.39, 0.023], .sage)
        box([-1.16, 0.213, 0.762], [1.11, 0.038, 0.336], .clay, radius: 0.017)
    }

    private mutating func livingRoom() {
        box([0.43, 0.45, -0.89], [1.33, 0.51, 0.4], .teal, radius: 0.024)
        box([0.43, 0.73, -0.89], [1.36, 0.063, 0.43], .porcelain, radius: 0.025)
        for x: Float in [0, 0.43, 0.86] {
            box([x, 0.554, -0.678], [0.181, 0.026, 0.03], .silver)
            box([x, 1.22, -0.974], [0.41, 0.384, 0.237], .sand, radius: 0.025)
        }
        box([0.04, 0.762, -0.89], [0.36, 0.013, 0.27], .slate)
        rod([0.04, 0.76, -1.02], [0.04, 0.919, -1.02], radius: 0.017, .silver)
        rod([0.04, 0.919, -1.02], [0.04, 0.919, -0.91], radius: 0.017, .silver)
        box([1.46, 0.75, -0.804], [0.543, 1.11, 0.53], .silver, radius: 0.054)
        box([1.46, 0.99, -0.534], [0.518, 0.017, 0.022], .graphite)
        box([1.3, 0.786, -0.515], [0.039, 0.25, 0.048], .graphite, radius: 0.017)
        box([0.86, 0.214, 0.34], [1.52, 0.042, 1.22], .sage, radius: 0.019)
        cylinder([0.58, 0.38, 0.31], radius: 0.088, height: 0.29, .wood)
        cylinder([0.58, 0.54, 0.31], radius: 0.34, height: 0.064, .sand)
        box([0.598, 0.591, 0.284], [0.17, 0.038, 0.25], .blue, radius: 0.014)
        box([1.599, 0.566, 0.361], [0.195, 0.689, 1.246], .clay, radius: 0.094)
        for z: Float in [0.08, 0.64] {
            box([1.352, 0.42, z], [0.491, 0.343, 0.55], .clay, radius: 0.089)
            box([1.47, 0.686, z], [0.151, 0.337, 0.426], .sand, radius: 0.075)
        }
    }

    /// Two local landmarks on a fictional block. The pins change emphasis in place.
    mutating func meeting(_ t: Float) {
        box([0, 0.089, 0], [4.03, 0.178, 2.6], .slate, radius: 0.088)
        for x: Float in [-1.166, 1.166] {
            box([x, 0.204, 0], [1.653, 0.064, 2.548], .sand, radius: 0.029)
        }
        for z: Float in [-1.05, -0.58, -0.11, 0.91] {
            box([0, 0.181, z], [0.027, 0.006, 0.224], .porcelain)
        }
        for i in 0 ..< 5 {
            box([-0.24 + Float(i) * 0.12, 0.181, 0.411], [0.064, 0.006, 0.32], .porcelain)
        }
        clockTower()
        fountain()
        shop()
        for place: V3 in [[-1.716, 0.236, 0.742], [-0.59, 0.236, -0.883], [1.747, 0.236, -0.102]] {
            cylinder(place + [0, 0.209, 0], radius: 0.059, height: 0.418, .wood)
            ball(place + [0, 0.529, 0], [0.43, 0.553, 0.43], .sage)
        }
        // Let the reader see both points together in the middle position.
        marker(at: [-0.803, 0.236, 0.685], alternate: false, lift: 1 - easedPhase(t, start: 0.5, end: 1))
        marker(at: [1.7, 0.236, 0.884], alternate: true, lift: easedPhase(t, start: 0, end: 0.5))
    }

    private mutating func clockTower() {
        let p: V3 = [-1.234, 0.236, -0.397]
        box(p + [0, 0.062, 0], [1.025, 0.124, 1.04], .wood, radius: 0.033)
        box(p + [0, 0.932, 0], [0.854, 1.651, 0.835], .clay, radius: 0.036)
        box(p + [0, 0.473, 0.419], [0.378, 0.714, 0.041], .ink, radius: 0.019)
        box(p + [0, 1.022, 0], [0.924, 0.077, 0.93], .sand, radius: 0.03)
        box(p + [0, 1.781, 0], [0.975, 0.102, 0.95], .slate, radius: 0.045)
        for i in 0 ..< 3 {
            let width = 0.727 - Float(i) * 0.207
            box(p + [0, 1.884 + 0.11 * Float(i), 0], [width, 0.111, width], .blue, radius: 0.046)
        }
        cylinder(p + [0, 2.251, 0], radius: 0.026, height: 0.189, .graphite)
        ball(p + [0, 2.349, 0], [0.121, 0.121, 0.121], .gold)
        for side: V3 in [[0, 0, 1], [1, 0, 0]] {
            let face = p + [0, 1.393, 0] + side * 0.442
            let horizontal: V3 = [side.z, 0, -side.x]
            rod(face - side * 0.037, face + side * 0.012, radius: 0.296, .graphite)
            rod(face, face + side * 0.023, radius: 0.254, .porcelain)
            let center = face + side * 0.033
            rod(center, center - horizontal * 0.115 + [0, 0.078, 0], radius: 0.019, .ink)
            rod(center, center + horizontal * 0.147 + [0, 0.125, 0], radius: 0.015, .ink)
            ball(center, [0.057, 0.057, 0.057], .amber)
        }
    }

    private mutating func shop() {
        box([1.176, 0.668, -0.787], [1.25, 0.866, 0.675], .porcelain, radius: 0.026)
        box([1.176, 1.116, -0.787], [1.336, 0.081, 0.738], .graphite, radius: 0.031)
        box([1.5, 0.536, -0.44], [0.289, 0.6, 0.032], .wood)
        box([0.944, 0.623, -0.44], [0.562, 0.424, 0.031], .blue)
        for i in 0 ..< 8 {
            box([0.658 + 0.148 * Float(i), 0.894, -0.338], [0.148, 0.07, 0.24],
                i.isMultiple(of: 2) ? .teal : .porcelain, radius: 0.021,
                rotation: simd_quatf(angle: 0.28, axis: [1, 0, 0]))
        }
    }

    private mutating func fountain() {
        let p: V3 = [0.952, 0.236, 0.544]
        cylinder(p + [0, 0.081, 0], radius: 0.529, height: 0.162, .silver)
        cylinder(p + [0, 0.159, 0], radius: 0.459, height: 0.029, .water)
        cylinder(p + [0, 0.348, 0], radius: 0.105, height: 0.391, .porcelain)
        cylinder(p + [0, 0.55, 0], radius: 0.214, height: 0.071, .silver)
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
        cylinder(p + [0, 0.022, 0], radius: 0.184, height: 0.044, color)
        rod(p, top, radius: 0.028, .graphite)
        let d = 0.303 + 0.15 * lift
        if alternate {
            box(top, [d, d, 0.196], color, radius: 0.072)
        } else {
            ball(top, [d, d, 0.196], color)
        }
        // The one and two raised dots are still legible without the accent color.
        for x: Float in alternate ? [-0.063, 0.063] : [0] {
            ball(top + [x, 0, 0.104], [0.085, 0.085, 0.04], .porcelain)
        }
    }
}
