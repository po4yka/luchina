import SwiftUI

extension Tool {
    static let cookingFuel = Tool(
        id: "cookingFuel",
        symbol: "flame.fill",
        title: { $0.text("Cooking fuel", table: "CookingFuel") },
        detail: { $0.text("How many boils and days the gas lasts", table: "CookingFuel") },
        guides: ["cook-without-power"],
        terms: { $0.text("gas, canister, cylinder, stove, burner, boil, tea, cook, fuel", table: "CookingFuel") },
        screen: { AnyView(CookingFuelView()) }
    )
}

struct CookingFuelForm {
    var before = ""
    var after = ""
    var boils = ""
    var step = ""
    var harsher = false
    var empty = ""
    var spare = ""
    var perDay = ""

    /// The numbers of boils have no unit.
    mutating func clearWeights() { (before, after, step, empty, spare) = ("", "", "", "", "") }

    private func test(_ values: [Double], _ units: CalculatorUnits) -> BoilTest? {
        let weights = [values[0], values[1], values[3]].compactMap { convert(value: $0, from: units.light, to: .gram) }
        guard weights.count == 3 else { return nil }
        return BoilTest(before: weights[0], after: weights[1], boils: values[2], step: weights[2], harsher: harsher)
    }

    func use(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<BoilUse> {
        .read([before, after, boils, step], locale: locale) { test($0, units).flatMap(boilUse) }
    }

    func supply(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<BoilSupply> {
        let day: Double?
        switch CalculatorResult<Double?>.optional(perDay, locale: locale) {
        case let .value(value): day = value
        case .missing: day = nil
        case .invalid: return .invalid
        }
        return .read([before, after, boils, step, empty, spare], locale: locale) { values in
            guard let test = test(values, units), let empty = convert(value: values[4], from: units.light, to: .gram),
                  let spare = convert(value: values[5], from: units.light, to: .gram) else { return nil }
            return boilSupply(test: test, empty: empty, spare: spare, boilsPerDay: day)
        }
    }
}

struct CookingFuelView: View {
    private static let sources: [(name: String, url: String)] = [
        ("MSR · How much fuel should I carry?",
         "https://cascadedesigns.com/blogs/msr-gear-guides/stoves-101-how-much-fuel-should-i-carry"),
        ("MSR · How to get the most out of your fuel canisters",
         "https://cascadedesigns.com/blogs/msr-gear-guides/stoves-101-how-to-get-the-most-out-of-your-fuel-canisters"),
        ("US Ready.gov · Power Outages", "https://www.ready.gov/power-outages"),
        ("US CPSC · Carbon Monoxide Questions and Answers",
         "https://www.cpsc.gov/Safety-Education/Safety-Education-Centers/Carbon-Monoxide-Information-Center/Carbon-Monoxide-Questions-and-Answers"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = CookingFuelForm()
    @State private var selected: CalculatorUnits?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }

    var body: some View {
        Form {
            Section {
                Label(app.text("Camp stoves and grills make carbon monoxide, which has no smell and can kill. Use them only outdoors and at least 6.1 m (20 ft) from windows, doors and vents.", table: "CookingFuel"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("boil.warning")
            }
            CalculatorUnitsPicker(units: Binding { units } set: { selected = $0 }, id: "boil") { form.clearWeights() }
            Section {
                field(app.text("Canister before the test", table: "CookingFuel"), units == .us ? "13" : "380", $form.before, "before")
                field(app.text("Canister after the test", table: "CookingFuel"), units == .us ? "12" : "340", $form.after, "after")
                CalculatorField(title: app.text("How many times you boiled the pot", table: "CookingFuel"), prompt: "4", text: $form.boils, id: "boil.boils")
                field(app.text("Smallest step of the scale", table: "CookingFuel"), units == .us ? app.decimal(0.1, fraction: 1 ... 1) : "1", $form.step, "step")
                Toggle(app.text("It will be windier or colder than in the test, or I will melt snow", table: "CookingFuel"), isOn: $form.harsher)
                    .accessibilityIdentifier("boil.harsher")
            } header: {
                Text(app.text("Your measurement", table: "CookingFuel"))
            } footer: {
                Text(app.text("Let the stove and the canister cool, and weigh the canister without the stove. Boil the same pot with the usual amount of water each time. The same test works for a bottle of liquid fuel.", table: "CookingFuel"))
            }
            useSection
            Section {
                field(app.text("Weight of the empty canister", table: "CookingFuel"), units == .us ? "5" : "150", $form.empty, "empty")
                field(app.text("Gas in other canisters, 0 if none", table: "CookingFuel"), "0", $form.spare, "spare")
                CalculatorField(title: app.text("Boils for each day", table: "CookingFuel"), prompt: "3", text: $form.perDay, id: "boil.perDay")
            } header: {
                Text(app.text("Your supply", table: "CookingFuel"))
            } footer: {
                Text(app.text("The empty weight can be on the canister or its package. Canisters of the same size can differ. For each other full canister, add the net weight of the gas from the label. Weigh a used canister and subtract its empty weight.", table: "CookingFuel"))
            }
            supplySection
            CalculatorReferences(id: "boil", guides: ["cook-without-power", "carbon-monoxide-prevention", "camping-carbon-monoxide", "gas-cylinder"],
                                 sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Cooking fuel", table: "CookingFuel"))
    }

    private var useSection: some View {
        Section {
            CalculatorOutput(result: form.use(units, locale: app.locale), id: "boil.use") { use in
                switch use {
                case .tooSmall:
                    Label(app.text("The difference is too small for this scale. Boil more water and weigh again.", table: "CookingFuel"), systemImage: "scalemass")
                        .accessibilityIdentifier("boil.tooSmall")
                case let .measured(grams):
                    CalculatorRow(title: app.text("Gas for one boil", table: "CookingFuel"),
                                  value: app.amount(grams, units.light, from: .gram, .up, digits: 1), id: "boil.one")
                }
            }
        } footer: {
            Text(form.harsher
                ? app.text("The higher value is 4 times your measurement. A stove manufacturer says that wind, cold and snow can need 3 to 4 times as much fuel.", table: "CookingFuel")
                : app.text("The higher value adds one third for differences from the test. This margin is an assumption of the app.", table: "CookingFuel"))
        }
    }

    /// Without a usable measurement, the section above already gives the reason.
    @ViewBuilder private var supplySection: some View {
        if case .tooSmall = form.use(units, locale: app.locale).value { EmptyView() } else { supplyResult }
    }

    private var supplyResult: some View {
        Section(app.text("How long it lasts", table: "CookingFuel")) {
            CalculatorOutput(result: form.supply(units, locale: app.locale), id: "boil") { supply in
                CalculatorRow(title: app.text("Gas that remains", table: "CookingFuel"),
                              value: app.amount(supply.grams, units.light, from: .gram, .down, digits: units == .us ? 1 : 0), id: "boil.rest")
                CalculatorRow(title: app.text("Boils that remain", table: "CookingFuel"),
                              value: app.count(supply.boils, isZero: supply.grams.high == 0), id: "boil.count")
                if let days = supply.days {
                    CalculatorRow(title: app.text("Days", table: "CookingFuel"), value: app.count(days, isZero: supply.grams.high == 0), id: "boil.days")
                }
                Text(app.text("Plan with the lower value. A cold or almost empty canister can stop before all its gas is used.", table: "CookingFuel"))
            }
        }
    }

    private func field(_ title: String, _ prompt: String, _ text: Binding<String>, _ id: String) -> some View {
        CalculatorField(title: app.title(title, units.light), prompt: prompt, text: text, id: "boil.\(id)")
    }
}
