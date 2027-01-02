import Foundation
import simd

private let surfaceUp = V3(0, 1, 0)
private let acrossBank = V3(1, 0, 0)

extension SceneDrawing {
    mutating func coldGasp(_ t: Float) {
        rescueWater(-1.58, 1.58, depth: 2.92, ice: false, t: t)
        backFloat(t, center: 0, yaw: 1.04, scull: false, cold: true)
    }

    mutating func floatFirst(_ t: Float) {
        rescueWater(-1.63, 1.63, depth: 3.16, ice: false, t: t)
        backFloat(t, center: 0, yaw: 0.92, scull: true)
    }

    mutating func coldRecline(_ t: Float) {
        rescueWater(-1.65, 1.65, depth: 2.94, ice: false, t: t)
        backFloat(t, center: 0, yaw: .pi / 2, scull: false)
    }

    mutating func coldSupport(_ t: Float, alternate: Bool) {
        rescueWater(-1.22, 1.54, depth: 2.26, ice: false, t: t)
        let reach = phase(t, 0.07, 0.39)
        let load = alternate ? 0 : phase(t, 0.5, 0.89)
        let call = alternate ? phase(t, 0.25, 0.84) : 0
        let body = RescuePose([-0.31 + 0.224 * load, 0.042 + 0.298 * load, 0],
                              yaw: 0.99, pitch: -0.16 + 0.36 * load, gaze: -0.17 - 0.16 * call)
        rescueTorso(body, breathing: 0.31 * sin(t * .pi), speaking: call)
        rescueVoice(body.mouth, direction: [1, 0.38, 0.61], progress: call)
        let board = V3(0.194, 0.082 - 0.079 * load, 0.321)
        let turn = simd_quatf(angle: 0.99, axis: surfaceUp)
        group(visible: !alternate) { d in
            d.box(board, [1.37, 0.271, 0.554], .amber, radius: 0.113, rotation: turn)
            d.box(board, [1.388, 0.062, 0.562], .porcelain, radius: 0.026, rotation: turn)
            d.rescueRipple(board, load, radius: 0.699)
        }
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: 0.13, bend: 0.39)
            let rest = body.point(side * 0.48, -0.47, 0.207)
            let grip = board + turn.act([0.327 * side, 0.178, -0.11])
            let wrist = alternate ? rest : rest + (grip - rest) * reach + surfaceUp * (0.27 * sin(.pi * reach))
            rescueArm(body, side, wrist: wrist, pole: turn.act([side, -0.48, -0.25]),
                      along: turn.act([0, 0, 1]), palm: -surfaceUp, curl: 0.14 * reach)
        }
    }

    mutating func coldLanding(_ t: Float, alternate: Bool) {
        let edge: Float = alternate ? -2.1 : -0.96
        rescueBank(ice: false, edge: edge, width: 2.79 + edge, depth: 2.51)
        for i in -2 ... 2 {
            let root = V3(-2.51, 0.18, -0.72 + 0.087 * Float(i))
            rod(root, root + [0.092 * Float(i), 0.438 - 0.059 * abs(Float(i)), 0], radius: 0.033, .sage)
        }
        rescueWater(edge, 2.07, depth: 2.51, ice: false, t: t)
        let swim = alternate ? 0 : phase(t, 0.13, 0.93)
        let stroke = sin(swim * 4 * .pi)
        let chest = V3(0.22 - 0.69 * swim, 0.034 + 0.015 * stroke, 0)
        let body = RescuePose(chest, yaw: .pi / 2, pitch: -1.45, gaze: -1.32)
        rescueTorso(body, breathing: 0.35 * sin(.pi * t))
        for side: Float in [-1, 1] {
            let beat = side * stroke
            rescueLeg(body, side, flex: 0.13 + 0.17 * beat, bend: 0.23, spread: 0.16, foot: 0.48)
            let rest = body.point(side * (0.782 + 0.13 * beat), 0.31 * beat, -0.096)
            let bank = V3(edge + 0.092, 0.224, -0.315 * side)
            let sweep = phase(swim, 0.68, 1)
            let wrist = rest + (bank - rest) * sweep + surfaceUp * (0.22 * sin(.pi * sweep))
            rescueArm(body, side, wrist: wrist, pole: [0.39, -0.87, -side],
                      along: [-0.33 - sweep, 0, -side * (1 - sweep)], palm: -surfaceUp)
        }
        rescueRipple(chest, t, radius: 0.449)
    }

    mutating func coldHuddle(_ t: Float, alternate: Bool) {
        rescueWater(-1.86, 1.86, depth: 2.23, ice: false, t: t)
        let close = phase(t, 0.06, 0.82)
        for lane: Float in [0, -1, 1] {
            group(visible: lane == 0 || alternate) { d in
                let chest = V3(lane * (1.29 - 0.456 * close), 0.032, -0.13)
                let body = RescuePose(chest, yaw: -0.13 * lane, pitch: -0.19, gaze: -0.14,
                                      coat: lane == 0 ? .teal : .blue)
                d.rescueTorso(body, breathing: 0.28 * sin(.pi * t))
                for side: Float in [-1, 1] {
                    let panel = body.point(side * 0.137, -0.12, 0.196)
                    d.box(panel, [0.262, 0.46, 0.13], .amber, radius: 0.055, rotation: body.frame)
                    d.box(panel + body.frame.act([0, 0.115, 0.064]), [0.174, 0.066, 0.011], .porcelain,
                          radius: 0.005, rotation: body.frame)
                }
                d.box(body.point(0, -0.19, 0.268), [0.15, 0.06, 0.035], .graphite, radius: 0.012, rotation: body.frame)
                d.rescueRipple(chest, close, radius: 0.428)
                for side: Float in [-1, 1] {
                    d.rescueLeg(body, side, flex: 0.24 + 1.97 * close, bend: 0.34 + 1.84 * close,
                                spread: 0.15 * (1 - close), foot: 0.25)
                    let wrist = body.point(side * (0.638 - 0.297 * close), -0.49, 0.352)
                    d.rescueArm(body, side, wrist: wrist, pole: [0.21 * side, -1, -0.45],
                                along: [0, 0.11 + close, 0.63], palm: [-side, 0, 0])
                }
            }
        }
    }

    mutating func coldShelter(_ t: Float) {
        shelteredCare(t, observer: false, hospital: false, absent: false)
    }

    mutating func coldVest(_ t: Float, alternate: Bool) {
        rescueBank(ice: false, edge: 0.29, width: 1.65, depth: 1.71)
        rescueWater(0.29, 2.065, depth: 1.71, ice: false, t: t)
        let actor = Mannequin(x: -0.53, yaw: 0.29, shirt: .blue, shin: 0.05, thigh: 0.05,
                              lean: 0, gaze: 0.48, floorY: 0.18)
        let body = RescuePose(actor.chest, frame: actor.torso, look: actor.look, coat: actor.shirt)
        rescueTorso(body)
        let close = phase(t, 0.06, 0.7)
        let lock = phase(t, 0.72, 0.9)
        for side: Float in [-1, 1] {
            leg(actor, side: side)
            let panel = body.point(side * (0.305 - 0.17 * close), -0.183, 0.241)
            let frame = body.frame * simd_quatf(angle: -side * (1 - close) * 0.76, axis: surfaceUp)
            box(panel, [0.262, 0.668, 0.158], .amber, radius: 0.07, rotation: frame)
            box(panel + frame.act([0, 0.176, 0.079]), [0.174, 0.076, 0.011], .porcelain, radius: 0.005, rotation: frame)
            let buckle = body.point(side * (0.213 - 0.147 * close - 0.027 * lock), -0.265, 0.372)
            rod(panel + frame.act([side * 0.101, -0.082, 0.095]), buckle, radius: 0.034, .ink)
            box(buckle, [0.078, 0.085, 0.05], .graphite, radius: 0.017, rotation: body.frame)
            let wrist = buckle + body.frame.act([side * 0.156, -0.054, 0.057])
            rescueArm(body, side, wrist: wrist, pole: [side, -1, -0.13],
                      along: body.frame.act([-side, 0.27, 0]), palm: body.frame.act([0, 0, -1]), curl: 0.58)
        }
        for air in [false, true] {
            let bottom = V3(1.037, air ? 1.357 : -0.43, 0.041)
            let high: Float = air ? (alternate ? 0.332 : 0.68) : 0.214
            rod(bottom, bottom + surfaceUp * 0.77, radius: 0.078, .glass)
            rod(bottom, bottom + surfaceUp * high, radius: 0.044, air ? .gold : .blue)
            ball(bottom, V3(repeating: 0.237), air ? .gold : .blue)
            for i in 1 ... 5 {
                box(bottom + [0.088, 0.136 * Float(i), 0], [0.076, 0.023, 0.03], .slate, radius: 0.01)
            }
        }
        let boat = V3(1.61, 0.053 + 0.031 * sin(4 * t), 0)
        ball(boat, [0.72, 0.418, 1.52], .wood)
        ball(boat + [0, 0.093, 0], [0.634, 0.32, 1.27], .graphite)
        for side: Float in [-1, 1] {
            box(boat + [0, 0.254, side * 0.269], [0.525, 0.041, 0.136], .sand, radius: 0.019)
        }
    }
}

