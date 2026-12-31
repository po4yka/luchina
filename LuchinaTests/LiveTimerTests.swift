import Foundation
@testable import Luchina
import Testing

private let hour: TimeInterval = 3600
private let start = Date(timeIntervalSince1970: 1_800_000_000)
private let app = AppLocale(language: .english, region: "GB")

private func reading(_ hours: Double, boot: String = "a") -> ClockReading {
    ClockReading(date: start + hours * hour, uptime: hours * hour + 500, boot: boot)
}

private func cut(at hours: Double = 1, door: PowerCut.Door = .closed) throws -> PowerCut {
    var cut = try #require(PowerCut(start: start, at: reading(hours)))
    cut.fridgeDoor = door
    return cut
}

private func walk(ascent: Double? = 0, returns: Bool = false) -> Walk {
    Walk(kilometres: 8, ascent: ascent, descent: 0, pace: 4, breaks: 0, reserve: 60, returns: returns)
}

@Test func `the fridge timer ends at the limit for a closed door`() throws {
    let state = try #require(try cut().liveTimer(app))
    #expect(state.start == start && state.end.date == start + 4 * hour)
    #expect(state.fits(at: start) && !state.isOver(at: start + 4 * hour - 1) && state.isOver(at: start + 4 * hour))
    #expect(try #require(try cut(at: 5).liveTimer(app)).isOver(at: start + 5 * hour), "A timer that is on the lock screen shows that the limit passed")
}

@Test func `a doubtful fridge time has no timer`() throws {
    #expect(try cut(door: .opened).liveTimer(app) == nil)
    #expect(try cut(door: .unknown).liveTimer(app) == nil)
    // The core reports a passed limit also with an open door.
    #expect(try cut(at: 5, door: .opened).liveTimer(app) == nil && cut(at: 5, door: .unknown).liveTimer(app) == nil)
    #expect(try cut().advanced(to: reading(5, boot: "b")).liveTimer(app) == nil)
    #expect(try cut().advanced(to: reading(2, boot: "b")).liveTimer(app) == nil, "The iPhone restarted")
    #expect(try #require(try cut().ended(at: start + hour, reading: reading(1))).liveTimer(app) == nil, "The power is back")
}

@Test func `the departure timer keeps the time to turn back and the warnings`() throws {
    let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
    func timer(_ hours: Double, ascent: Double? = 0, returns: Bool = false) throws -> LiveTimerAttributes.ContentState? {
        let end = (start + hours * hour).timeIntervalSince1970
        return try #require(departure(walk: walk(ascent: ascent, returns: returns), deadline: end, light: nil, now: start.timeIntervalSince1970))
            .liveTimer(app, zone: zone, now: start)
    }
    let single = try #require(try timer(7))
    #expect(single.end.date > start && single.end.date < start + 7 * hour && single.later == nil)
    #expect(single.timeZone == zone && single.note == "In danger, leave at once.")
    let back = try #require(try timer(9, returns: true))
    #expect(try #require(back.later).date > back.end.date)
    let withoutClimb = try #require(try timer(7, ascent: nil))
    #expect(try #require(withoutClimb.note).contains("not included"))
    #expect(try timer(1) == nil, "It is too late")
    #expect(try !#require(try timer(30)).fits(at: start), "iOS ends the timer before the departure")
}

@Test func `a later time also needs the eight hours`() {
    func state(_ later: Double) -> LiveTimerAttributes.ContentState? {
        .init(start: start, end: .init(label: "a", date: start + hour), later: .init(label: "b", date: start + later * hour), title: "t", passed: "p", locale: "en")
    }
    #expect(state(8)?.fits(at: start) == true && state(9)?.fits(at: start) == false)
    #expect(state(7)?.fits(at: start - 2 * hour) == false, "A corrected time must fit in the eight hours of the running timer")
    #expect(LiveTimerAttributes.ContentState(start: start, end: .init(label: "a", date: start), title: "t", passed: "p", locale: "en") == nil)
}

@Test func `a new minute is not a new time`() throws {
    let first = try #require(LiveTimerAttributes.ContentState(start: start, end: .init(label: "a", date: start + hour), title: "t", passed: "p", locale: "en"))
    var second = first
    second.start += 60
    #expect(second != first && second.hasSameTimes(as: first))
    second.end.date += 60
    #expect(!second.hasSameTimes(as: first))
}

/// iOS refuses more than 4 KB. Georgian needs three bytes for each letter.
@Test(arguments: AppLanguage.allCases) func `a timer in each language is small enough`(language: AppLanguage) throws {
    let app = AppLocale(language: language, region: "GE")
    let end = (start + 9 * hour).timeIntervalSince1970
    let result = try #require(departure(walk: walk(ascent: nil, returns: true), deadline: end, light: nil, now: start.timeIntervalSince1970))
    let state = try #require(result.liveTimer(app, zone: .current, now: start))
    #expect(try JSONEncoder().encode(state).count < 3500)
}

@Test func `a tap opens the tool of the timer`() {
    for kind in LiveTimerAttributes.Kind.allCases {
        #expect(PublicFunction(url: kind.function.url) == kind.function)
        #expect(Shortcut(rawValue: kind.function.rawValue) != nil)
    }
    #expect(Bundle.main.object(forInfoDictionaryKey: "NSSupportsLiveActivities") as? Bool == true)
}
