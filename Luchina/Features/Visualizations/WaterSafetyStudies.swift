#if DEBUG
import Foundation
import simd

// MARK: - Surface, sight lines and contact with a hull

extension SceneDrawing {
    mutating func lowHead(_ t: Float) {
        rescueWater(-1.17, 1.17, depth: 1.65, ice: false, t: t)
        let press = 0.5 - 0.5 * cos(4 * .pi * t)
        let body = RescuePose([0, -0.223 + 0.026 * press, 0], yaw: 0.31, pitch: 0.052, gaze: -0.055)
        rescueTorso(body, speaking: press * 0.39)
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: 0.115, bend: 0.192)
            let wrist = body.point(side * 0.731, 0.182 - 0.235 * press, 0.227)
            rescueArm(body, side, wrist: wrist, pole: [side, -1, -0.4], along: [side, 0, 1], palm: [0, -1, 0])
        }
        rescueRipple(body.chest, press, radius: 0.51)
    }

    mutating func lastSight(_ t: Float) {
        rescueBank(ice: false, edge: -1.52, width: 0.96)
        rescueWater(-1.52, 1.48, depth: 3.2, ice: false, t: t)
        box([1.96, -0.025, 0], [0.96, 0.3, 3.2], .sand, radius: 0.075)
        let witness = V3(-1.98, 0.18, 0.77)
        let post = V3(1.91, 0.125, -0.88)
        let site = witness + (post - witness) * 0.568
        currentWalker(witness, yaw: 1.97, travel: 0, t: 0, tint: .blue)
        for i in 0 ... 5 {
            let p = post + [0, 0.147 * Float(i), 0]
            rod(p, p + [0, 0.147, 0], radius: 0.073, i.isMultiple(of: 2) ? .amber : .porcelain)
        }
        // These dots mark a line of sight on the plan. The post and the
        // observation point stay fixed as the last ripple disappears.
        for i in 1 ... 14 {
            let p = witness + (post - witness) * (Float(i) / 15)
            group(visible: Float(i) / 15 < phase(t, 0, 0.62)) {
                $0.ball([p.x, 0.24, p.z], V3(repeating: 0.066), .gold)
            }
        }
        group(visible: t < 0.83) { $0.rescueRipple(site, t, radius: 0.548) }
    }

    mutating func overboardPoint(_ t: Float) {
        rescueWater(-2.53, 2.53, depth: 3.46, ice: false, t: t)
        let rise = 0.028 * sin(t * 7)
        let deck = V3(-1.36, 0.232, 0)
        ball(deck - [0, 0.265, 0], [1.862, 0.819, 3.327], .wood)
        box(deck, [1.532, 0.136, 2.366], .sand, radius: 0.065)
        for side: Float in [-1, 1] {
            let rail = deck + [0.757 * side, 0.15, 0]
            rod(rail - [0, 0, 1.138], rail + [0, 0, 1.138], radius: 0.088, .porcelain)
        }
        let helper = shoreHelper(deck.x, lean: 0.105, low: true, gaze: 0.466, voice: 1, floor: deck.y + 0.068)
        let site = V3(1.394, 0.042 - rise, -0.513 + 1.106 * t)
        let shoulder = helper.point(0.293, 0, 0)
        let aim = simd_normalize(site - shoulder)
        rescueArm(helper, 1, wrist: shoulder + aim * 0.778, pole: [0, -1, 0], along: aim, palm: [0, -1, 0])
        rescueArm(helper, -1, wrist: helper.chest + [0.302, -0.351, 0.448], pole: [0, -1, 1],
                  along: [1, -0.38, 0], palm: [0, 0, -1])
        rescueVoice(helper.mouth, direction: [1, 0, 0], progress: phase(t, 0.025, 0.36))
        // Only the head and shoulders are visible above the waves in the distant view.
        ball(site, [0.623, 0.219, 0.304], .amber)
        face(at: site + [0, 0.226, 0], look: simd_quatf(angle: -1.25, axis: [0, 1, 0]), tiedHair: false)
        rescueRipple(site, phase(t, 0, 1), radius: 0.582)
    }

    mutating func invertedHull(_ t: Float) {
        rescueWater(-2.25, 2.25, depth: 3.36, ice: false, t: t)
        let hull = V3(0, 0.026 + 0.042 * sin(t * 7), -0.46)
        ball(hull, [4.138, 1.232, 1.836], .amber)
        box(hull + [0, 0.532, 0], [2.328, 0.274, 0.164], .wood, radius: 0.069)
        let rail = hull + [0, 0.095, 0.941]
        rod(rail - [0.936, 0, 0], rail + [0.936, 0, 0], radius: 0.048, .graphite)
        let body = RescuePose(rail + [0, -0.096, 0.576], yaw: .pi, pitch: 0.029, gaze: -0.123)
        rescueTorso(body, breathing: 0.31 * sin(t * .pi))
        for side: Float in [-1, 1] {
            let pin = rail + [0.934 * side, 0, 0]
            rod(pin, pin - [0, 0, 0.212], radius: 0.057, .silver)
            rescueGrip(body, side, on: rail - [0.359 * side, 0, 0], axis: [1, 0, 0], palm: [0, -1, 0],
                       pole: [-side, -1, 0], curl: 0.79)
            rescueLeg(body, side, flex: 0.133, bend: 0.279)
        }
    }

    mutating func jacketFit(_ t: Float) {
        rescueBank(ice: false, edge: 1.16, width: 2.43, depth: 1.79)
        let wearer = Mannequin(x: 0.311, yaw: .pi / 2, shirt: .blue, shin: 0.04, thigh: 0.04,
                               lean: 0, gaze: 0.06, floorY: 0.18)
        let body = RescuePose(wearer.chest, frame: wearer.torso, look: wearer.look, coat: wearer.shirt)
        rescueTorso(body)
        let helper = shoreHelper(-0.621, lean: 0.214, low: false, gaze: 0.153)
        let raise = phase(t, 0, 0.235) - phase(t, 0.295, 0.526)
        let reach = phase(t, 0.535, 0.741)
        let lift = 0.028 * (phase(t, 0.761, 0.869) - phase(t, 0.91, 1))
        for side: Float in [-1, 1] {
            leg(wearer, side: side)
            let panel = body.point(side * 0.142, -0.196 + lift, 0.235)
            box(panel, [0.161, 0.662, 0.277], .amber, radius: 0.07)
            let strap = panel - [0.213, -0.254, side * 0.044]
            box(strap, [0.514, 0.123, 0.176], .amber, radius: 0.053)
            box(panel + [0.082, 0.149, 0], [0.013, 0.066, 0.18], .porcelain, radius: 0.006)
            let clip = body.point(side * 0.041, -0.28 + lift, 0.362)
            rod(panel + [0.089, -0.084, -side * 0.117], clip, radius: 0.032, .ink)
            box(clip, [0.05, 0.093, 0.082], .graphite, radius: 0.016)
            let angle = 2.932 * raise
            let along = V3(sin(angle), -cos(angle), 0)
            let wrist = body.point(side * 0.441, 0, 0) + along * 0.739
            rescueArm(body, side, wrist: wrist, pole: [0, 0, -side], along: along, palm: [0, 0, side])
            let start = helper.point(side * 0.449, -0.488, 0.186)
            let grip = strap + [-0.151, 0.108, 0]
            let hand = start + (grip - start) * reach + V3(0, 0.279 * sin(.pi * reach), 0)
            rescueArm(helper, side, wrist: hand, pole: [0, -1, -side],
                      along: [1, -0.421 * (1 - reach), 0], palm: [0, -1, 0], curl: reach * 0.572)
        }
    }
}

