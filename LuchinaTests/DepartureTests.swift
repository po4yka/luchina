import Foundation
@testable import Luchina
import Testing

private let metric = Locale(identifier: "ru-GE")
private let berlin = SkyPlace(latitude: 52.52, longitude: 13.405)!
private let berlinZone = TimeZone(identifier: "Europe/Berlin")!

private func date(_ text: String) -> Date { try! Date(text, strategy: .iso8601) }

private func entry(_ distance: String, ascent: String = "0", descent: String = "0", pace: Double? = 4) -> WalkEntry {
    WalkEntry(distance: distance, ascent: ascent, descent: descent, pace: pace)
}

@Test func `an empty height is unknown and an unreadable height is an error`() throws {
    let unknown = try #require(entry("8", ascent: " ", descent: "").walk(metric))
    #expect(unknown.ascent == nil && unknown.descent == nil)
    #expect(try #require(walkTime(walk: unknown)).excludesHeight)
    let level = try #require(entry("8,5").walk(metric))
    #expect(level.kilometres == 8.5 && level.ascent == 0 && level.descent == 0)
    #expect(try !#require(walkTime(walk: level)).excludesHeight)
    for text in ["-5", "abc", "10001", "1 000"] {
        #expect(entry("8", ascent: text).walk(metric) == nil, "\(text)")
        #expect(entry("8", descent: text).walk(metric) == nil, "\(text)")
    }
    for text in ["", "0", "-1", "101", "x"] { #expect(entry(text).walk(metric) == nil, "\(text)") }
    #expect(entry("8", pace: nil).walk(metric) == nil && entry("8", pace: nil).isIncomplete)
}

@Test func `the entries use the units of the region`() throws {
    let american = try #require(entry("5", ascent: "1000").walk(Locale(identifier: "en-US")))
    #expect(abs(american.kilometres - 8.04672) < 1e-9)
    #expect(try abs(#require(american.ascent) - 304.8) < 1e-9)
    let british = try #require(entry("5", ascent: "300").walk(Locale(identifier: "en-GB")))
    #expect(abs(british.kilometres - 8.04672) < 1e-9 && british.ascent == 300)
    // The distance of a route goes up and can be read again.
    for (id, distance) in [("de-DE", 12.35), ("en-US", 7.68), ("ru-GE", 12.35), ("en-GE", 12.35)] {
        let app = try #require(AppLocale(identifier: id))
        let locale = Locale(identifier: id)
        let text = WalkEntry.distance(meters: 12345, app)
        #expect(text == distance.formatted(.number.precision(.fractionLength(2)).locale(locale)), "\(id)")
        let walk = try #require(entry(text).walk(app.locale))
        let expected = id == "en-US" ? distance * 1.609344 : distance
        #expect(abs(walk.kilometres - expected) < 1e-9, "\(id)")
    }
}

/// The table of the U.S. Naval Observatory for 29 March 2026 has sunrise at 05:48 and sunset at 18:35 in UTC+1.
@Test func `the latest departure uses the clock of the place on a day when the clock changes`() throws {
    let day = date("2026-03-29T10:00:00Z")
    guard case let .light(from, until) = berlin.daylight(on: day, zone: berlinZone) else { Issue.record("no daylight"); return }
    var plan = entry("9")
    plan.breaks = 0
    // 3 hours at 3 km/h and 1 hour of reserve before 19:35 local time.
    let walk = try #require(plan.walk(metric))
    let result = try #require(departure(walk: walk, deadline: until, light: from, now: day.timeIntervalSince1970))
    #expect(result.state == .inTime)
    let latest = SkyView.clock(Date(timeIntervalSince1970: result.latest), day, berlinZone, Locale(identifier: "de-DE"))
    #expect(["15:30", "15:35"].contains(latest))
    // The clock skips an hour in this night: a walk of 4 hours that ends at 05:00 starts at 00:00 and not at 01:00.
    let night = try #require(departure(walk: walk, deadline: date("2026-03-29T03:00:00Z").timeIntervalSince1970, light: nil, now: 0))
    #expect(SkyView.clock(Date(timeIntervalSince1970: night.latest), date("2026-03-29T03:00:00Z"), berlinZone, Locale(identifier: "de-DE")) == "00:00")
}

@Test func `a departure on the day before has its date`() throws {
    let deadline = date("2026-06-21T01:00:00Z")
    let walk = try #require(entry("9").walk(metric))
    let result = try #require(departure(walk: walk, deadline: deadline.timeIntervalSince1970, light: nil, now: 0))
    // 03:00 local time without 3 hours, 1 hour of breaks and 1 hour of reserve
    #expect(SkyView.clock(Date(timeIntervalSince1970: result.latest), deadline, berlinZone, Locale(identifier: "de-DE")).contains("22:00"))
    #expect(SkyView.clock(Date(timeIntervalSince1970: result.latest), deadline, berlinZone, Locale(identifier: "de-DE")).contains("20"))
}

@Test func `the walk is too late or longer than the daylight`() throws {
    let noon = date("2026-12-21T11:00:00Z")
    guard case let .light(from, until) = berlin.daylight(on: noon, zone: berlinZone) else { Issue.record("no daylight"); return }
    let state = { (distance: String) in
        try departure(walk: #require(entry(distance).walk(metric)), deadline: until, light: from, now: noon.timeIntervalSince1970)?.state
    }
    #expect(try state("1") == .inTime)
    #expect(try state("9") == .past)
    #expect(try state("30") == .longerThanDaylight)
}

@Test func `polar day and polar night give no departure time`() throws {
    let tromso = try #require(SkyPlace(latitude: 69.6492, longitude: 18.9553))
    let zone = try #require(TimeZone(identifier: "Europe/Oslo"))
    #expect(tromso.daylight(on: date("2026-06-21T10:00:00Z"), zone: zone) == .noSunset)
    #expect(tromso.daylight(on: date("2026-12-21T10:00:00Z"), zone: zone) == .noSunrise)
}

@Test func `the range of the time opens to both sides`() throws {
    for id in ["en-GE", "en-US", "de-DE", "ru-GE"] {
        let app = try #require(AppLocale(identifier: id))
        // The system chooses the spelling of the units. Check both exact bounds in that locale.
        let style = Duration.UnitsFormatStyle.units(allowed: [.hours, .minutes], width: .abbreviated).locale(Locale(identifier: id))
        let range = WalkTime(shortest: 3 * 3600 + 299, longest: 4 * 3600 + 1, excludesHeight: false)
        #expect(range.text(app) == Duration.seconds(10800).formatted(style) + " – " + Duration.seconds(14700).formatted(style), "\(id)")
        let short = WalkTime(shortest: 100, longest: 100, excludesHeight: false)
        #expect(short.text(app) == Duration.seconds(60).formatted(style) + " – " + Duration.seconds(300).formatted(style), "\(id)")
    }
}

@Test func `an entered time stays on the clock after a change of the zone`() throws {
    let tbilisi = try #require(TimeZone(identifier: "Asia/Tbilisi"))
    // 18:00 in Berlin is 16:00 UTC, and 18:00 in Tbilisi is 14:00 UTC.
    #expect(date("2026-07-10T16:00:00Z").sameClock(from: berlinZone, to: tbilisi) == date("2026-07-10T14:00:00Z"))
    // 23:00 in Berlin stays on the same day.
    #expect(date("2026-07-10T21:00:00Z").sameClock(from: berlinZone, to: tbilisi) == date("2026-07-10T19:00:00Z"))
}

@Test func `a long walk needs more breaks`() {
    let hour = 3600.0
    #expect(!WalkTime(shortest: hour, longest: 6 * hour, excludesHeight: false).needsLongerBreaks(than: 60))
    #expect(WalkTime(shortest: hour, longest: 6.5 * hour, excludesHeight: false).needsLongerBreaks(than: 60))
    #expect(WalkTime(shortest: hour, longest: hour, excludesHeight: false).needsLongerBreaks(than: 0))
}
