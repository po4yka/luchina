import Foundation
@testable import Luchina
import Testing
import UserNotifications

private let hour: TimeInterval = 3600
private let explosion = Date(timeIntervalSince1970: 1_800_000_000)

private func reading(_ hours: Double, uptime: Double? = nil, boot: String? = "a") -> ClockReading {
    ClockReading(date: explosion + hours * hour, uptime: (uptime ?? hours) * hour + 500, boot: boot)
}

private func relaunched(_ timer: ShelterTimer) throws -> ShelterTimer {
    try #require(ShelterTimer(stored: timer.data))
}

@Test func `shelter timer continues after the app closes`() throws {
    let started = try #require(ShelterTimer(explosion: explosion, at: reading(0)))
    let later = try relaunched(started).advanced(to: reading(5))
    #expect(later.elapsed == 5 * hour && later.explosion == explosion && !later.usedClock)

    let entered = try #require(ShelterTimer(explosion: explosion, at: reading(3)))
    #expect(entered.advanced(to: reading(4)).elapsed == 4 * hour)
}

@Test func `shelter timer uses the clock after a restart`() throws {
    let timer = try #require(ShelterTimer(explosion: explosion, at: reading(0))).advanced(to: reading(10))
    // The new uptime can be shorter or longer than the old one.
    for uptime in [0.1, 11] {
        let restarted = try relaunched(timer).advanced(to: reading(20, uptime: uptime, boot: "b"))
        #expect(restarted.elapsed == 20 * hour && restarted.usedClock)
        let next = restarted.advanced(to: reading(90, uptime: uptime + 1, boot: "b"))
        #expect(next.elapsed == 21 * hour, "A clock change after the restart has no effect")
    }
    let back = timer.advanced(to: reading(-50, uptime: 0.1, boot: "b"))
    #expect(back.elapsed == 10 * hour, "The elapsed time never decreases")
}

@Test func `a clock correction before a restart is not counted twice`() throws {
    // The clock was 48 hours slow at the start and correct at the next use of the app.
    let slow = ClockReading(date: explosion - 48 * hour, uptime: 500, boot: "a")
    let timer = try #require(ShelterTimer(explosion: slow.date, at: slow)).advanced(to: reading(1))
    #expect(timer.advanced(to: reading(3, uptime: 0.1, boot: "b")).elapsed == 3 * hour)
}

@Test func `an unknown boot session uses the shorter time`() throws {
    let timer = try #require(ShelterTimer(explosion: explosion, at: reading(0, boot: nil)))
    #expect(timer.advanced(to: reading(72, uptime: 2, boot: nil)).elapsed == 2 * hour)
    #expect(timer.advanced(to: reading(2, uptime: 7, boot: nil)).elapsed == 2 * hour)
    #expect(timer.advanced(to: reading(5, uptime: -0.1, boot: nil)).elapsed == 5 * hour)
}

@Test func `a manual clock change does not move the shelter timer`() throws {
    let timer = try #require(ShelterTimer(explosion: explosion, at: reading(0)))
    for shift in [-72.0, 72] {
        let changed = timer.advanced(to: reading(6 + shift, uptime: 6))
        #expect(changed.elapsed == 6 * hour && changed.period == .firstDay && !changed.usedClock)
        #expect(changed.explosion == explosion + shift * hour, "The shown time follows the new clock")
    }
}

@Test func `a time zone change does not move the shelter timer`() throws {
    let previous = NSTimeZone.default
    defer { NSTimeZone.default = previous }
    NSTimeZone.default = try #require(TimeZone(identifier: "Asia/Tbilisi"))
    let timer = try #require(ShelterTimer(explosion: explosion, at: reading(0)))
    NSTimeZone.default = try #require(TimeZone(identifier: "America/New_York"))
    let moved = try relaunched(timer).advanced(to: reading(30, uptime: 0, boot: "b"))
    #expect(moved.elapsed == 30 * hour && moved.explosion == explosion)
}

@Test func `an explosion time in the future is refused`() {
    #expect(ShelterTimer(explosion: explosion + 1, at: reading(0)) == nil)
    #expect(ShelterTimer(explosion: explosion, at: reading(0))?.elapsed == 0)
}

