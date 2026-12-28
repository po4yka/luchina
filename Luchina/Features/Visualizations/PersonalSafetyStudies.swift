#if DEBUG
import Foundation
import simd

extension SceneDrawing {
    /// The dot on this street plan shows a route. It is not a device location.
    mutating func shopOrPasserby(_ t: Float, alternate: Bool) {
        contact([0, -0.157, 0], width: 4.8, depth: 3.18)
        box([0, -0.079, 0], [4.32, 0.156, 2.85], .bone, radius: 0.074)
        box([0, -0.014, 1.28], [4.16, 0.03, 0.21], .silver, radius: 0.013)
        for index in -3 ... 3 {
            box([Float(index) * 0.57, 0.004, 1.28], [0.012, 0.008, 0.18], .slate)
        }
        openShop()
        telephoneBox()
        streetPawn([1.24, 0, 0.34], .blue)
        // Keep the shop entrance clear of the counter and both people inside.
        let start = V3(0.06, 0, 0.95)
        let end = alternate ? V3(0.84, 0, 0.46) : V3(-0.56, 0, -0.68)
        let bend = alternate ? V3(0.36, 0, 0.5) : V3(-0.56, 0, 0.39)
        func route(_ p: Float) -> V3 {
            let q = 1 - p
            return start * (q * q) + bend * (2 * q * p) + end * (p * p)
        }
        for index in 0 ... 9 {
            let p = Float(index) / 10
            cylinder(route(p) + [0, 0.008, 0], radius: 0.029, height: 0.015, .slate)
        }
        let here = route(phase(t, 0.04, 0.92))
        contact(here, width: 0.46, depth: 0.46)
        cylinder(here + [0, 0.026, 0], radius: 0.165, height: 0.042, .ink)
        cylinder(here + [0, 0.059, 0], radius: 0.134, height: 0.031, .amber)
        cylinder(here + [0, 0.083, 0], radius: 0.052, height: 0.019, .porcelain)
    }

    private mutating func streetPawn(_ base: V3, _ coat: SceneTint) {
        contact(base, width: 0.44, depth: 0.33)
        cylinder(base + [0, 0.031, 0], radius: 0.122, height: 0.062, .ink)
        turned(base + [0, 0.193, 0], [0.218, 0.295, 0.185], .jacket, coat)
        ball(base + [0, 0.422, 0], [0.174, 0.181, 0.174], .wood)
    }

    private mutating func openShop() {
        contact([-0.86, 0, -0.87], width: 2.57, depth: 1.08)
        box([-0.86, 0.59, -1.255], [2.24, 1.18, 0.08], .sand, radius: 0.028)
        for x: Float in [-1.94, 0.22] {
            box([x, 0.59, -0.883], [0.08, 1.18, 0.77], .porcelain, radius: 0.029)
        }
        for x: Float in [-0.93, -0.19] {
            box([x, 0.503, -0.529], [0.063, 1.006, 0.083], .teal, radius: 0.017)
        }
        streetPawn([-1.39, 0, -0.906], .blue)
        streetPawn([-0.015, 0, -0.826], .teal)
        box([-1.43, 0.105, -0.565], [0.946, 0.21, 0.207], .wood, radius: 0.028)
        box([-1.43, 0.223, -0.565], [0.959, 0.043, 0.234], .brass, radius: 0.015)
        for x: Float in [-1.65, -0.56, 0.01] {
            rod([x, 0.801, -0.949], [x, 1.17, -0.949], radius: 0.012, .ink)
            ball([x, 0.774, -0.949], [0.149, 0.163, 0.149], .gold)
        }
        box([-0.86, 1.19, -0.893], [2.345, 0.095, 0.92], .teal, radius: 0.034)
        let pitch = simd_quatf(angle: 0.35, axis: [1, 0, 0])
        for index in 0 ... 10 {
            let x = -1.92 + Float(index) * 0.212
            let stripe: SceneTint = index.isMultiple(of: 2) ? .teal : .porcelain
            box([x, 1.109, -0.305], [0.212, 0.064, 0.449], stripe, radius: 0.013, rotation: pitch)
            box([x, 0.985, -0.102], [0.212, 0.146, 0.052], stripe, radius: 0.024)
        }
    }