// MARK: - Ice, tide and a vehicle door in section

extension SceneDrawing {
    mutating func unevenIce(_ t: Float) {
        contact([0, -0.772, 0], width: 4.76, depth: 2.79)
        box([0, -0.698, 0], [4.09, 0.148, 2.242], .sand, radius: 0.052)
        box([0, -0.304, 0], [4.068, 0.632, 2.217], .glass, radius: 0.026)
        // A continuous snow cover conceals a thin channel underneath.
        box([0, 0.157, 0], [4.065, 0.073, 2.218], .porcelain, radius: 0.03)
        for i in -8 ... 8 {
            let x = Float(i) * 0.238
            let thickness = 0.094 + 0.312 * min(1, x * x)
            box([x, 0.122 - thickness / 2, 0], [0.239, thickness, 2.222], .sky, radius: 0.017)
        }
        for i in -2 ... 2 {
            let x = Float(i) * 0.197
            for j in 0 ... 3 {
                let u = Float(j) / 4 + t * (1 - 2.1 * x * x)
                let z = 1.79 * (u - floor(u) - 0.5)
                ball([x, -0.272, z], [0.053, 0.044, 0.33], .water)
            }
        }
    }

    mutating func floeSignal(_ t: Float) {
        rescueBank(ice: true, edge: -1.76, width: 0.78)
        rescueWater(-1.76, 2.52, depth: 3.2, ice: false, t: t)
        let center = V3(-0.245 + 1.394 * t, 0, 0)
        box(center, [2.431, 0.186, 2.052], .sky, radius: 0.09)
        box(center + [0, 0.117, 0], [2.421, 0.054, 2.043], .porcelain, radius: 0.025)
        let signal = phase(t, 0, 0.36)
        currentWalker(center + [0, 0.144, 0], yaw: -1.37, travel: 0, t: 0, size: 1.534,
                      signal: signal * (0.883 + 0.117 * cos(18 * t)))
        rescueVoice(center + [-0.142, 1.141, 0.027], direction: [-1, 0.16, 0.2], progress: signal)
    }

