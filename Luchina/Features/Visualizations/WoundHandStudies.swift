#if DEBUG
import Foundation
import simd

/// A section of the forearm with a cylindrical contact area. Angles run
/// from the top towards the viewer. Marks turn with the skin.
private enum WoundSite {
    static let arm = SceneProfile([
        [0, 0.85], [0.032, 0.94], [0.15, 0.99], [0.29, 1], [0.805, 1],
        [0.86, 0.933], [0.926, 0.755], [0.963, 0.58], [1, 0.44],
    ])
    static let center = V3(0, 0.42, 0)
    static let radius: Float = 0.26
    static let top: Float = center.y + radius
    static let alongArm = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])

    static func roll(_ angle: Float) -> simd_quatf {
        simd_quatf(angle: angle, axis: [1, 0, 0])
    }

    static func point(_ x: Float, _ angle: Float, _ lift: Float = 0) -> V3 {
        center + roll(angle).act([x, radius + lift, 0])
    }

    static func reach(_ angle: Float, fromLeft: Bool = false) -> simd_quatf {
        simd_quatf(angle: fromLeft ? .pi : 0, axis: [0, 1, 0])
            * simd_quatf(angle: angle, axis: [0, 0, 1])
    }
}

private extension SceneDrawing {
    mutating func washStand() {
        box([0, 0.04, 0], [2.68, 0.08, 1.59], .porcelain, radius: 0.038)
        box([0, 0.116, 0], [2.43, 0.082, 0.59], .fabric, radius: 0.039)
        contact([0, 0.081, 0], width: 2.52, depth: 0.74)
        contact([-0.12, 0.158, 0], width: 2.13, depth: 0.38, strength: 0.52)
    }

    mutating func supportedForearm(roll: Float = 0) {
        let pose = WoundSite.roll(roll)
        turned([-0.219, 0.42, 0], [0.52, 1.714, 0.52], WoundSite.arm, .skin,
               rotation: pose * WoundSite.alongArm)
        turned([-1.017, 0.42, 0], [0.556, 0.23, 0.556], .sleeve, .slate, rotation: WoundSite.alongArm)
        cylinder([-0.911, 0.42, 0], radius: 0.268, height: 0.034, .fabric, rotation: WoundSite.alongArm)
        // The hand can roll above a low wrist rest. The proximal forearm
        // bears the load on the broad pad, away from the fingers.
        box([0.746, 0.202, 0], [0.399, 0.093, 0.366], .fabric, radius: 0.041)
        let palm = WoundSite.center + pose.act([0.789, -0.064, 0])
        workingHand(at: palm, .palm(curl: 0.055, spread: 0.19),
                    rotation: pose * WoundSite.reach(0, fromLeft: true), side: -1, scale: 0.59, sleeve: false)
    }

    mutating func biteMarks(roll: Float = 0, scratch: Bool = false) {
        group(visible: !scratch) { d in
            for side: Float in [-1, 1] {
                for i in -2 ... 2 {
                    let angle = roll + Float(i) * 0.134
                    let x = side * (0.105 - 0.012 * Float(i * i))
                    d.ball(WoundSite.point(x, angle, 0.002), [0.041, 0.012, 0.027], .clay,
                           rotation: WoundSite.roll(angle))
                }
            }
        }
        group(visible: scratch) { d in
            d.rod(WoundSite.point(-0.058, roll - 0.09, 0.004),
                  WoundSite.point(0.058, roll + 0.09, 0.004), radius: 0.009, .clay)
        }
    }

    /// A raised fold gives the pads opposed surfaces. The fold settles
    /// only after the pads have separated. Its base stays on the cover.
    mutating func foldGrip(_ at: V3, _ tint: SceneTint, left: Bool, release: Float = 0,
                           glove: Bool = false) {
        let tilt = WoundSite.roll(1.51 * phase(release, 0.68, 1))
        box(at + tilt.act([0, 0.039, 0]), [0.092, 0.082, 0.026], tint,
            radius: 0.011, rotation: tilt)
        let retreat = V3(left ? -0.085 : 0.085, 0.118, 0) * phase(release, 0.38, 1)
        workingHand(at: at + [0, 0.05, 0] + retreat,
                    .pinch(gap: 0.026, open: phase(release, 0, 0.72)),
                    rotation: WoundSite.reach(0.51, fromLeft: left),
                    side: left ? -1 : 1, scale: 0.5, glove: glove)
    }
}