    private mutating func telephoneBox() {
        let base = V3(1.58, 0, -0.861)
        contact(base, width: 1, depth: 0.87)
        box(base + [0, 0.044, 0], [0.64, 0.088, 0.6], .graphite, radius: 0.027)
        box(base + [0, 0.993, 0], [0.671, 0.114, 0.635], .slate, radius: 0.046)
        box(base + [0, 0.51, -0.257], [0.582, 0.876, 0.037], .silver)
        for side: Float in [-1, 1] {
            box(base + [side * 0.273, 0.51, 0], [0.032, 0.875, 0.5], .glass)
            for z: Float in [-0.24, 0.24] {
                box(base + [side * 0.273, 0.51, z], [0.053, 0.901, 0.052], .slate, radius: 0.01)
            }
        }
        box(base + [0, 0.531, -0.167], [0.355, 0.393, 0.149], .graphite, radius: 0.036)
        rod(base + [-0.097, 0.441, -0.051], base + [-0.097, 0.634, -0.051], radius: 0.027, .gold)
        for y: Float in [0.436, 0.638] {
            ball(base + [-0.097, y, -0.063], [0.104, 0.087, 0.093], .gold)
        }
        for y: Float in [0.449, 0.515, 0.581] {
            box(base + [0.069, y, -0.089], [0.114, 0.032, 0.023], .silver)
        }
    }

    /// The two ceramic tiles stand for booking details. The comparison never opens a door.
    mutating func bookedTaxi(_ t: Float, alternate: Bool) {
        contact([0, -0.119, 0], width: 4.9, depth: 3.19)
        box([0, -0.06, 0], [4.54, 0.12, 2.8], .slate, radius: 0.054)
        box([0, 0.064, 0.842], [4.51, 0.128, 1.065], .silver, radius: 0.044)
        for i in -3 ... 3 {
            let x = Float(i) * 0.629
            box([x, 0.082, 0.318], [0.617, 0.142, 0.108], .bone, radius: 0.016)
            box([x, 0.006, -1.235], [0.373, 0.016, 0.044], .porcelain, radius: 0.007)
        }
        let slip = V3(0.42, 0.128, 0.857)
        contact(slip, width: 1.94, depth: 1.08)
        box(slip + [0, 0.032, 0], [1.59, 0.064, 0.809], .leather, radius: 0.03)
        box(slip + [0, 0.082, 0], [1.528, 0.04, 0.739], .bone, radius: 0.019)
        box(slip + [-0.633, 0.108, 0], [0.084, 0.02, 0.628], .teal, radius: 0.009)
        bookingTile(slip + [0, 0.103, 0], different: false)

        let travel = 1.31 * phase(t, 0, 0.77)
        let base = V3(-0.89 + travel, 0, -0.521)
        contact(base, width: 3.29, depth: 1.49, strength: 0.56)
        box(base + [0, 0.337, 0], [2.67, 0.414, 1.064], .gold, radius: 0.142)
        box(base + [0, 0.217, 0], [2.74, 0.144, 1.017], .graphite, radius: 0.056)
        box(base + [0, 0.643, 0], [1.721, 0.462, 1.002], .ink, radius: 0.204)
        box(base + [0, 0.866, 0], [1.386, 0.119, 0.926], .gold, radius: 0.053)
        for side: Float in [-1, 1] {
            box(base + [0, 0.671, side * 0.498], [0.066, 0.315, 0.034], .gold, radius: 0.013)
            box(base + [1.284, 0.385, side * 0.342], [0.114, 0.125, 0.208], .porcelain, radius: 0.051)
            box(base + [-1.29, 0.394, side * 0.342], [0.099, 0.121, 0.199], .clay, radius: 0.045)
            for x: Float in [-0.849, 0.849] {
                let wheel = base + [x, 0.218, side * 0.51]
                taxiWheel(wheel, travel: travel, side: side)
            }
            for x: Float in [-0.518, 0.167] {
                box(base + [x, 0.461, side * 0.525], [0.181, 0.044, 0.031], .graphite, radius: 0.013)
            }
        }
        box(base + [1.331, 0.348, 0], [0.032, 0.128, 0.394], .ink, radius: 0.014)
        bookingTile(base + [0, 0.925, 0], different: alternate)
    }

