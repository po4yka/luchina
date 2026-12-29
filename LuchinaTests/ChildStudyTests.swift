#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct ChildStudyTests {
    private func parts(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) -> [SceneDrawing.Part] {
        scene.drawing(at: t).parts.filter { $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.00001 }
    }

    @Test func schoolAgeHeadAndShouldersStayInPlaceDuringResponseCheck() throws {
        let heads = parts(.childResponse, 0, .skin, [0.29, 0.406, 0.342])
        let head = try #require(heads.first)
        let soles = parts(.childResponse, 0, .rubber, [0.151, 0.267, 0.04])
        let heel = try #require(soles.first)
        let length = heel.center.x + heel.size.z / 2 - head.center.x + head.size.y / 2
        #expect(abs(head.size.y / length - 203.0 / 1170.0) < 0.001)
        let shoulders = parts(.childResponse, 0, .teal, V3(repeating: 0.164))
        try #require(shoulders.count == 2)
        let span = simd_distance(shoulders[0].center, shoulders[1].center)
        #expect(abs(head.size.x / span - 145.0 / 262.0) < 0.001)
        let shoulder = try #require(shoulders.first { $0.center.z < 0 })
        let palm: V3 = [0.133, 0.131, 0.068]
        let before = try #require(parts(.childResponse, 0, .skin, palm).first)
        let after = try #require(parts(.childResponse, 1, .skin, palm).first)
        #expect(before.center.y > after.center.y)
        #expect(simd_distance(after.center, shoulder.center + [0, 0.116, 0]) < 0.0001)
        #expect(parts(.childResponse, 0, .porcelain, [0.364, 0.191, 0.078]).count == 1)
        #expect(parts(.childResponse, 1, .porcelain, [0.364, 0.191, 0.078]).isEmpty)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            #expect(parts(.childResponse, t, .skin, head.size).first?.center == head.center)
            #expect(parts(.childResponse, t, .teal, shoulder.size).map(\.center) == shoulders.map(\.center))
        }
    }

    @Test func headRollsOnItsSupportWhileFingertipsStayAtTheChin() throws {
        let size: V3 = [0.128, 0.11, 0.123]
        let start = try #require(parts(.childAirway, 0, .skin, size).first)
        let end = try #require(parts(.childAirway, 1, .skin, size).first)
        #expect(end.center.y > start.center.y)
        for frame in 0 ... 64 {
            let t = Float(frame) / 64
            let hair = try #require(parts(.childAirway, t, .leather, [0.303, 0.371, 0.301]).first)
            let normal = hair.rotation.inverse.act([0, 1, 0])
            let bottom = hair.center.y - simd_length(normal * hair.size / 2)
            #expect(abs(bottom - 0.075) < 0.0001)
            if t >= 0.42 {
                let jaw = try #require(parts(.childAirway, t, .skin, size).first)
                let tips = parts(.childAirway, t, .skin, V3(repeating: 0.034))
                let close = tips.map { jaw.rotation.inverse.act($0.center - jaw.center) }.filter { abs($0.x) < 0.02 }
                try #require(close.count == 2)
                #expect(close[0].x * close[1].x < 0)
                for tip in close {
                    let x = 2 * tip.x / size.x
                    let surface = -size.y / 2 * (1 - x * x).squareRoot()
                    #expect(abs(tip.y + 0.017 - surface) < 0.0001)
                    #expect(abs(tip.z) < 0.0001)
                }
            }
        }
    }

    @Test func heelStopsAtTheTrainingMarkerWithoutCompression() throws {
        let mark: V3 = [0.034, 0.28, 0.022]
        let sternum = try #require(parts(.childPalm, 0, .bone, mark).first)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let heel = try #require(parts(.childPalm, t, .skin, [0.119, 0.086, 0.113]).first)
            let gap = heel.center.y - heel.size.y / 2 - sternum.center.y - mark.z / 2
            #expect(gap >= -0.0001)
            #expect(parts(.childPalm, t, .bone, mark).first?.center == sternum.center)
            if t == 1 {
                let contact = sternum.rotation.inverse.act(heel.center - sternum.center)
                #expect(abs(gap) < 0.0001 && abs(contact.x) < 0.0001)
                #expect(contact.y > -mark.y / 2 && contact.y < 0)
            }
        }
    }

    @Test func bothPadViewsPreserveTheChildsLeftSide() throws {
        let trunks = parts(.childPads, 1, .sky, [0.47, 0.76, 0.316])
        let bands = VisualScene.childPads.drawing(at: 1).parts.filter { $0.tint == .blue }
        let pads = parts(.childPads, 1, .amber, [0.153, 0.191, 0.022])
        try #require(trunks.count == 2 && bands.count == 2 && pads.count == 2)
        for i in 0 ... 1 {
            let torso = trunks[i]
            let local = torso.rotation.inverse
            let arm = local.act(bands[i].center - torso.center)
            let pad = local.act(pads[i].center - torso.center)
            #expect(arm.x > 0)
            if i == 0 {
                #expect(pad.x > 0 && abs(pad.x - pads[i].size.x / 2 - 0.017) < 0.001)
                #expect(pad.z > torso.size.z / 2)
            } else {
                #expect(abs(pad.x) < 0.0001 && pad.z < -torso.size.z / 2)
                let blades = parts(.childPads, 1, .bone, [0.131, 0.2, 0.043])
                let locations = blades.map { local.act($0.center - torso.center) }.filter { abs($0.x) < 0.2 }
                try #require(locations.count == 2)
                #expect(locations[0].x < pad.x && locations[1].x > pad.x)
                #expect(locations.allSatisfy { abs($0.y - pad.y) < 0.015 })
            }
        }
    }

    @Test func frontAndBackMarkersStayOnTheirOwnSideThroughoutTheApproach() throws {
        let trunks = parts(.childPads, 0, .sky, [0.47, 0.76, 0.316])
        try #require(trunks.count == 2)
        for i in 0 ... 60 {
            let pads = parts(.childPads, Float(i) / 60, .amber, [0.153, 0.191, 0.022])
            try #require(pads.count == 2)
            let front = trunks[0].rotation.inverse.act(pads[0].center - trunks[0].center)
            let back = trunks[1].rotation.inverse.act(pads[1].center - trunks[1].center)
            #expect(front.x - pads[0].size.x / 2 >= 0.017 && abs(back.x) < 0.0001)
            #expect(front.z > trunks[0].size.z / 2 && back.z < -trunks[1].size.z / 2)
            if i == 0 {
                #expect(front.y - pads[0].size.y / 2 > trunks[0].size.y / 2)
                #expect(back.y - pads[1].size.y / 2 > trunks[1].size.y / 2)
            }
        }
    }
}
#endif
