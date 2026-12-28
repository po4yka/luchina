#if DEBUG
import Foundation
import simd

extension SceneDrawing {
    /// The pack and the shaft lie in the cut face. Their coordinates use the
    /// same inclined surface, so the tip stops at the top of the pack.
    mutating func probeLine(_ t: Float) {
        let slope = simd_quatf(angle: -0.2, axis: [0, 0, 1])
        func section(_ x: Float, _ y: Float, _ z: Float) -> V3 {
            V3(0, 1.74, 0) + slope.act([x, y, z])
        }

        contact([-0.1, 0, 0], width: 4.6, depth: 2.34)
        for i in 0 ..< 10 {
            let x = -1.8 + Float(i) * 0.34
            let top = 0.539 - x * tan(Float(0.2))
            box([x, top / 2, 0], [0.341, top, 1.36], .slate, radius: 0.016)
        }
        box(section(0, -1.239, 0), [3.62, 0.19, 1.51], .graphite, radius: 0.034, rotation: slope)
        box(section(0, -0.966, 0), [3.6, 0.36, 1.5], .sky, radius: 0.022, rotation: slope)
        box(section(0, -0.56, 0), [3.6, 0.455, 1.5], .silver, radius: 0.02, rotation: slope)
        box(section(0, -0.165, 0), [3.6, 0.335, 1.5], .porcelain, radius: 0.033, rotation: slope)
        for i in 0 ..< 7 {
            let x = -1.49 + Float(i) * 0.49
            let h: Float = i.isMultiple(of: 2) ? 0.16 : 0.114
            ball(section(x, 0, -0.51), [0.626, h, 0.452], .porcelain, rotation: slope)
        }

        let flag = section(-1.38, 0, 0.22)
        cylinder(flag + [0, 0.351, 0], radius: 0.023, height: 0.74, .graphite)
        box(flag + [0.173, 0.585, 0], [0.342, 0.215, 0.029], .amber, radius: 0.013)
        box(flag + [0.258, 0.585, 0], [0.036, 0.216, 0.031], .porcelain, radius: 0.009)
        let travel = phase(t, 0.02, 0.46)
        let device = section(-1.12 + 1.745 * travel, 0.199, 0.236)
        box(device, [0.446, 0.262, 0.21], .rubber, radius: 0.067, rotation: slope)
        box(device + slope.act([0, 0, 0.098]), [0.397, 0.211, 0.06], .amber, radius: 0.028, rotation: slope)
        box(device + slope.act([-0.045, 0, 0.129]), [0.225, 0.152, 0.012], .ink, radius: 0.005, rotation: slope)
        for i in 0 ..< 3 {
            let p = V3(-0.113 + 0.059 * Float(i), 0, 0.138)
            box(device + slope.act(p), [0.026, 0.037 + Float(i) * 0.02, 0.01], .sky,
                radius: 0.004, rotation: slope)
        }
        ball(device + slope.act([0.135, 0, 0.133]), [0.072, 0.072, 0.022], .ink, rotation: slope)

        let depth: Float = 0.666
        let pack = section(0.625, -depth - 0.175, 0.795)
        box(pack, [0.657, 0.35, 0.213], .blue, radius: 0.09, rotation: slope)
        box(pack + slope.act([0, 0, 0.105]), [0.506, 0.223, 0.094], .teal, radius: 0.046, rotation: slope)
        for side: Float in [-1, 1] {
            box(pack + slope.act([side * 0.191, 0, 0.087]), [0.048, 0.337, 0.14], .ink,
                radius: 0.016, rotation: slope)
        }

        let tip = section(0.625, 0.048 - (depth + 0.048) * phase(t, 0.52, 0.93), 0.795)
        group(visible: t >= 0.48) { d in
            d.cylinder(tip + slope.act([0, 0.574, 0]), radius: 0.024, height: 1.148, .ink, rotation: slope)
            for i in 0 ..< 8 {
                let band = tip + slope.act([0, 0.08 + Float(i) * 0.124, 0])
                d.cylinder(band, radius: 0.027, height: 0.052, i.isMultiple(of: 2) ? .amber : .silver, rotation: slope)
            }
            d.cylinder(tip + slope.act([0, 1.111, 0]), radius: 0.046, height: 0.191, .amber, rotation: slope)
            d.cylinder(tip + slope.act([0, 1.214, 0]), radius: 0.049, height: 0.021, .rubber, rotation: slope)
        }
    }