extension SceneDrawing {
    /// A single sideways pass. The fingertip reaches the exposed shaft
    /// before the tip leaves the surface. There is no opposing thumb.
    mutating func stingClear(_ t: Float, alternate: Bool) {
        washStand()
        supportedForearm()
        let approach = phase(t, 0.02, 0.34)
        let sweep = phase(t, 0.34, 0.83)
        let rise = phase(t, 0.57, 0.93)
        let top = WoundSite.top
        ball([0, top, 0], [0.135, 0.023, 0.082], .clay)
        group(visible: !alternate) { d in
            let base = V3(-0.41 * sweep, top + 0.008 + 0.158 * rise, 0)
            let tip = base + V3(-0.013 - 0.009 * sweep, 0.104 - 0.009 * sweep, 0)
            d.rod(base, tip, radius: 0.012, .graphite)
            d.ball(tip, [0.051, 0.055, 0.041], .amber)
        }
        let start = V3(0.28, top + 0.174, 0)
        let pad = V3(0.035 - 0.41 * sweep, top + 0.011 + 0.158 * rise, 0)
        let at = alternate ? start + V3(0.11, 0.087, 0) * rise : start + (pad - start) * approach
        workingHand(at: at, .index(bend: 0.67 - 0.37 * sweep),
                    rotation: WoundSite.reach(0.48), scale: 0.61)
    }

    /// Keep the centre clear when an object projects from the site.
    mutating func crashDressing(_ t: Float, alternate: Bool) {
        washStand()
        supportedForearm()
        let approach = phase(t, 0.152, 0.639)
        let press = phase(t, 0.661, 0.923)
        let y = WoundSite.top
        ball([0, y + 0.002, 0], [0.211, 0.015, 0.164], .clay)
        group(visible: !alternate) { d in
            d.box([0, y + 0.211, 0], [0.099, 0.441, 0.148], .slate, radius: 0.015,
                  rotation: simd_quatf(angle: -0.071, axis: [0, 0, 1]))
            for side: Float in [-1, 1] {
                let u = side < 0 ? phase(t, 0.15, 0.48) : phase(t, 0.49, 0.821)
                let x = (0.234 + 0.188 * (1 - u)) * side
                let surface = y + 0.345 * (1 - u)
                for k in 0 ... 3 {
                    d.box([x, surface + 0.035 + Float(k) * 0.067, 0], [0.27, 0.07, 0.396],
                          k == 1 ? .silver : .porcelain, radius: 0.028)
                }
                d.foldGrip([x, surface + 0.271, 0], .sky, left: side < 0,
                           release: phase(t, side < 0 ? 0.48 : 0.83, side < 0 ? 0.627 : 0.985), glove: true)
            }
        }
        group(visible: alternate) { d in
            let thickness = 0.112 - 0.049 * press
            let offset = 0.011 + 0.305 * (1 - approach)
            for i in -4 ... 4 {
                let angle = Float(i) * 0.154
                let center = WoundSite.point(0, angle, offset + thickness / 2)
                d.box(center, [0.578, thickness, 0.059], .porcelain, radius: 0.011,
                      rotation: WoundSite.roll(angle))
            }
            d.workingHand(at: [0, y + offset + thickness, 0], .palm(curl: 0.022, spread: 0.086),
                          scale: 0.55, glove: true)
        }
    }

    mutating func bitePressure(_ t: Float) {
        washStand()
        supportedForearm()
        biteMarks()
        ball([0, WoundSite.top + 0.003, 0], [0.24, 0.017, 0.153], .clay)
        let settle = phase(t, 0.15, 0.53)
        let touch = phase(t, 0, 0.15)
        let press = phase(t, 0.57, 0.83)
        let depth = 0.078 - 0.032 * press
        let gap = 0.011 + 0.145 * (1 - settle)
        // Section the cloth across the arm. The outer folds stay free as
        // the thickness changes under the palm.
        let span = 0.169 * (WoundSite.radius + gap + depth)
        for i in -4 ... 4 {
            let a = Float(i) * 0.167
            let center = WoundSite.point(0, a, gap + depth / 2)
            let turn = WoundSite.roll(a)
            box(center, [0.512, depth, span], .porcelain, radius: 0.006, rotation: turn)
            for edge: Float in [-0.209, 0.209] {
                box(center + turn.act([edge, depth / 2, 0]), [0.018, 0.004, span], .sky,
                    rotation: turn)
            }
        }
        let y = WoundSite.top + gap + depth + 0.065 * (1 - touch)
        workingHand(at: [0.038, y, 0], .palm(curl: 0.12 - 0.119 * touch, spread: 0.36 - 0.23 * press),
                    rotation: simd_quatf(angle: .pi / 2, axis: [0, 1, 0]), scale: 0.59, glove: true)
    }

