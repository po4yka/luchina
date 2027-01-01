import SwiftUI

extension Tool {
    static let hygieneWater = Tool(
        id: "hygieneWater",
        symbol: "toilet.fill",
        title: { $0.text("Water for washing and toilet", table: "HygieneWater") },
        detail: { $0.text("A separate budget, without drinking water", table: "HygieneWater") },
        guides: ["hygiene-without-water", "toilet-without-water"],
        terms: { $0.text("hygiene, wash, hands, toilet, flush, bucket, water, litres", table: "HygieneWater") },
        screen: { AnyView(HygieneWaterView()) }
    )
}

struct HygieneWaterForm {
    enum Toilet: Hashable { case bucket, pourFlush, none }

    var people = ""
    var toilet = Toilet.bucket
    var flush = ""
    var flushes = ""
    var washingStock = ""
    var toiletStock = ""

    /// The numbers of people and flushes have no unit.
    mutating func clearVolumes() { (flush, washingStock, toiletStock) = ("", "", "") }

    func budget(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<HygieneBudget> {
        var stocks: [Double?] = []
        for text in [washingStock, toilet == .none ? "" : toiletStock] {
            guard case let .value(value) = CalculatorResult<Double?>.optional(text, locale: locale) else { return .invalid }
            let litres = value.flatMap { convert(value: $0, from: units.volume, to: .litre) }
            if value != nil, litres == nil { return .invalid }
            stocks.append(litres)
        }
        return .read(toilet == .bucket ? [people, flush, flushes] : [people], locale: locale) { values in
            let use: ToiletWater
            switch toilet {
            case .pourFlush: use = .pourFlush
            case .none: use = .noWater
            case .bucket:
                guard let litres = convert(value: values[1], from: units.volume, to: .litre) else { return nil }
                use = .bucket(litres: litres, flushes: values[2])
            }
            return UInt32(exactly: values[0]).flatMap {
                hygieneBudget(people: $0, toilet: use, washingStock: stocks[0], toiletStock: stocks[1])
            }
        }
    }
}

struct HygieneWaterView: View {
    private static let sources: [(name: String, url: String)] = [
        ("WHO · How much water is needed in emergencies",
         "https://cdn.who.int/media/docs/default-source/wash-documents/who-tn-09-how-much-water-is-needed.pdf"),
        ("Sphere Handbook 2018 (copy of UNICEF)", "https://www.unicef.org/media/61556/file"),
        ("US CDC · How to Make Water Safe in an Emergency", "https://www.cdc.gov/water-emergency/about/index.html"),
        ("US National Park Service · Bucket Flush",
         "https://www.nps.gov/grca/getinvolved/upload/Grand-Canyon-Community-At-Home-Conservation-Guide-Bucket-Flush.pdf"),
        ("UK Government · Water supply interruptions or outages",
         "https://prepare.campaign.gov.uk/be-informed-about-hazards/water-supply-interruptions-or-outages"),
        ("UK Government · Water and sanitation during a power outage",
         "https://www.gov.uk/government/publications/public-health-advice-from-uk-cmos-during-a-national-power-outage/water-and-sanitation-scripts-for-broadcast-media"),
        ("CCW · Sewer flooding", "https://www.ccw.org.uk/faq/sewer-flooding-what-to-do-if-your-home-is-affected/"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = HygieneWaterForm()
    @State private var selected: CalculatorUnits?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }

    var body: some View {
        Form {
            Section {
                Label(app.text("This budget does not include water for drinking or food. Keep that water separate and do not count it here.", table: "HygieneWater"),
                      systemImage: "drop.triangle.fill")
                    .accessibilityIdentifier("hygiene.warning")
            }
            CalculatorUnitsPicker(units: Binding { units } set: { selected = $0 }, id: "hygiene") { form.clearVolumes() }
            Section {
                CalculatorField(title: app.text("Number of people", table: "HygieneWater"), prompt: "4", text: $form.people, id: "hygiene.people")
                Picker(app.text("Toilet", table: "HygieneWater"), selection: $form.toilet) {
                    Text(app.text("Flushed with a bucket", table: "HygieneWater")).tag(HygieneWaterForm.Toilet.bucket)
                    Text(app.text("Pour-flush toilet", table: "HygieneWater")).tag(HygieneWaterForm.Toilet.pourFlush)
                    Text(app.text("Without water", table: "HygieneWater")).tag(HygieneWaterForm.Toilet.none)
                }
                .accessibilityIdentifier("hygiene.toilet")
                if form.toilet == .bucket {
                    volume(app.text("Water for one flush", table: "HygieneWater"), units == .us ? "2" : "6", $form.flush, "flush")
                    CalculatorField(title: app.text("Flushes for each person each day", table: "HygieneWater"), prompt: "3", text: $form.flushes, id: "hygiene.flushes")
                }
            } footer: {
                if form.toilet == .bucket {
                    Text(app.text("Measure the water that clears your toilet. The US National Park Service says that 4 to 8 L (1 to 2 gal) often works. Stop if the water rises and does not drain.", table: "HygieneWater"))
                }
            }
            Section {
                volume(app.text("Clean water for washing", table: "HygieneWater"), units == .us ? "25" : "100", $form.washingStock, "washingStock")
                if form.toilet != .none {
                    volume(app.text("Other water for the toilet", table: "HygieneWater"), units == .us ? "25" : "100", $form.toiletStock, "toiletStock")
                }
            } header: {
                Text(app.text("Your stock (optional)", table: "HygieneWater"))
            } footer: {
                Text(app.text("Wash hands and the body only with clean water. Rainwater can flush a toilet. Do not count the same water two times.", table: "HygieneWater"))
            }
            results
            Section(app.text("Before you flush", table: "HygieneWater")) {
                Label(app.text("Do not flush if the sewer is damaged or blocked, if sewage comes back or if the authorities tell you not to. Sewage pumps can stop during a power cut.", table: "HygieneWater"),
                      systemImage: "nosign")
                    .accessibilityIdentifier("hygiene.sewer")
            }
            CalculatorReferences(id: "hygiene", guides: ["hygiene-without-water", "toilet-without-water", "handwashing-station", "water-uses", "safer-water"],
                                 sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Water for washing and toilet", table: "HygieneWater"))
    }

    private var results: some View {
        Section {
            CalculatorOutput(result: form.budget(units, locale: app.locale), id: "hygiene") { budget in
                CalculatorRow(title: app.text("Washing, each day", table: "HygieneWater"), value: need(budget.washing), id: "hygiene.washing")
                if let days = budget.washingDays {
                    CalculatorRow(title: app.text("Days of water for washing", table: "HygieneWater"),
                                  value: app.count(days, isZero: form.washingStock.number(in: app.locale) == 0), id: "hygiene.washingDays")
                }
                if form.toilet != .none {
                    CalculatorRow(title: app.text("Toilet, each day", table: "HygieneWater"), value: need(budget.toilet), id: "hygiene.toiletNeed")
                    if let days = budget.toiletDays {
                        CalculatorRow(title: app.text("Days of water for the toilet", table: "HygieneWater"),
                                      value: app.count(days, isZero: form.toiletStock.number(in: app.locale) == 0), id: "hygiene.toiletDays")
                    }
                }
            }
        } header: {
            Text(app.text("Budget", table: "HygieneWater"))
        } footer: {
            Text(app.text("WHO and Sphere use 2 to 6 L (0.6 to 1.6 gal) for basic washing and 3 to 5 L (0.8 to 1.4 gal) for a pour-flush toilet, for each person each day. These are minimum quantities for an emergency. Care of a baby or an ill person needs more.", table: "HygieneWater"))
        }
    }

    private func need(_ range: ValueRange) -> String {
        app.amount(range, units.volume, from: .litre, .up, digits: units == .us ? 1 : 0)
    }

    private func volume(_ title: String, _ prompt: String, _ text: Binding<String>, _ id: String) -> some View {
        CalculatorField(title: app.title(title, units.volume), prompt: prompt, text: text, id: "hygiene.\(id)")
    }
}