    /// The dark strip carries foam seaward, between two sets of incoming breakers.
    /// Dots record only the part of the route the marker has already travelled.
    mutating func ripEscape(_ t: Float) {
        contact([0, 0, 0], width: 4.78, depth: 3.86)
        box([0, 0.082, 0], [3.94, 0.164, 3.25], .sand, radius: 0.066)
        box([0, 0.198, -0.301], [3.93, 0.13, 2.645], .water, radius: 0.053)
        box([0, 0.198, 1.301], [3.93, 0.147, 0.643], .sand, radius: 0.065)
        box([-0.38, 0.263, -0.31], [0.837, 0.015, 2.538], .teal, radius: 0.007)
        for i in 0 ..< 4 {
            let z = 0.78 - 0.553 * Float(i) - 0.48 * t
            for side: Float in [-1, 1] {
                rod([-0.38 + side * 0.17, 0.279, z], [-0.38, 0.279, z - 0.14], radius: 0.014, .sky)
            }
        }
        for row in 0 ..< 4 {
            let z = -1.37 + Float(row) * 0.566 + 0.49 * t
            for i in 0 ..< 7 {
                let x: Float = i < 2 ? -1.628 + Float(i) * 0.5 : 0.272 + Float(i - 2) * 0.356
                let width: Float = i < 2 ? 0.51 : 0.389
                let crest = z + 0.039 * sin(Float(i) * 2 + Float(row))
                ball([x, 0.256, crest], [width, 0.086, 0.128], .sky)
                ball([x, 0.275, crest + 0.042], [width * 0.84, 0.048, 0.069], .porcelain)
            }
        }
        let canopy = SceneProfile([[0, 1], [0.14, 0.957], [0.54, 0.738], [0.91, 0.33], [1, 0.084]])
        contact([-1.43, 0.274, 1.297], width: 0.75, depth: 0.493)
        cylinder([-1.43, 0.511, 1.297], radius: 0.016, height: 0.518, .wood)
        turned([-1.43, 0.805, 1.297], [0.667, 0.183, 0.667], canopy, .blue)
        cylinder([-1.43, 0.905, 1.297], radius: 0.022, height: 0.033, .porcelain)
        box([-0.84, 0.285, 1.34], [0.409, 0.028, 0.235], .fabric, radius: 0.013)

        let across = phase(t, 0.018, 0.496)
        let back = phase(t, 0.518, 0.981)
        let start = V3(-0.38, 0.359, -0.504)
        let lateral = V3(0.956, 0, 0)
        let diagonal = V3(0.782, 0, 1.408)
        for leg in 0 ..< 2 {
            let direction = leg == 0 ? lateral : diagonal
            let origin = leg == 0 ? start : start + lateral
            let progress = leg == 0 ? across : back
            let count = leg == 0 ? 6 : 10
            for i in 0 ..< count {
                let fraction = Float(i) / Float(count)
                group(visible: progress > fraction + 0.073) { d in
                    d.ball(origin + direction * fraction - [0, 0.028, 0], [0.071, 0.052, 0.071], .gold)
                }
            }
        }
        let marker = start + lateral * across + diagonal * back
        let ring = SceneProfile([
            [0, 0.73], [0.15, 0.923], [0.5, 1], [0.85, 0.923], [1, 0.73],
            [0.86, 0.575], [0.5, 0.47], [0.14, 0.575],
        ], hollow: true)
        turned(marker, [0.392, 0.118, 0.392], ring, .amber)
        for i in 0 ..< 4 {
            let turn = simd_quatf(angle: Float(i) * .pi / 2, axis: [0, 1, 0])
            box(marker + turn.act([0.143, 0, 0]), [0.109, 0.123, 0.057], .porcelain,
                radius: 0.027, rotation: turn)
        }
    }

