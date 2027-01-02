import simd

/// Studies of food, water, small equipment and care. They have no distance or dose scale.
private let axisX = V3(1, 0, 0), axisY = V3(0, 1, 0), axisZ = V3(0, 0, 1)

private func turn(_ angle: Float, _ axis: V3) -> simd_quatf { simd_quatf(angle: angle, axis: axis) }

extension SceneDrawing {
    // MARK: Food and water

    mutating func canDamage(_ t: Float) {
        floorSlab(width: 4.1, depth: 1.5)
        // Each can starts with the damage behind it. Half a turn brings the damage to the reader.
        let angle = Float.pi * (1 + 1.08 * phase(t, 0.08, 0.92))
        for i in 0 ..< 4 {
            placed(turn(angle, axisY), at: [-1.5 + Float(i), 0, 0]) { d in
                let label: SceneTint = [.teal, .blue, .sage, .gold][i]
                for y: Float in [0.15, 0.73] { d.cylinder([0, y, 0], radius: 0.32, height: 0.3, .aluminum) }
                // A dent moves the metal inward on one side only.
                d.cylinder([0, 0.44, i == 1 ? -0.07 : 0], radius: i == 1 ? 0.2 : 0.317, height: 0.34, i == 1 ? .slate : label)
                for y: Float in [0.02, 0.86] { d.cylinder([0, y, 0], radius: 0.335, height: 0.04, .silver) }
                if i == 0 {
                    d.ball([0, 0.87, 0], [0.6, 0.3, 0.6], .aluminum)
                    d.ball([0, 0.44, 0.1], [0.56, 0.5, 0.56], label)
                }
                if i == 1 {
                    for k in 0 ..< 18 {
                        let a = 2 * Float.pi * Float(k) / 18, inward = 0.13 * pow(max(0, cos(a)), 3)
                        d.box([sin(a) * (0.31 - inward), 0.44, cos(a) * (0.31 - inward)], [0.112, 0.3, 0.02], label, rotation: turn(a, axisY))
                    }
                }
                if i == 2 {
                    for (x, y) in [(Float(-0.1), Float(0.7)), (0.06, 0.62), (0.15, 0.75), (-0.02, 0.8), (0.1, 0.16), (-0.12, 0.2)] {
                        d.ball([x, y, 0.3 - x * x], [0.17, 0.11, 0.05], .leather)
                    }
                }
                if i == 3 {
                    d.box([0, 0.3, 0.317], [0.025, 0.22, 0.02], .ink)
                    d.box([0, 0.13, 0.33], [0.06, 0.24, 0.02], .amber, radius: 0.009)
                    d.cylinder([0, 0.008, 0.4], radius: 0.17, height: 0.014, .amber)
                }
            }
        }
    }

    mutating func probeCenter(_ t: Float) {
        contact([0, -0.005, 0], width: 4.72, depth: 1.65)
        box([0, 0.03, 0], [3.9, 0.06, 1.3], .wood, radius: 0.03)
        let face = SceneProfile([[0, 0], [0, 1], [1, 1], [1, 0]])
        for side: Float in [-1, 1] {
            let c = V3(side * 0.96, 0.5, 0)
            // The cut face is toward the reader. The bone is near the narrow end.
            turned(c, [1.5, 0.5, 0.88], face, .leather, rotation: turn(.pi / 2, axisX))
            turned(c + [0, 0, 0.255], [1.42, 0.02, 0.8], face, .clay, rotation: turn(.pi / 2, axisX))
            let bone = c + [-0.4, 0.02, 0.27]
            cylinder(bone, radius: 0.13, height: 0.05, .bone, rotation: turn(.pi / 2, axisX))
            cylinder(bone + [0, 0, 0.028], radius: 0.06, height: 0.01, .sand, rotation: turn(.pi / 2, axisX))
            // Left: the tip touches the bone. Right: the tip is in the thickest part.
            let tip = side < 0 ? bone + [0.09, 0.1, 0.04] : c + [0.12, 0, 0.29]
            let direction = simd_normalize(V3(0.3, 1, 0)), out = direction * 0.72 * (1 - phase(t, 0.1, 0.62))
            rod(tip + out, tip + out + direction * 0.92, radius: 0.022, .silver)
            ball(tip + out, V3(repeating: 0.085), side < 0 ? .amber : .teal)
            let dial = tip + out + direction * 0.98
            cylinder(dial, radius: 0.17, height: 0.07, .porcelain, rotation: turn(.pi / 2, axisX))
            box(dial + [0, 0, 0.04], [0.025, 0.2, 0.01], .ink, rotation: turn(side < 0 ? 0.6 : -0.3, axisZ))
        }
    }