    mutating func biteDressing(_ t: Float) {
        washStand()
        supportedForearm()
        biteMarks()
        let lower = phase(t, 0.02, 0.18)
        let lift = phase(t, 0.255, 0.403)
        let clear = phase(t, 0.4, 0.55)
        let align = phase(t, 0.46, 0.64)
        let settle = phase(t, 0.64, 0.81)
        let dry = V3(-0.5 * clear, WoundSite.top + 0.034 + 0.178 * (1 - lower + lift), 0)
        let dressing = V3(0.544 * (1 - align), WoundSite.top + 0.032 + 0.187 * (1 - settle), 0)
        box(dry, [0.37, 0.049, 0.238], .sky, radius: 0.022)
        for i in -2 ... 2 {
            box(dry + [0, 0.024, 0.041 * Float(i)], [0.324, 0.004, 0.008], .water)
        }
        foldGrip(dry + [-0.114, 0.024, 0], .sky, left: true)
        box(dressing, [0.436, 0.046, 0.259], .porcelain, radius: 0.02)
        for edge: Float in [-0.095, 0.095] {
            box(dressing + [0, 0.024, edge], [0.397, 0.004, 0.016], .teal)
        }
        foldGrip(dressing + [0.139, 0.022, 0], .porcelain, left: false, release: phase(t, 0.81, 1))
    }

    mutating func filmEdges(_ t: Float, alternate: Bool) {
        washStand()
        supportedForearm()
        for i in -3 ... 3 {
            let a = Float(i) * 0.146
            let width = 0.392 - 0.016 * Float(i * i)
            ball(WoundSite.point(0, a), [width, 0.019, 0.061], .clay, rotation: WoundSite.roll(a))
        }
        group(visible: !alternate) { d in
            let lay = phase(t, 0.018, 0.49)
            let loose = phase(t, 0.36, 0.8)
            let release = phase(t, 0.5, 0.86)
            let crown = WoundSite.top + 0.019 + 0.222 * (1 - lay)
            // Each section has the same length. Bending the outer sections
            // brings two separate free edges down towards the sides.
            for side: Float in [-1, 1] {
                var previous = V3(0, crown, 0)
                for i in 0 ..< 7 {
                    let a = (Float(i) + 0.5) * 0.166 * loose * side
                    let next = previous + WoundSite.roll(a).act([0, 0, side * 0.046])
                    d.box((previous + next) / 2, [0.733, 0.008, 0.0464], .glass,
                          rotation: WoundSite.roll(a))
                    for x: Float in [-0.36, 0.36] {
                        d.rod(previous + [x, 0, 0], next + [x, 0, 0], radius: 0.005, .sky)
                    }
                    previous = next
                }
                d.rod(previous - [0.366, 0, 0], previous + [0.366, 0, 0], radius: 0.009, .teal)
                d.foldGrip([side * 0.321, crown, 0], .glass, left: side < 0, release: release)
            }
        }
    }
}

