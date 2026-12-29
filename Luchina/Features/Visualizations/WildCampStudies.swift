#if DEBUG
import Foundation
import simd

private let axisY = V3(0, 1, 0)

private extension SceneDrawing {
    /// Elevated cutaway roof. The shaded footprint remains visible when the camera turns.
    mutating func trailCover(rain: Bool) {
        campPlot(rain ? .sage : .sand)
        let roof = simd_quatf(angle: 0.16, axis: [0, 0, 1])
        box([0.878, 1.563, 0], [2.361, 0.069, 2.406], rain ? .blue : .teal, radius: 0.028, rotation: roof)
        for x: Float in [-0.167, 1.929] {
            let h = 1.563 + (x - 0.878) * tan(Float(0.16))
            for z: Float in [-1.073, 1.073] {
                cylinder([x, h / 2, z], radius: 0.033, height: h, .wood)
            }
        }
        if rain {
            box([-0.164, 0.685, 0], [0.056, 1.39, 2.204], .teal, radius: 0.022)
        } else {
            box([0.903, 0.006, 0], [2.353, 0.012, 2.445], .sage)
            ball([-1.467, 1.819, -0.932], V3(repeating: 0.522), .gold)
            for i in 0 ..< 8 {
                let a = Float(i) * .pi / 4
                let v = V3(cos(a), sin(a), 0)
                let center = V3(-1.467, 1.819, -0.932)
                rod(center + v * 0.309, center + v * 0.46, radius: 0.024, .amber)
            }
        }
    }

    /// The paws stay planted. Only the neck and the head turn at the shoulder.
    mutating func trailBear(_ p: V3, size: Float, yaw: Float, look: Float) {
        let heading = trailHeading(yaw)
        let turn = trailHeading(yaw + look)
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + heading.act(V3(x, y, z) * size) }
        func face(_ x: Float, _ y: Float, _ z: Float) -> V3 { at(0, 0.635, 0.331) + turn.act(V3(x, y, z) * size) }
        contact(p, width: 0.82 * size, depth: 1.51 * size, yaw: yaw)
        ball(at(0, 0.53, 0), V3(0.582, 0.578, 1.17) * size, .leather, rotation: heading)
        ball(at(0, 0.681, 0.261), V3(0.571, 0.504, 0.54) * size, .leather, rotation: heading)
        ball(face(0, 0.046, 0.271), V3(0.471, 0.435, 0.438) * size, .leather, rotation: turn)
        ball(face(0, -0.017, 0.481), V3(0.272, 0.175, 0.234) * size, .wood, rotation: turn)
        ball(face(0, 0.011, 0.593), V3(0.151, 0.091, 0.083) * size, .ink, rotation: turn)
        for side: Float in [-1, 1] {
            ball(face(0.147 * side, 0.212, 0.233), V3(repeating: 0.148 * size), .leather)
            ball(face(0.125 * side, 0.092, 0.449), V3(repeating: 0.045 * size), .ink)
            for z: Float in [-0.344, 0.34] {
                let x = 0.169 * side
                let heel = at(x, 0.109, z)
                ball(at(x, 0.334, z), V3(0.236, 0.563, 0.267) * size, .leather, rotation: heading)
                rod(at(x, 0.287, z), heel, radius: 0.1 * size, .leather)
                ball(at(x, 0.071, z + 0.038), V3(0.201, 0.142, 0.272) * size, .graphite, rotation: heading)
            }
        }
    }
}

extension SceneDrawing {
    mutating func smokeExit(_ t: Float) {
        campPlot(.sand, width: 5.146)
        campFir([-1.956, 0, -0.787], 1.546)
        campTent([-0.394, 0, -0.813], 0.767)
        campPack([-1.231, 0, -0.512])
        for i in -1 ... 1 {
            let origin = V3(-2.088, 0, Float(i) * 0.689)
            campFire(origin, height: 0.801 + 0.31 * t, time: t + Float(i))
            for j in 0 ..< 4 {
                let u = 0.786 * t + Float(j) / 4 + Float(i) * 0.136
                let s = u - floor(u)
                let size = 0.233 + 0.317 * sin(.pi * s)
                ball(origin + [-0.438 * s, 0.888 + s * 1.403, 0], V3(repeating: size), .slate)
            }
        }
        hiker([-0.771, 0, 0.54], to: [1.678, 0, 0.54], progress: t, size: 0.916)
        hiker([-0.182, 0, 0.041], to: [2.264, 0, 0.041], progress: t, size: 0.919, coat: .blue)
    }

    mutating func dryTerrace(_ t: Float) {
        campPlot(.sand)
        box([-1.701, 0.082, 0], [0.974, 0.164, 3.062], .water, radius: 0.041)
        box([0.477, 0.376, 0], [3.424, 0.752, 3.061], .wood, radius: 0.107)
        box([0.477, 0.76, 0], [3.419, 0.092, 3.061], .sage, radius: 0.036)
        campFir([-1.027, 0.806, 1.083], 0.88, bare: true)
        campFir([1.79, 0.806, -1.082], 1.15)
        campFir([0.419, 0.806, -1.083], 0.866)
        campTent([0.931, 0.806, 0.246], 1.073, rise: phase(t, 0.059, 0.73))
        ball([-1.581, 2.533 - t * 1.067, -1.17], V3(repeating: 0.473), .gold)
    }

