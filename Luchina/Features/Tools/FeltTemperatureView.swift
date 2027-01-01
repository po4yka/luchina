import SwiftUI

extension Tool {
    static let feltTemperature = Tool(
        id: "feltTemperature",
        symbol: "thermometer.variable.and.figure",
        title: { $0.text("Wind chill and heat", table: "FeltTemperature") },
        detail: { $0.text("Apparent temperature and the official risk level", table: "FeltTemperature") },
        guides: ["extreme-cold", "exposed-heat"],
        terms: { $0.text("wind, cold, frost, chill, heat, humidity, feels like, weather, temperature", table: "FeltTemperature") },
        screen: { AnyView(FeltTemperatureView()) }
    )
}

struct FeltTemperatureForm {
    enum Wind: Hashable { case kilometresPerHour, metresPerSecond, milesPerHour }

    var air = ""
    var wind = ""
    var humidity = ""

    /// The humidity in percent has no other unit.
    mutating func clearTemperature() { (air, wind) = ("", "") }

    /// The index selects the value that it needs, so the other one can stay empty.
    func output(_ units: CalculatorUnits, wind unit: Wind, locale: Locale) -> CalculatorResult<FeltTemperature> {
        guard case let .value(windValue) = CalculatorResult<Double?>.optional(wind, locale: locale),
              case let .value(humidityValue) = CalculatorResult<Double?>.optional(humidity, locale: locale) else { return .invalid }
        let speed = windValue.flatMap { value -> Double? in
            switch unit {
            case .kilometresPerHour: value
            case .metresPerSecond: value * 3.6
            case .milesPerHour: convert(value: value, from: .mile, to: .kilometre)
            }
        }
        if windValue != nil, speed == nil { return .invalid }
        let result = CalculatorResult<FeltTemperature>.read([air], locale: locale) { values in
            convert(value: values[0], from: units.temperature, to: .celsius)
                .flatMap { feltTemperature(air: $0, wind: speed, humidity: humidityValue) }
        }
        // The core gives no value if the necessary field is empty. A possible value there shows the difference.
        if case .invalid = result, speed == nil || humidityValue == nil,
           let air = air.number(in: locale).flatMap({ convert(value: $0, from: units.temperature, to: .celsius) }),
           feltTemperature(air: air, wind: speed ?? 10, humidity: humidityValue ?? 50) != nil { return .missing }
        return result
    }
}

