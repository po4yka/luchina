import SwiftUI

extension Tool {
    static let units = Tool(
        id: "units",
        symbol: "arrow.left.arrow.right",
        title: { $0.text("Unit converter", table: "Units") },
        detail: { $0.text("Volume, distance, mass and temperature", table: "Units") },
        screen: { AnyView(UnitsView()) }
    )
}

struct UnitsView: View {
    enum Quantity: CaseIterable {
        case volume, distance, mass, temperature

        var units: [MeasureUnit] {
            switch self {
            case .volume: [.usGallon, .imperialGallon, .litre, .millilitre]
            case .distance: [.mile, .foot, .inch, .kilometre, .metre, .centimetre]
            case .mass: [.pound, .ounce, .kilogram, .gram]
            case .temperature: [.fahrenheit, .celsius]
            }
        }
    }

    @Environment(\.appLocale) private var app
    @State private var quantity = Quantity.volume
    @State private var unit = MeasureUnit.usGallon
    @State private var text = "1"

    var body: some View {
        Form {
            Section {
                Picker(app.text("Quantity", table: "Units"), selection: $quantity) {
                    ForEach(Quantity.allCases, id: \.self) { Text(title($0)).tag($0) }
                }
                .accessibilityIdentifier("units.quantity")
                .onChange(of: quantity) { unit = quantity.units[0] }
                Picker(app.text("Unit", table: "Units"), selection: $unit) {
                    ForEach(quantity.units, id: \.self) { Text(title($0)).tag($0) }
                }
                .accessibilityIdentifier("units.unit")
                // The decimal pad has no minus sign for temperatures.
                EntryField(title: app.text("Value", table: "Units"), prompt: "1", text: $text, keyboard: .numbersAndPunctuation, fieldID: "units.value")
            }
            Section {
                let value = text.number(in: app.locale)
                if let value, convert(value: value, from: unit, to: unit) != nil {
                    ForEach(quantity.units.filter { $0 != unit }, id: \.self) { target in
                        if let result = convert(value: value, from: unit, to: target) {
                            LabeledContent(title(target), value: Self.format(result, locale: app.locale))
                        }
                    }
                } else {
                    Text(app.text("Enter a number in the selected format. A volume, distance or mass cannot be negative. A temperature cannot be below absolute zero.", table: "Units"))
                        .accessibilityIdentifier("units.invalid")
                }
            } footer: {
                Text(app.text("Results have six significant digits.", table: "Units"))
            }
        }
        .navigationTitle(app.text("Unit converter", table: "Units"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    static func format(_ value: Double, locale: Locale) -> String {
        // Adding zero removes the sign of a negative zero.
        (value + 0).formatted(.number.precision(.significantDigits(1 ... 6)).locale(locale))
    }

    private func title(_ quantity: Quantity) -> String {
        switch quantity {
        case .volume: app.text("Volume", table: "Units")
        case .distance: app.text("Distance", table: "Units")
        case .mass: app.text("Mass", table: "Units")
        case .temperature: app.text("Temperature", table: "Units")
        }
    }

    private func title(_ unit: MeasureUnit) -> String {
        switch unit {
        case .millilitre: app.text("Millilitres", table: "Units")
        case .litre: app.text("Litres", table: "Units")
        case .usGallon: app.text("US gallons", table: "Units")
        case .imperialGallon: app.text("Imperial gallons", table: "Units")
        case .centimetre: app.text("Centimetres", table: "Units")
        case .metre: app.text("Metres", table: "Units")
        case .kilometre: app.text("Kilometres", table: "Units")
        case .inch: app.text("Inches", table: "Units")
        case .foot: app.text("Feet", table: "Units")
        case .mile: app.text("Miles", table: "Units")
        case .gram: app.text("Grams", table: "Units")
        case .kilogram: app.text("Kilograms", table: "Units")
        case .ounce: app.text("Ounces", table: "Units")
        case .pound: app.text("Pounds", table: "Units")
        case .celsius: "°C"
        case .fahrenheit: "°F"
        }
    }
}
