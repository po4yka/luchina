import simd

/// Side-by-side and cutaway studies of rooms and objects at home. They have no distance scale.
private let axisX = V3(1, 0, 0), axisY = V3(0, 1, 0), axisZ = V3(0, 0, 1)

private func turn(_ angle: Float, _ axis: V3) -> simd_quatf { simd_quatf(angle: angle, axis: axis) }

extension SceneDrawing {
    /// Turn the parts of the closure about a hinge. The closure uses coordinates from the hinge.
    private mutating func hinged(_ hinge: V3, _ angle: Float, _ axis: V3, draw: (inout SceneDrawing) -> Void) {
        placed(turn(angle, axis), at: hinge, draw: draw)
    }

    /// An open cabinet. The origin is the front lower edge, so a fall turns about it.
    private mutating func openCabinet(width: Float, height: Float, depth: Float, shelves: Int) {
        box([0, height / 2, 0.02 - depth], [width, height, 0.04], .wood)
        for side: Float in [-1, 1] {
            box([side * (width / 2 - 0.02), height / 2, -depth / 2], [0.04, height, depth], .wood)
        }
        for i in 0 ... shelves {
            box([0, 0.02 + (height - 0.04) * Float(i) / Float(shelves), -depth / 2], [width - 0.06, 0.04, depth - 0.03], .sand)
        }
    }

    private mutating func bedFrame(_ p: V3) {
        box(p + [0, 0.2, 0], [0.94, 0.16, 1.7], .wood, radius: 0.02)
        for x: Float in [-0.42, 0.42] {
            for z: Float in [-0.78, 0.78] { box(p + [x, 0.07, z], [0.07, 0.14, 0.07], .wood) }
        }
        box(p + [0, 0.36, 0], [0.9, 0.18, 1.64], .porcelain, radius: 0.06)
        box(p + [0, 0.43, 0.27], [0.95, 0.12, 1.14], .blue, radius: 0.05)
        box(p + [0, 0.49, -0.6], [0.6, 0.12, 0.3], .bone, radius: 0.05)
        box(p + [0, 0.48, -0.88], [0.96, 0.96, 0.06], .wood, radius: 0.02)
    }

    private mutating func glassPane(_ p: V3, width: Float, height: Float, whole: Bool = true) {
        box(p - [0, 0, 0.008], [width, height, 0.014], .ink)
        group(visible: whole) { $0.box(p + [0, 0, 0.008], [width, height, 0.014], .sky) }
        for side: Float in [-1, 1] {
            box(p + [side * width / 2, 0, 0], [0.06, height + 0.06, 0.07], .porcelain)
            box(p + [0, side * height / 2, 0], [width + 0.06, 0.06, 0.07], .porcelain)
        }
    }

    mutating func quakeHazards(_ t: Float) {
        floorSlab(width: 3.5, depth: 2.7)
        // The left part of the back wall has a window. The right part has a cupboard in front of it.
        box([0, 0.9, -1.27], [3.34, 1.8, 0.08], .sand)
        glassPane([-0.95, 1.1, -1.21], width: 0.86, height: 0.8, whole: t < 0.18)
        // The doorway is in the right wall. The opening stays free.
        box([1.67, 0.9, -0.87], [0.08, 1.8, 0.74], .sand)
        box([1.67, 0.9, 0.97], [0.08, 1.8, 0.6], .sand)
        box([1.67, 1.68, 0.08], [0.08, 0.24, 1.18], .sand)
        for z: Float in [-0.47, 0.63] { box([1.67, 0.79, z], [0.14, 1.58, 0.07], .wood) }
        box([1.67, 1.58, 0.08], [0.14, 0.07, 1.17], .wood)
        // Places to avoid. The marks do not depend on the movement.
        box([-0.95, 0.008, -0.66], [1.16, 0.014, 1.0], .amber)
        box([0.72, 0.008, -0.1], [0.84, 0.014, 1.52], .amber)
        box([1.5, 0.01, 0.08], [0.42, 0.014, 1.02], .amber)
        let fall = phase(t, 0.3, 0.85)
        let sway = 0.05 * sin(t * 26) * (1 - phase(t, 0.24, 0.34))
        hinged([0.72, 0.02, -0.82], 1.48 * fall * fall + max(0, sway), axisX) { d in
            d.openCabinet(width: 0.74, height: 1.42, depth: 0.36, shelves: 4)
        }
        for i in 0 ..< 7 {
            let n = Float(i), drop = phase(t, 0.2 + n * 0.035, 0.52 + n * 0.035)
            let start = V3(-1.25 + n * 0.1, 1.34 - 0.09 * Float(i % 3), -1.16)
            let end = V3(-1.38 + n * 0.145, 0.04, -0.98 + 0.27 * Float((i * 2) % 3))
            let p = start + (end - start) * drop
            group(visible: t >= 0.18) { d in
                d.box([p.x, start.y + (end.y - start.y) * drop * drop, p.z], [0.12, 0.015, 0.09], .glass,
                      rotation: turn(n + drop * 2, axisY) * turn((1 - drop) * .pi / 2, axisX))
            }
        }
    }

