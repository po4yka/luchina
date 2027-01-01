import SwiftUI

/// The units of a calculator. The format region selects the first value.
enum CalculatorUnits: Hashable {
    case metric, us

    init(locale: Locale) { self = locale.measurementSystem == .us ? .us : .metric }

    var heavy: MeasureUnit { self == .us ? .pound : .kilogram }
    var light: MeasureUnit { self == .us ? .ounce : .gram }
    var volume: MeasureUnit { self == .us ? .usGallon : .litre }
    var distance: MeasureUnit { self == .us ? .mile : .kilometre }
    var temperature: MeasureUnit { self == .us ? .fahrenheit : .celsius }
}

/// The result of entered text. A blank field is missing and never zero.
enum CalculatorResult<Value> {
    case missing, invalid
    case value(Value)

    var value: Value? { if case let .value(value) = self { value } else { nil } }

    /// An empty optional field is a missing value and not an error.
    static func optional(_ text: String, locale: Locale) -> CalculatorResult<Double?> where Value == Double? {
        if text.isBlank { return .value(nil) }
        return text.number(in: locale).map { .value($0) } ?? .invalid
    }

    static func read(_ fields: [String], locale: Locale, _ calculate: ([Double]) -> Value?) -> Self {
        let filled = fields.filter { !$0.isBlank }
        let values = filled.compactMap { $0.number(in: locale) }
        guard values.count == filled.count else { return .invalid }
        guard filled.count == fields.count else { return .missing }
        return calculate(values).map(Self.value) ?? .invalid
    }
}

private extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}

enum Rounding { case down, up }

extension AppLocale {
    /// The symbol follows the interface language. The format region can have another language.
    /// The formatter gives the name of a unit alone in place of the symbol, so the text of a value is necessary.
    func symbol(_ unit: MeasureUnit) -> String {
        let formatter = MeasurementFormatter()
        formatter.locale = Locale(identifier: language.rawValue)
        formatter.unitStyle = .medium
        formatter.unitOptions = .providedUnit
        let text = formatter.string(from: Measurement(value: 2, unit: unit.foundation))
        return text.filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces)
    }

    func title(_ text: String, _ unit: MeasureUnit) -> String { "\(text), \(symbol(unit))" }

    /// Rounds only to the side that the caller selects, so the text never shows a better result than the core.
    func rounded(_ value: Double, _ side: Rounding, digits: Int = 0) -> String {
        let scale = pow(10, Double(digits))
        let value = side == .down ? (value * scale + 1e-6).rounded(.down) : (value * scale - 1e-6).rounded(.up)
        return decimal(value / scale, fraction: 0 ... digits)
    }

    /// Converts an SI value of the core to the selected unit.
    func amount(_ value: Double, _ unit: MeasureUnit, from base: MeasureUnit, _ side: Rounding, digits: Int = 0) -> String {
        "\(rounded(convert(value: value, from: base, to: unit) ?? 0, side, digits: digits)) \(symbol(unit))"
    }

    func amount(_ range: ValueRange, _ unit: MeasureUnit, from base: MeasureUnit, _ side: Rounding, digits: Int = 0) -> String {
        let low = rounded(convert(value: range.low, from: base, to: unit) ?? 0, side, digits: digits)
        let high = rounded(convert(value: range.high, from: base, to: unit) ?? 0, side, digits: digits)
        return "\(low == high ? low : "\(low)–\(high)") \(symbol(unit))"
    }

    /// Whole days or boils. A result below one is not the same as zero.
    func count(_ range: DayRange, isZero: Bool) -> String {
        if isZero { return decimal(0) }
        if range.high == 0 { return text("Less than 1", table: "Calculators") }
        let high = decimal(Double(range.high))
        if range.low == 0 { return text("From less than 1 to \(high)", table: "Calculators") }
        return range.low == range.high ? high : "\(decimal(Double(range.low)))–\(high)"
    }
}

