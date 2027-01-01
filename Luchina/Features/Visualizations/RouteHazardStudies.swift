import simd

/// Studies of roads, water and terrain. They have no distance scale.
private let axisX = V3(1, 0, 0), axisY = V3(0, 1, 0), axisZ = V3(0, 0, 1)

private func turn(_ angle: Float, _ axis: V3) -> simd_quatf { simd_quatf(angle: angle, axis: axis) }

/// Find a position on a line with several parts. Each part takes time in proportion to its length.
private func along(_ path: [V3], _ value: Float) -> (place: V3, yaw: Float) {
    let lengths = zip(path, path.dropFirst()).map { simd_distance($0, $1) }
    var rest = max(0, min(1, value)) * lengths.reduce(0, +)
    for (i, length) in lengths.enumerated() {
        if rest <= length || i == lengths.count - 1 {
            let d = path[i + 1] - path[i]
            return (path[i] + d * min(1, rest / length), atan2(-d.z, d.x))
        }
        rest -= length
    }
    return (path[0], 0)
}

extension SceneDrawing {
    /// A car without people. Its front faces positive X before the turn.
    private mutating func plainCar(_ p: V3, yaw: Float = 0, scale s: Float = 1, _ tint: SceneTint) {
        placed(turn(yaw, axisY), at: p) { d in
            d.box([0, 0.33 * s, 0], V3(1.7, 0.34, 0.8) * s, tint, radius: 0.09 * s)
            d.box([-0.1, 0.63 * s, 0], V3(0.98, 0.34, 0.7) * s, .ink, radius: 0.09 * s)
            d.box([-0.1, 0.81 * s, 0], V3(0.84, 0.05, 0.66) * s, tint, radius: 0.02 * s)
            for side: Float in [-1, 1] {
                for end: Float in [-1, 1] {
                    let hub = V3(0.53 * end, 0.17, 0.37 * side) * s
                    d.cylinder(hub, radius: 0.17 * s, height: 0.13 * s, .rubber, rotation: turn(.pi / 2, axisX))
                    d.cylinder(hub + V3(0, 0, 0.065 * side * s), radius: 0.08 * s, height: 0.015 * s, .silver, rotation: turn(.pi / 2, axisX))
                }
                d.box(V3(0.84, 0.38, 0.27 * side) * s, V3(0.04, 0.09, 0.16) * s, .gold, radius: 0.015 * s)
                d.box(V3(-0.84, 0.4, 0.29 * side) * s, V3(0.04, 0.1, 0.13) * s, .clay, radius: 0.015 * s)
            }
        }
    }

    private mutating func pawn(_ p: V3, _ tint: SceneTint, scale s: Float = 1) {
        turned(p + [0, 0.2 * s, 0], V3(0.22, 0.4, 0.22) * s, SceneProfile([[0, 1], [0.2, 0.9], [0.8, 0.55], [1, 0.3]]), tint)
        ball(p + [0, 0.46 * s, 0], V3(repeating: 0.18 * s), .bone)
        contact(p + [0, 0.006, 0], width: 0.34 * s, depth: 0.34 * s)
    }

    private mutating func smallHouse(_ p: V3, _ roof: SceneTint) {
        box(p + [0, 0.17, 0], [0.5, 0.34, 0.42], .porcelain)
        for side: Float in [-1, 1] {
            box(p + [side * 0.14, 0.41, 0], [0.37, 0.05, 0.5], roof, rotation: turn(-side * 0.6, axisZ))
        }
        box(p + [0, 0.11, 0.215], [0.11, 0.22, 0.02], .wood)
    }

    private mutating func roadBarrier(_ p: V3, width: Float) {
        for x in [-width / 2 + 0.12, width / 2 - 0.12] {
            box(p + [x, 0.24, 0], [0.07, 0.48, 0.07], .graphite)
            box(p + [x, 0.03, 0], [0.1, 0.06, 0.4], .graphite)
        }
        box(p + [0, 0.42, 0.05], [width, 0.17, 0.05], .porcelain)
        let count = Int(width / 0.3)
        for i in 0 ..< count {
            box(p + [(Float(i) - Float(count - 1) / 2) * 0.3, 0.42, 0.08], [0.14, 0.17, 0.015], .amber)
        }
    }