    mutating func wallFixing(_ t: Float) {
        floorSlab(width: 2.9, depth: 2.7)
        box([0, 1, -0.98], [2.7, 2, 0.1], .sand)
        let shake = sin(t * 30) * phase(t, 0.08, 0.2) * (1 - phase(t, 0.8, 0.95))
        let tip = phase(t, 0.35, 0.8)
        for side: Float in [-1, 1] {
            let fixed = side > 0
            hinged([side * 0.68, 0, -0.3], fixed ? 0 : 1.55 * tip * tip + 0.03 * abs(shake) * (1 - tip), axisX) { d in
                d.openCabinet(width: 0.8, height: 1.5, depth: 0.46, shelves: 4)
                for i in 0 ..< 3 {
                    let y = 0.19 + 0.365 * Float(i)
                    d.box([-0.16, y, -0.22], [0.24, 0.24, 0.2], [.blue, .teal, .clay][i], radius: 0.02)
                    d.cylinder([0.19, y - 0.01, -0.22], radius: 0.09, height: 0.22, .aluminum)
                }
            }
        }
        // The two brackets join the wall to the top of the right cupboard only.
        for x: Float in [0.42, 0.94] {
            box([x, 1.53, -0.79], [0.1, 0.03, 0.34], .amber)
            box([x, 1.61, -0.92], [0.1, 0.19, 0.03], .amber)
            ball([x, 1.56, -0.68], V3(repeating: 0.045), .ink)
            ball([x, 1.64, -0.9], V3(repeating: 0.045), .ink)
        }
    }

    mutating func shelfLatch(_ t: Float) {
        floorSlab(width: 2.9, depth: 2.3)
        box([0, 1, -0.78], [2.7, 2, 0.1], .sand)
        let open = phase(t, 0.16, 0.48), slide = phase(t, 0.42, 0.62), drop = phase(t, 0.6, 0.86)
        for side: Float in [-1, 1] {
            let latched = side > 0, x = side * 0.68
            placed(turn(0, axisY), at: [x, 0.04, -0.27]) { d in
                d.openCabinet(width: 0.86, height: 1.56, depth: 0.45, shelves: 3)
            }
            // The heavy pots are low in the right cupboard and high in the left one.
            for i in 0 ..< 2 {
                let px = x - 0.18 + 0.36 * Float(i)
                let low = V3(px, 0.25, -0.48), high = V3(px, 1.27, -0.48)
                var p = latched ? low : high
                if !latched, i == 0 { p += V3(0, -1.14 * drop * drop, 0.48 * slide + 0.3 * drop) }
                cylinder(p, radius: 0.14, height: 0.26, .graphite)
                cylinder(p + [0, 0.14, 0], radius: 0.15, height: 0.025, .aluminum)
                ball(p + [0, 0.17, 0], V3(repeating: 0.055), .ink)
                box([px, latched ? 1.2 : 0.17, -0.48], [0.24, 0.1, 0.2], i == 0 ? .sky : .bone, radius: 0.03)
            }
            // A glass door shows the shelves. The latch is at the edge of the right door.
            hinged([x - 0.43, 0.82, -0.25], latched ? 0 : -1.75 * open, axisY) { d in
                d.box([0.43, 0, 0.02], [0.78, 1.48, 0.015], .glass)
                for y: Float in [-0.75, 0.75] { d.box([0.43, y, 0.02], [0.86, 0.07, 0.04], .wood) }
                for e: Float in [0.035, 0.825] { d.box([e, 0, 0.02], [0.07, 1.56, 0.04], .wood) }
                d.ball([0.79, 0.12, 0.06], V3(repeating: 0.06), .brass)
            }
        }
        box([1.13, 0.82, -0.25], [0.05, 0.17, 0.12], .amber)
        box([1.05, 0.82, -0.18], [0.2, 0.06, 0.03], .amber)
    }