    mutating func tideGap(_ t: Float) {
        let level = -0.285 + 0.583 * phase(t, 0.05, 0.958)
        contact([0, -0.708, 0], width: 5.69, depth: 3.792)
        box([0, -0.636, 0], [4.95, 0.144, 3.133], .sand, radius: 0.065)
        box([0, (level - 0.564) / 2, 0], [4.94, level + 0.564, 3.127], .glass, radius: 0.054)
        box([0, -0.372, 0], [3.136, 0.39, 0.616], .sand, radius: 0.061)
        for side: Float in [-1, 1] {
            box([side * 1.706, -0.013, 0], [1.515, 1.097, 2.32], .slate, radius: 0.129)
            box([side * 1.706, 0.534, 0], [1.5, 0.116, 2.31], .sage, radius: 0.053)
            for i in 0 ... 4 {
                let z = side * (0.412 + 0.223 * Float(i))
                ball([side * 0.306, level, z], [0.652, 0.055, 0.075], .water)
            }
        }
        currentWalker([-1.691, 0.592, 0], yaw: 1.3, travel: 0, t: 0, tint: .amber)
    }

    mutating func sideWindow(_ t: Float) {
        contact([0, -0.745, 0], width: 3.299, depth: 1.871)
        box([0, -0.353, -0.278], [3.072, 0.762, 0.677], .blue, radius: 0.062)
        box([0, -0.365, 0.122], [3.04, 0.727, 0.088], .slate, radius: 0.037)
        box([-0.713, -0.141, 0.179], [0.427, 0.062, 0.059], .silver, radius: 0.026)
        for side: Float in [-1, 1] {
            box([side * 1.452, 0.373, 0], [0.148, 0.831, 0.162], .graphite, radius: 0.042)
        }
        box([0, 0.77, 0], [3.039, 0.117, 0.147], .graphite, radius: 0.041)
        let release = phase(t, 0, 0.31)
        let drop = phase(t, 0.313, 0.943)
        let glassTop = 0.712 - 0.728 * drop
        box([0, glassTop - 0.356, 0.029], [2.779, 0.712, 0.052], .glass, radius: 0.021)
        box([0, glassTop - 0.013, 0.029], [2.768, 0.026, 0.056], .sky, radius: 0.012)
        let buckle = V3(-0.593, -0.446, 0.474)
        box(buckle, [0.279, 0.333, 0.149], .rubber, radius: 0.055)
        box(buckle + [0, 0.069 - 0.034 * release, 0.076], [0.209, 0.116, 0.039], .amber, radius: 0.017)
        let loop = buckle + [0.183 * release, 0.31 + 0.283 * release, 0]
        let guide = V3(1.331, 0.593, 0.454)
        // A lap and shoulder belt retract towards the outer pillar.
        let slide = phase(t, 0.31, 0.683)
        let pivot = loop + (guide - loop) * (0.861 * slide)
        box(pivot - [0, 0.106, 0], [0.154, 0.191, 0.047], .aluminum, radius: 0.02)
        box(pivot, [0.235, 0.111, 0.087], .graphite, radius: 0.039)
        for anchor in [guide, V3(1.331, -0.58, 0.454)] {
            rod(anchor, pivot, radius: 0.047, .ink)
        }
        box(guide, [0.166, 0.126, 0.149], .graphite, radius: 0.041)
    }
}
#endif
