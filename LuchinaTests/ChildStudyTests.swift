import simd
@testable import Luchina
import Testing

@Suite struct ChildStudyTests {
    private func parts(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) -> [SceneDrawing.Part] {
        scene.drawing(at: t).parts.filter { $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.00001 }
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