/// The pump, soap and water share the same coordinate system as the skin.
/// The playback fraction describes the order of events, never wash time.
private extension SceneDrawing {
    mutating func tapFlow(_ t: Float, flow: Float, eye: Bool = false) {
        let neck = V3(0.393, 1.161, -0.572)
        let lip = V3(0.074, 1.161, -0.178)
        cylinder([0.393, 0.131, -0.572], radius: 0.115, height: 0.102, .graphite)
        rod([0.393, 0.13, -0.572], neck, radius: 0.052, .aluminum)
        ball(neck, [0.109, 0.109, 0.109], .aluminum)
        rod(neck, lip, radius: 0.052, .aluminum)
        ball(lip, [0.109, 0.109, 0.109], .aluminum)
        let mouth = V3(0.058, 1.078, -0.136)
        rod(lip, mouth, radius: 0.059, .silver)
        rod(mouth, mouth + [-0.004, -0.021, 0.01], radius: 0.06, .graphite)
        group(visible: flow > 0) { d in
            let landing = eye ? V3(0.064, 0.654, -0.061) : WoundSite.point(0, -0.064, 0.009)
            let width = 0.002 + 0.026 * flow
            d.rod(mouth, landing, radius: width, .water)
            let gloss = V3(0.62, 0, 0.55) * width
            d.rod(mouth + gloss, landing + gloss, radius: width * 0.18, .sky)
            for i in 0 ..< 14 {
                let u = (Float(i) / 14 + 3 * t).truncatingRemainder(dividingBy: 1)
                let x = Float(i % 5 - 2) * (0.017 + 0.043 * u)
                let a = -0.064 + 1.78 * u
                let turn = WoundSite.roll(eye ? 0.26 + u * 0.856 : a)
                let at = eye
                    ? landing + V3(x, 0.024 - u * (0.163 + 0.069 * u), 0.469 * u)
                    : WoundSite.point(x, a, 0.015 + 0.013 * u)
                let size = V3(0.033, 0.018, 0.076) * (0.2 + flow * (1 - 0.5 * u))
                d.ball(at, size, .water, rotation: turn)
            }
        }
    }

    mutating func soapPump(_ t: Float, lather: Float) {
        let touch = phase(t, 0, 0.162)
        let press = phase(t, 0.162, 0.32) - phase(t, 0.39, 0.56)
        let rise = phase(t, 0.56, 0.76)
        let head = V3(-0.531, 1.013 - 0.097 * press, -0.445)
        let lip = head + [0.451, -0.036, 0.351]
        box([-0.531, 0.39, -0.445], [0.327, 0.62, 0.25], .teal, radius: 0.086)
        box([-0.531, 0.438, -0.318], [0.192, 0.251, 0.012], .porcelain, radius: 0.005)
        for i in 0 ..< 3 {
            let x = -0.572 + Float(i) * 0.041
            let y: Float = i == 1 ? 0.488 : 0.429
            ball([x, y, -0.311], [0.053, 0.053, 0.01], .sky)
        }
        cylinder([-0.531, 0.711, -0.445], radius: 0.095, height: 0.11, .porcelain)
        rod([-0.531, 0.738, -0.445], head, radius: 0.046, .silver)
        rod(head, lip, radius: 0.023, .porcelain)
        rod(lip, lip - [0, 0.053, 0], radius: 0.023, .porcelain)
        box(head, [0.231, 0.056, 0.164], .porcelain, radius: 0.025)
        group(visible: t < 0.768) { d in
            let pad = head + V3(-0.052 - 0.183 * rise, 0.028 + 0.133 * (1 - touch + rise), 0)
            d.workingHand(at: pad, .index(bend: 0.46 + 0.23 * press),
                          rotation: WoundSite.reach(0.44, fromLeft: true), side: -1, scale: 0.483)
        }
        group(visible: t > 0.235 && t < 0.419) { d in
            let amount = phase(t, 0.235, 0.419)
            let drop = lip - [0, 0.05, 0]
            let position = drop + (WoundSite.point(-0.08, -0.32, 0.031) - drop) * amount
            d.ball(position, [0.057, 0.086, 0.057], .porcelain)
        }
        group(visible: lather > 0) { d in
            for i in 0 ..< 22 {
                let progress = (Float(i) / 22 + 1.42 * t).truncatingRemainder(dividingBy: 1)
                let angle = -0.32 + 1.7 * progress
                let x = -0.064 + Float(i % 6 - 2) * (0.011 + 0.042 * lather)
                let w = (0.012 + Float(i % 3) * 0.015 + 0.035) * (0.16 + lather)
                let p = WoundSite.point(x, angle, 0.014)
                d.ball(p, [w, w * 0.78, w], .porcelain, rotation: WoundSite.roll(angle))
            }
        }
    }