    mutating func snowTailpipe(_ t: Float) {
        contact([0, -0.105, 0], width: 4.84, depth: 3.68)
        box([0, -0.05, 0], [4, 0.1, 2.9], .still, radius: 0.04)
        // The backs of the two cars face the reader.
        for side: Float in [-1, 1] {
            let x = side * 0.95
            plainCar([x, 0, -0.35], yaw: .pi / 2, scale: 1.1, .blue)
            rod([x + 0.24, 0.17, 0.3], [x + 0.24, 0.17, 0.74], radius: 0.065, .aluminum)
            rod([x + 0.24, 0.17, 0.742], [x + 0.24, 0.17, 0.748], radius: 0.047, .ink)
            for end: Float in [-1, 1] {
                box([x + end * 0.66, 0.07, -0.35], [0.3, 0.16, 1.9], .porcelain, radius: 0.075)
            }
            box([x, 0.09, -1.28], [1.5, 0.2, 0.26], .porcelain, radius: 0.09)
            box([x - 0.33, 0.07, 0.8], [0.66, 0.17, 0.62], .porcelain, radius: 0.08)
            ball([x - 0.36, 0.14, 0.78], [0.56, 0.16, 0.5], .porcelain)
        }
        // Snow stays on the left pipe. On the right, each part of the snow goes to the side.
        for side: Float in [-1, 1] {
            for i in 0 ..< 6 {
                let n = Float(i), row = Float(i / 2), start = V3(side * 0.95 + 0.16 + 0.2 * Float(i % 2), 0.07 + 0.1 * row, 0.82 - 0.03 * row)
                let move = side > 0 ? phase(t, 0.06 + 0.13 * (5 - n), 0.24 + 0.13 * (5 - n)) : 0
                let end = V3(1.72 + 0.05 * Float(i % 2), 0.06 + 0.07 * (5 - n) * 0.8, 0.95 - 0.04 * n)
                let lift = V3(0, 0.3, 0.14) * (4 * move * (1 - move))
                box(start + (end - start) * move + lift, [0.36 - 0.05 * row, 0.14, 0.52 - 0.07 * row], .porcelain, radius: 0.068,
                    rotation: turn(0.3 * (n - 2.5) * 0.4, axisY))
            }
        }
    }

    mutating func closedBridge(_ t: Float) {
        contact([0, -0.605, -0.1], width: 4.84, depth: 4.93)
        // The river runs along X between two banks. The road runs along Z.
        box([0, -0.3, 1], [4, 0.6, 1.7], .sage)
        box([0, -0.3, -1.62], [4, 0.6, 0.86], .sage)
        box([0, -0.54, -0.52], [4, 0.12, 1.34], .leather)
        let level = -0.36 + 0.2 * phase(t, 0.05, 0.7)
        box([0, (level - 0.48) / 2, -0.52], [3.98, level + 0.48, 1.33], .water)
        for i in 0 ..< 14 {
            let lane = Float((i * 5) % 7), x = (Float(i) * 0.29 + t * 7.2).truncatingRemainder(dividingBy: 3.7) - 1.85
            box([x, level + 0.006, -1.06 + lane * 0.18], [0.34, 0.02, 0.035], .porcelain, radius: 0.008)
        }
        box([0, 0.012, 1], [1.1, 0.024, 1.7], .graphite)
        box([0, 0.012, -1.62], [1.1, 0.024, 0.86], .graphite)
        box([0, 0, -0.52], [1.14, 0.08, 1.42], .slate)
        for side: Float in [-1, 1] {
            box([side * 0.55, 0.28, -0.52], [0.05, 0.05, 1.42], .aluminum)
            for i in 0 ..< 5 { box([side * 0.55, 0.15, -1.16 + 0.32 * Float(i)], [0.04, 0.26, 0.04], .aluminum) }
        }
        for i in 0 ..< 3 { box([0, 0.03, 0.75 + 0.42 * Float(i)], [0.05, 0.01, 0.22], .bone) }
        // The barrier is wider than the road.
        roadBarrier([0, 0.024, 0.42], width: 1.6)
        plainCar([0.27, 0.024, 1.38], yaw: .pi / 2, scale: 0.5, .teal)
    }