extension SceneDrawing {
    func coldBreath(_ t: Float) -> Float {
        let cycle = t * (6.24 - 2.87 * t)
        return (0.5 - 0.5 * cos(cycle * 2 * .pi)) * (1 - 0.71 * phase(t, 0.19, 0.83))
    }

    mutating func immersionBreath(_ t: Float, ice: Bool) {
        rescueWater(-1.16, 1.27, depth: 1.92, ice: ice, t: t)
        let gasp = coldBreath(t)
        let call = ice ? phase(t, 0.73, 0.94) : 0
        let chest = V3(-0.104, -0.071 + 0.057 * gasp + 0.127 * phase(t, 0.46, 0.89), 0)
        let body = RescuePose(chest, yaw: 0.83, pitch: -0.13, gaze: -0.045 - 0.24 * phase(t, 0.17, 0.86))
        rescueTorso(body, breathing: gasp, speaking: max(gasp, call))
        rescueRipple(chest, 0.37 + 0.43 * gasp, radius: 0.541)
        if ice {
            rescueVoice(body.mouth, direction: [1, 0.27, 0.41], progress: call)
            let patch = body.point(-0.169, -0.236, 0.17 + 0.05 * gasp)
            box(patch, [0.243, 0.498, 0.088], .glass, radius: 0.04, rotation: body.frame)
            for i in 0 ... 3 {
                let p = patch + body.frame.act([0.037 * sin(Float(i) * 3.8), Float(i) * 0.108 - 0.16, 0.032])
                ball(p, [0.127, 0.077, 0.046], .porcelain, rotation: body.frame)
            }
        }
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: 0.17, bend: 0.32, spread: 0.08)
            rescueArm(body, side, wrist: body.point(side * 0.548, -0.18, 0.344), pole: [0, -1, 0],
                      along: body.frame.act([side * 0.41, 0, 1]), palm: -surfaceUp)
        }
    }

    mutating func backFloat(_ t: Float, center: Float, yaw: Float, scull: Bool, breath: Float = 0, cold: Bool = false) {
        let rise = phase(t, 0.07, 0.73)
        let spread = phase(t, 0.12, 0.89)
        let chest = V3(center - 0.593 * rise * sin(yaw), 0.068 - 0.081 * rise, 0)
        let body = RescuePose(chest, yaw: yaw, pitch: -0.22 - 1.295 * rise, gaze: -0.31 - 1.21 * rise)
        rescueTorso(body, breathing: breath + (cold ? 1 : 0.54) * coldBreath(t), speaking: cold ? coldBreath(t) : 0)
        rescueRipple(chest, rise, radius: 0.444)
        for side: Float in [-1, 1] {
            let sweep: Float = scull ? side * sin(19 * t) * spread : 0
            let ankle = rescueLeg(body, side, flex: 0.194 - 0.099 * rise, bend: 0.256 - 0.103 * rise,
                                  spread: 0.071 + spread * 0.363, foot: 0.31 + sweep * 0.282)
            let reach = 0.452 + spread * 0.563
            let wrist = body.point(side * reach, -0.491 + spread * 0.465 + 0.154 * sweep, -0.031)
            rescueArm(body, side, wrist: wrist, pole: body.frame.act([side, -1, -0.24]),
                      along: body.frame.act([side, 0.391 * sweep, 0.13 * sweep]), palm: -surfaceUp)
            group(visible: scull && spread > 0.54) { d in
                d.rescueRipple(ankle, abs(sweep), radius: 0.175)
                d.rescueRipple(wrist, abs(sweep), radius: 0.196)
            }
        }
    }
}