    private mutating func rawTray(_ p: V3) {
        box(p + [0, 0.02, 0], [0.56, 0.04, 0.4], .porcelain, radius: 0.015)
        ball(p + [-0.1, 0.1, 0], [0.3, 0.16, 0.28], .clay)
        ball(p + [0.13, 0.09, 0.02], [0.25, 0.14, 0.24], .clay)
        box(p + [0, 0.1, 0], [0.57, 0.17, 0.41], .glass, radius: 0.05)
    }

    private mutating func readyFood(_ p: V3) {
        turned(p + [-0.13, 0.08, 0], [0.34, 0.16, 0.34], SceneProfile([[0, 0.5], [1, 1]]), .sky)
        for (x, z) in [(Float(-0.19), Float(0.04)), (-0.07, 0.03), (-0.13, -0.06)] { ball(p + [x, 0.17, z], [0.14, 0.1, 0.14], .sage) }
        box(p + [0.19, 0.06, 0], [0.2, 0.12, 0.28], .sand, radius: 0.04)
    }

    mutating func rawBelow(_ t: Float) {
        floorSlab(width: 2.9, depth: 1.5)
        for side: Float in [-1, 1] {
            let x = side * 0.68
            box([x, 0.95, -0.33], [1.06, 1.9, 0.06], .porcelain)
            for e: Float in [-1, 1] { box([x + e * 0.5, 0.95, 0], [0.06, 1.9, 0.66], .porcelain) }
            for y: Float in [0.04, 1.87] { box([x, y, 0], [1.06, 0.08, 0.66], .porcelain) }
            for y: Float in [0.55, 1.08, 1.5] { box([x, y, 0], [0.94, 0.025, 0.58], .glass) }
            let raw: Float = side < 0 ? 1.095 : 0.085, ready: Float = side < 0 ? 0.565 : 1.095
            rawTray([x, raw, 0.02])
            readyFood([x, ready, 0.02])
            // The eggs stay in their own carton.
            box([x, 1.55, 0], [0.52, 0.08, 0.26], .still, radius: 0.02)
            for i in 0 ..< 4 { ball([x - 0.18 + 0.12 * Float(i), 1.61, 0], [0.1, 0.13, 0.1], .bone) }
            // A drop from the raw food
            for i in 0 ..< 3 {
                let fall = phase(t, 0.15 + 0.24 * Float(i), 0.38 + 0.24 * Float(i))
                let end: Float = side < 0 ? ready + 0.2 : 0.09
                group(visible: fall > 0.01) { d in
                    d.ball([x - 0.13 + 0.07 * Float(i - 1), raw + (end - raw) * fall, side < 0 ? 0.16 : 0.27], [0.05, 0.065, 0.05], .amber)
                }
            }
        }
    }

