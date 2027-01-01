@testable import Luchina
import Testing

@Suite struct FeltTemperatureTests {
    private let app = AppLocale(language: .english, region: "GB")

    private func output(_ form: FeltTemperatureForm, _ units: CalculatorUnits = .metric,
                        _ wind: FeltTemperatureForm.Wind = .kilometresPerHour) -> CalculatorResult<FeltTemperature> {
        form.output(units, wind: wind, locale: app.locale)
    }

    @Test func `cold needs the wind and heat needs the humidity`() {
        var form = FeltTemperatureForm(air: "-20", humidity: "50")
        guard case .missing = output(form) else { Issue.record("The wind is unknown"); return }
        form.wind = "30"
        guard case .value(.cold(_, .high)) = output(form) else { Issue.record("Wind chill -33"); return }
        form = FeltTemperatureForm(air: "35", wind: "5")
        guard case .missing = output(form) else { Issue.record("The humidity is unknown"); return }
        form.humidity = "50"
        guard case let .value(.heat(shade, _, sun, _)) = output(form) else { Issue.record("Heat index"); return }
        #expect(sun > shade)
        form.air = "-100"
        guard case .invalid = output(form) else { Issue.record("Impossible temperature"); return }
        form = FeltTemperatureForm(air: "-100")
        guard case .invalid = output(form) else { Issue.record("Impossible temperature without wind"); return }
        guard case .missing = output(FeltTemperatureForm()) else { Issue.record("An empty form"); return }
    }

    @Test func `wind units give the same index`() {
        let values = [("36", FeltTemperatureForm.Wind.kilometresPerHour), ("10", .metresPerSecond), ("22.369362921", .milesPerHour)].compactMap { text, unit in
            if case let .value(.cold(value, _)) = output(FeltTemperatureForm(air: "-10", wind: text), .metric, unit) { value } else { nil }
        }
        #expect(values.count == 3 && values.allSatisfy { abs($0 - values[0]) < 1e-6 })
    }

    @Test func `US units read Fahrenheit`() {
        guard case let .value(.cold(value, level)) = output(FeltTemperatureForm(air: "0", wind: "15"), .us, .milesPerHour) else {
            Issue.record("Wind chill"); return
        }
        #expect((value * 9 / 5 + 32).rounded() == -19 && level == .high)
    }
}
