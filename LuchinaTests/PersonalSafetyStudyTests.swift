#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct PersonalSafetyStudyTests {
    private func find(_ model: SceneDrawing, tint: SceneTint, size: V3) -> [V3] {
        model.parts.filter {
            $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.0001
        }.map(\.center)
    }

    @Test func bothPathsStayClearOfTheBoothAndFinishNearPeople() throws {
        func disk(_ t: Float, passerby: Bool) throws -> V3 {
            let plan = VisualScene.shopOrPasserby.drawing(at: t, alternate: passerby)
            return try #require(find(plan, tint: .ink, size: [0.33, 0.042, 0.33]).first)
        }
        let origin = try disk(0, passerby: false)
        let secondOrigin = try disk(0, passerby: true)
        #expect(origin == secondOrigin)
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let shop = try disk(t, passerby: false)
            let street = try disk(t, passerby: true)
            for point in [shop, street] {
                #expect(point.x + 0.165 < 1.26 && point.y == origin.y)
            }
            // Check full disc clearance at both jambs as the marker crosses the threshold.
            if abs(shop.z + 0.529) < 0.207 {
                #expect(shop.x - 0.165 > -0.8985 && shop.x + 0.165 < -0.2215)
            }
        }
        let inside = try disk(1, passerby: false)
        let outside = try disk(1, passerby: true)
        #expect(inside.z < -0.571 && outside.z > 0)
        let person = V3(1.24, 0.031, 0.34)
        let gap = simd_distance(outside, person)
        #expect(gap > 0.287 && gap < 0.45)
        let plan = VisualScene.shopOrPasserby.drawing(at: 1, alternate: true)
        #expect(find(plan, tint: .ink, size: [0.244, 0.062, 0.244]).contains(person))
    }

    @Test func onlyTheCarDetailsChangeAndTheBookingStaysInPlace() throws {
        let diamond = V3(0.246, 0.034, 0.246)
        let bars = V3(0.105, 0.034, 0.315)
        let first = VisualScene.bookedTaxi.drawing(at: 0)
        let original = try #require(find(first, tint: .ink, size: diamond).first)
        for frame in 0 ... 20 {
            let time = Float(frame) / 20
            let match = VisualScene.bookedTaxi.drawing(at: time)
            let other = VisualScene.bookedTaxi.drawing(at: time, alternate: true)
            let pair = find(match, tint: .ink, size: diamond)
            try #require(pair.count == 2)
            #expect(find(other, tint: .ink, size: diamond) == [original])
            #expect(find(match, tint: .ink, size: bars).isEmpty)
            let different = find(other, tint: .ink, size: bars)
            try #require(different.count == 2)
            #expect(simd_distance((different[0] + different[1]) / 2, pair[1]) < 0.0001)
            let hubs = find(match, tint: .rubber, size: [0.436, 0.173, 0.436])
            try #require(hubs.count == 4)
            #expect(hubs.allSatisfy { $0.y == 0.218 && $0.z + 0.0865 < 0.265 })
            #expect(abs((hubs[0].x + hubs[1].x) / 2 + 0.223 - pair[1].x) < 0.0001)
            if frame == 0 { #expect(pair[1].x < original.x - 1.29) }
            if frame == 20 { #expect(abs(pair[1].x - original.x) < 0.0001) }
        }
    }

    @Test func theShirtClearsBothFoldsAndStopsOnTheBottomOfThePaperBag() throws {
        let book = V3(0.953, 0.034, 0.415)
        let initial = VisualScene.paperBag.drawing(at: 0)
        let covers = find(initial, tint: .leather, size: book)
        try #require(covers.count == 2)
        for frame in 0 ... 80 {
            let model = VisualScene.paperBag.drawing(at: Float(frame) / 80)
            #expect(find(model, tint: .leather, size: book) == covers)
            let table = try #require(model.contacts.first { $0.center.y == 0.001 })
            let bag = try #require(model.contacts.first { $0.center.y == 0.055 })
            if frame == 0 { #expect(table.strength > 0.4 && bag.strength == 0) }
            if frame == 80 { #expect(table.strength == 0 && bag.strength > 0.36) }
            let shirt = try #require(model.parts.first { $0.tint == .blue && $0.size.x == 0.866 })
            let bottom = shirt.center.y - simd_dot(abs(shirt.rotation.inverse.act([0, 1, 0])), shirt.size) / 2
            #expect(bottom > -0.0001)
            if frame == 0 { #expect(abs(bottom) < 0.0001) }
            if frame == 80 { #expect(abs(bottom - 0.054) < 0.0001) }
            // All lateral travel must finish above the rim.
            if shirt.center.x > -0.927 && shirt.center.x < 0.8829 {
                #expect(bottom > 1.308)
            }
            if bottom < 1.308 && shirt.center.x > 0 {
                for panel in model.parts where panel.tint == .blue || panel.tint == .sky {
                    let extent = simd_dot(abs(panel.rotation.inverse.act([1, 0, 0])), panel.size) / 2
                    #expect(abs(panel.center.x - 0.883) + extent < 0.678)
                    #expect(abs(panel.center.z - 0.139) + panel.size.z / 2 < 0.409)
                }
            }
        }
    }
}
#endif