    mutating func hiddenWashout(_ t: Float) {
        contact([0, -0.765, 0], width: 5.08, depth: 3.12)
        // The road goes down into a low place. Banks on each side hide the hole until the water goes down.
        for z: Float in [-0.98, 0.98] { box([0, -0.31, z], [4.2, 0.9, 0.5], .sage) }
        for x: Float in [-1.68, 1.68] {
            box([x, -0.2, 0], [0.84, 0.5, 1.46], .leather)
            box([x, 0.07, 0], [0.84, 0.04, 1.1], .graphite)
        }
        for side: Float in [-1, 1] {
            box([side * 0.98, -0.1, 0], [0.62, 0.05, 1.1], .graphite, rotation: turn(side * 0.48, axisZ))
            box([side * 0.98, -0.25, 0], [0.62, 0.2, 1.46], .leather, rotation: turn(side * 0.48, axisZ))
            // Broken edges of the road at the hole
            for i in 0 ..< 4 {
                let n = Float(i)
                box([side * (0.6 - 0.09 * Float(i % 2)), -0.25, -0.41 + 0.27 * n], [0.3, 0.06, 0.26], .graphite, rotation: turn(0.14 * (n - 1.5), axisY))
            }
        }
        box([0, -0.72, 0], [1.5, 0.08, 1.46], .leather)
        for i in 0 ..< 4 {
            box([-0.27 + 0.18 * Float(i), -0.62, -0.3 + 0.24 * Float((i * 3) % 4)], [0.24, 0.07, 0.2], .slate, rotation: turn(Float(i), axisY))
        }
        let level = 0.03 - 0.62 * phase(t, 0.12, 0.88)
        box([0, (level - 0.69) / 2, 0], [2.5, level + 0.69, 1.44], .teal)
        plainCar([-1.66, 0.09, 0.02], scale: 0.42, .blue)
    }

    mutating func behindBarrier(_ t: Float) {
        box([0, -0.06, 0], [4.6, 0.12, 3.4], .sage)
        box([0, 0.01, -0.75], [4.6, 0.02, 1.8], .graphite)
        for i in 0 ..< 7 { box([-2.04 + 0.68 * Float(i), 0.024, -0.92], [0.34, 0.01, 0.045], .bone) }
        box([0, 0.024, -0.3], [4.6, 0.01, 0.045], .bone)
        // Traffic moves along positive X. It approaches the stopped car from behind.
        for i in 0 ..< 3 {
            let x = (Float(i) * 1.35 + t * 7.1).truncatingRemainder(dividingBy: 4.05) - 2.02
            plainCar([x, 0.02, i == 1 ? -1.28 : -0.62], scale: 0.42, i == 1 ? .clay : .silver)
        }
        box([-1.02, 0.03, -0.06], [1.5, 0.012, 0.36], .amber)
        plainCar([0.25, 0.02, -0.06], scale: 0.42, .blue)
        // The barrier has an opening in front of the car.
        for (a, b) in [(Float(-2.25), Float(0.55)), (1.05, 2.25)] {
            box([(a + b) / 2, 0.24, 0.42], [b - a, 0.12, 0.05], .aluminum)
            let count = Int((b - a) / 0.38)
            for i in 0 ... count { box([a + 0.04 + (b - a - 0.08) * Float(i) / Float(count), 0.13, 0.45], [0.05, 0.26, 0.05], .graphite) }
        }
        // Each person leaves on the side away from the traffic and goes behind the barrier.
        for i in 0 ..< 3 {
            let n = Float(i)
            let path: [V3] = [[0.13 + 0.14 * n, 0.02, 0.22], [0.8, 0.02, 0.24], [0.8, 0.02, 0.66], [1.2 + 0.34 * n, 0.02, 1.4]]
            let p = along(path, phase(t, 0.08 + 0.1 * (2 - n), 0.68 + 0.1 * (2 - n)))
            pawn(p.place, [.gold, .teal, .blue][i], scale: 0.72)
        }
    }