    mutating func shallowBoxes(_ t: Float) {
        floorSlab(width: 3.9, depth: 1.7)
        let pot = V3(-1.2, 0, 0)
        let wall = SceneProfile([[0, 0.98], [1, 1], [1, 0.94], [0.04, 0.92]], hollow: true)
        turned(pot + [0, 0.45, 0], [1.02, 0.9, 1.02], wall, .glass)
        cylinder(pot + [0, 0.02, 0], radius: 0.49, height: 0.04, .aluminum)
        for s: Float in [-1, 1] { box(pot + [s * 0.57, 0.72, 0], [0.14, 0.05, 0.24], .graphite, radius: 0.02) }
        let left = 0.72 - 0.68 * phase(t, 0.06, 0.86)
        cylinder(pot + [0, 0.045 + left / 2, 0], radius: 0.455, height: left, .gold)
        for i in 0 ..< 3 {
            let n = Float(i), c = V3(-0.02 + 0.77 * n, 0, 0)
            box(c + [0, 0.02, 0], [0.68, 0.03, 0.94], .glass, radius: 0.01)
            for s: Float in [-1, 1] {
                box(c + [s * 0.33, 0.12, 0], [0.025, 0.22, 0.94], .glass)
                box(c + [0, 0.12, s * 0.46], [0.68, 0.22, 0.025], .glass)
            }
            let start = 0.1 + 0.26 * n, fill = phase(t, start + 0.1, start + 0.24)
            // A thinner layer gets a smaller corner radius, and then each frame needs a new mesh.
            let layer = max(0.01, 0.12 * fill)
            group(visible: fill > 0.01) { d in
                d.box(c + [0, 0.036 + layer / 2, 0], [0.63, layer, 0.88], .gold, radius: 0.004)
            }
            for k in 0 ..< 3 {
                let move = phase(t, start + 0.02 * Float(k), start + 0.14 + 0.03 * Float(k))
                let from = pot + [0, 0.66 - 0.2 * n, 0.1 * Float(k - 1)], to = c + [0, 0.12, 0.22 * Float(k - 1)]
                group(visible: move > 0.01 && move < 0.99) { d in
                    d.ball(from + (to - from) * move + V3(0, 1.0 + 0.2 * n, 0) * (4 * move * (1 - move)), [0.22, 0.16, 0.2], .gold)
                }
            }
        }
    }

    mutating func cupLevel(_ t: Float) {
        floorSlab(width: 2, depth: 1.5)
        // The cup is clear, so the reader can compare the milk with the space above it.
        let cup = SceneProfile([[0, 0.8], [1, 1], [1, 0.95], [0.03, 0.76]], hollow: true)
        turned([0, 0.5, 0], [0.84, 1, 0.84], cup, .glass)
        cylinder([0, 0.015, 0], radius: 0.33, height: 0.03, .glass)
        let level = 0.02 + (2.0 / 3 - 0.02) * phase(t, 0.14, 0.8), width = 0.94 * (0.64 + 0.155 * level)
        turned([0, 0.03 + level / 2, 0], [width, level, width], SceneProfile([[0, 0.86], [1, 1]]), .bone)
        // The ring is at two thirds of the height.
        turned([0, 0.69, 0], [0.82, 0.03, 0.82], SceneProfile([[0, 1], [1, 1], [1, 0.95], [0, 0.95]], hollow: true), .amber)
        let pour = phase(t, 0.02, 0.13) * (1 - phase(t, 0.8, 0.92))
        let lip = V3(-0.1 - 0.36 * (1 - pour), 1.3, 0)
        group(visible: pour > 0.9) { d in d.rod(lip + [0.06, 0.2, 0], [-0.04, 0.04 + level, 0], radius: 0.025, .bone) }
        placed(turn(-0.5 - 1.28 * pour, axisZ), at: lip + [0, 0.05, 0]) { d in
            d.turned([-0.16, -0.36, 0], [0.34, 0.72, 0.34], SceneProfile([[0, 0.96], [0.68, 1], [0.84, 0.6], [1, 0.58]]), .sky)
        }
    }

    private mutating func milkBottle(_ p: V3) {
        turned(p + [0, 0.17, 0], [0.24, 0.34, 0.24], SceneProfile([[0, 0.95], [0.7, 1], [0.9, 0.7], [1, 0.7]]), .bone)
        cylinder(p + [0, 0.36, 0], radius: 0.095, height: 0.07, .blue)
    }

