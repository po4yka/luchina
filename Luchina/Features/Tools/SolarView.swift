import SwiftUI

extension Tool {
    static let solar = Tool(
        id: "solar",
        symbol: "sun.max.fill",
        title: { $0.text("Solar panel", table: "Solar") },
        detail: { $0.text("Energy for each day and the time to charge", table: "Solar") },
        guides: ["solar-outage"],
        terms: { $0.text("solar, panel, sun, battery, power station, charge, watt, electricity", table: "Solar") },
        screen: { AnyView(SolarView()) }
    )
}

struct SolarForm {
    enum Source: Hashable { case rating, measured }

    var source = Source.rating
    var watts = ""
    var latitude = ""
    /// No default: the wrong hemisphere gives the opposite season.
    var isSouth: Bool?
    var month: Int
    var measured = ""
    var capacity = ""
    var percent = ""

    init(month: Int = Calendar(identifier: .gregorian).component(.month, from: .now)) { self.month = month }

    func day(locale: Locale) -> CalculatorResult<SolarDay> {
        switch source {
        case .measured: .read([measured], locale: locale) { solarDay(source: .measured(wattHours: $0[0])) }
        case .rating:
            if let isSouth {
                .read([watts, latitude], locale: locale) { values in
                    // The picker selects the hemisphere, so a sign would contradict it.
                    values[1] < 0 ? nil : solarDay(source: .rating(watts: values[0], latitude: isSouth ? -values[1] : values[1], month: UInt32(month)))
                }
            } else { .missing }
        }
    }

    func charge(_ day: SolarDay, locale: Locale) -> CalculatorResult<ChargeDays> {
        .read([capacity, percent], locale: locale) { chargeDays(day: day, capacity: $0[0], percent: $0[1]) }
    }
}

struct SolarView: View {
    private static let sources: [(name: String, url: String)] = [
        ("FAO · Irrigation and Drainage Paper 56, chapter 3", "https://www.fao.org/4/x0490e/x0490e07.htm"),
        ("US NREL · PVWatts, system losses", "https://pvwatts.nlr.gov/docs/help_system_sysloss.php"),
        ("US NREL · PVWatts Version 5 Manual", "https://pvwatts.nlr.gov/downloads/pvwattsv5.pdf"),
        ("US DOE · Procuring Solar Energy, shade", "https://www1.eere.energy.gov/femp/pdfs/46078.pdf"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = SolarForm()

    private var months: [String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: app.language.rawValue)
        return calendar.standaloneMonthSymbols
    }

    var body: some View {
        Form {
            Section {
                Picker(app.text("Calculate from", table: "Solar"), selection: $form.source) {
                    Text(app.text("Panel rating", table: "Solar")).tag(SolarForm.Source.rating)
                    Text(app.text("My measurement", table: "Solar")).tag(SolarForm.Source.measured)
                }
                .accessibilityIdentifier("solar.source")
                if form.source == .measured {
                    field(app.text("Energy on one clear day, Wh", table: "Solar"), "350", $form.measured, "measured")
                } else {
                    field(app.text("Rated power of the panel, W", table: "Solar"), "100", $form.watts, "watts")
                    field(app.text("Latitude, degrees", table: "Solar"), "42", $form.latitude, "latitude")
                    Picker(app.text("Hemisphere", table: "Solar"), selection: $form.isSouth) {
                        Text(app.text("Not selected", table: "Solar")).tag(Bool?.none)
                        Text(app.text("North", table: "Solar")).tag(Bool?.some(false))
                        Text(app.text("South", table: "Solar")).tag(Bool?.some(true))
                    }
                    .accessibilityIdentifier("solar.hemisphere")
                    Picker(app.text("Month", table: "Solar"), selection: $form.month) {
                        ForEach(1 ... 12, id: \.self) { Text(months[$0 - 1]).tag($0) }
                    }
                    .accessibilityIdentifier("solar.month")
                }
            } footer: {
                Text(form.source == .measured
                    ? app.text("Your own measurement is the best input. Read the energy that the power station received from the panel on one clear day in the same season.", table: "Solar")
                    : app.text("The Compass tool can show your latitude without a network. The app does not read your location here.", table: "Solar"))
            }
            let day = form.day(locale: app.locale)
            Section {
                CalculatorOutput(result: day, id: "solar") { day in
                    CalculatorRow(title: app.text("Energy for each day", table: "Solar"), value: energy(day.energy), id: "solar.energy")
                    if day.limited {
                        Label(app.text("Farther than 55° from the equator, this method is less accurate in winter.", table: "Solar"), systemImage: "exclamationmark.triangle")
                            .accessibilityIdentifier("solar.limited")
                    }
                }
            } footer: {
                Text(app.text("The lower value is an overcast day and the higher value is a clear day. Several overcast days can follow each other, so plan with the lower value.", table: "Solar"))
            }
            Section(app.text("Power station", table: "Solar")) {
                field(app.text("Capacity, Wh", table: "Solar"), "1000", $form.capacity, "capacity")
                field(app.text("Charge now, %", table: "Solar"), "20", $form.percent, "percent")
                if let day = day.value { charge(day) }
            }
            Section(app.text("Assumptions", table: "Solar")) {
                Text(app.text("The panel lies flat without shade. 25% of the sunlight above the atmosphere reaches the ground on an overcast day and 75% on a clear day. Losses are 14%, without the heat of the panel and the conversion and charging losses of the power station. The lower value also has a margin of one quarter, which is an assumption of the app.", table: "Solar"))
                Text(app.text("Even a narrow shadow can greatly reduce the energy. Snow, dust, window glass and a wrong direction also reduce it. In winter, a panel that faces the Sun can give more than a flat one.", table: "Solar"))
                Text(app.text("The time assumes that no device uses the power station. Check its manual for the permitted voltage and power of a panel.", table: "Solar"))
            }
            CalculatorReferences(id: "solar", guides: ["solar-outage", "power-station", "power-budget"], sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Solar panel", table: "Solar"))
    }

    @ViewBuilder private func charge(_ day: SolarDay) -> some View {
        if day.energy.high < 1e-6 {
            Text(app.text("In the middle of this month, the Sun does not rise, so the panel gives no energy.", table: "Solar")).accessibilityIdentifier("solar.dark")
        } else {
            CalculatorOutput(result: form.charge(day, locale: app.locale), id: "solar.charge") { days in
                CalculatorRow(title: app.text("Days to a full charge", table: "Solar"), value: text(days), id: "solar.days")
            }
        }
    }

    private func text(_ days: ChargeDays) -> String {
        let fast = app.decimal(Double(days.fast))
        guard let slow = days.slow else { return app.text("\(fast) or more", table: "Solar") }
        return slow == days.fast ? fast : "\(fast)–\(app.decimal(Double(slow)))"
    }

    private func energy(_ range: ValueRange) -> String {
        let (low, high) = (app.rounded(range.low, .down), app.rounded(range.high, .down))
        let range = low == high ? low : "\(low)–\(high)"
        return app.text("\(range) Wh", table: "Solar")
    }

    private func field(_ title: String, _ prompt: String, _ text: Binding<String>, _ id: String) -> some View {
        CalculatorField(title: title, prompt: prompt, text: text, id: "solar.\(id)")
    }
}