extension SceneDrawing {
    mutating func iceBeacon(_ t: Float) { callFromBank(t, ice: true, pet: false) }
    mutating func petFromShore(_ t: Float) { callFromBank(t, ice: true, pet: true) }
    mutating func bankBeacon(_ t: Float) { callFromBank(t, ice: false, pet: false) }

    mutating func iceVoice(_ t: Float, alternate: Bool) {
        rescueBank(ice: true, edge: -3.02, width: 1.47)
        callerOnLand(phase(t, 0, 0.23), ice: true)
        let breath = coldBreath(min(1, t / 0.22)) * (1 - phase(t, 0.16, 0.22))
        let move = max(0, (t - 0.22) / 0.78)
        iceExit(move, floating: alternate, breath: breath)
        group(visible: alternate) { $0.backFloat(move, center: 0.814, yaw: -.pi / 2, scull: false, breath: breath) }
    }

    mutating func bankVoice(_ t: Float, alternate: Bool) {
        bankSection(t, ice: false)
        callerOnLand(phase(t, 0.04, 0.37), ice: false)
        backFloat(phase(t, 0.19, 1), center: 0.814, yaw: -.pi / 2, scull: alternate)
    }

    mutating func iceReach(_ t: Float, alternate: Bool) { poleRescue(t, ice: true, release: alternate) }
    mutating func bankReach(_ t: Float, alternate: Bool) { poleRescue(t, ice: false, release: alternate) }

    mutating func iceCast(_ t: Float, alternate: Bool) { rescueThrow(t, ice: true, ring: alternate) }
    mutating func bankCast(_ t: Float, alternate: Bool) { rescueThrow(t, ice: false, ring: alternate) }

    mutating func iceWait(_ t: Float) { waitAtBank(t, ice: true) }
    mutating func bankWait(_ t: Float) { waitAtBank(t, ice: false) }
}

private extension SceneDrawing {
    mutating func bankSection(_ t: Float, ice: Bool, extraBank: Float = 0) {
        rescueBank(ice: ice, width: 1.78 + extraBank)
        rescueWater(-0.7, 2.39, depth: 3.19, ice: ice, t: t)
        if ice {
            for i in 0 ... 7 {
                let f = Float(i)
                let z = -1.43 + 0.411 * f
                let lip = V3(2.45 + 0.075 * sin(f * 5), 0.028, z)
                box(lip, [0.436, 0.148, 0.427], .porcelain, radius: 0.035,
                    rotation: simd_quatf(angle: 0.22 * cos(f), axis: surfaceUp))
            }
        }
    }