    mutating func layPatch(_ t: Float) {
        let align = phase(t, 0.49, 0.68)
        let lay = phase(t, 0.64, 0.829)
        let x = 0.479 * (1 - align)
        let lift = 0.157 * (1 - lay)
        let center = WoundSite.point(x, 0, 0.018 + lift)
        box(center, [0.232, 0.022, 0.133], .porcelain, radius: 0.01)
        for i in -3 ... 3 {
            let a = Float(i) * 0.105
            let turn = WoundSite.roll(a)
            let at = WoundSite.point(x, a, 0.031 + lift)
            let width = 0.577 - 0.005 * Float(i * i)
            box(at, [width, 0.008, 0.032], .sky, radius: 0.003, rotation: turn)
            for end: Float in [-0.135, 0.135] {
                // Each adhesive wing touches the skin beyond the central pad.
                let wing = WoundSite.point(x + (end < 0 ? -0.19 : 0.19), a, 0.014 + lift)
                box(wing, [0.15, 0.026, 0.031], .sand, radius: 0.004, rotation: turn)
                box(at + turn.act([end, 0.005, 0]), [0.012, 0.003, 0.033], .teal, rotation: turn)
            }
        }
        foldGrip(center + [0.228, 0.017, 0], .sky, left: false, release: phase(t, 0.83, 1))
    }
}

extension SceneDrawing {
    mutating func biteWash(_ t: Float, alternate: Bool) {
        washStand()
        let angle = -0.162 + 0.717 * phase(t, 0.397, 0.73) - 0.75 * phase(t, 0.732, 1)
        supportedForearm(roll: angle)
        biteMarks(roll: angle, scratch: alternate)
        tapFlow(t, flow: phase(t, 0, 0.16))
        soapPump(t, lather: phase(t, 0.39, 0.53))
    }

    mutating func waterproofPatch(_ t: Float) {
        washStand()
        supportedForearm()
        biteMarks(scratch: true)
        let wash = min(1, t * 2.145)
        soapPump(wash, lather: phase(wash, 0.39, 0.53) - phase(wash, 0.663, 0.87))
        tapFlow(wash, flow: phase(wash, 0, 0.16) - phase(wash, 0.853, 1))
        group(visible: t >= 0.487) { d in d.layPatch(t) }
    }
}

private extension SceneDrawing {
    mutating func powderRemoval(_ t: Float) {
        let uncover = phase(t, 0.046, 0.287)
        group(visible: t < 0.343) { d in
            let x = -0.367 - 0.255 * uncover
            let lift = 0.031 + 0.278 * uncover
            for i in -4 ... 4 {
                let angle = 0.211 * Float(i)
                let position = WoundSite.point(x, angle, 0.031) + V3(0, lift - 0.031, 0)
                let turn = WoundSite.roll(angle)
                d.box(position, [0.392, 0.042, 0.071], .slate,
                      radius: 0.009, rotation: turn)
                d.box(position + turn.act([0.164, 0.021, 0]), [0.034, 0.011, 0.071],
                      .sky, radius: 0.004, rotation: turn)
            }
            d.foldGrip(WoundSite.point(x, 0, lift + 0.019), .slate, left: true, glove: true)
        }
        let approach = phase(t, 0.282, 0.425)
        let brush = phase(t, 0.425, 0.638)
        let clear = phase(t, 0.636, 0.763)
        let roll = -0.48 + 1.253 * brush
        group(visible: t >= 0.274 && t < 0.774) { d in
            let pad = WoundSite.point(0, roll, 0.003 + 0.171 * (1 - approach + clear))
            let forward = simd_quatf(angle: .pi / 2, axis: [0, 1, 0])
            d.workingHand(at: pad, .index(bend: 0.59 - 0.34 * brush),
                          rotation: forward * WoundSite.reach(0.5), scale: 0.604, glove: true)
        }
        // Each grain stays at its own angle until the leading edge catches it.
        // Gravity takes over when the grain leaves the convex surface.
        for i in 0 ..< 13 {
            let seed = Float(i)
            let original = -0.247 + 0.056 * seed
            let offset = 0.142 + 0.054 * Float(i % 3)
            let angle = max(original, roll + offset)
            let x = Float(i % 3 - 1) * 0.029
            let drop = phase(t, 0.638, 0.735 + 0.004 * Float(i % 5))
            var at = WoundSite.point(x, angle, 0.016)
            at.x += drop * x * 2
            at.z += drop * (0.18 + 0.015 * seed)
            at.y += (0.094 - at.y) * drop * drop
            let orientation = WoundSite.roll(angle + seed + drop * 4)
            box(at, [0.027, 0.023, 0.032], .amber, radius: 0.005, rotation: orientation)
        }
        tapFlow(t, flow: phase(t, 0.78, 0.855))
    }