    mutating func coolerPacks(_ t: Float) {
        floorSlab(width: 2.5, depth: 1.8)
        // The side toward the reader is open. The other walls are thick.
        box([0, 0.06, 0], [1.6, 0.12, 0.96], .teal, radius: 0.03)
        box([0, 0.45, -0.43], [1.6, 0.78, 0.1], .teal, radius: 0.03)
        for s: Float in [-1, 1] { box([s * 0.75, 0.45, 0], [0.1, 0.78, 0.96], .teal, radius: 0.03) }
        box([0, 0.45, 0.47], [1.4, 0.66, 0.02], .glass)
        for s: Float in [-1, 1] { box([s * 0.62, 0.38, 0], [0.12, 0.48, 0.7], .blue, radius: 0.03) }
        box([0, 0.38, -0.32], [1.08, 0.48, 0.1], .blue, radius: 0.03)
        box([0, 0.17, 0.03], [1.08, 0.08, 0.56], .blue, radius: 0.03)
        for i in 0 ..< 3 {
            let n = Float(i), lower = phase(t, 0.04 + 0.13 * n, 0.24 + 0.13 * n)
            milkBottle([-0.32 + 0.32 * n, 0.22 + 0.95 * (1 - lower), 0.04])
        }
        box([-1.25 * (1 - phase(t, 0.5, 0.6)), 0.68 + 0.5 * (1 - phase(t, 0.58, 0.68)), 0.02], [1.14, 0.08, 0.66], .blue, radius: 0.03)
        // The lid turns about the edge at the back.
        placed(turn(-1.75 * (1 - phase(t, 0.72, 0.94)), axisX), at: [0, 0.84, -0.46]) { d in
            d.box([0, 0.06, 0.48], [1.64, 0.12, 1], .porcelain, radius: 0.03)
            d.box([0, 0.02, 0.98], [0.24, 0.14, 0.05], .graphite, radius: 0.01)
        }
    }

    mutating func wetInside(_ t: Float) {
        floorSlab(width: 2.3, depth: 1.8)
        let p = phase(t, 0.06, 0.94), angle = 2 * Float.pi * p
        placed(turn(angle, axisZ), at: [0, 0.98, 0]) { d in
            d.turned(.zero, [0.96, 1.24, 0.96], SceneProfile([[0, 0.96], [0.72, 1], [0.88, 0.5], [1, 0.48]]), .glass)
            d.cylinder([0, 0.66, 0], radius: 0.25, height: 0.12, .blue)
            // A film shows each inside part that the solution has reached.
            d.group(visible: p >= 0) { $0.cylinder([0, -0.59, 0], radius: 0.44, height: 0.02, .water) }
            for i in 0 ..< 10 {
                let a = 2 * Float.pi * Float(i) / 10, x = sin(a)
                // The right side is low first. The top is low at half a turn. The left side is low last.
                for (row, y) in [Float(-0.37), 0.06].enumerated() {
                    let wet: Float = x > 0.2 ? 0.14 + 0.13 * Float(row) : x < -0.2 ? 0.8 - 0.13 * Float(row) : 0.1 + 0.36 * Float(row)
                    d.group(visible: p >= wet) { $0.box([x * 0.455, y, cos(a) * 0.455], [0.27, 0.41, 0.012], .water, rotation: turn(a, axisY)) }
                }
                d.group(visible: p >= (x > 0.2 ? 0.38 : x < -0.2 ? 0.58 : 0.48)) {
                    $0.box([x * 0.335, 0.385, cos(a) * 0.335], [0.2, 0.29, 0.012], .water, rotation: turn(a, axisY) * turn(-0.9, axisX))
                }
            }
            d.group(visible: p >= 0.5) { $0.cylinder([0, 0.595, 0], radius: 0.2, height: 0.015, .water) }
        }
        // The solution stays at the lowest inside place.
        let local = V3(sin(angle) * 0.2, 0, 0), low = V3(0, -0.4 + 0.22 * abs(sin(angle)) + 0.06 * (1 - cos(angle)) / 2, 0)
        for (i, offset) in [V3(0, 0, 0), [-0.14, 0.03, 0.05], [0.14, 0.03, -0.04], [0, 0.02, 0.15], [0, 0.02, -0.15]].enumerated() {
            let narrow = 1 - 0.55 * (1 - cos(angle)) / 2
            ball([0, 0.98, 0] + low + offset * narrow + local * 0.2, V3(i == 0 ? 0.34 : 0.26, 0.24, i == 0 ? 0.34 : 0.26) * (0.5 + 0.5 * narrow), .teal)
        }
    }

    // MARK: Transport and communication

