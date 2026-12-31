import SwiftUI

extension Tool {
    static let water = Tool(
        id: "water",
        symbol: "drop.triangle",
        title: { $0.text("Water treatment", table: "Water") },
        detail: { $0.text("Boiling time and bleach dose", table: "Water") },
        guides: ["safer-water"],
        screen: { AnyView(WaterView()) }
    )
}

/// The core holds the limits. `docs/WATER.md` gives the source of each value.
struct WaterView: View {
    enum Method: CaseIterable { case boiling, bleach }

    @Environment(\.appLocale) private var app
    @State private var method = Method.boiling
    @State private var altitude = ""
    @State private var altitudeUnknown = false
    @State private var volume = ""
    @State private var percent = ""
    @State private var percentUnknown = false
    @State private var condition: WaterCondition?

    var body: some View {
        Form {
            Section {
                Label(app.text("This is only for germs. Boiling and chlorine do not remove fuel, toxic chemicals, salt, radioactive material or algal toxins. Do not drink such water. Use bottled water or another safe source.", table: "Water"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("water.warning")
                Text(app.text("Follow local warnings. Do not use dark water, water with an unusual smell or water with floating debris. If the water is cloudy, let it settle. Pour the clear layer through a clean cloth or a coffee filter before you treat it.", table: "Water"))
                if app.region == "UA" {
                    Text(app.text("The Ministry of Health of Ukraine also advises against coloured water and water that foams after you shake it in a bottle.", table: "Water"))
                        .accessibilityIdentifier("water.nationalQuality")
                }
            }
            Section {
                Picker(app.text("Method", table: "Water"), selection: $method) {
                    Text(app.text("Boiling", table: "Water")).tag(Method.boiling)
                    Text(app.text("Household bleach", table: "Water")).tag(Method.bleach)
                }
                .accessibilityIdentifier("water.method")
            } footer: {
                Text(app.text("Boil the water if you can. Bleach can miss parasites such as Cryptosporidium.", table: "Water"))
            }
            switch method {
            case .boiling: boiling
            case .bleach: bleach
            }
            reference
        }
        .navigationTitle(app.text("Water treatment", table: "Water"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    // MARK: Boiling

    @ViewBuilder private var boiling: some View {
        Section {
            if !altitudeUnknown {
                EntryField(title: app.text("Altitude, metres", table: "Water"), prompt: "", text: $altitude,
                           keyboard: .numbersAndPunctuation, fieldID: "water.altitude")
            }
            Toggle(app.text("I do not know the altitude", table: "Water"), isOn: $altitudeUnknown)
                .accessibilityIdentifier("water.altitudeUnknown")
        }
        Section {
            if let time = Self.boilingTime(altitude, unknown: altitudeUnknown, locale: app.locale) {
                LabeledContent(app.text("Keep at a rolling boil", table: "Water"), value: atLeast(time.minutes))
                    .font(.headline)
                    .accessibilityIdentifier("water.boil")
                if let national = Self.nationalAdvice(app) {
                    Text(national).font(.headline).accessibilityIdentifier("water.national")
                }
                if altitudeUnknown {
                    Text(app.text("This time is sufficient at each altitude in the CDC and EPA advice.", table: "Water"))
                } else if time.longest > time.minutes {
                    Text(app.text("The sources differ for this altitude. The US EPA advises \(app.decimal(Double(time.longest), fraction: 0 ... 0)) minutes. Use the longer time if you have enough fuel.", table: "Water"))
                        .accessibilityIdentifier("water.boilDiffers")
                }
                Text(app.text("Start the time when the water is at a rolling boil. Then let it cool by itself. Keep it in a clean, sanitized container with a tight lid. Do not add bleach to boiled water.", table: "Water"))
            } else {
                Text(app.text("Enter a whole number from 0 to 9000 metres without a point or comma, or select that you do not know it.", table: "Water"))
                    .accessibilityIdentifier("water.boilInput")
            }
        }
    }

    // MARK: Bleach

    @ViewBuilder private var bleach: some View {
        Section {
            Label(app.text("Use only plain liquid chlorine bleach with a label that says it is suitable for disinfection. It must have no scent, colour protection, cleaner or other additive, and have been stored at room temperature for less than one year. If the label has directions for drinking water, follow them and not this result.", table: "Water"),
                  systemImage: "exclamationmark.circle.fill")
                .accessibilityIdentifier("water.product")
        }
        Section {
            EntryField(title: app.text("Volume of water, litres", table: "Water"), prompt: "", text: $volume,
                       keyboard: .numbersAndPunctuation, fieldID: "water.volume")
            if !percentUnknown {
                EntryField(title: app.text("Sodium hypochlorite on the label, %", table: "Water"), prompt: "", text: $percent,
                           keyboard: .numbersAndPunctuation, fieldID: "water.percent")
            }
            Toggle(app.text("The label does not give this percentage", table: "Water"), isOn: $percentUnknown)
                .accessibilityIdentifier("water.percentUnknown")
            Picker(app.text("Condition of the water", table: "Water"), selection: $condition) {
                Text(app.text("Not selected", table: "Water")).tag(WaterCondition?.none)
                Text(app.text("Clear", table: "Water")).tag(WaterCondition?.some(.clear))
                Text(app.text("Cloudy, coloured or very cold", table: "Water")).tag(WaterCondition?.some(.cloudy))
            }
            .accessibilityIdentifier("water.condition")
        } footer: {
            Text(app.text("Active chlorine, °chl and g/L are different measures. If the label gives only these, select that it does not give the percentage.", table: "Water"))
        }
        Section {
            switch Self.dose(volume: volume, percent: percent, unknown: percentUnknown, condition: condition, locale: app.locale) {
            case .dose(let drops, let low, let high, let wait):
                // A larger number of drops is not practical to count.
                if drops <= 40 {
                    Text(app.text("Use drops or millilitres. Do not add both.", table: "Water"))
                    LabeledContent(app.text("Drops", table: "Water"), value: app.decimal(Double(drops), fraction: 0 ... 0))
                        .font(.headline)
                        .accessibilityIdentifier("water.drops")
                }
                LabeledContent(app.text("Millilitres", table: "Water"), value: Self.range(low, high, app: app))
                    .font(.headline)
                    .accessibilityIdentifier("water.millilitres")
                LabeledContent(app.text("Stir, then wait", table: "Water"), value: atLeast(wait))
                    .font(.headline)
                    .accessibilityIdentifier("water.wait")
                Text(app.text("In water below 25 °C, chlorine acts more slowly. WHO advises a longer wait, for example two times longer for each 10 °C less.", table: "Water"))
                    .accessibilityIdentifier("water.cold")
                Text(app.text("If the water has no faint chlorine smell after the wait, do not drink it. The guide explains a second dose only if you used drops of 6% or 8.25% bleach. If not, discard the water and use another safe source.", table: "Water"))
                Text(app.text("Use a clean dropper or measure. Never mix bleach with other chemicals. Keep the treated water in a clean, sanitized container with a tight lid.", table: "Water"))
                Text(app.text("The two values in millilitres come from rounded rows of the CDC table. A standard teaspoon measure holds 5 mL. The size of a drop depends on the dropper.", table: "Water"))
                    .font(.footnote).foregroundStyle(.secondary)
            case .unknownConcentration:
                noDose(app.text("No dose. The app cannot calculate it without the percentage. Boil the water or use another safe source.", table: "Water"))
            case .unsupportedConcentration:
                noDose(app.text("No dose for this percentage. The sources give doses only for 1% and for 5% to 9%. Do not estimate a dose from these values. Boil the water or use another safe source.", table: "Water"))
            case .unsupportedVolume:
                noDose(app.text("No dose for this volume. Treat from 1 to 30 litres at a time.", table: "Water"))
            case .invalid:
                noDose(app.text("Enter numbers above zero in the selected format. The percentage cannot be more than 100.", table: "Water"))
            case nil:
                Text(app.text("Enter the volume and the percentage, and select the condition of the water. There is no dose without them.", table: "Water"))
                    .accessibilityIdentifier("water.bleachInput")
            }
        }
    }

    private func noDose(_ text: String) -> some View {
        Label(text, systemImage: "xmark.octagon.fill").accessibilityIdentifier("water.noDose")
    }

    // MARK: Reference

    private var reference: some View {
        Section {
            let _ = PackageStore.shared.guideRevision
            if let guide = Guide.catalog(app).first(where: { $0.id == "safer-water" }) {
                NavigationLink { GuideView(guide: guide) } label: {
                    Label(guide.title, systemImage: guide.icon)
                }
                .accessibilityIdentifier("water.guide")
            }
            ForEach(Self.sources(region: app.region), id: \.url) { source in
                Link(destination: source.url) { Label(source.title, systemImage: "link") }
            }
        } header: {
            Text(app.text("Guide and sources", table: "Water"))
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(app.text("Not reviewed by a medical professional.", table: "Guides")).font(.subheadline.bold())
                Text(app.text("The times and doses are from US authorities. If your local authority gives other instructions, follow them.", table: "Water"))
            }
        }
    }

    nonisolated static func sources(region: String) -> [(title: String, url: URL)] {
        let national = switch region {
        case "UA": [("МОЗ України: Способи знезараження води", "https://moz.gov.ua/uk/sposobi-znezarazhennja-vodi")]
        case "RU": [("Роспотребнадзор: Очистка и обеззараживание воды в быту", "https://cgon.rospotrebnadzor.ru/upload/iblock/921/ki51wri344f1ycilbljs01oxud1epjhl/%D0%9E%D1%87%D0%B8%D1%81%D1%82%D0%BA%D0%B0%20%D0%B8%20%D0%BE%D0%B1%D0%B5%D0%B7%D0%B7%D0%B0%D1%80%D0%B0%D0%B6%D0%B8%D0%B2%D0%B0%D0%BD%D0%B8%D0%B5%20%D0%B2%D0%BE%D0%B4%D1%8B%20%D0%B2%20%D0%B1%D1%8B%D1%82%D1%83.pdf")]
        default: [(String, String)]()
        }
        return (national + [
            ("US CDC: How to Make Water Safe in an Emergency", "https://www.cdc.gov/water-emergency/about/index.html"),
            ("US EPA: Emergency Disinfection of Drinking Water", "https://www.epa.gov/ground-water-and-drinking-water/emergency-disinfection-drinking-water"),
        ]).compactMap { title, link in URL(string: link).map { (title, $0) } }
    }

    // MARK: Input and results

    nonisolated static func boilingTime(_ altitude: String, unknown: Bool, locale: Locale) -> BoilingTime? {
        if unknown { return Luchina.boilingTime(altitudeMetres: nil) }
        // An empty or invalid field is not an unknown altitude.
        // “2.500” can mean 2500 or 2.5, so accept only digits. A space can only separate thousands.
        let digits = altitude.filter { !$0.isWhitespace }
        guard digits.allSatisfy({ $0.wholeNumberValue != nil }), let metres = digits.number(in: locale) else { return nil }
        return Luchina.boilingTime(altitudeMetres: metres)
    }

    /// Returns no value while an input is missing.
    nonisolated static func dose(volume: String, percent: String, unknown: Bool, condition: WaterCondition?, locale: Locale) -> BleachDose? {
        func isEmpty(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        // The answer does not depend on the other fields.
        if unknown { return .unknownConcentration }
        guard !isEmpty(volume), !isEmpty(percent) else { return nil }
        guard let litres = volume.number(in: locale), let value = percent.number(in: locale) else { return .invalid }
        // An invalid number needs a message before the condition is known. The condition changes only the size of a dose.
        let result = bleachDose(litres: litres, percent: value, water: condition ?? .clear)
        if condition == nil, case .dose = result { return nil }
        return result
    }

    nonisolated static func nationalAdvice(_ app: AppLocale) -> String? {
        guard let time = nationalBoilingTime(country: app.region) else { return nil }
        let minutes = app.decimal(Double(time.minutes), fraction: 0 ... 0)
        let range = time.maximum.map { "\(minutes)–\(app.decimal(Double($0), fraction: 0 ... 0))" } ?? minutes
        return switch app.region {
        case "UA": app.text("The Ministry of Health of Ukraine advises at least \(range) minutes.", table: "Water")
        case "RU": app.text("Rospotrebnadzor in Russia gives a time of \(range) minutes.", table: "Water")
        default: nil
        }
    }

    nonisolated static func range(_ low: Double, _ high: Double, app: AppLocale) -> String {
        func text(_ value: Double) -> String { app.decimal(value, fraction: value < 1 ? 0 ... 2 : 0 ... 1) }
        return app.text("\(text(low)) to \(text(high)) mL", table: "Water")
    }

    private func atLeast(_ minutes: UInt32) -> String {
        app.text("at least \(app.decimal(Double(minutes), fraction: 0 ... 0)) min", table: "Water")
    }
}
