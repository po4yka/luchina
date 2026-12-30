import Foundation

/// Kept in the encrypted household only. A locked session gets a new, empty worksheet.
struct StoredPowerPlan: Codable, Equatable {
    struct Appliance: Codable, Equatable, Identifiable {
        var id = UUID()
        var name = ""
        var watts = ""
        var start = ""
        var hours = ""
        var enabled = true
        var essential = false

        func load(_ locale: Locale) -> OutageLoad? {
            guard let running = watts.number(in: locale), let peak = start.number(in: locale),
                  let daily = hours.number(in: locale) else { return nil }
            return OutageLoad(watts: running, startWatts: peak, hoursPerDay: daily)
        }
    }

    var capacity = ""
    var charge = ""
    var reserve = ""
    var rated = ""
    var surge = ""
    var lower = ""
    var upper = ""
    var fuel = ""
    var consumption = ""
    var network = ""
    var supplier = ""
    var appliances: [Appliance] = [.init()]
    var format: String?

    var valid: Bool {
        appliances.count <= 32 && Set(appliances.map(\.id)).count == appliances.count &&
            [capacity, charge, reserve, rated, surge, lower, upper, fuel, consumption].allSatisfy { $0.count <= 32 } &&
            network.count <= 200 && supplier.count <= 200 && (format?.count ?? 0) <= 128 &&
            appliances.allSatisfy { $0.name.count <= 100 && $0.watts.count <= 32 && $0.start.count <= 32 && $0.hours.count <= 32 }
    }

    func estimate(in locale: Locale) -> OutageEstimate? {
        func percent(_ value: String) -> UInt8? {
            value.number(in: locale).flatMap { UInt8(exactly: $0) }
        }
        let selected = appliances.filter(\.enabled)
        let loads = selected.compactMap { $0.load(locale) }
        guard valid, loads.count == selected.count, let capacity = capacity.number(in: locale),
              let charge = percent(charge), let reserve = percent(reserve),
              let rating = rated.number(in: locale), let surge = surge.number(in: locale),
              let low = percent(lower), let high = percent(upper) else { return nil }
        return outageEstimate(source: OutageSource(capacityWh: capacity, chargePercent: charge, reservePercent: reserve,
                                                  ratedWatts: rating, surgeWatts: surge, efficiencyLow: low, efficiencyHigh: high),
                              loads: loads)
    }

    func fuelTime(in locale: Locale) -> Double? {
        guard let amount = fuel.number(in: locale), let rate = consumption.number(in: locale) else { return nil }
        return fuelHours(litres: amount, litresPerHour: rate)
    }
}
