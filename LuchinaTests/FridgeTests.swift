import Foundation
@testable import Luchina
import Testing

private let hour: TimeInterval = 3600
private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func reading(_ hours: Double, uptime: Double? = nil, boot: String? = "a") -> ClockReading {
    ClockReading(date: start + hours * hour, uptime: (uptime ?? hours) * hour + 500, boot: boot)
}

private func closed(at hours: Double = 0) throws -> PowerCut {
    var cut = try #require(PowerCut(start: start, at: reading(hours)))
    cut.fridgeDoor = .closed
    cut.freezerDoor = .closed
    cut.fill = .full
    return cut
}

@Test func `a new power cut has no reliable time before the answers`() throws {
    let cut = try #require(PowerCut(start: start, at: reading(1)))
    let fridge = try #require(cut.fridge)
    let freezer = try #require(cut.freezer)
    #expect(fridge.status == .doubtful && fridge.doubts == [.doorUnknown])
    #expect(freezer.status == .doubtful && freezer.doubts == [.doorUnknown, .fillUnknown] && freezer.limit == 24 * hour)
}

@Test func `each limit passes at its own time`() throws {
    let cut = try closed()
    #expect(cut.advanced(to: reading(3)).fridge?.left == hour)
    for (hours, fridge, freezer) in [(3.9, ColdStatus.within, ColdStatus.within), (4, .passed, .within), (47.9, .passed, .within),
                                     (48, .passed, .passed), (2000, .passed, .passed)] {
        let later = cut.advanced(to: reading(hours))
        #expect(later.fridge?.status == fridge && later.freezer?.status == freezer, "\(hours)")
    }
}

@Test func `the power cut continues after the app closes`() throws {
    let cut = try closed(at: 1)
    let later = try #require(PowerCut(stored: cut.data)).advanced(to: reading(3))
    #expect(later.length == 3 * hour && later.start == start && !later.needsCheck)
    #expect(later.fill == .full && later.fridgeDoor == .closed && later.freezerDoor == .closed)
    #expect(PowerCut(stored: nil) == nil && PowerCut(stored: Data("x".utf8)) == nil)
}

@Test func `a start in the future is refused`() throws {
    #expect(PowerCut(start: start + 1, at: reading(0)) == nil)
    #expect(try closed().moved(to: start + 2 * hour, at: reading(1)) == nil)
}

@Test func `a clock change keeps the elapsed time and asks for a check`() throws {
    let cut = try closed()
    for shift in [-30.0, 30] {
        let changed = cut.advanced(to: reading(2 + shift, uptime: 2))
        #expect(changed.length == 2 * hour && changed.needsCheck)
        #expect(changed.start == start + shift * hour, "The shown time follows the new clock")
        #expect(changed.fridge?.status == .doubtful && changed.fridge?.doubts == [.timeUnknown])
        let confirmed = changed.confirmed(at: reading(3 + shift, uptime: 3))
        #expect(!confirmed.needsCheck && confirmed.fridge?.status == .within && confirmed.fridge?.left == hour)
    }
    // iOS corrects the clock by a small step.
    #expect(!cut.advanced(to: reading(2 + 1 / 60, uptime: 2)).needsCheck)
}

@Test func `a restart uses the longer possible time`() throws {
    let cut = try closed().advanced(to: reading(1))
    let restarted = cut.advanced(to: reading(3, uptime: 0.5, boot: "b"))
    #expect(restarted.length == 3 * hour && restarted.needsCheck)
    // The clock moved back, so only the time after the restart is certain.
    let back = cut.advanced(to: reading(-50, uptime: 2, boot: "b"))
    #expect(back.length == 3 * hour + 500 && back.needsCheck)
    // Without a boot identifier, a restart is not certain.
    let unknown = try #require(PowerCut(start: start, at: reading(0, boot: nil)))
    #expect(unknown.advanced(to: reading(1, uptime: 5, boot: nil)).length == 5 * hour)
    #expect(unknown.advanced(to: reading(5, uptime: 1, boot: nil)).length == 5 * hour)
}