    mutating func bedClear(_ t: Float) {
        floorSlab(width: 4, depth: 2.9)
        box([0, 0.95, -1.35], [3.8, 1.9, 0.08], .sand)
        box([0, 0.5, 0], [0.05, 1, 2.6], .still)
        // Left: the bed is under a heavy frame and beside the window. Right: the bed is clear of both.
        box([-1.89, 0.95, -0.1], [0.06, 1.9, 2.4], .sand)
        box([-1.853, 1.1, -0.45], [0.014, 0.8, 0.9], .ink)
        group(visible: t < 0.28) { $0.box([-1.837, 1.1, -0.45], [0.014, 0.8, 0.9], .sky) }
        for z: Float in [-0.92, 0.02] { box([-1.84, 1.1, z], [0.06, 0.9, 0.06], .porcelain) }
        for y: Float in [0.68, 1.52] { box([-1.84, y, -0.45], [0.06, 0.06, 1], .porcelain) }
        bedFrame([-1.05, 0, -0.38])
        bedFrame([1.05, 0, -0.38])
        let fall = phase(t, 0.32, 0.7)
        let y = 1.5 - 0.9 * fall * fall
        hinged([-1.05, y, -1.27 + 0.62 * fall], .pi / 2 * phase(t, 0.45, 0.72), axisX) { d in
            d.box(.zero, [0.72, 0.5, 0.06], .wood)
            d.box([0, 0, 0.035], [0.58, 0.36, 0.01], .teal)
        }
        for i in 0 ..< 5 {
            let n = Float(i), drop = phase(t, 0.3 + n * 0.05, 0.6 + n * 0.05)
            let start = V3(-1.8, 1.4 - n * 0.12, -0.72 + n * 0.13)
            let end = V3(-1.44 + n * 0.11, 0.52, -0.12 + 0.13 * Float((i * 2) % 5))
            let p = start + (end - start) * drop
            group(visible: t >= 0.28) { d in
                d.box([p.x, start.y + (end.y - start.y) * drop * drop, p.z], [0.12, 0.015, 0.09], .glass,
                      rotation: turn(n, axisY) * turn((1 - drop) * .pi / 2, axisZ))
            }
        }
        // The low picture on the right leans at floor level, away from the bed.
        box([1.72, 0.27, -1.2], [0.34, 0.5, 0.05], .wood, rotation: turn(-0.16, axisX))
    }

    mutating func sinkDrip(_ t: Float) {
        floorSlab(width: 2.5, depth: 2.2)
        box([0, 0.85, -0.72], [2.3, 1.7, 0.1], .sky)
        for side: Float in [-1, 1] { box([side * 0.66, 0.44, -0.28], [0.06, 0.88, 0.78], .wood) }
        box([0, 0.03, -0.28], [1.3, 0.06, 0.78], .wood)
        // The worktop leaves an opening for the basin.
        for side: Float in [-1, 1] { box([side * 0.53, 0.91, -0.26], [0.36, 0.06, 0.86], .porcelain) }
        box([0, 0.91, 0.08], [0.7, 0.06, 0.18], .porcelain)
        box([0, 0.91, -0.6], [0.7, 0.06, 0.18], .porcelain)
        for side: Float in [-1, 1] {
            box([side * 0.345, 0.82, -0.26], [0.03, 0.2, 0.5], .silver)
            box([0, 0.82, -0.26 + side * 0.245], [0.69, 0.2, 0.03], .silver)
        }
        box([0, 0.72, -0.26], [0.69, 0.03, 0.5], .silver)
        // The supply pipe comes from the wall, through the cupboard and up to the tap.
        let path: [V3] = [[0.1, 0.34, -0.68], [0.1, 0.34, -0.54], [0.1, 1.3, -0.54], [0.1, 1.3, -0.25], [0.1, 1.2, -0.25]]
        for (a, b) in zip(path, path.dropFirst()) { rod(a, b, radius: 0.032, .amber) }
        for p in path.dropFirst() { ball(p, V3(repeating: 0.068), .amber) }
        rod([-0.14, 0.71, -0.26], [-0.14, 0.46, -0.26], radius: 0.045, .graphite)
        rod([-0.14, 0.46, -0.26], [-0.14, 0.46, -0.68], radius: 0.045, .graphite)
        let open = phase(t, 0.02, 0.42)
        for side: Float in [-1, 1] {
            hinged([side * 0.69, 0.46, 0.13], side * 2.25 * open, axisY) { d in
                d.box([-side * 0.34, 0, 0], [0.67, 0.8, 0.04], .blue, radius: 0.01)
                d.ball([-side * 0.59, 0.1, 0.04], V3(repeating: 0.055), .brass)
            }
        }
        for i in 0 ..< 3 {
            let cycle = (t * 4.4 + Float(i) / 3).truncatingRemainder(dividingBy: 1)
            ball([0.1, 1.15 - 0.37 * cycle * cycle, -0.25], [0.055, 0.075, 0.055], .water)
        }
    }