    mutating func waitingSwimmer(_ chest: V3, t: Float) {
        let body = RescuePose(chest, yaw: -1.15, pitch: -0.29, gaze: -0.41)
        rescueTorso(body, breathing: 0.58 * coldBreath(t))
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: 0.196, bend: 0.417, spread: 0.136)
            rescueArm(body, side, wrist: body.point(0.747 * side, -0.178, 0.238),
                      pole: [0.06, -1, side], along: [-1, 0, side], palm: -surfaceUp)
        }
    }

    mutating func callFromBank(_ t: Float, ice: Bool, pet: Bool) {
        bankSection(t, ice: ice)
        let locate = phase(t, 0.23, 0.77)
        let lift = phase(t, 0, 0.25)
        let witness = shoreHelper(-1.55, lean: 0.06, low: false, gaze: 0.37, voice: locate)
        let phone = witness.head + [0.433 - 0.43 * lift, -0.395 + 0.364 * lift, 0.197]
        rescuePhone(phone)
        rescueArm(witness, -1, wrist: phone + [0.036, -0.138, 0.053], pole: [0.287, -1, 0.23],
                  along: surfaceUp, palm: [0, 0, -1], curl: 0.47)
        let point = witness.chest + [0.409 + 0.169 * locate, -0.48 + 0.346 * locate, -0.43]
        rescueArm(witness, 1, wrist: point, pole: [0, -1, -0.49], along: [1, -0.33, -0.47], palm: -surfaceUp)
        let post = V3(-0.961, 0.18, -0.949)
        for i in 0 ..< 7 {
            let p = post + surfaceUp * (0.213 * Float(i))
            rod(p, p + surfaceUp * 0.213, radius: 0.102, i.isMultiple(of: 2) ? .amber : .porcelain)
        }
        cylinder(post + [0, 1.512, 0], radius: 0.132, height: 0.064, .graphite)
        rescueVoice(witness.mouth, direction: [1, -0.39, -0.49], progress: locate)
        let chest = V3(0.97, 0.034 + 0.038 * sin(6 * t), 0)
        if pet {
            let neck = chest + [0, 0.026, 0]
            let head = neck + [-0.164, 0.178, 0]
            ball(neck + [0.311, -0.147, 0], [0.912, 0.421, 0.36], .sand)
            ball(neck, [0.334, 0.419, 0.33], .sand)
            cylinder(neck, radius: 0.193, height: 0.064, .blue)
            ball(head, [0.371, 0.391, 0.37], .sand)
            ball(head + [-0.184, -0.047, 0], [0.25, 0.154, 0.207], .bone)
            ball(head + [-0.291, -0.012, 0], [0.082, 0.064, 0.098], .ink)
            for side: Float in [-1, 1] {
                ball(head + [-0.147, 0.041, 0.091 * side], V3(repeating: 0.046), .ink)
                ball(head + [0.056, 0.043, side * 0.158], [0.154, 0.268, 0.091], .leather)
                let shoulder = neck + [0.108, -0.103, side * 0.112]
                let knee = shoulder + [0, -0.239, 0]
                let beat = 0.76 * sin(t * 14) * side
                rod(shoulder, knee, radius: 0.069, .sand)
                rod(knee, knee + [-0.262 * cos(beat), 0.262 * sin(beat), 0], radius: 0.049, .clay)
            }
        } else {
            waitingSwimmer(chest, t: t)
        }
        rescueRipple(chest, locate, radius: 0.69)
    }

    mutating func rescuePhone(_ p: V3) {
        box(p, [0.197, 0.356, 0.046], .ink, radius: 0.021)
        box(p + [0, 0, 0.026], [0.169, 0.321, 0.017], .blue, radius: 0.008)
        let a = p + [-0.043, 0.056, 0.042], b = p + [0.039, -0.051, 0.042]
        rod(a, b, radius: 0.017, .porcelain)
        for point in [a, b] {
            ball(point, [0.063, 0.041, 0.028], .porcelain)
        }
    }

    mutating func callerOnLand(_ call: Float, ice: Bool) {
        let helper = shoreHelper(ice ? -3.79 : -1.55, lean: 0.096, low: false, gaze: ice ? 0.39 : 0.606, voice: call)
        rescueVoice(helper.mouth, direction: [1, ice ? -0.4 : -0.74, 0], progress: call)
        for side: Float in [-1, 1] {
            rescueArm(helper, side, wrist: helper.chest + [0.302, -0.384 + 0.588 * call, -0.21 * side],
                      pole: [0.43, -1, -side], along: [1, 1 - call, 0], palm: [0, 0, side])
        }
    }

    mutating func poleRescue(_ t: Float, ice: Bool, release: Bool) {
        bankSection(t, ice: ice)
        let reach = phase(t, 0.038, 0.384)
        let grip = phase(t, 0.397, 0.494)
        let pull = phase(t, 0.523, 0.92)
        let open = release ? phase(t, 0.538, 0.673) : 0
        let separate = release ? phase(t, 0.679, 0.962) : 0
        let draw = release ? 0 : pull
        let helper = shoreHelper(-1.47, lean: 0.745 + 0.271 * reach - 0.36 * draw, low: true)
        let near = V3(-1.17 + 0.477 * reach - 0.526 * draw, 0.72 + 0.074 * draw, 0)
        let line = simd_normalize(V3(1, -0.317, 0))
        let start = near + [0.605 * separate, -0.37 * separate, 0]
        let tip = start + line * 1.664
        rod(start - line * 0.25, tip, radius: 0.024, ice ? .aluminum : .wood)
        for p in [start - line * 0.198, tip - line * 0.071] {
            rod(p, p + line * 0.052, radius: 0.027, .amber)
        }
        let chest = V3(1.303 + 0.605 * separate - 0.526 * draw, 0.052, 0)
        let body = RescuePose(chest, yaw: -.pi / 2, pitch: -0.118)
        rescueTorso(body)
        for side: Float in [-1, 1] {
            let hand = near + line * (side * 0.099) + V3(-0.106 * separate, 0.076 * separate, -0.128 * side * separate)
            rescueGrip(helper, side, on: hand, axis: line, palm: -surfaceUp, pole: [-0.22, -1, -side], curl: 1 - open)
            let resting = V3(0.953, 0.063, side * 0.414)
            let hold = tip + line * (-0.182 + 0.1 * side)
            let move = phase(t, 0.16, 0.401)
            rescueGrip(body, side, on: resting + (hold - resting) * move, axis: -line, palm: -surfaceUp,
                       pole: [0.15, -1, side], curl: grip)
            rescueLeg(body, side, flex: 0.058, bend: 0.195)
        }
        rescueRipple(chest, pull, radius: 0.443)
    }

    mutating func rescueThrow(_ t: Float, ice: Bool, ring: Bool) {
        bankSection(t, ice: ice)
        let wind = phase(t, 0, 0.16)
        let flight = min(1, max(0, (t - 0.16) / 0.291))
        let take = phase(t, 0.459, 0.595)
        let recline = ring ? 0 : phase(t, 0.573, 0.737)
        let taut = ring ? 0 : phase(t, 0.721, 0.808)
        let pull = ring ? 0 : phase(t, 0.815, 0.982)
        let helper = shoreHelper(-1.46, lean: 0.858 + 0.161 * wind - 0.302 * pull, low: true,
                                 voice: sinePulse(t, start: 0.456, end: 0.617))
        let near = V3(-0.849 - 0.249 * pull, 0.81 + 0.11 * pull, -0.084)
        let swing = V3(-1.193 + 0.557 * wind, 0.82 + 0.458 * wind, 0.455)
        let target = V3(ring ? 0.78 : 1.74, 0.065, ring ? 0.56 : 0.396)
        let tip = swing + (target - swing) * flight + surfaceUp * (3.56 * flight * (1 - flight))
        let follow = phase(t, 0.28, 0.595)
        let front = near + [0.19, -0.009, 0.107]
        let castHand = swing + (front - swing) * follow
        rescueGrip(helper, 1, on: near, axis: acrossBank, palm: -surfaceUp,
                   pole: [-0.33, -1, -0.51], curl: ring ? 0.13 : 1)
        rescueGrip(helper, -1, on: castHand, axis: acrossBank, palm: -surfaceUp, pole: [-0.13, -1, 0.72],
                   curl: 1 - phase(t, 0.095, 0.157) + (ring ? 0 : take))
        let chest = V3(0.797 - 0.781 * pull, 0.043 + 0.123 * (1 - recline), -0.306 * recline)
        let body = RescuePose(chest, yaw: 0, pitch: -0.067 - 1.384 * recline)
        rescueTorso(body)
        let cross = body.point(0, -0.157, 0.244)
        let hold = V3(chest.x, 0.066, 0.391) + (cross - V3(chest.x, 0.066, 0.391)) * take
        let tail = tip - acrossBank * (0.781 * pull)
        let l = hold - acrossBank * 0.214, r = hold + acrossBank * 0.214
        group(visible: !ring) { d in
            let anchor = near + (front - near) * follow
            d.rod(near, anchor + acrossBank * 0.017, radius: 0.022, .amber)
            let pass = phase(t, 0.38, 0.452)
            let left = anchor + (tip - anchor) * 0.51
            let right = anchor + (tip - anchor) * 0.78
            let a = left + (l - left) * pass
            let b = right + (r - right) * pass
            func segment(_ u: Float) -> V3 {
                let sag = (0.23 + 0.97 * pass) * (1 - taut) * u * (1 - u)
                let point = anchor + (a - anchor) * u
                return point + [0, -min(sag, max(0, point.y - 0.027)), 0.48 * sag]
            }
            for i in 0 ..< 12 {
                d.rod(segment(Float(i) / 12), segment(Float(i + 1) / 12), radius: 0.021, .amber)
            }
            d.rod(a, b, radius: 0.021, .amber)
            d.rod(b, tail, radius: 0.021, .amber)
            d.box(tail, [0.208, 0.136, 0.122], .amber, radius: 0.054)
            d.box(tail, [0.043, 0.139, 0.125], .porcelain, radius: 0.018)
            d.rescueVoice(helper.mouth, direction: [1, -0.71, 0.08], progress: take)
        }
        group(visible: ring) { d in
            let center = tip + [0.284 * (1 - flight), 0, 0]
            for i in 0 ..< 24 {
                func rim(_ j: Int) -> V3 {
                    let a = Float(j) * .pi / 12
                    return center + [0.279 * cos(a), 0, 0.279 * sin(a)]
                }
                let tint: SceneTint = i % 6 < 2 ? .porcelain : .amber
                d.rod(rim(i), rim(i + 1), radius: 0.074, tint)
                d.ball(rim(i), V3(repeating: 0.148), tint)
            }
        }
        for side: Float in [-1, 1] {
            let palm = body.frame.act([0, 0, -1])
            let rest = V3(chest.x + 0.591 * side, -0.042, 0.162)
            let grip = ring ? target + [side * 0.22, 0.037, -0.169] : hold + [side * 0.214, 0, 0]
            let pickup = rest + (grip - rest) * take
            rescueGrip(body, side, on: pickup, axis: -side * acrossBank, palm: palm,
                       pole: body.frame.act([side, -1, 0.41]), curl: take)
            rescueLeg(body, side, flex: 0.16, bend: 0.21, spread: 0.181, foot: 0.51)
        }
        group(visible: flight >= 1) { $0.rescueRipple(tail, take, radius: 0.405) }
        rescueRipple(chest, pull, radius: 0.426)
    }

    func sinePulse(_ t: Float, start: Float, end: Float) -> Float {
        sin(.pi * phase(t, start, end))
    }

    mutating func waitAtBank(_ t: Float, ice: Bool) {
        bankSection(t, ice: ice, extraBank: ice ? 0 : 1.07)
        let chest = V3(-0.212, 0.014 + 0.017 * sin(7 * t), 0)
        let body = RescuePose(chest, yaw: .pi / 2, pitch: -1.436)
        rescueTorso(body, breathing: 0.41 * coldBreath(t))
        let support = body.point(0, -0.08, -0.278)
        box(support, [0.386, 0.196, 1.236], .amber, radius: 0.088)
        for side: Float in [-1, 1] {
            let end = support + [0.196, 0.124, side * 0.556]
            rod(support + [0, 0, side * 0.556], end, radius: 0.097, .amber)
            rod(end, end + [0.365, 0, 0], radius: 0.097, .amber)
            rod(end + [0.176, 0, 0], end + [0.259, 0, 0], radius: 0.099, .porcelain)
        }
        let helper = shoreHelper(-1.392, lean: 1.185, low: true, gaze: 0.82)
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: 0.12, bend: 0.235, spread: 0.149)
            rescueArm(body, side, wrist: support + [0.375, 0.276, -0.556 * side],
                      pole: [0.35, -1, -side], along: [1, 0, -side], palm: -surfaceUp)
            let rest = helper.chest + [0.127, -0.572, -0.283 * side]
            let lift = ice && side < 0 ? phase(t, 0.11, 0.583) : 0
            let phone = helper.head + [0.042, -0.105, 0.25]
            let wrist = rest + (phone + [0.04, -0.09, 0.024] - rest) * lift
            rescueArm(helper, side, wrist: wrist, pole: [-0.55, -1, -side],
                      along: [0.86 * (1 - lift), -0.21 + lift, 0], palm: [0, 0, side], curl: 0.41 * lift)
            if ice && side < 0 { rescuePhone(wrist + [-0.04, 0.09, -0.024]) }
        }
        rescueRipple(chest, t, radius: 0.394)
        if ice {
            rescueVoice(helper.head + [0, 0, 0.225], direction: [-1, 0.48, 0], progress: phase(t, 0.6, 0.91))
        } else {
            let gait = FootTravel(phase(t, 0.036, 0.968), distance: 1.286, count: 3)
            walker(at: [-3.11, 0.18, -0.936], gait: gait, shirt: .clay, pitch: 0.511)
        }
    }
}