    mutating func beltedCarrier(_ t: Float) {
        contact([0, -0.125, 0.1], width: 3.99, depth: 2.67)
        box([0, -0.06, 0.1], [3.3, 0.12, 2.1], .still, radius: 0.04)
        let brake = phase(t, 0.3, 0.62)
        for side: Float in [-1, 1] {
            let x = side * 0.8, held = side > 0
            box([x, 0.3, -0.25], [1.2, 0.3, 1], .slate, radius: 0.1)
            box([x, 0.86, -0.78], [1.2, 1, 0.24], .slate, radius: 0.1, rotation: turn(-0.14, axisX))
            box([x, 0.1, -0.25], [1.0, 0.2, 0.8], .graphite)
            // The free carrier slides off the seat and drops. The belt holds the other carrier.
            let slide = held ? 0 : brake, drop = held ? 0 : phase(t, 0.48, 0.68)
            placed(turn(0.42 * drop, axisX), at: [x, 0.73 - 0.3 * drop, -0.28 + 0.72 * slide]) { d in
                d.box(.zero, [0.74, 0.52, 0.66], .sand, radius: 0.08)
                d.box([0, 0, 0.325], [0.5, 0.36, 0.03], .ink, radius: 0.012)
                for i in 0 ..< 5 { d.rod([-0.2 + 0.1 * Float(i), -0.17, 0.35], [-0.2 + 0.1 * Float(i), 0.17, 0.35], radius: 0.012, .aluminum) }
                d.box([0, 0.3, 0], [0.34, 0.05, 0.08], .graphite, radius: 0.02)
            }
            group(visible: held) { d in
                // The lap part goes round the front. The shoulder part goes to the top of the seat.
                d.box([x, 0.63, 0.085], [0.84, 0.08, 0.02], .amber)
                for e: Float in [-1, 1] { d.rod([x + e * 0.41, 0.63, 0.08], [x + e * 0.5, 0.44, -0.6], radius: 0.032, .amber) }
                d.box([x + 0.5, 0.47, -0.5], [0.12, 0.17, 0.08], .graphite, radius: 0.02)
                d.box([x + 0.5, 0.53, -0.455], [0.06, 0.05, 0.02], .clay)
                d.rod([x + 0.4, 0.66, 0.09], [x - 0.05, 1.03, 0.05], radius: 0.032, .amber)
                d.rod([x - 0.05, 1.03, 0.05], [x - 0.42, 1.36, -0.72], radius: 0.032, .amber)
            }
        }
    }

    private mutating func meshRadio(_ p: V3) {
        box(p, [0.14, 0.24, 0.08], .amber, radius: 0.02)
        rod(p + [0.04, 0.12, 0], p + [0.04, 0.34, 0], radius: 0.014, .ink)
    }

    private mutating func twoFloors(_ p: V3, _ roof: SceneTint) {
        box(p + [0, 0.65, 0], [0.9, 1.3, 0.8], .porcelain)
        for side: Float in [-1, 1] { box(p + [side * 0.25, 1.47, 0], [0.64, 0.06, 0.92], roof, rotation: turn(-side * 0.6, axisZ)) }
        box(p + [0, 0.65, 0.41], [0.92, 0.04, 0.02], .still)
        for x: Float in [-0.22, 0.22] {
            for y: Float in [0.36, 0.98] {
                box(p + [x, y, 0.405], [0.26, 0.34, 0.02], .sky)
                box(p + [x, y - 0.19, 0.44], [0.32, 0.03, 0.1], .wood)
            }
        }
    }