struct FeltTemperatureView: View {
    private static let sources: [(name: String, url: String)] = [
        ("Environment and Climate Change Canada · Wind chill index",
         "https://www.canada.ca/en/services/environment/weather/severeweather/wind-chill-index.html"),
        ("Environment and Climate Change Canada · Glossary, wind chill", "https://climate.weather.gc.ca/glossary_e.html"),
        ("US National Weather Service · Wind Chill Chart", "https://www.weather.gov/media/safety/windchillchart3.pdf"),
        ("US National Weather Service · Cold FAQs", "https://www.weather.gov/safety/cold-faqs"),
        ("US National Weather Service · Heat Index", "https://www.weather.gov/safety/heat-index"),
        ("US Weather Prediction Center · Heat Index Equation", "https://www.wpc.ncep.noaa.gov/html/heatindex_equation.shtml"),
        ("US National Weather Service, Amarillo · Heat index levels", "https://www.weather.gov/ama/heatindex"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = FeltTemperatureForm()
    @State private var selected: CalculatorUnits?
    @State private var selectedWind: FeltTemperatureForm.Wind?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }
    private var wind: FeltTemperatureForm.Wind { selectedWind ?? (units == .us ? .milesPerHour : .kilometresPerHour) }

    var body: some View {
        Form {
            CalculatorUnitsPicker(units: Binding { units } set: {
                selected = $0
                selectedWind = nil
            }, id: "felt") { form.clearTemperature() }
            Section {
                CalculatorField(title: app.title(app.text("Air temperature", table: "FeltTemperature"), units.temperature),
                                prompt: units == .us ? "14" : "-10", text: $form.air, id: "felt.air", signed: true)
                Picker(app.text("Wind speed in", table: "FeltTemperature"), selection: Binding { wind } set: {
                    if $0 != wind { form.wind = "" }
                    selectedWind = $0
                }) {
                    Text(app.text("km/h", table: "FeltTemperature")).tag(FeltTemperatureForm.Wind.kilometresPerHour)
                    Text(app.text("m/s", table: "FeltTemperature")).tag(FeltTemperatureForm.Wind.metresPerSecond)
                    Text(app.text("mph", table: "FeltTemperature")).tag(FeltTemperatureForm.Wind.milesPerHour)
                }
                .accessibilityIdentifier("felt.windUnit")
                CalculatorField(title: app.text("Wind speed", table: "FeltTemperature"), prompt: "20", text: $form.wind, id: "felt.wind")
                CalculatorField(title: app.text("Relative humidity, %", table: "FeltTemperature"), prompt: "60", text: $form.humidity, id: "felt.humidity")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.text("Enter the values from a forecast or your own instruments. At 10 °C (50 °F) or colder, the wind is necessary. In heat, the humidity is necessary.", table: "FeltTemperature"))
                    Text(app.text("For the wind, use the forecast. It gives the wind 10 m (33 ft) above open ground. A hand-held meter shows less wind, so the result can look less dangerous than it is.", table: "FeltTemperature"))
                        .accessibilityIdentifier("felt.windNote")
                }
            }
            results
            Section(app.text("Limits", table: "FeltTemperature")) {
                Text(app.text("The index is for a healthy adult. It does not include wet clothes, hard work, illness, age or medicines. The danger can be greater than the level shows.", table: "FeltTemperature"))
                Text(app.text("A low level does not mean that there is no danger. Follow the warnings of your local weather service, which can use other levels.", table: "FeltTemperature"))
            }
            CalculatorReferences(id: "felt", guides: ["extreme-cold", "frostbite", "hypothermia", "exposed-heat", "heat-exhaustion", "heatstroke"],
                                 sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Wind chill and heat", table: "FeltTemperature"))
    }

    private var results: some View {
        Section(app.text("Result", table: "FeltTemperature")) {
            CalculatorOutput(result: form.output(units, wind: wind, locale: app.locale), id: "felt") { output in
                switch output {
                case let .cold(value, level):
                    CalculatorRow(title: app.text("Wind chill", table: "FeltTemperature"), value: temperature(value), id: "felt.value")
                    if let level {
                        CalculatorRow(title: app.text("Level in Canada", table: "FeltTemperature"), value: Self.title(level, app: app), id: "felt.level")
                        if let time = Self.freezing(level, app: app) {
                            Label(time, systemImage: "hand.raised.slash").accessibilityIdentifier("felt.freezing")
                        }
                    } else {
                        Text(app.text("Canada gives a level only if the air is at 0 °C (32 °F) or colder.", table: "FeltTemperature"))
                            .accessibilityIdentifier("felt.noLevel")
                    }
                case let .heat(shade, shadeLevel, sun, sunLevel):
                    CalculatorRow(title: app.text("Heat index in the shade", table: "FeltTemperature"), value: heat(shade, shadeLevel), id: "felt.value")
                    CalculatorRow(title: app.text("In full sunshine, up to", table: "FeltTemperature"), value: heat(sun, sunLevel), id: "felt.sun")
                    Text(app.text("Levels of the US National Weather Service. Its offices publish different limits, and the app uses the lower ones.", table: "FeltTemperature"))
                    Label(app.text("The index is for light wind. A strong, very hot and dry wind can be extremely dangerous, and the index does not show it.", table: "FeltTemperature"),
                          systemImage: "wind")
                        .accessibilityIdentifier("felt.hotWind")
                case .aboveChart:
                    Label(app.text("Extreme danger. The heat index is above the official chart.", table: "FeltTemperature"), systemImage: "exclamationmark.octagon.fill")
                        .accessibilityIdentifier("felt.aboveChart")
                case .tooHot:
                    Label(app.text("No value. The app calculates the heat index only up to 44 °C (112 °F). This heat is dangerous. Follow the official warnings.", table: "FeltTemperature"),
                          systemImage: "exclamationmark.octagon.fill")
                        .accessibilityIdentifier("felt.tooHot")
                case .noIndex:
                    Text(app.text("No index for these values. Wind chill is for 10 °C (50 °F) or colder, and above 0 °C only with a wind of 5 km/h (3 mph) or more. The heat index starts at about 27 °C (80 °F).", table: "FeltTemperature"))
                        .accessibilityIdentifier("felt.noIndex")
                }
            }
        }
    }

    /// Both weather services publish the index in whole degrees, rounded to the nearest one.
    private func temperature(_ celsius: Double) -> String {
        "\(app.decimal(convert(value: celsius, from: .celsius, to: units.temperature) ?? 0)) \(app.symbol(units.temperature))"
    }

    private func heat(_ celsius: Double, _ level: HeatRisk?) -> String {
        let level = level.map { Self.title($0, app: app) } ?? app.text("Below the first level", table: "FeltTemperature")
        return "\(temperature(celsius)) · \(level)"
    }

    static func title(_ level: ColdRisk, app: AppLocale) -> String {
        switch level {
        case .low: app.text("Low risk", table: "FeltTemperature")
        case .moderate: app.text("Moderate risk", table: "FeltTemperature")
        case .high: app.text("High risk", table: "FeltTemperature")
        case .veryHigh: app.text("Very high risk", table: "FeltTemperature")
        case .severe: app.text("Severe risk", table: "FeltTemperature")
        case .extreme: app.text("Extreme risk", table: "FeltTemperature")
        }
    }

    static func title(_ level: HeatRisk, app: AppLocale) -> String {
        switch level {
        case .caution: app.text("Caution", table: "FeltTemperature")
        case .extremeCaution: app.text("Extreme caution", table: "FeltTemperature")
        case .danger: app.text("Danger", table: "FeltTemperature")
        case .extremeDanger: app.text("Extreme danger", table: "FeltTemperature")
        }
    }

    static func freezing(_ level: ColdRisk, app: AppLocale) -> String? {
        switch level {
        case .low, .moderate: nil
        case .high: app.text("Exposed skin can freeze in 10 to 30 minutes.", table: "FeltTemperature")
        case .veryHigh: app.text("Exposed skin can freeze in 5 to 10 minutes, or faster in wind above 50 km/h (31 mph).", table: "FeltTemperature")
        case .severe: app.text("Exposed skin can freeze in 2 to 5 minutes, or faster in wind above 50 km/h (31 mph).", table: "FeltTemperature")
        case .extreme: app.text("Exposed skin can freeze in less than 2 minutes.", table: "FeltTemperature")
        }
    }
}