extension SceneDrawing {
    mutating func iceCollar(_ t: Float) {
        immersionBreath(t, ice: true)
    }

    mutating func iceLip(_ t: Float, alternate: Bool) {
        let clear = alternate ? phase(t, 0.41, 0.714) : 0, sink = alternate ? phase(t, 0.356, 0.423) : 0
        iceShelf(t, clear: clear, sink: sink)
        var person = (alternate ? Self.pushingIce : Self.leavingWater).at(t)
        let kick = alternate ? 0 : phase(t, 0.374, 0.43) * (1 - phase(t, 0.6, 0.7)), afloat = alternate ? 1 : 1 - phase(t, 0.33, 0.4)
        for side in BodyPose.Side.allCases {
            let beat = side.sign * (0.1 * kick * sin(46 * t) + 0.035 * afloat * sin(17 * t))
            person.pose[foot: side].ankle += CPRPoses.yaw(-.pi / 2).act([0, beat * kick, beat * (1 - kick)]) * person.scale
        }
        self.person(person)
        for side in BodyPose.Side.allCases {
            let ankle = person.pose[foot: side].ankle, wrist = person.pose[side].wrist
            group(visible: kick > 0.1) { $0.rescueRipple([ankle.x, 0, ankle.z], 0.5 + 0.5 * sin(46 * t) * side.sign, radius: 0.169) }
            let near = 1 - phase(wrist.y, 0.18, 0.3), held = { (edge: Float) in 1 - phase(wrist.x, edge - 0.16, edge) }
            contact([wrist.x - 0.03, 0.13, wrist.z], width: 0.34, depth: 0.2, strength: 0.5 * near * simd_mix(held(0), held(-0.562), sink))
        }
        let chest = person.joints.position("spine01"), hips = person.pose.hips
        contact([(chest.x + hips.x) / 2, 0.13, 0], width: 1.1, depth: 0.6, strength: alternate ? 0 : 0.5 * phase(t, 0.62, 0.82))
        group(visible: hips.y < 0.1) { $0.rescueRipple([max(0.3, chest.x), 0, 0], t, radius: 0.36) }
    }

