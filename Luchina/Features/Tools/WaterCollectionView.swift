import SwiftUI

extension Tool {
    static let waterCollection = Tool(
        id: "waterCollection",
        symbol: "cloud.rain.fill",
        title: { $0.text("Collected water", table: "WaterCollection") },
        detail: { $0.text("Water from rain, or in a bath or container", table: "WaterCollection") },
        screen: { AnyView(WaterCollectionView()) }
    )
}

/// The entered text of one calculation. A blank field is missing and never zero.
struct WaterCollectionForm {
    enum Source: Hashable { case rain, container }
    enum Shape: Hashable { case rectangular, cylinder, bath }

    enum Result<Value> {
        case missing, invalid
        case value(Value)
    }

    var source = Source.rain
    var shape = Shape.rectangular
    var area = ""
    var rainfall = ""
    var length = ""
    var width = ""
    var depth = ""
    var people = ""
    var rate = ""

    static func units(for locale: Locale) -> CollectionUnits {
        locale.measurementSystem == .us ? .us : .metric
    }

    /// The same digits describe another size in other units. The number of people has no unit.
    mutating func changeUnits() {
        (area, rainfall, length, width, depth, rate) = ("", "", "", "", "", "")
    }

    func rain(_ units: CollectionUnits, locale: Locale) -> Result<RainEstimate> {
        Self.read([area, rainfall], locale: locale) { rainCollection(area: $0[0], rainfall: $0[1], units: units) }
    }

    func container(_ units: CollectionUnits, locale: Locale) -> Result<CollectedVolume> {
        let fields = shape == .cylinder ? [width, depth] : [width, depth, length]
        return Self.read(fields, locale: locale) { values in
            let container: WaterContainer = switch shape {
            case .rectangular: .rectangular(length: values[2], width: values[0], depth: values[1])
            case .cylinder: .cylinder(diameter: values[0], depth: values[1])
            case .bath: .bath(length: values[2], width: values[0], depth: values[1])
            }
            return collectedVolume(container: container, units: units)
        }
    }

    func volume(_ units: CollectionUnits, locale: Locale) -> Result<CollectedVolume> {
        switch source {
        case .container: container(units, locale: locale)
        case .rain:
            switch rain(units, locale: locale) {
            case .missing: .missing
            case .invalid: .invalid
            case let .value(estimate): .value(estimate.range)
            }
        }
    }

    func days(_ volume: CollectedVolume, _ units: CollectionUnits, locale: Locale) -> Result<DayRange> {
        Self.read([people, rate], locale: locale) { values in
            UInt32(exactly: values[0]).flatMap { collectionDays(volume: volume, people: $0, rate: values[1], units: units) }
        }
    }

    private static func read<Value>(_ fields: [String], locale: Locale, _ calculate: ([Double]) -> Value?) -> Result<Value> {
        let filled = fields.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let values = filled.compactMap { $0.number(in: locale) }
        guard values.count == filled.count else { return .invalid }
        guard filled.count == fields.count else { return .missing }
        return calculate(values).map(Result.value) ?? .invalid
    }

    /// Rounds down, so the text never shows more water than the estimate. The larger value selects the decimals.
    private static func digits(_ litres: Double, _ unit: MeasureUnit, largest: Double, app: AppLocale) -> String {
        let digits = (convert(value: largest, from: .litre, to: unit) ?? 0) < 10 ? 1 : 0
        let scale = pow(10, Double(digits))
        let value = convert(value: litres, from: .litre, to: unit) ?? 0
        return app.decimal((value * scale + 1e-6).rounded(.down) / scale, fraction: 0 ... digits)
    }

    private static func gallon(_ units: CollectionUnits) -> MeasureUnit { units == .us ? .usGallon : .imperialGallon }

    static func text(_ volume: CollectedVolume, _ units: CollectionUnits, app: AppLocale) -> String {
        func range(_ unit: MeasureUnit) -> (String, String) {
            (digits(volume.low, unit, largest: volume.high, app: app), digits(volume.high, unit, largest: volume.high, app: app))
        }
        let litres = range(.litre)
        guard units != .metric else { return app.text("\(litres.0)–\(litres.1) L", table: "WaterCollection") }
        let gallons = range(gallon(units))
        return app.text("\(gallons.0)–\(gallons.1) gal (\(litres.0)–\(litres.1) L)", table: "WaterCollection")
    }

    static func text(_ litres: Double, _ units: CollectionUnits, app: AppLocale) -> String {
        let amount = digits(litres, .litre, largest: litres, app: app)
        guard units != .metric else { return app.text("\(amount) L", table: "WaterCollection") }
        return app.text("\(digits(litres, gallon(units), largest: litres, app: app)) gal (\(amount) L)", table: "WaterCollection")
    }