    private mutating func taxiWheel(_ hub: V3, travel: Float, side: Float) {
        let axle = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        let roll = simd_quatf(angle: -travel / 0.218, axis: [0, 0, 1])
        contact([hub.x, 0, hub.z], width: 0.526, depth: 0.342)
        cylinder(hub, radius: 0.218, height: 0.173, .rubber, rotation: roll * axle)
        let center = hub + [0, 0, side * 0.091]
        cylinder(center, radius: 0.139, height: 0.017, .aluminum, rotation: roll * axle)
        for index in 0 ..< 5 {
            let angle = Float(index) * (2 * .pi / 5)
            let offset = V3(0.089 * cos(angle), 0.089 * sin(angle), side * 0.008)
            cylinder(center + roll.act(offset), radius: 0.023, height: 0.012, .ink, rotation: axle)
        }
    }

    private mutating func bookingTile(_ base: V3, different: Bool) {
        box(base + [0, 0.044, 0], [1.067, 0.088, 0.513], .porcelain, radius: 0.04)
        cylinder(base + [-0.246, 0.099, 0], radius: 0.151, height: 0.034, .blue)
        group(visible: !different) { model in
            model.box(base + [0.223, 0.099, 0], [0.246, 0.034, 0.246], .ink, radius: 0.015,
                      rotation: simd_quatf(angle: .pi / 4, axis: [0, 1, 0]))
        }
        group(visible: different) { model in
            for x: Float in [0.126, 0.32] {
                model.box(base + [x, 0.099, 0], [0.105, 0.034, 0.315], .ink, radius: 0.015)
            }
        }
    }

    /// Rotate the shirt clear of the table, move above the bag, then lower it into the cutaway.
    mutating func paperBag(_ t: Float) {
        contact([0, -0.132, 0], width: 4.35, depth: 2.59)
        box([0, -0.067, 0], [3.941, 0.134, 2.208], .bone, radius: 0.063)
        stationaryObjects()
        let bag = V3(0.883, 0, 0.139)
        cutawayBag(bag)
        let rise = phase(t, 0.015, 0.342)
        let across = phase(t, 0.342, 0.623)
        let lower = phase(t, 0.623, 0.961)
        let x = -0.927 + (0.927 + bag.x) * across
        let y = 0.095 + 1.839 * rise - 1.415 * lower
        let turn = simd_quatf(angle: (rise - 1) * .pi / 2, axis: [1, 0, 0])
        // The table and the bag floor receive separate shadows. Neither plane rises with the shirt.
        contact([x, 0.001, bag.z], width: 1.54, depth: 1.202 - 0.628 * rise,
                strength: (0.41 - 0.339 * rise) * (1 - across))
        contact(bag + [0, 0.055, 0], width: 1.54, depth: 0.574,
                strength: 0.071 * across + 0.294 * lower)
        foldedShirt(V3(x, y, bag.z), rotation: turn)
    }