    mutating func upperWindow(_ t: Float) {
        contact([0, -0.125, 0], width: 5.57, depth: 3.05)
        box([0, -0.06, 0], [4.6, 0.12, 2.4], .sage, radius: 0.03)
        twoFloors([-1.6, 0, -0.2], .blue)
        twoFloors([1.7, 0, -0.2], .clay)
        // A hill and a wall are between the two addresses.
        turned([0.35, 0.37, -0.25], [1.5, 0.74, 1.5], SceneProfile([[0, 1], [0.35, 0.94], [0.7, 0.71], [0.9, 0.44], [1, 0]]), .teal)
        for i in 0 ..< 3 { box([-0.62, 0.11 + 0.22 * Float(i), -0.1], [0.14, 0.2, 1.3], .clay, radius: 0.01) }
        for z: Float in [-0.5, 0.05] {
            rod([0.35 + z * 0.4, 0.66, z], [0.35 + z * 0.4, 0.9, z], radius: 0.025, .wood)
            turned([0.35 + z * 0.4, 1.06, z], [0.3, 0.46, 0.3], SceneProfile([[0, 1], [1, 0.05]]), .sage)
        }
        // One radio goes from the lower window to the upper window.
        let lift = phase(t, 0.15, 0.75)
        meshRadio([-1.38, 0.31 + 0.62 * lift, 0.27 + 0.3 * 4 * lift * (1 - lift)])
        meshRadio([1.48, 0.31, 0.27])
    }

    mutating func openSky(_ t: Float) {
        contact([0, -0.125, 0], width: 6.05, depth: 2.54)
        box([0, -0.06, 0], [5, 0.12, 2], .sage, radius: 0.03)
        // Left: a building, trees and a slope are round the device. Right: the sky is open to the horizon.
        let left = V3(-1.35, 0.5, 0.1), right = V3(1.3, 0.5, 0.1)
        box([-2.2, 0.6, -0.1], [0.42, 1.2, 0.9], .still)
        for y: Float in [0.35, 0.8] { for z: Float in [-0.3, 0.1] { box([-1.985, y, z], [0.02, 0.24, 0.22], .sky) } }
        for (x, z) in [(Float(-1.72), Float(-0.5)), (-1.3, -0.6), (-0.95, -0.45)] {
            rod([x, 0, z], [x, 0.75, z], radius: 0.05, .wood)
            turned([x, 1.25, z + 0.18], [0.72, 1.1, 0.9], SceneProfile([[0, 0.7], [0.25, 1], [0.7, 0.6], [1, 0.06]]), .teal)
        }
        turned([-0.22, 0.48, -0.1], [1.15, 0.96, 1.6], SceneProfile([[0, 1], [0.35, 0.94], [0.7, 0.71], [0.9, 0.44], [1, 0]]), .leather)
        for p in [left, right] {
            turned([p.x, 0.17, p.z], [0.2, 0.34, 0.2], SceneProfile([[0, 1], [0.8, 0.55], [1, 0.3]]), .gold)
            ball([p.x, 0.41, p.z], V3(repeating: 0.16), .bone)
            box(p + [0, 0.05, 0.06], [0.09, 0.15, 0.03], .ink, radius: 0.01)
        }
        // Each line goes from the device to the sky. It stops at the object that blocks the sky.
        let reach: [Float] = [0.58, 0.66, 0.5, 0.42, 0.42, 0.45, 0.52, 0.56, 0.58]
        for i in 0 ..< 9 {
            let a = Float.pi * (0.03 + 0.94 * Float(i) / 8), d = V3(-cos(a), sin(a), 0)
            let show = phase(t, 0.06 + 0.08 * Float(i), 0.2 + 0.08 * Float(i))
            group(visible: show > 0.01) { s in
                let end = left + d * reach[i] * show
                s.rod(left + [0, 0.08, 0.06], end + [0, 0.08, 0.06], radius: 0.014, .amber)
                s.ball(end + [0, 0.08, 0.06], V3(repeating: 0.075), .amber)
                s.rod(right + [0, 0.08, 0.06], right + d * (1.12 * show) + [0, 0.08, 0.06], radius: 0.014, .blue)
            }
        }
    }

    // MARK: Care