    /// No water is a known zero. A small volume is not.
    static func text(_ days: DayRange, of volume: CollectedVolume, app: AppLocale) -> String {
        if volume.high == 0 { return app.decimal(0) }
        if days.high == 0 { return app.text("Less than 1", table: "WaterCollection") }
        let high = app.decimal(Double(days.high))
        if days.low == 0 { return app.text("From less than 1 to \(high)", table: "WaterCollection") }
        return days.low == days.high ? high : "\(app.decimal(Double(days.low)))–\(high)"
    }
}

struct WaterCollectionView: View {
    /// The step of each guide that names collected water or water for other uses.
    static let guideSteps = ["water-uses": 4, "water-supply": 1, "toilet-without-water": 1]

    private static let guides = ["safer-water", "water-uses", "water-containers", "children-near-water"]
    private static let checked = "2026-12-31"
    private static let sources: [(name: String, url: String)] = [
        ("US Department of Energy · Rainwater Harvesting Systems Technology Review",
         "https://www.energy.gov/cmei/femp/rainwater-harvesting-systems-technology-review"),
        ("US CDC · Collecting Rainwater and Your Health",
         "https://www.cdc.gov/healthywater/drinking/private/rainwater-collection.html"),
        ("US CDC · How to Find Clean Water in an Emergency",
         "https://www.cdc.gov/water-emergency/about/how-to-find-clean-water-in-an-emergency.html"),
        ("US CDC · How to Make Water Safe in an Emergency",
         "https://www.cdc.gov/water-emergency/about/index.html"),
        ("US CDC · How to Create an Emergency Water Supply",
         "https://www.cdc.gov/water-emergency/about/how-to-create-and-store-an-emergency-water-supply.html"),
        ("UK Government · Water supply interruptions or outages",
         "https://beready.campaign.gov.uk/be-informed-about-hazards/water-supply-interruptions-or-outages/"),
        ("WHO · How much water is needed in emergencies",
         "https://cdn.who.int/media/docs/default-source/wash-documents/who-tn-09-how-much-water-is-needed.pdf"),
        ("Victoria Department of Health · Bushfires and your private drinking water supply",
         "https://www.betterhealth.vic.gov.au/health/healthyliving/bushfires-and-water-tanks"),
        ("US CPSC · Drowning in bathtubs and buckets",
         "https://www.cpsc.gov/Newsroom/News-Releases/2012/In-Home-Danger-CPSC-Warns-of-Children-Drowning-in-Bathtubs-Bath-Seats-and-Buckets-More-than-400-deaths-estimated-over-a-five-year-period/"),
        ("NHS · Baby and toddler safety",
         "https://www.nhs.uk/conditions/baby/first-aid-and-safety/safety/baby-and-toddler-safety/"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = WaterCollectionForm()
    @State private var selectedUnits: CollectionUnits?

    private var units: CollectionUnits { selectedUnits ?? WaterCollectionForm.units(for: app.locale) }

    var body: some View {
        Form {
            Section {
                Label(app.text("Collected water is not drinking water. Do not drink it, cook with it or wash dishes with it. Use it to flush toilets and water plants.", table: "WaterCollection"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("collection.warning")
            }
            Section {
                Picker(app.text("Water source", table: "WaterCollection"), selection: $form.source) {
                    Text(app.text("Rain", table: "WaterCollection")).tag(WaterCollectionForm.Source.rain)
                    Text(app.text("Container", table: "WaterCollection")).tag(WaterCollectionForm.Source.container)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("collection.source")
                Picker(app.text("Units", table: "WaterCollection"), selection: Binding { units } set: {
                    if $0 != units { form.changeUnits() }
                    selectedUnits = $0
                }) {
                    Text(app.text("Metric", table: "WaterCollection")).tag(CollectionUnits.metric)
                    Text(app.text("US", table: "WaterCollection")).tag(CollectionUnits.us)
                    Text(app.text("Imperial", table: "WaterCollection")).tag(CollectionUnits.imperial)
                }
                .accessibilityIdentifier("collection.units")
            } footer: {
                Text(app.text("A change of units clears the sizes and the daily rate.", table: "WaterCollection"))
            }
            if form.source == .rain { rainSection } else { containerSection }
            volumeSection
            daysSection
            risksSection
            linksSection
            sourcesSection
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(app.text("Collected water", table: "WaterCollection"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private var lengthUnit: String {
        units == .metric ? app.text("cm", table: "WaterCollection") : app.text("in", table: "WaterCollection")
    }

    private var rainSection: some View {
        Section {
            field(units == .metric ? app.text("Roof area seen from above, m²", table: "WaterCollection")
                : app.text("Roof area seen from above, ft²", table: "WaterCollection"),
                prompt: units == .metric ? "50" : "500", text: $form.area, id: "area")
            field(units == .metric ? app.text("Rainfall, mm", table: "WaterCollection") : app.text("Rainfall, in", table: "WaterCollection"),
                  prompt: units == .metric ? "10" : app.decimal(0.5, fraction: 1 ... 1), text: $form.rainfall, id: "rainfall")
        } footer: {
            Text(app.text("Count only the part of the roof that drains to your container. Use its horizontal area, not the area of the slope. A rain forecast can be wrong.", table: "WaterCollection"))
        }
    }

    private var containerSection: some View {
        Section {
            Picker(app.text("Shape", table: "WaterCollection"), selection: $form.shape) {
                Text(app.text("Rectangular", table: "WaterCollection")).tag(WaterCollectionForm.Shape.rectangular)
                Text(app.text("Upright cylinder", table: "WaterCollection")).tag(WaterCollectionForm.Shape.cylinder)
                Text(app.text("Bath", table: "WaterCollection")).tag(WaterCollectionForm.Shape.bath)
            }
            .accessibilityIdentifier("collection.shape")
            if form.shape == .cylinder {
                field(app.text("Inside diameter, \(lengthUnit)", table: "WaterCollection"), prompt: units == .metric ? "60" : "24", text: $form.width, id: "width")
            } else {
                field(app.text("Inside length, \(lengthUnit)", table: "WaterCollection"), prompt: units == .metric ? "150" : "60", text: $form.length, id: "length")
                field(app.text("Inside width, \(lengthUnit)", table: "WaterCollection"), prompt: units == .metric ? "60" : "24", text: $form.width, id: "width")
            }
            field(app.text("Water depth, \(lengthUnit)", table: "WaterCollection"), prompt: units == .metric ? "30" : "12", text: $form.depth, id: "depth")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(app.text("Measure from the bottom to the water, or to the level that you plan to fill.", table: "WaterCollection"))
                if form.shape == .bath {
                    Text(app.text("Measure the length and the width of the bath halfway down the water.", table: "WaterCollection"))
                }
            }
        }
    }

    private var volumeSection: some View {
        Section {
            switch form.volume(units, locale: app.locale) {
            case .missing:
                Text(app.text("Enter all sizes to see the volume.", table: "WaterCollection")).foregroundStyle(.secondary)
                    .accessibilityIdentifier("collection.missing")
            case .invalid:
                Label(app.text("Could not calculate the volume. Enter numbers in the selected format. Sizes must be above zero and not too large.", table: "WaterCollection"),
                      systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("collection.invalid")
            case let .value(volume):
                LabeledContent(form.source == .container && form.shape == .bath ? app.text("Approximate volume", table: "WaterCollection")
                    : app.text("Estimated volume", table: "WaterCollection"),
                    value: WaterCollectionForm.text(volume, units, app: app))
                    .font(.headline)
                    .accessibilityIdentifier("collection.volume")
                if form.source == .rain, case let .value(rain) = form.rain(units, locale: app.locale) {
                    LabeledContent(app.text("Maximum without losses", table: "WaterCollection"), value: WaterCollectionForm.text(rain.maximum, units, app: app))
                        .accessibilityIdentifier("collection.maximum")
                }
            }
        } header: {
            Text(app.text("Volume", table: "WaterCollection"))
        } footer: {
            if form.source == .rain {
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.text("1 mm of rain on 1 m² is at most 1 litre. The range is 75–90% of that maximum, the typical efficiency of a complete roof system. The roof surface, the first dirty water, evaporation, gutters and leaks take the rest. A light shower, an absorbent roof or a simple barrel can give much less. You cannot keep more than your containers hold.", table: "WaterCollection"))
                    if units != .metric, let inch = rainCollection(area: 1, rainfall: 1, units: units),
                       let gallons = convert(value: inch.maximum, from: .litre, to: units == .us ? .usGallon : .imperialGallon) {
                        Text(app.text("1 in of rain on 1 ft² is at most about \(app.decimal(gallons, fraction: 2 ... 2)) gal.", table: "WaterCollection"))
                    }
                }
            } else if form.shape == .bath {
                Text(app.text("This is an approximation, because a bath has rounded sides. The low value assumes an oval and the high value a rectangle. Each size can be wrong by 1 cm (\(app.decimal(0.4, fraction: 1 ... 1)) in).", table: "WaterCollection"))
            } else {
                Text(app.text("The range assumes that each size can be wrong by 1 cm (\(app.decimal(0.4, fraction: 1 ... 1)) in).", table: "WaterCollection"))
            }
        }
    }

    private var daysSection: some View {
        Section {
            field(app.text("Number of people", table: "WaterCollection"), prompt: "2", text: $form.people, id: "people", keyboard: .numberPad)
            field(units == .metric ? app.text("Water per person per day, L", table: "WaterCollection")
                : app.text("Water per person per day, gal", table: "WaterCollection"),
                prompt: units == .metric ? "15" : "4", text: $form.rate, id: "rate")
            if case let .value(volume) = form.volume(units, locale: app.locale) {
                switch form.days(volume, units, locale: app.locale) {
                case .missing:
                    Text(app.text("Enter the people and the daily rate to see the days.", table: "WaterCollection")).foregroundStyle(.secondary)
                case .invalid:
                    Label(app.text("Could not calculate the days. Enter a whole number of people and a daily rate above zero. The values must not be too large.", table: "WaterCollection"),
                          systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("collection.invalidDays")
                case let .value(days):
                    LabeledContent(app.text("Whole days at this rate", table: "WaterCollection"), value: WaterCollectionForm.text(days, of: volume, app: app))
                        .font(.headline)
                        .accessibilityIdentifier("collection.days")
                }
            }
        } header: {
            Text(app.text("How long it lasts", table: "WaterCollection"))
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(app.text("These days are for flushing and other uses, not for drinking. Keep safe drinking water separately.", table: "WaterCollection"))
                Text(app.text("Advice for one person per day: safe water only for drinking, \(need(3)) (UK government). For drinking, cooking and other uses, \(need(3.786)) (US CDC). For all basic needs with hygiene, \(need(7.5)) to \(need(15)) (WHO). Heat, illness, pregnancy and children increase the need.", table: "WaterCollection"))
                Text(app.text("The app does not add this water to your supplies or to the readiness estimate.", table: "WaterCollection"))
            }
        }
    }

    private var risksSection: some View {
        Section(app.text("Before you use it", table: "WaterCollection")) {
            Label(app.text("Young children can drown within seconds in about 5 cm (2 in) of water. Never leave a child alone near a filled bath, bucket or barrel. Empty containers after use and keep them out of reach.", table: "WaterCollection"),
                  systemImage: "figure.and.child.holdinghands")
                .accessibilityIdentifier("collection.children")
            Label(app.text("Boiling and disinfection act on germs. They do not remove chemicals. If fuel, fire retardants or other toxic chemicals are possible, do not use the water at all. A roof and pipes can also add lead, copper or asbestos. Do not drink that water or cook with it.", table: "WaterCollection"),
                  systemImage: "flask")
                .accessibilityIdentifier("collection.risks")
            Label(app.text("If there is a fire risk nearby, disconnect the downpipe before ash and smoke reach the roof. Do not drink water that ash has reached.", table: "WaterCollection"),
                  systemImage: "smoke")
            Label(app.text("Let the first rain run off, because it washes dirt, bird droppings and dust from the roof. A first-flush diverter does this. The water after it is still not safe to drink.", table: "WaterCollection"),
                  systemImage: "arrow.triangle.branch")
                .accessibilityIdentifier("collection.firstFlush")
            Label(app.text("Advice differs. The UK government says not to drink water from a rain barrel and to use it for toilets and plants. The US CDC lists rainwater as a possible emergency source after treatment, if only germs are a risk. Use it that way only if you have no safe water. Check local rules.", table: "WaterCollection"),
                  systemImage: "info.circle")
        }
    }

    private var linksSection: some View {
        Section {
            let _ = PackageStore.shared.guideRevision
            let catalog = Guide.catalog(app)
            ForEach(Self.guides.compactMap { id in catalog.first { $0.id == id } }) { guide in
                NavigationLink { GuideView(guide: guide) } label: {
                    Label(guide.title, systemImage: guide.icon)
                }
                .accessibilityIdentifier("collection.guide.\(guide.id)")
            }
        }
    }

    private var sourcesSection: some View {
        Section {
            ForEach(Self.sources, id: \.url) { source in
                if let url = URL(string: source.url) {
                    Link(source.name, destination: url).font(.footnote).frame(minHeight: 44)
                }
            }
        } header: {
            Text(app.text("Sources (online)", table: "WaterCollection"))
        } footer: {
            Text(app.text("Checked on \(Self.checked). No specialist has reviewed this tool.", table: "WaterCollection"))
        }
    }

    private func need(_ litres: Double) -> String { WaterCollectionForm.text(litres, units, app: app) }

    private func field(_ title: String, prompt: String, text: Binding<String>, id: String, keyboard: UIKeyboardType = .decimalPad) -> some View {
        EntryField(title: title, prompt: prompt, text: text, keyboard: keyboard, fieldID: "collection.\(id)")
    }
}

/// Opens the calculator from a guide step. It needs no open plan.
struct WaterCollectionGuideLink: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        NavigationLink { WaterCollectionView() } label: {
            Label(app.text("Calculate collected water", table: "WaterCollection"), systemImage: Tool.waterCollection.symbol)
                .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
        }
        .accessibilityIdentifier("guide.waterCollection")
    }
}