    private static func swimmer(_ x: Float, _ height: Float, pitch: Float, yaw: Float = -.pi / 2, chest: Float = 0, look: Float = 0.1, bend: Float = 0.2,
                                hands: (left: V3, right: V3), flat: Float) -> ScenePerson {
        let scale: Float = 1.2, front = CPRPoses.yaw(yaw)
        var pose = BodyPose.stretched(CPRPoses.tilt(pitch), hips: [0, height / scale, 0], look: CPRPoses.tilt(look), bend: bend, spread: 0.07)
        pose.chest = CPRPoses.tilt(pitch - chest)
        var person = ScenePerson(.helper, pose, at: [x, 0, 0], yaw: yaw, scale: scale, gear: [.jacket: .teal, .hat: .amber], expression: .attention)
        for side in BodyPose.Side.allCases {
            person.touch(side, side == .left ? hands.left : hands.right, fingers: front.act([-0.25 * side.sign * flat, 0, 1]), palm: [0, -1, 0],
                         elbow: front.act([side.sign, -0.25, -0.3 - 0.3 * flat]), curl: BodyPose.softHand * (1 - 0.6 * flat))
        }
        return person
    }

    private static let turning: [(Float, ScenePerson)] = [
        (0, swimmer(0.3, -0.56, pitch: 0.06, yaw: -0.123, hands: ([0.72, -0.07, 0.3], [-0.08, -0.07, 0.34]), flat: 0)),
        (0.024, swimmer(0.3, -0.56, pitch: 0.06, yaw: -0.123, hands: ([0.72, -0.07, 0.3], [-0.08, -0.07, 0.34]), flat: 0)),
        (0.2, swimmer(0.33, -0.56, pitch: 0.1, hands: ([0.02, -0.05, 0.4], [0.02, -0.05, -0.4]), flat: 0)),
        (0.28, swimmer(0.33, -0.48, pitch: 0.18, hands: ([-0.16, 0.24, 0.3], [-0.16, 0.24, -0.3]), flat: 0.5)),
        (0.362, swimmer(0.34, -0.36, pitch: 0.34, hands: ([-0.3, 0.13, 0.23], [-0.3, 0.13, -0.23]), flat: 1))
    ]

    private static let leavingWater: PersonMove = {
        let flat = { (x: Float, height: Float, left: Float, right: Float) in
            swimmer(x, height, pitch: 1.5, chest: 0.22, look: 0.75, bend: 0.04, hands: ([left, 0.13, 0.27], [right, 0.13, -0.27]), flat: 1)
        }
        return PersonMove(turning + [
            (0.5, swimmer(0.48, -0.08, pitch: 1.1, chest: 0.2, look: 0.5, hands: ([-0.3, 0.13, 0.23], [-0.3, 0.13, -0.23]), flat: 1)),
            (0.6, flat(0.38, 0.12, -0.3, -0.3)),
            (0.68, flat(0.1, 0.25, -0.92, -0.3)),
            (0.75, flat(-0.28, 0.258, -0.92, -1.28)),
            (0.82, flat(-0.66, 0.258, -1.66, -1.28)),
            (0.89, flat(-1.04, 0.258, -1.66, -2.02)),
            (0.96, flat(-1.38, 0.258, -2.34, -2.02)),
            (1, flat(-1.46, 0.258, -2.34, -2.3))
        ])
    }()

    private static let pushingIce = PersonMove(turning + [
        (0.423, swimmer(0.33, -0.54, pitch: 0.16, hands: ([-0.16, 0.056, 0.2], [-0.16, 0.056, -0.2]), flat: 0.6)),
        (0.714, swimmer(0.28, -0.54, pitch: 0.16, hands: ([-0.06, 0.056, 0.7], [-0.06, 0.056, -0.7]), flat: 0)),
        (0.84, swimmer(0.02, -0.54, pitch: 0.24, hands: ([-0.42, 0.06, 0.34], [-0.42, 0.06, -0.34]), flat: 0)),
        (0.989, swimmer(-0.16, -0.5, pitch: 0.3, hands: ([-0.78, 0.13, 0.23], [-0.78, 0.13, -0.23]), flat: 1))
    ], lift: 0.12)

    private mutating func iceShelf(_ t: Float, clear: Float, sink: Float) {
        rescueWater(-0.562, 2.43, depth: 2.552, ice: true, t: t)
        box([-1.792, 0.018, 0], [2.46, 0.174, 2.99], .sky, radius: 0.036)
        box([-1.792, 0.114, 0], [2.46, 0.031, 2.99], .porcelain, radius: 0.014)
        for i in 0 ..< 5 {
            let track = V3(-0.85 - 0.431 * Float(i), 0.133, i.isMultiple(of: 2) ? -0.168 : 0.168)
            ball(track, [0.271, 0.011, 0.132], .silver)
            ball(track - [0.186, 0, 0], [0.094, 0.01, 0.118], .silver)
        }
        for side: Float in [-1, 1] {
            let piece = V3(-0.281 - 0.052 * clear, 0.051 - 0.073 * sink, side * (0.341 + 0.64 * clear))
            let tilt = simd_quatf(angle: side * 0.337 * clear, axis: surfaceUp)
            box(piece, [0.562, 0.156, 0.681], .porcelain, radius: 0.024, rotation: tilt)
            box(piece + [0.247, -0.044, 0], [0.052, 0.077, 0.61], .sky, radius: 0.017, rotation: tilt)
        }
    }