    mutating func toothCrown(_ t: Float) {
        contact([-0.1, -0.005, 0.04], width: 0.95, depth: 0.85)
        // The crown is up and the root points down. Two pads hold only the two sides of the crown.
        let c = V3(-0.1, 0.78, 0)
        turned(c + [0, 0.03, 0.005], [0.22, 0.24, 0.185], SceneProfile([[0, 0.72], [0.25, 0.94], [0.6, 1], [0.88, 0.86], [1, 0.5]]), .porcelain)
        for x: Float in [-0.05, 0.05] { ball(c + [x, 0.14, 0.005], [0.1, 0.05, 0.12], .porcelain) }
        turned(c + [0, -0.22, 0.005], [0.16, 0.27, 0.14], SceneProfile([[0, 0.14], [0.15, 0.38], [0.6, 0.78], [1, 1]]), .sand)
        pinch(at: c, yaw: 0, opening: 0.35)
        // Drops take the dirt away without a cloth or brush.
        for i in 0 ..< 5 {
            let n = Float(i), a = 1.1 * n - 2.2, go = phase(t, 0.34 + 0.09 * n, 0.52 + 0.09 * n)
            let start = c + V3(sin(a) * 0.055, -0.15 - 0.03 * n, 0.065 * max(0.4, cos(a)))
            ball([start.x + sin(a) * 0.08 * go, start.y + (0.07 - start.y) * go * go, start.z + 0.09 * go], [0.03, 0.024, 0.026], .leather)
        }
        for i in 0 ..< 6 {
            let n = Float(i), fall = (t * 5 + n / 6).truncatingRemainder(dividingBy: 1)
            group(visible: t > 0.26 && t < 0.92) { d in
                d.ball([c.x - 0.09 + 0.02 * Float(i % 3), 1.4 - 1.32 * fall, 0.1], [0.032, 0.046, 0.032], .sky)
            }
        }
        turned([c.x, 0.05, 0.04], [0.9, 0.1, 0.8], SceneProfile([[0, 0.7], [1, 1], [1, 0.94], [0.2, 0.68]], hollow: true), .silver)
        cylinder([c.x, 0.015, 0.04], radius: 0.28, height: 0.02, .silver)
    }

    mutating func sealedPart(_ t: Float) {
        floorSlab(width: 2.2, depth: 1.7)
        // The bag is clear. Ice and water are round the closed container.
        for s: Float in [-1, 1] {
            box([s * 0.72, 0.58, 0], [0.02, 1.1, 0.86], .glass)
            box([0, 0.58, s * 0.43], [1.44, 1.1, 0.02], .glass)
        }
        box([0, 0.03, 0], [1.44, 0.03, 0.86], .glass)
        box([0, 0.22, 0], [1.4, 0.34, 0.82], .water, radius: 0.02)
        for i in 0 ..< 14 {
            let side: Float = i % 2 == 0 ? -1 : 1, n = Float(i / 2)
            box([side * (0.56 + 0.05 * Float(i % 3 - 1)), 0.13 + 0.085 * n, -0.3 + 0.2 * Float((i * 3) % 4)], V3(repeating: 0.17), .porcelain, radius: 0.03,
                rotation: turn(0.7 * n, axisY) * turn(0.4 * n, axisX))
        }
        let lower = phase(t, 0.1, 0.6), y = 0.39 + 1.05 * (1 - lower)
        // The wrapped part is inside the container. Its wall is between the part and the ice.
        box([0, y - 0.02, 0], [0.5, 0.24, 0.3], .bone, radius: 0.1)
        for i in 0 ..< 3 { box([-0.14 + 0.14 * Float(i), y - 0.02, 0], [0.035, 0.25, 0.31], .sand, radius: 0.012) }
        box([0, y, 0], [0.74, 0.44, 0.5], .glass, radius: 0.05)
        box([0, y + 0.24, 0], [0.8, 0.07, 0.56], .blue, radius: 0.025)
        box([0, y + 0.28, 0], [0.44, 0.012, 0.32], .porcelain)
        for z: Float in [-0.07, 0.05] { box([0, y + 0.289, z], [0.32, 0.008, 0.03], .ink) }
        let close = phase(t, 0.68, 0.94)
        for s: Float in [-1, 1] {
            box([0, 1.13 + 0.14 * close, s * (0.43 - 0.2 * close)], [1.44, 0.06 + 0.42 * close, 0.02], .glass, rotation: turn(-s * 0.95 * close, axisX))
        }
        box([0, 1.16 + 0.27 * close, 0.43 * (1 - close)], [1.46, 0.05, 0.05], .amber, radius: 0.01)
    }