    mutating func snowVent(_ t: Float) {
        contact([0, -0.105, 0.25], width: 3.51, depth: 2.92)
        box([0, -0.05, 0.25], [2.9, 0.1, 2.3], .sage)
        for i in 0 ..< 9 { box([0, 0.11 + 0.22 * Float(i), -0.6], [2.7, 0.2, 0.3], .clay) }
        glassPane([-0.72, 1.42, -0.43], width: 0.62, height: 0.6)
        // The vent of the furnace is low on the wall.
        rod([0.55, 0.5, -0.5], [0.55, 0.5, -0.16], radius: 0.12, .aluminum)
        rod([0.55, 0.5, -0.162], [0.55, 0.5, -0.155], radius: 0.09, .ink)
        box([0.55, 0.5, -0.43], [0.38, 0.38, 0.04], .silver)
        let level = 0.08 + 0.66 * phase(t, 0.08, 0.86)
        box([0, level / 2, 0.47], [2.86, level, 1.82], .porcelain, radius: 0.03)
        for i in 0 ..< 5 {
            let x = -1.1 + 0.55 * Float(i)
            ball([x, level, 0.02 + 0.16 * Float(i % 3)], [0.66, 0.15, 0.6], .porcelain)
        }
        for i in 0 ..< 12 {
            let n = Float(i), fall = (t * 2 + n * 0.37).truncatingRemainder(dividingBy: 1)
            ball([-1.25 + 0.226 * n, 2.1 - (2.05 - level) * fall, 0.25 + 0.3 * Float((i * 5) % 4)], V3(repeating: 0.05), .bone)
        }
    }

    mutating func sealedRoom(_ t: Float) {
        floorSlab(width: 3, depth: 2.5)
        box([0, 0.95, -1.15], [2.8, 1.9, 0.08], .sand)
        box([-1.38, 0.95, 0], [0.08, 1.9, 2.3], .sand)
        // Door, vent and a small window in two walls of the inner room.
        box([0.62, 0.78, -1.09], [0.78, 1.5, 0.05], .wood)
        ball([0.9, 0.76, -1.03], V3(repeating: 0.07), .brass)
        box([0.62, 0.02, -1.08], [0.78, 0.03, 0.05], .ink)
        box([-0.52, 1.5, -1.09], [0.5, 0.34, 0.05], .aluminum)
        for i in 0 ..< 4 { box([-0.52, 1.39 + 0.075 * Float(i), -1.06], [0.42, 0.025, 0.02], .ink) }
        box([-1.32, 1.15, 0.15], [0.03, 0.56, 0.66], .sky)
        for s: Float in [-1, 1] {
            box([-1.32, 1.15 + s * 0.29, 0.15], [0.06, 0.05, 0.72], .porcelain)
            box([-1.32, 1.15, 0.15 + s * 0.34], [0.06, 0.6, 0.05], .porcelain)
        }
        func cover(_ d: inout SceneDrawing, _ start: Float, _ size: SIMD2<Float>, tape: SceneTint) {
            let sheet = phase(t, start, start + 0.16), band = phase(t, start + 0.15, start + 0.28)
            d.group(visible: sheet > 0.01) { s in
                s.box([0, 0, 0.6 * (1 - sheet)], [size.x, size.y, 0.014], .glass)
            }
            d.group(visible: band > 0.01) { s in
                for side: Float in [-1, 1] {
                    s.box([side * size.x / 2, 0, 0.014], [0.08, max(0.01, (size.y + 0.08) * band), 0.018], tape)
                    s.box([0, side * size.y / 2, 0.016], [max(0.01, (size.x + 0.08) * band), 0.08, 0.018], tape)
                }
            }
        }
        placed(turn(0, axisY), at: [0.62, 0.8, -1.0]) { cover(&$0, 0.02, [0.96, 1.5], tape: .amber) }
        placed(turn(0, axisY), at: [-0.52, 1.5, -1.02]) { cover(&$0, 0.32, [0.68, 0.5], tape: .amber) }
        placed(turn(.pi / 2, axisY), at: [-1.26, 1.15, 0.15]) { cover(&$0, 0.62, [0.94, 0.82], tape: .amber) }
    }