    mutating func iceExit(_ t: Float, floating: Bool, breath: Float) {
        iceShelf(t, clear: 0, sink: 0)
        let turn = phase(t, 0.024, 0.21), brace = phase(t, 0.198, 0.362), kick = phase(t, 0.374, 0.645), move = phase(t, 0.588, 0.984)
        let chest = V3(0.325 - 0.33 * kick - 1.995 * move, 0.072 + 0.137 * brace + 0.148 * kick, 0)
        let body = RescuePose(chest, yaw: -0.123 - 1.448 * turn, pitch: 0.114 + 1.415 * kick, gaze: -0.09 + 0.593 * kick)
        group(visible: !floating) { $0.rescueTorso(body, breathing: breath) }
        for side: Float in [-1, 1] {
            let rest = body.point(side * 0.563, -0.181, 0.112), support = V3(-0.253 - 1.952 * move, 0.18, side * 0.352)
            let wrist = rest + (support - rest) * brace + surfaceUp * (0.273 * sin(.pi * brace))
            group(visible: !floating) { d in
                d.rescueArm(body, side, wrist: wrist, pole: [0, 0.112, side], along: [-1, 0, 0], palm: -surfaceUp, curl: 0.02)
                let beat = side * sin(t * 46) * sin(.pi * kick)
                let ankle = d.rescueLeg(body, side, flex: 0.229 * (1 - kick) + 0.295 * beat,
                                        bend: 0.34 * (1 - kick) + 0.29 * abs(beat), spread: 0.044, foot: 0.789 + 0.43 * kick)
                d.group(visible: kick > 0.41 && kick < 1) { $0.rescueRipple(ankle, abs(beat), radius: 0.169) }
            }
            contact([wrist.x, 0.13, wrist.z], width: 0.465, depth: 0.244, strength: floating ? 0 : 0.51 * brace)
        }
        contact([chest.x + 0.208, 0.13, 0], width: 1.169, depth: 0.743, strength: floating ? 0 : 0.491 * move)
        group(visible: !floating && move < 0.62) { $0.rescueRipple([max(0.315, chest.x), 0, 0], t, radius: 0.36) }
    }

    mutating func iceRoll(_ t: Float) {
        rescueBank(ice: true, edge: -1.289, width: 0.599, depth: 3.22)
        box([0.109, 0.021, 0], [2.796, 0.165, 3.223], .sky, radius: 0.05)
        box([0.109, 0.115, 0], [2.796, 0.029, 3.223], .porcelain, radius: 0.012)
        rescueWater(1.501, 2.586, depth: 2.916, ice: true, t: t)
        let roll = phase(t, 0.021, 0.98)
        let angle = 2 * Float.pi * roll
        let turn = simd_quatf(angle: angle, axis: [0, 0, 1])
        let frame = turn * simd_quatf(angle: .pi / 2, axis: acrossBank)
        let tilt = abs(sin(angle))
        let support = 0.211 + 0.219 * tilt
        let center = V3(1.046 - 1.881 * roll, 0.13 + support, 0.481)
        let look = frame * simd_quatf(angle: 0.81 * max(0, cos(angle)), axis: surfaceUp)
        let body = RescuePose(center, frame: frame, look: look, coat: .teal)
        rescueTorso(body)
        for side: Float in [-1, 1] {
            rescueLeg(body, side, foot: 1.22)
            let wrist = body.point(0.347 * side, -0.737, 0.012)
            rescueArm(body, side, wrist: wrist, pole: frame.act([0.15 * side, 0, -1]),
                      along: frame.act([0, -1, 0]), palm: frame.act([-side, 0, 0]))
        }
        let supportX = center.x - 0.154 * sin(2 * angle)
        contact([supportX, 0.13, 0.264], width: 0.989 - 0.486 * tilt, depth: 1.301, strength: 0.61)
        contact([supportX, 0.13, -0.647], width: 0.74 - 0.211 * tilt, depth: 1.57, strength: 0.42)
    }

    mutating func iceScull(_ t: Float) {
        rescueWater(-1.479, 1.586, depth: 2.849, ice: true, t: t)
        for side: Float in [-1, 1] {
            box([side < 0 ? -1.563 : 1.675, 0.018, 0], [0.192, 0.172, 2.893], .porcelain, radius: 0.027)
        }
        backFloat(t, center: 0, yaw: .pi / 2, scull: true)
    }

    mutating func iceAftercare(_ t: Float, alternate: Bool) {
        shelteredCare(t, observer: true, hospital: true, absent: alternate)
    }

    mutating func bankLayers(_ t: Float) {
        shelteredCare(t, observer: true, hospital: false, absent: false)
    }
}