@Test func `shelter periods follow the sources`() {
    // Ready.gov: the first 24 hours. BfS and SSK: the first 24 to 48 hours.
    let expected: [(Double, ShelterPeriod)] = [
        (0, .firstDay), (23.99, .firstDay), (24, .secondDay), (47.99, .secondDay), (48, .later), (10000, .later),
    ]
    for (hours, period) in expected { #expect(ShelterPeriod.at(hours * hour) == period) }
}

@Test func `shelter reminders are optional and generic`() throws {
    var timer = try #require(ShelterTimer(explosion: explosion, at: reading(1)))
    for language in AppLanguage.allCases {
        let app = AppLocale(language: language, region: "001")
        timer.notifies = false
        #expect(ShelterReminders.requests(timer, app: app).isEmpty)
        timer.notifies = true
        let requests = ShelterReminders.requests(timer, app: app)
        #expect(requests.map(\.identifier) == ShelterReminders.ids)
        #expect(requests.compactMap { ($0.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval } == [23 * hour, 47 * hour])
        #expect(Set(requests.map(\.content.body)) ==
            [app.text("Shelter timer: check official instructions. This is not permission to go outside.", table: "Shelter")])
        #expect(ShelterReminders.requests(timer.advanced(to: reading(30)), app: app).map(\.identifier) == ["shelter.secondDay"])
        #expect(ShelterReminders.requests(timer.advanced(to: reading(48)), app: app).isEmpty)
    }
}

@Test func `each shelter instruction has a source and a guide language`() throws {
    let guides = ShelterGuide.steps + ShelterPeriod.allCases.map(ShelterGuide.period)
    let translated = AppLanguage.allCases.filter { !AppLanguage.sourceLanguages.contains($0) }
    #expect(translated.count == 26)
    let russian = AppLocale(language: .russian, region: "GE")
    for guide in guides {
        #expect(!guide.sources.isEmpty)
        let place = try #require(ShelterGuide.all.firstIndex { $0.english == guide.english })
        let digits = { (text: String) in text.split { !$0.isNumber }.map(String.init) }
        var app = AppLocale(language: .georgian, region: "GE")
        app.guideLanguage = .english
        #expect(guide.text(app) == guide.english)
        for language in translated {
            let text = try #require(GuideTranslation.all(language.rawValue)[GuideTranslation.shelter]?.text["/\(place)"], "\(language) \(place)")
            #expect(guide.text(AppLocale(language: language, region: "GE")) == text && text != guide.english, "\(language) \(place)")
            app.guideLanguage = language
            #expect(!text.isEmpty && guide.text(app) == text)
            #expect(digits(guide.english) == digits(text))
        }
        #expect(guide.text(russian) == guide.russian)
        #expect(digits(guide.english) == digits(guide.russian))
    }
    #expect(Set(guides.flatMap(\.sources)) == Set(ShelterSource.allCases))
    #expect(ShelterSource.allCases.allSatisfy { $0.url?.scheme == "https" })
}

@Test @MainActor func `the shown duration never rounds up`() {
    let app = AppLocale(language: .english, region: "001")
    #expect(ShelterView.duration(24 * hour - 1, app) == "23 hours, 59 minutes")
    #expect(ShelterView.duration(50 * hour, app) == "50 hours")
}

/// The app always shows the card, so an open finding or an unreviewed text must stop the change here.
@Test @MainActor func `the shelter card has a complete review of the current text`() throws {
    let review = try #require(ShelterReview.bundled)
    #expect(review.content == ShelterGuide.digest, "The card changed. Repeat the review and record \(ShelterGuide.digest)")
    #expect(review.open == nil)
    #expect(Tool.shelter.isAvailable())
}

@Test func `the review digest covers the interface text in each language`() throws {
    let warning = "The end of a period does not mean that it is safe to go outside. Check official instructions."
    for language in AppLanguage.allCases {
        let text = ShelterGuide.interface(language)
        let app = AppLocale(language: language, region: "001")
        let index = try #require(text.firstIndex(of: warning))
        #expect(text[index + 1] == app.text("The end of a period does not mean that it is safe to go outside. Check official instructions.", table: "Shelter"))
        #expect(text.count == ShelterGuide.interface(.english).count && text.count > 40)
    }
}