    mutating func shadePause(_ t: Float) {
        trailCover(rain: false)
        hiker([-1.563, 0.012, 0.223], to: [0.949, 0.012, 0.223], progress: phase(t, 0, 0.722), size: 1.081)
    }

    mutating func shadeLayers(_ t: Float) {
        trailCover(rain: false)
        hiker([0.796, 0.012, -0.362], size: 1.124, facing: -0.212, coat: .porcelain)
        // The spare layer is shown separately. The scene does not demonstrate how to undress.
        let p = V3(0.917, 0.084 + 0.482 * (1 - phase(t, 0.451, 0.932)), 0.586)
        box(p, [0.674, 0.139, 0.76], .blue, radius: 0.055)
        box(p + [0, 0.08, -0.278], [0.301, 0.086, 0.176], .sky, radius: 0.037)
        rod(p + [0, 0.077, -0.191], p + [0, 0.077, 0.367], radius: 0.018, .silver)
        for side: Float in [-1, 1] {
            let turn = simd_quatf(angle: -side * phase(t, 0.05, 0.457) * 2.284, axis: axisY)
            let anchor = p + [0.302 * side, 0.128, -0.179]
            box(anchor + turn.act([0.305 * side, 0, 0]), [0.61, 0.095, 0.212], .blue, radius: 0.046, rotation: turn)
        }
    }

    mutating func rainBarrier(_ t: Float) {
        trailCover(rain: true)
        let tilt = Float.pi / 2 * phase(t, 0.048, 0.83)
        // Pivot the pack onto its back. Keep the rear panel above the ground throughout.
        campPack([0.944, 0.2185 * sin(tilt), 0.511], tilt: tilt)
        for i in 0 ..< 38 {
            let a = Float(i)
            let u = a * 0.493 + 1.842 * t
            let fall = u - floor(u)
            let p = V3(-1.818 + 1.031 * fall + 0.278 * sin(a * 1.79), 1.973 - 1.701 * fall, 1.403 * cos(a))
            rod(p, p + [0.112, -0.175, 0], radius: 0.017, .water)
        }
    }

    mutating func bearDistance(_ t: Float) {
        campPlot(width: 5.52)
        campFir([2.109, 0, -1.134], 1.024)
        trailBear([1.859, 0, 0.095], size: 1.211, yaw: -1.458, look: -0.249 + 0.41 * t)
        trailWalker([-1.694, 0, -0.177], 0.977, .amber, yaw: 1.328)
        // The hikers have stopped together. Neither turns their back on the bear.
        trailWalker([-2.11, 0, 0.269], 0.973, .blue, yaw: 1.61, look: -0.548 + 0.552 * phase(t, 0, 0.73))
    }

    mutating func animalCorridor(_ t: Float) {
        campPlot(width: 5.467)
        trailWalker([-2.027, 0, 0.182], 0.976, .teal, yaw: 1.628, look: 0.234 * phase(t, 0.09, 0.874))
        trailBear([1.262, 0, -0.516], size: 1.028, yaw: 0.11, look: -0.418 + 0.457 * t)
        trailBear([1.969, 0, -0.611], size: 0.482, yaw: 0, look: -0.32 + 0.44 * t)
        campFir([0.217, 0, -1.052], 0.988)
        campFir([2.423, 0, -1.146], 0.718)
        for i in 0 ... 5 {
            let depth = 0.687 * phase(t, 0.011, 0.87)
            let z = Float(i) * 0.104 + 0.419
            group(visible: z < 0.431 + depth) { d in
                d.box([1.602, 0.024, z], [0.097, 0.034, 0.067], .teal)
            }
        }
        for side: Float in [-1, 1] {
            rod([1.602 + side * 0.156, 0.041, 0.974], [1.602, 0.041, 1.239], radius: 0.044, .teal)
        }
    }

    mutating func waterChoice(_ t: Float) {
        campPlot(.sand)
        campPack([-1.522, 0, -0.695])
        campFir([1.634, 0, -1.048], 1.148)
        ball([1.197, 0.01, 0.471], [1.827, 0.108, 1.813], .water)
        for i in 0 ..< 7 {
            let z = -1.398 + 0.289 * Float(i)
            let x = 0.732 + 0.254 * cos(z * 3.31)
            ball([x, 0.016, z], [0.616, 0.087, 0.586], .water)
        }
        let p = V3(-0.946, 0.02, 0.536)
        cylinder(p, radius: 0.484, height: 0.049, .porcelain)
        waterBottle(p + [0, 0.029 + 0.756 * (1 - phase(t, 0.012, 0.866)), 0])
    }
}
#endif
