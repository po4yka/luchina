import SwiftUI

extension Tool {
    static let heating = Tool(
        id: "heating",
        symbol: "fireplace.fill",
        title: { $0.text("Firewood and heating", table: "Heating") },
        detail: { $0.text("How many days your fuel lasts", table: "Heating") },
        guides: ["light-and-heat-without-power", "wood-stove"],
        terms: { $0.text("firewood, wood, logs, pellets, coal, stove, fireplace, heat, warm, winter", table: "Heating") },
        screen: { AnyView(HeatingView()) }
    )
}

struct HeatingForm {
    var before = ""
    var after = ""
    var days = ""
    var now = ""
    var measured = ""
    var expected = ""

    mutating func clearTemperatures() { (measured, expected) = ("", "") }

    /// The two temperatures are optional, but one of them alone is a missing value.
    func estimate(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<HeatingEstimate> {
        let weather: HeatingWeather?
        switch CalculatorResult<HeatingWeather>.read([measured, expected], locale: locale, { values in
            guard let measured = convert(value: values[0], from: units.temperature, to: .celsius),
                  let expected = convert(value: values[1], from: units.temperature, to: .celsius) else { return nil }
            return HeatingWeather(measured: measured, expected: expected)
        }) {
        case let .value(value): weather = value
        case .invalid: return .invalid
        case .missing:
            guard (measured + expected).allSatisfy(\.isWhitespace) else { return .missing }
            weather = nil
        }
        return .read([before, after, days, now], locale: locale) { values in
            heatingEstimate(test: HeatingTest(before: values[0], after: values[1], days: values[2]), now: values[3], weather: weather)
        }
    }
}

struct HeatingView: View {
    private static let sources: [(name: String, url: String)] = [
        ("US EIA · Degree days", "https://www.eia.gov/energyexplained/units-and-calculators/degree-days.php"),
        ("US National Weather Service · Degree Days", "https://www.weather.gov/ffc/degdays"),
        ("US EPA · Best Wood-Burning Practices", "https://www.epa.gov/burnwise/best-wood-burning-practices"),
        ("US CPSC · Carbon Monoxide Questions and Answers",
         "https://www.cpsc.gov/Safety-Education/Safety-Education-Centers/Carbon-Monoxide-Information-Center/Carbon-Monoxide-Questions-and-Answers"),
        ("US Ready.gov · Power Outages", "https://www.ready.gov/power-outages"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = HeatingForm()
    @State private var selected: CalculatorUnits?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }

    var body: some View {
        Form {
            Section {
                Label(app.text("Never heat a home with a gas oven or cooker, a grill or a camp stove. Carbon monoxide has no smell and can kill. Put a carbon monoxide alarm with a battery on each floor and outside each sleeping area.", table: "Heating"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("heating.warning")
            }
            Section {
                field(app.text("Stock before the test", table: "Heating"), "60", $form.before, "before")
                field(app.text("Stock after the test", table: "Heating"), "30", $form.after, "after")
                field(app.text("Length of the test, days", table: "Heating"), "3", $form.days, "days")
                field(app.text("Stock now", table: "Heating"), "120", $form.now, "now")
            } header: {
                Text(app.text("Your measurement", table: "Heating"))
            } footer: {
                Text(app.text("Use the same measure in all fields: logs, bags, kilograms or litres. Do not add fuel to the stock during the test. A test of several days is better than one day.", table: "Heating"))
            }
            Section {
                field(app.title(app.text("Average outdoors during the test", table: "Heating"), units.temperature), units == .us ? "41" : "5", $form.measured, "measured", signed: true)
                field(app.title(app.text("Average of the cold days to come", table: "Heating"), units.temperature), units == .us ? "14" : "-10", $form.expected, "expected", signed: true)
            } header: {
                Text(app.text("Colder weather (optional)", table: "Heating"))
            } footer: {
                Text(app.text("The app compares the two temperatures with 18.3 °C (65 °F), as heating degree days do. It assumes that the use grows in the same proportion. Warmer weather does not add days.", table: "Heating"))
            }
            CalculatorUnitsPicker(units: Binding { units } set: { selected = $0 }, id: "heating") { form.clearTemperatures() }
            Section(app.text("How long it lasts", table: "Heating")) {
                CalculatorOutput(result: form.estimate(units, locale: app.locale), id: "heating") { estimate in
                    CalculatorRow(title: app.text("Use for each day, in your measure", table: "Heating"), value: perDay(estimate), id: "heating.perDay")
                    CalculatorRow(title: app.text("Days that remain", table: "Heating"),
                                  value: app.count(estimate.days, isZero: form.now.number(in: app.locale) == 0), id: "heating.left")
                    Text(app.text("Plan with the lower value. It adds one third to your use, which is an assumption of the app. Damp wood gives less heat, so you need more of it. Burn only dry, untreated wood.", table: "Heating"))
                }
            }
            CalculatorReferences(id: "heating", guides: ["light-and-heat-without-power", "wood-stove", "carbon-monoxide-prevention", "extreme-cold"],
                                 sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Firewood and heating", table: "Heating"))
    }

    private func perDay(_ estimate: HeatingEstimate) -> String {
        "\(app.rounded(estimate.perDay.low, .up, digits: 1))–\(app.rounded(estimate.perDay.high, .up, digits: 1))"
    }

    private func field(_ title: String, _ prompt: String, _ text: Binding<String>, _ id: String, signed: Bool = false) -> some View {
        CalculatorField(title: title, prompt: prompt, text: text, id: "heating.\(id)", signed: signed)
    }
}