private extension MeasureUnit {
    var foundation: Unit {
        switch self {
        case .millilitre: UnitVolume.milliliters
        case .litre: UnitVolume.liters
        case .usGallon: UnitVolume.gallons
        case .imperialGallon: UnitVolume.imperialGallons
        case .centimetre: UnitLength.centimeters
        case .metre: UnitLength.meters
        case .kilometre: UnitLength.kilometers
        case .inch: UnitLength.inches
        case .foot: UnitLength.feet
        case .mile: UnitLength.miles
        case .gram: UnitMass.grams
        case .kilogram: UnitMass.kilograms
        case .ounce: UnitMass.ounces
        case .pound: UnitMass.pounds
        case .celsius: UnitTemperature.celsius
        case .fahrenheit: UnitTemperature.fahrenheit
        }
    }
}

struct CalculatorUnitsPicker: View {
    @Environment(\.appLocale) private var app
    @Binding var units: CalculatorUnits
    let id: String
    /// Clears the values that have a unit, because the same digits then describe another size.
    let clear: () -> Void

    var body: some View {
        Section {
            Picker(app.text("Units", table: "Calculators"), selection: Binding { units } set: {
                if $0 != units { clear() }
                units = $0
            }) {
                Text(app.text("Metric", table: "Calculators")).tag(CalculatorUnits.metric)
                Text(app.text("US", table: "Calculators")).tag(CalculatorUnits.us)
            }
            .accessibilityIdentifier("\(id).units")
        } footer: {
            Text(app.text("A change of units clears the values that have a unit.", table: "Calculators"))
        }
    }
}

/// Shows the value, or the reason why there is none.
struct CalculatorOutput<Value, Content: View>: View {
    @Environment(\.appLocale) private var app
    let result: CalculatorResult<Value>
    let id: String
    @ViewBuilder let content: (Value) -> Content

    var body: some View {
        switch result {
        case .missing:
            Text(app.text("Enter all values to see the result.", table: "Calculators")).foregroundStyle(.secondary)
                .accessibilityIdentifier("\(id).missing")
        case .invalid:
            Label(app.text("Could not calculate the result. Use the selected number format and check each value.", table: "Calculators"),
                  systemImage: "exclamationmark.triangle")
                .accessibilityIdentifier("\(id).invalid")
        case let .value(value):
            content(value)
        }
    }
}

/// One result line. At large text sizes the value goes below its name.
struct CalculatorRow: View {
    let title: String
    let value: String
    let id: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            LabeledContent(title, value: value).lineLimit(1)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(value).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier(id)
    }
}

/// The guides and the sources at the end of a calculator.
struct CalculatorReferences: View {
    @Environment(\.appLocale) private var app
    let id: String
    let guides: [String]
    let sources: [(name: String, url: String)]
    let checked: String

    var body: some View {
        Section(app.text("Related guides", table: "Calculators")) {
            let _ = PackageStore.shared.guideRevision
            let catalog = Guide.catalog(app)
            ForEach(guides.compactMap { id in catalog.first { $0.id == id } }) { guide in
                NavigationLink { GuideView(guide: guide) } label: { Label(guide.title, systemImage: guide.icon) }
                    .accessibilityIdentifier("\(id).guide.\(guide.id)")
            }
        }
        Section {
            ForEach(sources, id: \.url) { source in
                if let url = URL(string: source.url) {
                    Link(source.name, destination: url).font(.footnote).frame(minHeight: 44)
                }
            }
        } header: {
            Text(app.text("Sources (online)", table: "Calculators"))
        } footer: {
            Text(app.text("Checked on \(checked). No specialist has reviewed this tool.", table: "Calculators"))
        }
    }
}

private struct CalculatorScreen: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

extension View {
    func calculatorScreen(_ title: String) -> some View { modifier(CalculatorScreen(title: title)) }
}

struct CalculatorField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    let id: String
    /// The decimal pad has no minus sign for temperatures.
    var signed = false

    var body: some View {
        EntryField(title: title, prompt: prompt, text: $text, keyboard: signed ? .numbersAndPunctuation : .decimalPad, fieldID: id)
    }
}