@Test func `a time zone change does not move the start`() throws {
    let previous = NSTimeZone.default
    defer { NSTimeZone.default = previous }
    let app = AppLocale(language: .english, region: "GB")
    NSTimeZone.default = try #require(TimeZone(identifier: "Asia/Tbilisi"))
    let cut = try closed()
    #expect(app.timestamp(cut.start).contains("12:00"))
    NSTimeZone.default = try #require(TimeZone(identifier: "America/New_York"))
    let moved = try #require(PowerCut(stored: cut.data)).advanced(to: reading(2))
    #expect(moved.start == start && moved.length == 2 * hour && !moved.needsCheck)
    #expect(app.timestamp(moved.start).contains("03:00"), "The shown time follows the new zone")
}

@Test func `the count stops when the power is back`() throws {
    let cut = try closed()
    let ended = try #require(cut.ended(at: start + 3 * hour, reading: reading(5)))
    let later = ended.advanced(to: reading(100))
    #expect(later.length == 3 * hour && later.end == start + 3 * hour && later.fridge?.status == .within)
    // A later clock change does not change the length of a finished power cut.
    #expect(ended.advanced(to: reading(100, uptime: 6)).fridge?.status == .within)
    #expect(cut.ended(at: start - 1, reading: reading(5)) == nil)
    #expect(cut.ended(at: start + 6 * hour, reading: reading(5)) == nil)
    #expect(later.ended(at: nil, reading: reading(101))?.length == 101 * hour)

    let earlier = try #require(later.moved(to: start - 2 * hour, at: reading(100)))
    #expect(earlier.length == 5 * hour && earlier.fridge?.status == .passed && earlier.fill == .full)

    #expect(later.moved(to: start + 4 * hour, at: reading(100)) == nil, "The start cannot be after the end")

    let doubtful = cut.advanced(to: reading(30, uptime: 1))
    #expect(doubtful.ended(at: doubtful.start + hour, reading: reading(30, uptime: 1))?.fridge?.status == .doubtful)
}

/// The guides and the calculator must give the same limits.
@Test func `the limits agree with the food guides`() throws {
    func values(_ id: String) throws -> [String: Double] {
        let data = try #require(GuideLibrary.bundledFiles[id])
        let guide = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try #require(guide["values"] as? [String: [String: Any]]).compactMapValues { ($0["amount"] as? NSNumber)?.doubleValue }
    }
    let outage = try values("fridge-without-power")
    let after = try values("food-after-power-cut")
    let fridge = try #require(fridgeColdTime(elapsed: 0, door: .closed, timeKnown: true)).limit / hour
    let full = try #require(freezerColdTime(elapsed: 0, fill: .full, door: .closed, timeKnown: true)).limit / hour
    let half = try #require(freezerColdTime(elapsed: 0, fill: .half, door: .closed, timeKnown: true)).limit / hour
    #expect(outage["fridge"] == fridge && after["fridge"] == fridge)
    #expect(outage["full"] == full && outage["half"] == half)
    // The text of the tool uses these numbers. The guides show degrees Celsius only, so the source confirms the value in Fahrenheit.
    #expect(outage["cold"] == 4 && after["cold"] == 4 && after["warm"] == 2)
    for id in ["fridge-without-power", "food-after-power-cut"] {
        let data = try #require(GuideLibrary.bundledFiles[id])
        let guide = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let cold = try #require((guide["values"] as? [String: [String: Any]])?["cold"])
        #expect(cold["quote"] as? String == "40°F (4°C) or below", "\(id)")
    }
    let app = AppLocale(language: .english, region: "001")
    let note = app.text("With the doors closed, the sources give about 4 hours for a fridge, 48 hours for a full freezer and 24 hours for a half full one. A freezer compartment inside a fridge can warm up sooner.", table: "Fridge")
    #expect(note.split { !$0.isNumber }.compactMap { Double($0) } == [fridge, full, half])
}

@Test @MainActor func `the guides of the fridge tool exist`() {
    let ids = Set(Guide.catalog(AppLocale(language: .english, region: "001")).map(\.id))
    #expect(Tool.fridge.guides == ["fridge-without-power", "food-after-power-cut"])
    #expect(Tool.fridge.guides.union(["insulin-outage", "cold-medicines", "infant-feeding"]).isSubset(of: ids))
    #expect(FridgeSource.all.allSatisfy { URL(string: $0.url)?.scheme == "https" })
    #expect(FridgeSource.shown(in: "001").map(\.publisher) == ["US FDA", "US CDC"])
    #expect(FridgeSource.shown(in: "AU").map(\.publisher) == ["US FDA", "US CDC", "FSANZ"])
}
