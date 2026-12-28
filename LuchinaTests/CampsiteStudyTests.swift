#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct CampsiteStudyTests {
    private typealias Part = SceneDrawing.Part
    private let tolerance: Float = 0.0001

    private func visible(_ scene: VisualScene, _ t: Float, alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    @Test func theGroundCheckFinishesBeforeSetupAndTheRiverCanOvertopTheDebris() throws {
        #expect(!visible(.campDaylight, 0.35).contains { $0.tint == .blue })
        let pitched = visible(.campDaylight, 0.94)
        #expect(pitched.filter { $0.tint == .blue }.count == 2)
        let sun = try #require(pitched.first { $0.tint == .gold && $0.shape == .ball })
        #expect(sun.center.y > sun.size.y / 2)
        let low = visible(.creekRise, 0)
        let island = try #require(low.first { $0.tint == .sage && $0.shape == .ball })
        let branches = low.filter { $0.tint == .sand && $0.shape == .cylinder }
        let mark = try #require(branches.map { $0.center.y + $0.size.x / 2 }.max())
        let high = try #require(visible(.creekRise, 1).first { $0.tint == .water })
        let start = try #require(low.first { $0.tint == .water })
        #expect(start.size.y < island.center.y + island.size.y / 2)
        #expect(high.size.y > mark && high.size.y > island.center.y + island.size.y / 2)
    }

    @Test func waterCollectsBelowTheTentAndTheMatchCanReachTheTinder() throws {
        let site = visible(.tentAspect, 1)
        let floor = try #require(site.first { $0.tint == .sand && $0.shape != .cylinder })
        let pool = try #require(site.first { $0.tint == .water && $0.shape == .ball })
        #expect(pool.center.y + pool.size.y / 2 < floor.center.y - floor.size.y / 2)
        let pile = visible(.woodLayers, 0.874)
        let match = try #require(pile.first { $0.tint == .clay })
        let kindling = pile.filter { $0.tint == .wood && $0.size.x == 0.104 }
        try #require(kindling.count == 2)
        for stick in kindling {
            let local = stick.rotation.inverse.act(match.center - stick.center)
            #expect(simd_length(SIMD2(local.x, local.z)) > (stick.size.x + match.size.x) / 2)
        }
        let tinder = try #require(pile.first { $0.tint == .wood && $0.size.x == 0.044 })
        #expect(match.center.y - match.size.y / 2 <= tinder.center.y + tinder.size.x / 2)
    }

    @Test func aBanOrWindNeverLightsTheMatchesAndOnlyThePermittedNewPitGetsDeeper() throws {
        for alternate in [false, true] {
            for frame in 0 ... 20 {
                let t = Float(frame) / 20
                let veto = visible(.fireVeto, t, alternate: alternate)
                #expect(!veto.contains { ($0.tint == .amber || $0.tint == .gold) && $0.shape != .cylinder })
                let floor = try #require(visible(.clearRing, t, alternate: alternate).first { $0.tint == .slate })
                if !alternate || frame < 10 { #expect(abs(floor.size.y - 0.333) < tolerance) }
                if alternate && frame == 20 { #expect(floor.size.y < 0.01) }
            }
        }
    }

    @Test func theClearanceGaugeTracksThreeFlameHeights() throws {
        for frame in 0 ... 20 {
            let parts = visible(.fireClearance, Float(frame) / 20)
            let heights = parts.filter { $0.tint == .amber && $0.center.x > 1 && $0.shape != .cylinder }
            let main = try #require(heights.map(\.size.y).max())
            let scale = parts.filter { $0.shape == .cylinder && $0.center.x > 1.6 && $0.size.x == 0.048 }
            let gauge = scale.filter { $0.rotation.act([0, 1, 0]).y > 1 - tolerance }
            let ticks = scale.filter { abs($0.rotation.act([0, 1, 0]).y) < tolerance }
            #expect(ticks.count == 4)
            #expect(gauge.count == 3)
            #expect(gauge.allSatisfy { abs($0.size.y - main) < tolerance })
            #expect(abs(gauge.map(\.size.y).reduce(0, +) - 3 * main) < tolerance)
        }
    }

    @Test func theAdultAndToolsAreInPlaceBeforeAnyFlame() throws {
        var lit = false
        for frame in 0 ... 40 {
            let parts = visible(.toolsFirst, Float(frame) / 40)
            let water = try #require(parts.first { $0.tint == .water })
            let blade = try #require(parts.first { $0.tint == .aluminum && $0.size.x == 0.445 })
            #expect(parts.contains { $0.tint == .skin })
            if parts.contains(where: { $0.tint == .gold }) {
                lit = true
                #expect(abs(water.center.y - 0.511) < tolerance)
                #expect(abs(blade.center.y - 0.034) < tolerance)
            }
        }
        #expect(lit)
    }

    @Test func theCallSymbolAppearsForBothHazardsAndNoShovelMovesDuringTheAlert() {
        for scene in [VisualScene.brushAlarm, .rimAlarm] {
            for ember in [false, true] {
                let before = visible(scene, 0.18, alternate: ember)
                let after = visible(scene, 0.71, alternate: ember)
                func call(_ parts: [Part]) -> Bool {
                    parts.contains { $0.tint == .clay && $0.shape == .cylinder && $0.center.x > 1 }
                }
                #expect(!call(before) && call(after))
                #expect(after.contains { $0.tint == .clay && $0.shape == .ball } == ember)
                let parked = before.filter { $0.tint == .aluminum }.map(\.center)
                #expect(parked == after.filter { $0.tint == .aluminum }.map(\.center))
                #expect(parked.isEmpty == (scene == .brushAlarm))
                // Both people stop well clear of the fire before the symbol appears.
                func people(_ t: Float) -> [Float] {
                    visible(scene, t, alternate: ember).filter { $0.shape == .turned(.jacket) }.map(\.center.x)
                }
                #expect(people(0.18).count == 2)
                #expect(zip(people(0.18), people(0.59)).allSatisfy { $1 > $0 + 1.1 })
                #expect(people(0.59) == people(1))
                // The ground continues behind the people. At its edge, they seem to stand in the air.
                let rear = before.filter { $0.tint == .sand }.map { $0.center.z - $0.size.z / 2 }.min() ?? 0
                #expect(before.filter { $0.shape == .turned(.jacket) }.allSatisfy { $0.center.z - rear > 0.4 })
                #expect(!call(visible(scene, 0.59, alternate: ember)))
            }
        }
    }

    @Test func rainAndSnowLeaveTheBuriedEmbersVisibleBelowTheWetLayer() throws {
        for snow in [false, true] {
            let parts = visible(.buriedGlow, 1, alternate: snow)
            let patch = try #require(parts.first { $0.size.x > 2 && $0.shape == .ball })
            #expect(patch.tint == (snow ? .porcelain : .water))
            let coals = parts.filter { $0.tint == .amber }
            #expect(coals.count == 5)
            #expect(coals.allSatisfy { $0.center.y + $0.size.y / 2 < patch.center.y - patch.size.y / 2 })
        }
    }

    @Test func theScraperTouchesTheLogBeforeFragmentsMoveAndDumpsThemIntoWater() throws {
        func chips(_ parts: [Part]) -> [Part] { parts.filter { $0.size == [0.111, 0.115, 0.119] } }
        let initial = chips(visible(.scrapeLogs, 0))
        try #require(initial.count == 5)
        for frame in 0 ... 100 {
            let parts = visible(.scrapeLogs, Float(frame) / 100)
            let blade = try #require(parts.first { $0.tint == .aluminum && $0.size.x == 0.445 })
            let edge = blade.center + blade.rotation.act([0, -0.016, 0.24])
            let split = try #require(parts.first { $0.tint == .wood && $0.size.x == 1.718 })
            for (start, chip) in zip(initial, chips(parts)) where chip.center.x > start.center.x {
                #expect(abs(edge.y - split.center.y - split.size.y / 2) < tolerance)
                #expect(abs(edge.z - chip.center.z) < blade.size.x / 2)
                if chip.center.y == start.center.y { #expect(abs(chip.center.x - edge.x - 0.054) < tolerance) }
            }
            if frame == 100 {
                let water = try #require(parts.first { $0.tint == .water })
                #expect(chips(parts).allSatisfy { $0.center.y - $0.size.y / 2 < water.center.y + water.size.y / 2 })
                #expect(!parts.contains { $0.tint == .clay })
            }
        }
    }

    @Test func theBackOfTheHandFacesTheAshAndWithdrawsBeforeMoreWater() throws {
        for cold in [false, true] {
            var sawHand = false
            var poured = false
            for frame in 0 ... 100 {
                let parts = visible(.ashHover, Float(frame) / 100, alternate: cold)
                let hand = parts.filter { $0.tint == .skin || $0.tint == .nail }
                let jet = parts.contains { $0.tint == .sky && $0.shape == .cylinder }
                if jet { poured = true }
                if hand.isEmpty { continue }
                sawHand = true
                #expect(!jet)
                let ash = try #require(parts.filter { $0.tint == .graphite && $0.shape == .ball }
                    .map { $0.center.y + $0.size.y / 2 }.max())
                #expect(hand.allSatisfy { $0.center.y - 0.5 * $0.size.max() > ash })
                let nails = hand.filter { $0.tint == .nail }
                #expect(nails.filter { $0.rotation.act([0, 0, 1]).y < -0.7 }.count == 4)
            }
            #expect(sawHand && poured != cold)
        }
    }

    @Test func anExtraPourOnlyFollowsTheWarmExample() {
        for cold in [false, true] {
            var flowing = false
            var pours = 0
            for frame in 0 ... 100 {
                let parts = visible(.pourAgain, Float(frame) / 100, alternate: cold)
                let jet = parts.contains { $0.tint == .sky && $0.shape == .cylinder }
                if jet && !flowing { pours += 1 }
                flowing = jet
            }
            #expect(pours == (cold ? 1 : 2))
            for t: Float in [0.56, 1] {
                let example = visible(.pourAgain, t, alternate: cold)
                #expect(!example.contains { $0.tint == .silver && $0.shape == .ball && $0.center.x > -1 })
                let warmth = example.filter { $0.tint == .amber && $0.size.x == 0.048 }
                #expect(warmth.isEmpty == cold)
            }
        }
    }
}
#endif