    /// A receiver on a screen is a cue in the model. It has no action,
    /// service number, call status or dependency on the device.
    mutating func emergencyCue(_ t: Float) {
        let frame = simd_quatf(angle: -0.318, axis: [1, 0, 0])
        let center = V3(-1.054, 0.896, -0.493)
        func at(_ p: V3) -> V3 { center + frame.act(p) }
        box(center, [0.373, 0.588, 0.064], .graphite, radius: 0.03, rotation: frame)
        box(at([0, 0, 0.033]), [0.335, 0.523, 0.019], .ink, radius: 0.008, rotation: frame)
        let normal = frame * WoundSite.roll(.pi / 2)
        cylinder(at([0, 0, 0.049]), radius: 0.141, height: 0.012, .clay, rotation: normal)
        let arc: [V3] = [[-0.079, 0.084, 0.062], [-0.084, 0.047, 0.062],
                         [-0.059, -0.013, 0.062], [-0.014, -0.058, 0.062],
                         [0.048, -0.084, 0.062], [0.084, -0.077, 0.062]]
        for (a, b) in zip(arc, arc.dropFirst()) {
            rod(at(a), at(b), radius: 0.015, .porcelain)
        }
        for p: V3 in [[-0.062, 0.066, 0.063], [0.068, -0.061, 0.063]] {
            ball(at(p), [0.054, 0.054, 0.043], .porcelain, rotation: frame)
        }
        for i in 0 ..< 2 {
            let u = phase(t, 0.011 + 0.041 * Float(i), 0.076 + 0.041 * Float(i))
            let r = 0.045 + Float(i) * 0.036
            for j in 0 ..< 4 {
                let angle = Float(j) * 0.327
                func point(_ a: Float) -> V3 {
                    at([r * cos(a), r * sin(a), 0.067])
                }
                rod(point(angle), point(angle + 0.327), radius: 0.002 + 0.007 * u, .porcelain)
            }
        }
    }

    /// Magnified eye without a brush, garment, particles or contact tool.
    mutating func eyeDetail() {
        box([0, 0.339, 0], [1.538, 0.367, 0.786], .skin, radius: 0.173)
        let angle: Float = 0.308
        let face = WoundSite.roll(angle)
        func at(_ point: V3) -> V3 { V3(0, 0.546, -0.058) + face.act(point) }
        ball(at([0, -0.094, 0]), [1.39, 0.343, 0.643], .skin, rotation: face)
        ball(at(.zero), [0.828, 0.218, 0.343], .porcelain, rotation: face)
        ball(at([0, 0.096, 0]), [0.223, 0.054, 0.221], .teal, rotation: face)
        ball(at([0, 0.121, 0]), [0.099, 0.025, 0.099], .ink, rotation: face)
        ball(at([-0.033, 0.136, -0.024]), [0.033, 0.012, 0.033], .porcelain, rotation: face)
        for side: Float in [-1, 1] {
            func rim(_ i: Int) -> V3 {
                let x = Float(i) / 8
                let arch = 1 - x * x
                return at([x * 0.401, 0.023 + 0.038 * arch, side * arch * 0.155])
            }
            for i in -8 ..< 8 {
                rod(rim(i), rim(i + 1), radius: 0.024, .skin)
                let shift = face.act([0, 0.016, -side * 0.012])
                rod(rim(i) + shift, rim(i + 1) + shift, radius: 0.007, .leather)
            }
        }
    }
}

extension SceneDrawing {
    mutating func powderAway(_ t: Float) {
        washStand()
        supportedForearm()
        powderRemoval(t)
    }

    mutating func chemicalCall(_ t: Float, alternate: Bool) {
        washStand()
        emergencyCue(t)
        group(visible: !alternate) { d in
            d.supportedForearm()
            d.powderRemoval(max(0, (t - 0.127) / 0.873))
        }
        group(visible: alternate) { d in
            d.eyeDetail()
            d.tapFlow(t, flow: phase(t, 0.119, 0.187), eye: true)
        }
    }
}
#endif