    private mutating func stationaryObjects() {
        let book = V3(-1.282, 0, -0.758)
        contact(book, width: 1.195, depth: 0.67)
        box(book + [0, 0.017, 0], [0.953, 0.034, 0.415], .leather, radius: 0.015)
        box(book + [0, 0.062, 0], [0.884, 0.062, 0.393], .porcelain, radius: 0.021)
        box(book + [0, 0.105, 0], [0.953, 0.034, 0.415], .leather, radius: 0.015)
        box(book + [-0.432, 0.061, 0], [0.093, 0.118, 0.412], .leather, radius: 0.037)
        box(book + [0.288, 0.122, 0], [0.057, 0.017, 0.411], .brass, radius: 0.007)
        let cup = V3(-0.471, 0, -0.762)
        contact(cup, width: 0.602, depth: 0.563)
        let rim = SceneProfile([[0, 0.72], [0.09, 0.86], [0.87, 1], [1, 0.992], [1, 0.899], [0.1, 0.749]], hollow: true)
        turned(cup + [0, 0.172, 0], [0.397, 0.344, 0.397], rim, .sage)
        cylinder(cup + [0, 0.036, 0], radius: 0.154, height: 0.027, .sage)
        for i in 0 ..< 8 {
            func handle(_ k: Int) -> V3 {
                let angle = Float(k) * .pi / 8
                return cup + [0.166 + 0.127 * sin(angle), 0.173 + 0.099 * cos(angle), 0]
            }
            rod(handle(i), handle(i + 1), radius: 0.025, .sage)
        }
    }

    private mutating func cutawayBag(_ base: V3) {
        contact(base, width: 2.056, depth: 1.146)
        box(base + [0, 0.027, 0], [1.594, 0.054, 0.881], .wood, radius: 0.017)
        box(base + [0, 0.654, -0.425], [1.594, 1.308, 0.031], .sand, radius: 0.012)
        box(base + [0, 0.122, 0.425], [1.594, 0.244, 0.031], .sand, radius: 0.01)
        box(base + [0, 0.232, 0.441], [1.594, 0.027, 0.015], .wood, radius: 0.006)
        box(base + [0, 1.294, -0.409], [1.594, 0.031, 0.016], .wood, radius: 0.007)
        for side: Float in [-1, 1] {
            // Two folded side panels meet at a recessed vertical seam.
            for z: Float in [-1, 1] {
                let turn = simd_quatf(angle: side * z * 0.204, axis: [0, 1, 0])
                box(base + [side * 0.741, 0.654, z * 0.212], [0.027, 1.308, 0.436],
                    .sand, radius: 0.009, rotation: turn)
                box(base + [side * 0.741, 1.294, z * 0.212], [0.034, 0.031, 0.436],
                    .wood, radius: 0.009, rotation: turn)
            }
            box(base + [side * 0.694, 0.651, 0], [0.031, 1.302, 0.029], .wood, radius: 0.009)
            box(base + [side * 0.743, 0.654, 0.425], [0.11, 1.308, 0.031], .sand, radius: 0.013)
            box(base + [side * 0.692, 0.769, 0.44], [0.019, 1.072, 0.019], .wood, radius: 0.008)
        }
    }

    private mutating func foldedShirt(_ center: V3, rotation: simd_quatf) {
        func point(_ offset: V3) -> V3 { center + rotation.act(offset) }
        box(center, [0.866, 0.93, 0.19], .blue, radius: 0.089, rotation: rotation)
        box(point([0, -0.383, 0.088]), [0.787, 0.033, 0.02], .sky, radius: 0.009, rotation: rotation)
        for side: Float in [-1, 1] {
            let tilt = simd_quatf(angle: -side * 0.42, axis: [0, 0, 1])
            let sleeve = V3(side * 0.445, 0.255, 0)
            box(point(sleeve), [0.285, 0.29, 0.159], .blue, radius: 0.054, rotation: rotation * tilt)
            let trim = sleeve + tilt.act([side * 0.097, 0, 0.079])
            box(point(trim), [0.031, 0.217, 0.017], .sky, radius: 0.007, rotation: rotation * tilt)
        }
        ball(point([0, 0.409, 0.078]), [0.358, 0.193, 0.088], .sky, rotation: rotation)
        ball(point([0, 0.434, 0.101]), [0.29, 0.164, 0.062], .ink, rotation: rotation)
    }
}
#endif