    /// The pram faces the reader with its left side. The same child seat is empty in both.
    private mutating func pram(_ p: V3) {
        box(p + [0, 0.72, 0], [1.0, 0.1, 0.54], .blue, radius: 0.04)
        for z: Float in [-0.25, 0.25] { box(p + [0, 0.86, z], [1.0, 0.3, 0.05], .blue, radius: 0.02) }
        for x: Float in [-0.48, 0.48] { box(p + [x, 0.86, 0], [0.05, 0.3, 0.5], .blue, radius: 0.02) }
        box(p + [0, 0.8, 0], [0.86, 0.07, 0.42], .bone, radius: 0.03)
        for z: Float in [-0.27, 0.27] {
            rod(p + [-0.38, 0.18, z], p + [0.34, 0.7, z], radius: 0.024, .aluminum)
            rod(p + [0.38, 0.18, z], p + [-0.34, 0.7, z], radius: 0.024, .aluminum)
            for x: Float in [-0.38, 0.38] {
                cylinder(p + [x, 0.18, z], radius: 0.18, height: 0.06, .rubber, rotation: turn(.pi / 2, axisX))
                cylinder(p + [x, 0.18, z], radius: 0.09, height: 0.07, .silver, rotation: turn(.pi / 2, axisX))
            }
            rod(p + [0.46, 0.92, z], p + [0.74, 1.14, z], radius: 0.022, .aluminum)
        }
        rod(p + [0.74, 1.14, -0.27], p + [0.74, 1.14, 0.27], radius: 0.03, .rubber)
    }

    mutating func pramCover(_ t: Float) {
        floorSlab(width: 3.7, depth: 1.7)
        for side: Float in [-1, 1] {
            let p = V3(side * 0.92 - 0.06, 0, 0), covered = side < 0
            pram(p)
            if covered {
                for x: Float in [-0.47, 0.47] { rod(p + [x, 1, 0], p + [x * 0.94, 1.36, 0], radius: 0.014, .aluminum) }
                box(p + [0, 1.37, 0], [1.02, 0.03, 0.62], .fabric, radius: 0.01)
                box(p + [0, 1.16, -0.31], [1.02, 0.44, 0.025], .fabric)
                for x: Float in [-0.51, 0.51] { box(p + [x, 1.16, 0], [0.025, 0.44, 0.62], .fabric) }
                // The near side is a short edge, so the reader can see the air below the cover.
                box(p + [0, 1.33, 0.31], [1.02, 0.1, 0.025], .fabric)
            }
            // Warm air stays below the cover. It leaves the open pram.
            for i in 0 ..< 10 {
                let n = Float(i), x = -0.36 + 0.18 * Float(i % 5), z: Float = i < 5 ? -0.1 : 0.1
                if covered {
                    let rise = phase(t, 0.04 * n, 0.3 + 0.06 * n)
                    ball(p + [x, 0.9 + rise * (i < 5 ? 0.37 : 0.22), z], V3(repeating: 0.07 + 0.04 * t), .amber)
                } else {
                    let rise = (t * 1.5 + n * 0.17).truncatingRemainder(dividingBy: 1)
                    ball(p + [x + 0.1 * rise, 0.9 + rise * 0.8, z], V3(repeating: 0.07 * (1 - 0.7 * rise)), .amber)
                }
            }
        }
    }