    /// The open front shows the floor, the layer above it and the closed coat.
    /// The two materials occupy the same space so the side view stays comparable.
    mutating func snowBed(_ t: Float, alternate: Bool) {
        contact([0, 0, 0], width: 4.65, depth: 3.12)
        box([0, 0.087, 0], [3.85, 0.174, 2.581], .sky, radius: 0.062)
        box([0, 0.191, 0], [3.85, 0.114, 2.58], .porcelain, radius: 0.046)
        box([0, 0.476, -1.105], [3.849, 0.502, 0.374], .porcelain, radius: 0.143)
        for side: Float in [-1, 1] {
            box([side * 1.735, 0.427, 0.064], [0.373, 0.43, 2.392], .porcelain, radius: 0.144)
            contact([side * 1.566, 0.249, 0.1], width: 0.45, depth: 2.607, strength: 0.23)
        }
        for i in 0 ..< 4 {
            let z = -0.544 + 0.463 * Float(i)
            let onset = 0.075 * Float(i)
            let placed = phase(t, onset, onset + 0.29)
            let row = V3(0, 0.348 + 0.644 * (1 - placed), z)
            contact([0, 0.25, z], width: 3.302, depth: 0.757, strength: 0.09 + 0.44 * placed)
            group(visible: !alternate) { d in d.evergreenBed(row, reversed: i.isMultiple(of: 2)) }
            group(visible: alternate) { d in d.leafBed(row, reversed: i.isMultiple(of: 2)) }
        }

        let lower = phase(t, 0.57, 0.9)
        let coat = V3(0, 0.578 + 0.748 * (1 - lower), 0.14)
        box(coat, [1.816, 0.26, 0.886], .blue, radius: 0.125)
        box(coat + [-0.894, 0.012, 0], [0.19, 0.267, 0.585], .fabric, radius: 0.092)
        box(coat + [-0.933, 0.105, 0], [0.115, 0.096, 0.374], .ink, radius: 0.046)
        box(coat + [0.839, 0, 0], [0.151, 0.238, 0.863], .fabric, radius: 0.071)
        for side: Float in [-1, 1] {
            for i in 0 ..< 6 {
                let x = Float(i) * 0.264 - 0.69
                box(coat + [x, 0.049, side * 0.224], [0.276, 0.222, 0.433], .blue, radius: 0.102)
            }
            let angle = simd_quatf(angle: -side * 0.146, axis: [0, 1, 0])
            let sleeve = coat + [-0.024, -0.011, side * 0.538]
            box(sleeve, [1.621, 0.238, 0.32], .blue, radius: 0.118, rotation: angle)
            box(sleeve + angle.act([0.79, 0, 0]), [0.167, 0.221, 0.266], .fabric,
                radius: 0.081, rotation: angle)
        }
        box(coat + [0, 0.151, 0], [1.734, 0.038, 0.055], .ink, radius: 0.017)
        box(coat + [-0.778, 0.177, 0], [0.153, 0.04, 0.076], .amber, radius: 0.018)
    }

    private mutating func evergreenBed(_ row: V3, reversed: Bool) {
        let direction: Float = reversed ? -1 : 1
        rod(row - [1.349, 0, 0], row + [1.349, 0, 0], radius: 0.038, .wood)
        for i in 0 ..< 9 {
            let x = Float(i) * 0.292 - 1.16
            for side: Float in [-1, 1] {
                let tilt = simd_quatf(angle: -side * direction * 0.648, axis: [0, 1, 0])
                let tint: SceneTint = i.isMultiple(of: 2) ? .teal : .sage
                ball(row + [x, 0, side * 0.107], [0.547, 0.2, 0.197], tint, rotation: tilt)
            }
        }
    }

    private mutating func leafBed(_ row: V3, reversed: Bool) {
        for i in 0 ..< 8 {
            let even = i.isMultiple(of: 2)
            let x = Float(i) * 0.329 - 1.151
            let turn = simd_quatf(angle: even == reversed ? -0.58 : 0.48, axis: [0, 1, 0])
            let leaf = row + [x, 0.049, even ? 0.024 : -0.024]
            ball(row + [x, -0.047, 0], [0.556, 0.106, 0.481], .leather, rotation: turn)
            ball(leaf, [0.552, 0.102, 0.375], even ? .gold : .clay, rotation: turn)
            let stem = leaf + [0, 0.047, 0]
            let span = turn.act(V3(0.173, 0, 0))
            rod(stem - span, stem + span, radius: 0.009, .wood)
        }
    }