    mutating func mudflowValley(_ t: Float) {
        box([0, -0.06, 0], [4, 0.12, 3.6], .sage)
        turned([0, 0.72, -1.15], [2.3, 1.44, 1.3], SceneProfile([[0, 1], [0.2, 0.76], [0.5, 0.48], [0.8, 0.26], [1, 0.18]]), .slate)
        ball([0, 1.44, -1.15], [0.34, 0.06, 0.2], .clay)
        // High ground stands on each side of the valley floor.
        for side: Float in [-1, 1] {
            box([side * 1.42, 0.3, 0.55], [1.1, 0.6, 2.4], .sage, radius: 0.16)
            box([side * 0.84, 0.13, 0.55], [0.42, 0.34, 2.36], .sand, radius: 0.1, rotation: turn(side * 0.5, axisZ))
            for i in 0 ..< 3 {
                let p = V3(side * (1.2 + 0.22 * Float(i % 2)), 0.6, -0.25 + 0.34 * Float(i))
                rod(p, p + [0, 0.16, 0], radius: 0.025, .wood)
                turned(p + [0, 0.3, 0], [0.26, 0.38, 0.26], SceneProfile([[0, 1], [1, 0.05]]), .teal)
            }
        }
        box([0, 0.01, 0.55], [1.14, 0.02, 2.4], .sand)
        smallHouse([1.46, 0.6, 1.1], .blue)
        pawn([1.05, 0.6, 1.36], .gold, scale: 0.6)
        // Mud starts on the slope and follows only the valley floor.
        let path: [V3] = [[0, 1.1, -0.93], [0.03, 0.66, -0.74], [-0.05, 0.28, -0.52], [0.06, 0.05, -0.2], [-0.1, 0.05, 0.4], [0.12, 0.05, 1], [0, 0.05, 1.55]]
        let front = phase(t, 0.05, 0.95)
        for i in 0 ..< 18 {
            let p = along(path, min(front, Float(i) / 17)).place
            let spread = phase(p.z, -0.7, 0.3)
            ball(p, [0.26 + 0.62 * spread, 0.15, 0.4 + 0.16 * spread], .leather)
        }
        for i in 0 ..< 5 {
            let p = along(path, max(0, front - 0.05 - 0.13 * Float(i))).place
            let spread = phase(p.z, -0.7, 0.3)
            ball(p + [0.16 * Float(i % 3 - 1) * spread, 0.07 * spread, 0], V3(repeating: 0.05 + 0.07 * spread), .slate)
        }
    }

    mutating func threeRoutes(_ t: Float) {
        box([0, -0.05, 0], [4.3, 0.1, 2.9], .sage)
        let home = V3(-1.75, 0, 0), goal = V3(1.72, 0, 0)
        let main: [V3] = [home + [0.3, 0.012, 0], goal + [-0.3, 0.012, 0]]
        let second: [V3] = [home + [0.46, 0.02, -0.12], [-1.1, 0.02, -1.05], [1.05, 0.02, -1.05], goal + [-0.3, 0.02, -0.1]]
        let walk: [V3] = [home + [0.25, 0.02, 0.2], [-1.0, 0.02, 0.85], [-0.1, 0.02, 1.1], [0.8, 0.02, 0.8], goal + [-0.3, 0.02, 0.2]]
        for (path, width, tint) in [(main, Float(0.36), SceneTint.graphite), (second, 0.3, .slate)] {
            for (a, b) in zip(path, path.dropFirst()) {
                let d = b - a
                box((a + b) / 2, [simd_length(d) + width * 0.5, 0.024, width], tint, radius: 0.01, rotation: turn(atan2(-d.z, d.x), axisY))
            }
        }
        for i in 0 ... 20 {
            let p = along(walk, Float(i) / 20)
            box(p.place, [0.11, 0.02, 0.13], .gold, radius: 0.008, rotation: turn(p.yaw, axisY))
        }
        smallHouse(home, .blue)
        rod(goal, goal + [0, 0.72, 0], radius: 0.025, .aluminum)
        box(goal + [0.19, 0.6, 0], [0.36, 0.24, 0.025], .teal)
        cylinder(goal + [0, 0.012, 0], radius: 0.3, height: 0.024, .porcelain)
        // A tree closes the main route. The two other routes stay open.
        let fall = phase(t, 0.06, 0.24)
        placed(turn(-1.45 * fall * fall, axisX), at: [0, 0.07, 0.42]) { d in
            d.rod(.zero, [0, 0.42, 0], radius: 0.045, .wood)
            d.turned([0, 0.62, 0], [0.42, 0.56, 0.42], SceneProfile([[0, 0.8], [0.3, 1], [0.7, 0.6], [1, 0.08]]), .teal)
        }
        let car = along(second, phase(t, 0.3, 0.92)), person = along(walk, phase(t, 0.3, 0.98))
        plainCar(car.place + [0, 0.012, 0], yaw: car.yaw, scale: 0.25, .blue)
        pawn(person.place + [0, 0.01, 0], .amber, scale: 0.6)
    }
}
