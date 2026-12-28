#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct OutdoorHazardStudyTests {
    private typealias Part = SceneDrawing.Part

    private func item(_ parts: [Part], _ size: V3) throws -> Part {
        try #require(parts.first { $0.visible && simd_distance($0.size, size) < 0.0001 })
    }

    @Test func receiverTravelsDownhillBeforeTheProbeReachesThePack() throws {
        let first = VisualScene.probeLine.drawing(at: 0).parts
        let flag = try item(first, [0.342, 0.215, 0.029])
        let device = try item(first, [0.446, 0.262, 0.21])
        let pack = try item(first, [0.657, 0.35, 0.213])
        let normal = pack.rotation.act([0, 1, 0])
        let surface = pack.center + normal * (pack.size.y / 2)
        let shaft = V3(0.048, 1.148, 0.048)
        var previous = device.center
        var gap: Float = 1
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let parts = VisualScene.probeLine.drawing(at: t).parts
            let marker = try item(parts, flag.size)
            let receiver = try item(parts, device.size)
            let fixed = try item(parts, pack.size)
            #expect(marker.center == flag.center && fixed.center == pack.center)
            #expect(receiver.center.x >= previous.x && receiver.center.y <= previous.y)
            if t < 0.48 {
                #expect(!parts.contains { $0.visible && simd_distance($0.size, shaft) < 0.0001 })
            } else {
                let probe = try item(parts, shaft)
                let tip = probe.center - probe.rotation.act([0, probe.size.y / 2, 0])
                let distance = simd_dot(tip - surface, normal)
                #expect(receiver.center == previous)
                #expect(distance <= gap + 0.0001 && distance >= -0.0001)
                #expect(simd_distance(tip, surface + distance * normal) < 0.0001)
                gap = distance
            }
            previous = receiver.center
        }
        #expect(previous.x > device.center.x + 1.3 && abs(gap) < 0.0001)
    }

    @Test func routeTurnsTowardLandOnlyAfterItClearsTheCurrent() throws {
        let first = VisualScene.ripEscape.drawing(at: 0).parts
        let beach = try item(first, [3.93, 0.147, 0.643])
        let current = try item(first, [0.837, 0.015, 2.538])
        let marker = try item(first, [0.392, 0.118, 0.392])
        let edge = current.center.x + current.size.x / 2
        #expect(marker.center.x == current.center.x)
        var previous = marker.center
        for frame in 1 ... 40 {
            let t = Float(frame) / 40
            let parts = VisualScene.ripEscape.drawing(at: t).parts
            let position = try item(parts, marker.size).center
            #expect(position.y == marker.center.y && position.x >= previous.x)
            if t <= 0.5 {
                #expect(position.z == marker.center.z)
            } else {
                #expect(position.x - marker.size.x / 2 > edge && position.z >= previous.z)
                if position.z > previous.z { #expect(position.x > previous.x) }
            }
            previous = position
        }
        let shoreline = beach.center.z - beach.size.z / 2
        #expect(previous.z < shoreline && previous.z + marker.size.z / 2 > shoreline)
    }

    @Test(arguments: [false, true])
    func beddingMeetsTheSnowBeforeTheCoatSettles(_ leaves: Bool) throws {
        let bed = leaves ? V3(0.552, 0.102, 0.375) : V3(0.547, 0.2, 0.197)
        let underside = leaves ? V3(0.556, 0.106, 0.481) : bed
        let other = leaves ? V3(0.547, 0.2, 0.197) : V3(0.552, 0.102, 0.375)
        var lastGap: Float = 1
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let parts = VisualScene.snowBed.drawing(at: t, alternate: leaves).parts.filter(\.visible)
            let snow = try item(parts, [3.85, 0.114, 2.58])
            let coat = try item(parts, [1.816, 0.26, 0.886])
            let ceiling = coat.center.y - coat.size.y / 2
            let floor = snow.center.y + snow.size.y / 2
            let top = parts.filter { $0.size == bed }.map { $0.center.y + $0.size.y / 2 }
            let bottom = parts.filter { $0.size == underside }.map { $0.center.y - $0.size.y / 2 }
            #expect(!parts.contains { $0.size == other })
            #expect(!top.isEmpty && !bottom.isEmpty)
            #expect(top.allSatisfy { $0 <= ceiling + 0.0001 })
            #expect(bottom.allSatisfy { $0 >= floor - 0.0001 })
            if t >= 0.55 {
                #expect(bottom.allSatisfy { abs($0 - floor) < 0.0001 })
                let gap = ceiling - (try #require(top.max()))
                #expect(gap <= lastGap + 0.0001)
                lastGap = gap
            }
        }
        #expect(abs(lastGap) < 0.0001)
    }

    @Test func largerSecondWaveAndBothRetreatsLeaveTheGateClosedWithoutPermission() throws {
        let arm = V3(0.059, 0.096, 0.87)
        let initial = VisualScene.waveSeries.drawing(at: 0).parts
        let gate = try item(initial, arm)
        let pivot = gate.center - [0, 0, gate.size.z / 2 - 0.006]
        func front(_ t: Float) throws -> Float {
            let parts = VisualScene.waveSeries.drawing(at: t).parts
            let water = try #require(parts.first { $0.tint == .water })
            return water.center.x + water.size.x / 2
        }
        let shore = try front(0), first = try front(0.22), second = try front(0.69)
        #expect(shore < first && first < second && second < gate.center.x)
        let retreat = try front(0.43), end = try front(1)
        #expect(abs(shore - retreat) < 0.0001 && abs(shore - end) < 0.0001)
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let base = VisualScene.waveSeries.drawing(at: t).parts
            let allowed = VisualScene.waveSeries.drawing(at: t, alternate: true).parts
            let closed = try item(base, arm)
            let moving = try item(allowed, arm)
            #expect(closed.center == gate.center && closed.rotation.vector == gate.rotation.vector)
            if t <= 0.85 { #expect(moving.center == closed.center) }
            let hinge = moving.center - moving.rotation.act([0, 0, moving.size.z / 2 - 0.006])
            #expect(simd_distance(hinge, pivot) < 0.0001)
            if t == 1 {
                #expect(moving.center.y > closed.center.y + 0.4)
                let marks = base.filter { $0.visible && $0.size == [0.044, 0.019, 0.233] }
                try #require(marks.count == 2)
                #expect(abs(marks[0].center.x - first) < 0.0001)
                #expect(abs(marks[1].center.x - second) < 0.0001)
            }
        }
    }
}
#endif
