import SwiftUI

extension Tool {
    static let carFuel = Tool(
        id: "carFuel",
        symbol: "fuelpump.fill",
        title: { $0.text("Evacuation by car", table: "CarFuel") },
        detail: { $0.text("Is the fuel sufficient to reach the place", table: "CarFuel") },
        guides: ["evacuation-by-car"],
        terms: { $0.text("car, petrol, gasoline, diesel, fuel, tank, range, distance, traffic, detour", table: "CarFuel") },
        screen: { AnyView(CarFuelView()) }
    )
}

struct CarFuelForm {
    var distance = ""
    var detour = ""
    var fuel = ""
    var reserve = ""
    var consumption = ""
    var delay = ""

    /// The delay in hours has no other unit.
    mutating func clearSizes() { (distance, detour, fuel, reserve, consumption) = ("", "", "", "", "") }

    func estimate(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<DriveEstimate> {
        .read([distance, detour, fuel, reserve, consumption, delay], locale: locale) { values in
            guard let distance = convert(value: values[0], from: units.distance, to: .kilometre),
                  let detour = convert(value: values[1], from: units.distance, to: .kilometre),
                  let fuel = convert(value: values[2], from: units.volume, to: .litre),
                  let reserve = convert(value: values[3], from: units.volume, to: .litre),
                  let consumption = units == .us ? litresPer100Km(milesPerGallon: values[4]) : values[4] else { return nil }
            return driveEstimate(drive: Drive(distance: distance, detour: detour, fuel: fuel, reserve: reserve,
                                              consumption: consumption, delay: values[5]))
        }
    }
}

struct CarFuelView: View {
    private static let sources: [(name: String, url: String)] = [
        ("US DOE and EPA · Driving More Efficiently", "https://www.fueleconomy.gov/feg/driveHabits.jsp"),
        ("US DOE and EPA · Fuel Economy in Cold Weather", "https://www.fueleconomy.gov/feg/coldweather.shtml"),
        ("US DOE and EPA · Fuel Economy in Hot Weather", "https://www.fueleconomy.gov/feg/hotweather.shtml"),
        ("US Ready.gov · Evacuation", "https://www.ready.gov/evacuation"),
        ("NIST · Guide to the SI, Appendix B.8",
         "https://www.nist.gov/pml/special-publication-811/nist-guide-si-appendix-b-conversion-factors/nist-guide-si-appendix-b8"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = CarFuelForm()
    @State private var selected: CalculatorUnits?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }

    var body: some View {
        Form {
            Section {
                Label(app.text("If you are in danger or an official order tells you to leave, leave now. Do not wait for this calculation.", table: "CarFuel"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("drive.warning")
            }
            CalculatorUnitsPicker(units: Binding { units } set: { selected = $0 }, id: "drive") { form.clearSizes() }
            Section {
                field(app.title(app.text("Distance to the place", table: "CarFuel"), units.distance), "120", $form.distance, "distance")
                field(app.title(app.text("Possible detour, 0 if none", table: "CarFuel"), units.distance), "50", $form.detour, "detour")
                field(app.text("Time in traffic without movement, hours, 0 if none", table: "CarFuel"), "2", $form.delay, "delay")
            } header: {
                Text(app.text("Route", table: "CarFuel"))
            } footer: {
                Text(app.text("Use the distance by road. A straight line on the map is shorter.", table: "CarFuel"))
            }
            Section {
                field(app.title(app.text("Fuel in the tank now", table: "CarFuel"), units.volume), units == .us ? "10" : "40", $form.fuel, "fuel")
                field(app.title(app.text("Reserve that must remain", table: "CarFuel"), units.volume), units == .us ? "2" : "8", $form.reserve, "reserve")
                field(units == .us ? app.text("Average consumption, miles for one US gallon", table: "CarFuel")
                    : app.text("Average consumption, litres for 100 km", table: "CarFuel"), units == .us ? "30" : "8", $form.consumption, "consumption")
            } header: {
                Text(app.text("Car", table: "CarFuel"))
            } footer: {
                Text(app.text("Use the average of your own car with a similar load. This tool is for petrol and diesel. For an electric car, use the range that the car shows.", table: "CarFuel"))
            }
            results
            Section(app.text("Assumptions", table: "CarFuel")) {
                Text(app.text("Best case: a free road without the detour, at your average consumption.", table: "CarFuel"))
                Text(app.text("Worst case: the full detour and the delay, and 40% less distance for the same fuel. Official US data gives 10% to 40% for fast starts and stops in traffic. A stationary engine uses 1.9 L (0.5 US gal) each hour.", table: "CarFuel"))
                Text(app.text("Severe cold, air conditioning, a roof box or mountains can use even more.", table: "CarFuel"))
            }
            CalculatorReferences(id: "drive", guides: ["evacuation-by-car", "evacuation-plan", "evacuation-route-blocked", "car-in-snow"],
                                 sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Evacuation by car", table: "CarFuel"))
    }

    private var results: some View {
        Section(app.text("Result", table: "CarFuel")) {
            CalculatorOutput(result: form.estimate(units, locale: app.locale), id: "drive") { estimate in
                verdict(estimate).accessibilityIdentifier("drive.verdict")
                CalculatorRow(title: app.text("Fuel for the route", table: "CarFuel"),
                              value: app.amount(estimate.need, units.volume, from: .litre, .up, digits: 1), id: "drive.need")
                CalculatorRow(title: app.text("Range that keeps the reserve", table: "CarFuel"),
                              value: app.amount(estimate.range, units.distance, from: .kilometre, .down), id: "drive.range")
            }
        }
    }

    @ViewBuilder private func verdict(_ estimate: DriveEstimate) -> some View {
        switch estimate.verdict {
        case .covers:
            Label(app.text("By this estimate, the fuel covers the worst case and the reserve remains. The road can still change.", table: "CarFuel"), systemImage: "checkmark.circle")
        case .doubtful:
            Label(app.text("The fuel covers only the best case. Do not rely on it. For the worst case, add at least \(missing(estimate)).", table: "CarFuel"),
                  systemImage: "exclamationmark.triangle")
        case .notEnough:
            Label(app.text("The fuel does not cover the route and the reserve, even in the best case. For the worst case, add at least \(missing(estimate)).", table: "CarFuel"),
                  systemImage: "xmark.octagon")
        }
    }

    private func missing(_ estimate: DriveEstimate) -> String {
        app.amount(estimate.missing, units.volume, from: .litre, .up, digits: 1)
    }

    private func field(_ title: String, _ prompt: String, _ text: Binding<String>, _ id: String) -> some View {
        CalculatorField(title: title, prompt: prompt, text: text, id: "drive.\(id)")
    }
}
