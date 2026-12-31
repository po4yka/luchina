import SwiftUI

struct PowerPlannerLink: View {
    @Environment(\.appLocale) private var app
    var communication = false
    var body: some View {
        NavigationLink {
            PowerPlanner(communication: communication)
        } label: {
            Label(communication ? app.text("Communication runtime", table: "Communication") : app.text("Household power budget", table: "Outage"),
                  systemImage: communication ? "battery.100" : "bolt.house")
        }.accessibilityIdentifier(communication ? "comms.power" : "outage.planner")
    }
}

private struct PowerPlanner: View {
    let communication: Bool
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session: Session?

    var body: some View {
        Group {
            if let session, let household = session.household, !session.hidden, phase == .active {
                let saved = communication ? household.communication.power : household.outagePlan
                PowerSheet(plan: saved ?? StoredPowerPlan(), session: session, communication: communication)
                    .id(household.thisDevice)
                    .privacySensitive()
            } else if session?.household == nil {
                PowerSheet(plan: StoredPowerPlan(), session: nil, communication: communication)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct PowerSheet: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @State var plan: StoredPowerPlan
    let session: Session?
    let communication: Bool
    @State private var failed = false
    @State private var essentialsOnly = false
    @Environment(\.dismiss) private var dismiss

    private var locale: Locale { plan.format.map { Locale(identifier: $0) } ?? app.locale }
    private var selection: StoredPowerPlan {
        var current = plan
        if essentialsOnly { current.appliances.removeAll { !$0.essential } }
        return current
    }

    var body: some View {
        Form {
            Section {
                Text(label("Estimates only. Never rely on this time for life support."))
                if session == nil {
                    Text(label("Temporary calculation. Unlock the plan to save equipment and contacts."))
                        .accessibilityIdentifier("outage.temporary")
                }
                if communication {
                    Text(app.text("Add the radio, router and chargers separately. Use the average hours per day for each device.", table: "Communication"))
                }
                Toggle(label("Essential loads only"), isOn: $essentialsOnly)
                estimate
            } header: {
                Text(communication ? app.text("Communication runtime", table: "Communication") : label("Household power budget"))
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                    .textCase(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Section(label("Battery source")) {
                field("Capacity (Wh)", $plan.capacity)
                field("Charge (%)", $plan.charge)
                field("Reserve (% of full capacity)", $plan.reserve)
                    .accessibilityIdentifier("outage.reserve")
                field("Continuous limit (W)", $plan.rated)
                field("Peak limit (W)", $plan.surge)
                field("Minimum efficiency (%)", $plan.lower)
                field("Maximum efficiency (%)", $plan.upper)
                Text(label("Use the manual for each limit. Check peak duration separately.")).font(.footnote)
            }
            ForEach($plan.appliances) { $item in
                Section {
                    TextField(label("Appliance"), text: $item.name)
                    Toggle(label("Include"), isOn: $item.enabled)
                    Toggle(label("Essential"), isOn: $item.essential)
                    field("Running power (W)", $item.watts)
                    field("Total starting power (W)", $item.start)
                    field("Hours per day", $item.hours)
                    Button(label("Remove appliance"), role: .destructive) {
                        let id = item.id
                        plan.appliances.removeAll { $0.id == id }
                    }
                }
            }
            Button(label("Add appliance"), systemImage: "plus") { plan.appliances.append(.init()) }
                .disabled(plan.appliances.count >= 32)
            if !communication {
                Section(label("Generator fuel")) {
                    field("Fuel (L)", $plan.fuel)
                    field("Consumption at this load (L/h)", $plan.consumption)
                    LabeledContent(label("Fuel runtime (h)"), value: plan.fuelTime(in: locale).map(value) ?? app.text("No data"))
                }
            }
            if let session {
                if !communication {
                    Section(label("Local contacts")) {
                        TextField(label("Network operator"), text: $plan.network)
                        TextField(label("Equipment supplier"), text: $plan.supplier)
                    }
                }
                Button(app.text("Save")) {
                    var candidate = plan
                    candidate.format = locale.identifier
                    guard candidate.valid, !session.hidden else { failed = true; return }
                    let saved = session.update {
                        if communication { $0.communication.power = candidate }
                        else { $0.outagePlan = candidate }
                    }
                    if saved { dismiss() } else { failed = true }
                }.accessibilityIdentifier("outage.save")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .saveFailureAlert($failed)
    }

    private func label(_ key: String.LocalizationValue) -> String { app.text(key, table: "Outage") }
    private func value(_ number: Double) -> String { app.decimal(number, fraction: 0 ... 2) }

    private func field(_ title: String.LocalizationValue, _ text: Binding<String>) -> some View {
        let name = label(title)
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
        return layout {
            Text(name)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            TextField("", text: text, prompt: Text("—"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(stacked ? .leading : .trailing)
                .frame(width: stacked ? nil : 100)
                .accessibilityLabel(name)
        }
    }

    @ViewBuilder private var estimate: some View {
        if let result = selection.estimate(in: locale) {
            LabeledContent(label("Running power (W)"), value: value(result.runningWatts))
            LabeledContent(label("Total starting power (W)"), value: value(result.peakWatts))
            LabeledContent(label("Daily use (Wh)"), value: value(result.whPerDay))
            if let low = result.shortestHours, let high = result.longestHours {
                LabeledContent(label("Average runtime (h)"), value: value(low) + " – " + value(high))
                    .accessibilityIdentifier("outage.range")
            } else {
                Label(label("Overload. Reduce the load before use."), systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("outage.overload")
            }
        } else {
            Text(label("Check all ratings and selected loads. Missing values are unknown."))
                .accessibilityIdentifier("outage.unknown")
        }
    }
}