    /// The first retreat reveals a wet strip. The second front crosses that
    /// strip. Only the explicit permission case changes the return barrier.
    mutating func waveSeries(_ t: Float, alternate: Bool) {
        contact([0, 0, 0], width: 5.24, depth: 3.52)
        box([0, 0.109, 0], [4.376, 0.218, 2.691], .sand, radius: 0.055)
        box([1.603, 0.313, 0], [1.168, 0.289, 2.689], .wood, radius: 0.047)
        box([1.603, 0.463, 0], [1.168, 0.094, 2.689], .sage, radius: 0.034)
        let embankment = simd_quatf(angle: 0.544, axis: [0, 0, 1])
        box([0.851, 0.279, 0], [0.625, 0.18, 2.685], .sage, radius: 0.031, rotation: embankment)
        box([1.599, 0.518, 0.376], [1.16, 0.024, 0.736], .slate, radius: 0.011)
        box([0.772, 0.373, 0.376], [0.565, 0.027, 0.736], .slate, radius: 0.01, rotation: embankment)
        box([0.115, 0.225, 0.376], [0.831, 0.014, 0.736], .slate)
        for i in 0 ..< 3 {
            box([1.227 + Float(i) * 0.361, 0.533, 0.376], [0.16, 0.008, 0.032], .porcelain)
        }
        coastalHouse(at: [1.663, 0.51, -0.651])
        returnBarrier(at: [1.258, 0.51, -0.055], open: alternate ? phase(t, 0.865, 0.991) : 0)

        let first = phase(t, 0.025, 0.207) - phase(t, 0.234, 0.418)
        let second = phase(t, 0.447, 0.665) - phase(t, 0.71, 0.853)
        let shore: Float = -1.081
        let firstRun: Float = 0.857
        let secondRun: Float = 1.581
        // The two marks persist on opposite edges of the section after withdrawal.
        for i in 0 ..< 2 {
            let run = i == 0 ? firstRun : secondRun
            let z: Float = i == 0 ? -1.14 : 1.14
            let reached = i == 0 ? t >= 0.207 : t >= 0.665
            group(visible: reached) { d in
                d.box([shore + run / 2, 0.223, z], [run, 0.012, 0.105], .teal)
                d.box([shore + run, 0.226, z], [0.044, 0.019, 0.233], .blue)
            }
        }
        let front = shore + firstRun * first + secondRun * second
        let top = 0.291 + 0.073 * first + 0.126 * second
        let length = front + 2.179
        box([front - length / 2, (top + 0.216) / 2, 0], [length, top - 0.216, 2.677], .water, radius: 0.025)
        for i in 0 ..< 9 {
            let z = -1.159 + Float(i) * 0.29
            let x = front - 0.078 + 0.026 * sin(Float(i) * 1.63 + t * 14)
            ball([x - 0.064, top - 0.007, z], [0.293, 0.118, 0.374], .sky)
            ball([x, top + 0.012, z], [0.163, 0.108, 0.331], .porcelain)
            ball([x - 0.507, top, z], [0.071, 0.039, 0.216], .sky)
        }
    }

    private mutating func coastalHouse(at p: V3) {
        contact(p + [0, 0.001, 0], width: 1.207, depth: 1.007)
        box(p + [0, 0.225, 0], [0.568, 0.45, 0.674], .porcelain, radius: 0.022)
        box(p + [0, 0.166, 0.34], [0.167, 0.332, 0.021], .wood, radius: 0.009)
        for side: Float in [-1, 1] {
            box(p + [-0.285, 0.251, side * 0.159], [0.026, 0.177, 0.194], .ink, radius: 0.012)
            box(p + [-0.298, 0.251, side * 0.159], [0.012, 0.142, 0.156], .sky)
            let pitch = simd_quatf(angle: -side * 0.47, axis: [0, 0, 1])
            box(p + [side * 0.164, 0.503, 0], [0.398, 0.069, 0.756], .clay,
                radius: 0.021, rotation: pitch)
        }
    }

    private mutating func returnBarrier(at foot: V3, open: Float) {
        let hinge = foot + [0, 0.266, 0]
        let turn = simd_quatf(angle: -1.473 * open, axis: [1, 0, 0])
        contact(foot + [0, 0.001, 0], width: 0.371, depth: 0.374)
        box(foot + [0, 0.154, 0], [0.146, 0.308, 0.144], .ink, radius: 0.026)
        rod(hinge - [0.117, 0, 0], hinge + [0.038, 0, 0], radius: 0.047, .silver)
        let pivot = hinge - [0.103, 0, 0]
        box(pivot + turn.act([0, 0, 0.429]), [0.059, 0.096, 0.87], .amber, radius: 0.021, rotation: turn)
        for i in 0 ..< 4 {
            let stripe = turn.act(V3(0, 0, 0.132 + Float(i) * 0.211))
            box(pivot + stripe, [0.064, 0.101, 0.087], .porcelain, radius: 0.018, rotation: turn)
        }
    }
}
#endif
