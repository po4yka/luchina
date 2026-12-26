import SwiftUI

extension AppLocale {
    /// Hours without a false precision. A short time uses steps of ten minutes.
    func remaining(_ estimate: BatteryEstimate) -> String {
        if estimate.longestMinutes < 120 {
            return text("about \(String(estimate.shortestMinutes / 10 * 10))–\(String((estimate.longestMinutes + 9) / 10 * 10)) min", table: "Energy")
        }
        return text("about \(String(estimate.shortestMinutes / 60))–\(String((estimate.longestMinutes + 59) / 60)) h", table: "Energy")
    }

    func percent(_ value: some BinaryInteger) -> String { (Double(value) / 100).formatted(.percent.precision(.fractionLength(0)).grouping(.never).locale(locale)) }
}

/// The battery on Now. It has no private data and works with a locked plan.
struct BatteryBudgetCard: View {
    @Environment(\.appLocale) private var app
    @State private var store = EnergyStore.shared

    var body: some View {
        NavigationLink { EnergyView() } label: {
            TimelineView(.everyMinute) { tick in
                DetailLabel(title: title, detail: detail(at: max(tick.date, .now)), symbol: symbol, color: .green)
            }
        }.accessibilityIdentifier("now.energy")
    }

    private var title: String {
        app.text("iPhone battery") + (store.level.map { " · " + app.percent($0.percent) } ?? "")
    }

    private func detail(at date: Date) -> String {
        guard let level = store.level else { return app.text("No data") }
        // The records have no meaning for a phone that is on a charger now.
        guard level.onBattery else { return app.text("Connected to power", table: "Energy") }
        let time = store.record.estimate(at: date).map { app.text("Time left: \(app.remaining($0))", table: "Energy") }
            ?? app.text("Time left: not enough readings", table: "Energy")
        guard let budget = store.record.budget(percent: level.percent, at: date) else { return time }
        return time + "\n" + app.text("Daily budget: \(app.percent(budget.percent))", table: "Energy")
    }

    private var symbol: String {
        switch store.level?.percent ?? 100 {
        case ..<15: "battery.0percent"
        case ..<40: "battery.25percent"
        case ..<65: "battery.50percent"
        case ..<90: "battery.75percent"
        default: "battery.100percent"
        }
    }
}