private extension SceneDrawing {
    mutating func shelteredCare(_ t: Float, observer: Bool, hospital: Bool, absent: Bool) {
        let air = absent ? 0 : 0.581 * (1 - cos(11 * t))
        let change = absent ? 0 : phase(t, 0.196, 0.418)
        let dry = absent ? 0 : phase(t, 0.43, 0.658)
        let cover = absent ? 0 : phase(t, 0.671, 0.957)
        let floor: Float = 0.081
        let cloth = V3(-0.632 + 0.527 * dry, 0.632 + 0.035 * air, 0.327)
        box([0.048, -0.009, 0], [4.169, 0.18, 3.071], .wood, radius: 0.069)
        contact([0.048, -0.099, 0], width: 4.83, depth: 3.57)
        box([0, 0.114, 0.339], [3.065, 0.066, 1.319], .fabric, radius: 0.032)
        let chest = V3(-0.614, 0.358, 0.324)
        let body = RescuePose(chest, yaw: .pi / 2, pitch: -.pi / 2)
        rescueTorso(body, breathing: air)
        for side: Float in [-1, 1] {
            rescueLeg(body, side, flex: -0.047, bend: 0.043)
            rescueArm(body, side, wrist: body.point(side * 0.376, -0.728, -0.094),
                      pole: [0, -0.32, -side], along: acrossBank, palm: [0, 0, side])
        }
        contact([0.131, 0.147, 0.334], width: 2.889, depth: 1.013, strength: 0.61)
        if observer {
            let gaze = 0.68 + 0.218 * phase(t, 0.051, 0.238)
            let frame = simd_quatf(angle: 0.623, axis: acrossBank)
            let helper = RescuePose([-0.434, 1.278, -0.484], frame: frame,
                                    look: simd_quatf(angle: gaze, axis: acrossBank), coat: .blue)
            rescueTorso(helper)
            for side: Float in [-1, 1] {
                let hip = helper.point(0.146 * side, -0.64, 0)
                let knee = V3(hip.x, floor + 0.122, hip.z + 0.137)
                let ankle = knee - [0, 0, 0.553]
                recoveryLeg(hip, knee, ankle)
                ball(ankle, [0.19, 0.214, 0.344], .rubber)
                contact([knee.x, floor, knee.z], width: 0.369, depth: 0.46)
                let watch = phase(t, 0.02, 0.231)
                let rest = helper.point(0.33 * side, -0.4, 0.169 + 0.224 * watch)
                let wipe = absent ? 0 : phase(t, 0.311, 0.433) - phase(t, 0.658, 0.796)
                let hand = cloth + [side * 0.094 - 0.061, 0.112, -0.409]
                let wrist = rest + (hand - rest) * wipe
                rescueArm(helper, side, wrist: wrist, pole: [side, -1, -0.18],
                          along: [0.21 * wipe, -0.34, 1], palm: -surfaceUp, curl: 0.141 * wipe)
            }
        } else {
            let p = V3(-1.525, 0.341 + 0.221 * phase(t, 0.02, 0.17), -0.312)
            rescuePhone(p)
            rescueVoice(p, direction: [0.14, 1, 0], progress: phase(t, 0.063, 0.242))
        }
        group(visible: !absent) { d in
            let lift = sin(change * .pi)
            let coat = V3(-0.356 + 1.943 * change, 0.635 + 0.479 * lift - 0.475 * change, 0.32 + 0.752 * change)
            d.box(coat, [0.703, 0.116, 0.604], .blue, radius: 0.055)
            for side: Float in [-1, 1] {
                d.box(coat + [0, -0.024, side * 0.304], [0.563, 0.123, 0.143], .blue, radius: 0.06)
                d.ball(coat + [0.177 * side, 0.062, 0.106], [0.174, 0.036, 0.098], .water)
            }
            d.rod(coat + [-0.347, 0.063, 0], coat + [0.347, 0.063, 0], radius: 0.014, .silver)
            d.group(visible: dry > 0 && dry < 1) { layer in
                layer.box(cloth, [0.294, 0.073, 0.674], .porcelain, radius: 0.033)
                layer.box(cloth + [0.086, 0.04, 0], [0.041, 0.015, 0.657], .sky, radius: 0.006)
            }
            d.group(visible: cover > 0) { layer in
                let length = 0.104 + cover * 1.696
                let top = V3(-0.718 + length / 2, 0.628 + 0.042 * air, 0.322)
                layer.box(top, [length, 0.096, 0.815], .amber, radius: 0.041)
                for side: Float in [-1, 1] {
                    let edge = top + [0, -0.143, side * 0.423]
                    let tilt = simd_quatf(angle: -side * 0.294, axis: acrossBank)
                    layer.box(edge, [length, 0.349, 0.091], .amber, radius: 0.042, rotation: tilt)
                }
                let roll = top + [length / 2, 0.079, 0]
                layer.rod(roll - [0, 0, 0.447], roll + [0, 0, 0.447], radius: 0.116 - 0.067 * cover, .gold)
                layer.box(top - [length / 2 - 0.063, -0.049, 0], [0.046, 0.015, 0.791], .porcelain, radius: 0.006)
            }
        }
        if hospital {
            let p = V3(1.383, 0.584, -0.975)
            box(p, [1.104, 1.003, 0.674], .porcelain, radius: 0.047)
            box(p + [0, 0.529, 0], [1.13, 0.063, 0.71], .slate, radius: 0.024)
            box(p + [0, -0.304, 0.336], [0.277, 0.396, 0.032], .blue, radius: 0.012)
            let emblem = p + [0, 0.215, 0.341]
            let size = 0.319 + 0.089 * phase(t, 0.342, 0.63)
            box(emblem, [size, 0.108, 0.039], .teal, radius: 0.018)
            box(emblem, [0.109, size, 0.041], .teal, radius: 0.019)
            for side: Float in [-1, 1] {
                box(p + [0.347 * side, -0.106, 0.345], [0.161, 0.177, 0.033], .sky, radius: 0.014)
                group(visible: absent && t > 0.22) { d in
                    let card = V3(-1.486 + side * 0.268, 0.695 + 0.29 * phase(t, 0.22, 0.52), -0.573)
                    d.box(card, [0.478, 0.759, 0.062], .porcelain, radius: 0.029)
                    let scale: Float = side < 0 ? 1 : 0.677
                    d.ball(card + [0, 0.173 * scale, 0.069], V3(repeating: 0.166 * scale), .blue)
                    d.box(card + [0, -0.063 * scale, 0.043], [0.211 * scale, 0.261 * scale, 0.081],
                          .blue, radius: 0.031)
                    d.box(card + [0, -0.036 * scale, 0.089], [0.141, 0.047, 0.016], .amber, radius: 0.007)
                    d.box(card + [0, -0.036 * scale, 0.091], [0.047, 0.139, 0.018], .amber, radius: 0.008)
                }
            }
        } else {
            for side: Float in [-1, 1] {
                let left = V3(side * 1.862, floor, -1.339)
                rod(left, left + [0, 1.268, 0], radius: 0.068, .wood)
                rod(left + [0, 1.268, 0], [0, 1.811, -1.339], radius: 0.095, .slate)
            }
        }
    }
}