    mutating func clearPath(_ t: Float) {
        floorSlab(width: 4, depth: 2.7)
        box([0, 0.85, -1.27], [3.8, 1.7, 0.08], .sand)
        box([1.87, 0.85, -0.85], [0.08, 1.7, 0.78], .sand)
        box([1.87, 0.85, 1.0], [0.08, 1.7, 0.5], .sand)
        for z: Float in [-0.43, 0.72] { box([1.87, 0.76, z], [0.14, 1.52, 0.07], .wood) }
        box([1.87, 1.55, 0.15], [0.14, 0.07, 1.22], .wood)
        bedFrame([-1.35, 0, -0.35])
        // The path runs from the side of the bed to the door.
        box([0.44, 0.006, 0.15], [2.55, 0.01, 0.62], .gold)
        let rug = phase(t, 0.06, 0.44), cable = phase(t, 0.5, 0.88)
        let p = V3(0.1, 0.03, 0.15 + 0.85 * rug)
        box(p, [0.86, 0.035, 0.62], .clay, radius: 0.01)
        box(p + [0.47, 0.06 * (1 - rug), 0], [0.16, 0.03, 0.62], .clay, rotation: turn(0.7 * (1 - rug), axisZ))
        // A cable crosses the path between the socket and the lamp. Then it runs along the wall.
        let crossing: [V3] = [[0.3, 0.3, -1.2], [0.55, 0.03, -0.9], [1.02, 0.03, -0.3], [0.84, 0.03, 0.15], [1.1, 0.03, 0.55], [1.3, 0.03, 0.8]]
        let wall: [V3] = [[0.3, 0.3, -1.2], [0.42, 0.06, -1.2], [0.7, 0.06, -1.2], [0.95, 0.06, -1.2], [1.18, 0.06, -1.2], [1.3, 0.06, -1.03]]
        let line = zip(crossing, wall).map { $0 + ($1 - $0) * cable }
        for (a, b) in zip(line, line.dropFirst()) { rod(a, b, radius: 0.022, .ink) }
        box([0.3, 0.3, -1.22], [0.14, 0.14, 0.03], .porcelain, radius: 0.01)
        let lamp = line[5] - V3(0, line[5].y, 0)
        cylinder(lamp + [0, 0.02, 0], radius: 0.14, height: 0.04, .graphite)
        rod(lamp + [0, 0.04, 0], lamp + [0, 1.1, 0], radius: 0.022, .aluminum)
        cylinder(lamp + [0, 1.2, 0], radius: 0.17, height: 0.24, .gold)
    }

    mutating func emptyCot(_ t: Float) {
        floorSlab(width: 2.9, depth: 2.3)
        for x: Float in [-0.72, 0.72] {
            for z: Float in [-0.4, 0.4] { box([x, 0.52, z], [0.07, 1.04, 0.07], .wood, radius: 0.01) }
        }
        for z: Float in [-0.4, 0.4] {
            for y: Float in [0.34, 1] { box([0, y, z], [1.42, 0.06, 0.05], .wood) }
            for i in -6 ... 6 { rod([Float(i) * 0.1, 0.36, z], [Float(i) * 0.1, 0.98, z], radius: 0.014, .wood) }
        }
        for x: Float in [-0.72, 0.72] {
            for y: Float in [0.34, 1] { box([x, y, 0], [0.05, 0.06, 0.78], .wood) }
            for i in -3 ... 3 { rod([x, 0.36, Float(i) * 0.1], [x, 0.98, Float(i) * 0.1], radius: 0.014, .wood) }
        }
        box([0, 0.4, 0], [1.34, 0.12, 0.72], .porcelain, radius: 0.02)
        // Each soft object goes over the rail before it goes down beside the cot.
        func leave(_ from: V3, _ to: V3, _ start: Float) -> V3 {
            let lift = phase(t, start, start + 0.1), move = phase(t, start + 0.08, start + 0.17), lower = phase(t, start + 0.15, start + 0.24)
            let top: Float = 1.34
            return [from.x + (to.x - from.x) * move, from.y + (top - from.y) * lift + (to.y - top) * lower, from.z + (to.z - from.z) * move]
        }
        box(leave([-0.46, 0.52, 0], [-1.12, 0.07, 0.62], 0.02), [0.34, 0.12, 0.5], .sky, radius: 0.05)
        box(leave([0.24, 0.5, 0], [0.1, 0.06, 0.86], 0.24), [0.74, 0.08, 0.56], .teal, radius: 0.03)
        let toy = leave([0.4, 0.66, -0.1], [1.1, 0.13, 0.72], 0.46)
        ball(toy, [0.22, 0.24, 0.2], .clay)
        ball(toy + [0, 0.17, 0], V3(repeating: 0.17), .clay)
        for s: Float in [-1, 1] { ball(toy + [s * 0.07, 0.25, 0], V3(repeating: 0.07), .leather) }
        box(leave([0, 0.58, -0.33], [0, 0.13, -0.86], 0.7), [1.24, 0.24, 0.07], .gold, radius: 0.03)
    }
}