    mutating func coldCloth(_ t: Float) {
        floorSlab(width: 2.6, depth: 1.7)
        box([0, 0.14, 0], [2.3, 0.28, 1.1], .mat, radius: 0.1)
        // The lower leg lies along X. The foot is on the right.
        rod([-1.05, 0.55, 0], [0.42, 0.5, 0], radius: 0.24, .skin)
        ball([0.5, 0.5, 0], [0.62, 0.58, 0.6], .skin)
        ball([0.62, 0.78, 0], [0.42, 0.92, 0.4], .skin)
        ball([0.66, 1.16, 0], [0.34, 0.3, 0.44], .skin)
        // The cloth goes on first and extends past each edge of the cold pack.
        let cloth = 0.55 * (1 - phase(t, 0.06, 0.36)), pack = 0.5 * (1 - phase(t, 0.42, 0.74))
        let c = V3(0.1, 0.52, 0)
        for i in 0 ..< 9 {
            let a = -1.3 + 2.6 * Float(i) / 8, n = V3(0, cos(a), sin(a))
            box(c + n * 0.325 + [0, cloth, 0], [0.86, 0.035, 0.125], .porcelain, radius: 0.01, rotation: turn(a, axisX))
        }
        for i in 0 ..< 5 {
            let a = -0.78 + 1.56 * Float(i) / 4, n = V3(0, cos(a), sin(a))
            box(c + n * 0.405 + [0, cloth + pack, 0], [0.58, 0.115, 0.2], .blue, radius: 0.045, rotation: turn(a, axisX))
        }
    }

    mutating func dogTowels(_ t: Float) {
        floorSlab(width: 2.1, depth: 1.5)
        contact([-0.22, 0.005, -0.05], width: 1.05, depth: 0.5)
        // The dog lies on its side. The belly and the inner side of each leg face the reader.
        placed(turn(-.pi / 2, axisX), at: [-0.25, 0.18, 0.42]) { d in
            _ = d.dog(at: [0, 0, 0], gait: FootTravel(0, distance: 0), stands: false)
            let neck = V3(0.32, 0.66, 0), tilt = turn(-0.53, axisZ)
            // The towel goes round the neck and leaves the nose free.
            for i in 0 ..< 14 {
                let a = 2 * Float.pi * Float(i) / 14, n = V3(sin(a), 0, cos(a))
                d.group(visible: phase(t, 0.04, 0.28) * 14 > Float(i) + 0.5) { d in
                    d.box(neck + tilt.act(n * 0.185), [0.1, 0.17, 0.03], .sky, radius: 0.012, rotation: tilt * turn(a, axisY))
                }
            }
            // Each soft towel follows the body between the two legs.
            for (x, start) in [(Float(0.17), Float(0.34)), (-0.17, 0.62)] {
                let away = 0.6 * (1 - phase(t, start, start + 0.22))
                for i in 0 ..< 11 {
                    let a = (Float(i) - 5) * 0.27, fold = 0.008 * Float(i % 2)
                    let n = simd_normalize(V3(0, -cos(a) / 0.174, sin(a) / 0.152))
                    d.box([x, 0.474 - cos(a) * 0.174 - away, sin(a) * 0.152] + n * (0.012 + fold), [0.22, 0.03, 0.056], .sky, radius: 0.012,
                          rotation: turn(atan2(-n.z, -n.y), axisX))
                }
            }
        }
        // A fan is an option in the step.
        let fan = V3(0.8, 0.36, -0.1)
        cylinder([fan.x, 0.02, fan.z], radius: 0.2, height: 0.04, .graphite)
        rod([fan.x, 0.04, fan.z], fan, radius: 0.025, .aluminum)
        placed(turn(-1.2, axisY), at: fan) { d in
            d.cylinder([0, 0, 0.05], radius: 0.06, height: 0.1, .graphite, rotation: turn(.pi / 2, axisX))
            for i in 0 ..< 4 {
                let a = Float(i) * .pi / 2 + t * 31, n = V3(cos(a), sin(a), 0)
                d.box(n * 0.15 + [0, 0, 0.08], [0.24, 0.12, 0.015], .teal, radius: 0.006, rotation: turn(a, axisZ) * turn(0.4, axisX))
            }
        }
    }
}
