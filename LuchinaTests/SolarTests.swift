@testable import Luchina
import Testing

@Suite struct SolarTests {
    private let app = AppLocale(language: .english, region: "GB")

    @Test func `the hemisphere changes the season`() throws {
        var form = SolarForm(month: 7)
        form.watts = "100"
        form.latitude = "40"
        guard case .missing = form.day(locale: app.locale) else { Issue.record("No hemisphere"); return }
        form.isSouth = false
        let summer = try #require(form.day(locale: app.locale).value)
        form.isSouth = true
        let winter = try #require(form.day(locale: app.locale).value)
        #expect(summer.energy.high > 2 * winter.energy.high)
        form.latitude = "-40"
        guard case .invalid = form.day(locale: app.locale) else { Issue.record("The picker selects the hemisphere"); return }
    }

    @Test func `a measurement needs no latitude`() throws {
        var form = SolarForm(month: 1)
        form.source = .measured
        guard case .missing = form.day(locale: app.locale) else { Issue.record("No measurement"); return }
        form.measured = "400"
        let day = try #require(form.day(locale: app.locale).value)
        guard case .missing = form.charge(day, locale: app.locale) else { Issue.record("No capacity"); return }
        form.capacity = "1000"
        form.percent = "20"
        #expect(form.charge(day, locale: app.locale).value == ChargeDays(fast: 2, slow: 8))
    }
}
