import Foundation
import simd

private let verticalAxis = V3(0, 1, 0)

extension SceneDrawing {
    func recoverySegment(_ start: V3, _ length: Float, _ y: Float, _ z: Float) -> V3 {
        let dy = y - start.y, dz = z - start.z
        return [start.x + sqrt(max(0, length * length - dy * dy - dz * dz)), y, z]
    }

    func recoveryElbow(_ shoulder: V3, _ wrist: V3, _ pole: V3) -> V3 {
        let axis = simd_normalize(wrist - shoulder)
        let distance = simd_distance(wrist, shoulder)
        let along = (AdultFigure.upperArm * AdultFigure.upperArm - AdultFigure.forearm * AdultFigure.forearm + distance * distance) / (2 * distance)
        let perpendicular = simd_normalize(pole - axis * simd_dot(pole, axis))
        return shoulder + axis * along + perpendicular * sqrt(max(0, AdultFigure.upperArm * AdultFigure.upperArm - along * along))
    }

    mutating func recoveryHands(_ wrist: V3, _ direction: V3, _ normal: V3, _ side: Float) {
        let palm = simd_normalize(normal - direction * simd_dot(normal, direction))
        fingers(wrist: wrist, forward: direction, palm: palm, side: side, flex: 0.23)
    }

    /// Move the shoulder towards a hand that the straight arm cannot reach.
    func reachingShoulder(_ shoulder: V3, _ wrist: V3) -> V3 {
        let travel = wrist - shoulder
        let distance = simd_length(travel)
        return shoulder + travel / distance * min(AdultFigure.girdle, max(0, distance - AdultFigure.reach))
    }

    mutating func recoveryArm(_ shoulder: V3, _ wrist: V3, pole: V3, _ tint: SceneTint) {
        let joint = reachingShoulder(shoulder, wrist)
        recoveryArmLinks(joint, recoveryElbow(joint, wrist, pole), wrist, tint)
    }

    mutating func recoveryArmLinks(_ shoulder: V3, _ elbow: V3, _ wrist: V3, _ tint: SceneTint) {
        ball(shoulder, V3(repeating: 0.182), tint)
        limb(shoulder, elbow, width: AdultFigure.sleeve, overlap: 0.123, profile: .sleeve, tint: tint)
        let axis = simd_normalize(shoulder - elbow)
        rod(elbow + axis * 0.027, elbow + axis * 0.081, radius: 0.075, .fabric)
        ball(elbow, V3(repeating: AdultFigure.elbow), .skin)
        limb(elbow, wrist, width: AdultFigure.forearmWidth, overlap: 0.041, profile: .forearm, tint: .skin)
        let cuff: SceneTint = tint == .blue ? .amber : .sky
        rod(wrist + simd_normalize(elbow - wrist) * 0.033, wrist, radius: 0.055, cuff)
        ball(wrist, V3(repeating: 0.085), .skin)
    }

    mutating func recoveryTorso(
        _ hip: V3, _ frame: simd_quatf, _ tint: SceneTint, pelvis: simd_quatf? = nil, breath: Float = 0
    ) {
        func point(_ y: Float, _ z: Float = 0) -> V3 { hip + frame.act([0, y, z]) }
        ball(hip, [0.515, 0.302, 0.368], .graphite, rotation: pelvis ?? frame)
        turned(point(0.036), [0.517, 0.085, 0.366], .knuckle, .ink, rotation: frame)
        // Keep the back against its support as the front of the jacket moves with the ribs.
        let rise = 0.054 * breath
        turned(point(0.364, rise / 2), [AdultFigure.jacket, 0.773, 0.419 + rise], .jacket, tint, rotation: frame)
        turned(point(0.729), [0.274, 0.061, 0.261], .knuckle, .fabric, rotation: frame)
        rod(point(0.04, 0.18 + 0.91 * rise), point(0.35, 0.174 + 0.92 * rise), radius: 0.01, .slate)
        rod(point(0.35, 0.174 + 0.92 * rise), point(0.65, 0.209 + rise), radius: 0.01, .slate)
        box(point(0.6, 0.205 + rise), [0.039, 0.073, 0.022], .brass, radius: 0.009, rotation: frame)
    }

    mutating func recoveryLeg(_ hip: V3, _ knee: V3, _ ankle: V3) {
        limb(hip, knee, width: 0.269, overlap: 0.151, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.207, overlap: 0.081, profile: .shin, tint: .slate)
        ball(knee, V3(repeating: 0.208), .graphite)
        rod(ankle + simd_normalize(knee - ankle) * 0.09, ankle, radius: 0.083, .fabric)
    }

    mutating func recoveryShoe(_ ankle: V3, rotation: simd_quatf) {
        let sole = ankle + rotation.act([0.097, 0.085, 0])
        let shoe = rotation * simd_quatf(angle: -.pi / 2, axis: verticalAxis)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole - rotation.act([0.063, 0, 0]), [0.185, 0.391, 0.129], .shoe, .fabric, rotation: shoe)
        ball(ankle, [0.169, 0.166, 0.173], .fabric)
        contact([sole.x, 0, sole.z], width: 0.443, depth: 0.395, strength: max(0.05, 0.5 - ankle.y))
    }
}
