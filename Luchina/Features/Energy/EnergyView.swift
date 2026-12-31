import Charts
import SwiftUI

struct EnergyView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session: Session?
    @State private var store = EnergyStore.shared
    @State private var editing: PowerBank?
    @State private var editsPhone = false
    @State private var asksDeletion = false
    @State private var failed = false

    var body: some View {
        TimelineView(.everyMinute) { tick in
            // A reading can be newer than the last minute.
            let date = max(tick.date, .now)
            Form {
                if store.damaged {
                    Section {
                        Label(app.text("The battery records are not readable. The app keeps the file until you delete it.", table: "Energy"), systemImage: "exclamationmark.triangle.fill")
                        deleteButton
                    }
                } else {
                    now(at: date)
                    budget(at: date)
                    external
                    history(at: date)
                }
                Section {
                    PowerPlannerLink()
                    PowerPlannerLink(communication: true)
                }
                lowPower(at: date)
                Section {
                    Text(app.text("iOS gives an app only an approximate battery level, usually in steps of 5 percent. It does not give the battery use of other apps. The app records nothing while it is closed.", table: "Energy"))
                } header: { Text(app.text("Limits", table: "Energy")) }
            }
        }
        .navigationTitle(app.text("iPhone battery"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(item: $editing) { bank in
            let saved = store.record.banks.contains { $0.id == bank.id }
            CapacityEditor(title: app.text("External battery", table: "Energy"), capacity: saved ? bank.capacity : nil, percent: bank.percent,
                           remove: saved ? { store.update { $0.banks.removeAll { $0.id == bank.id } } } : nil) { capacity, percent in
                let next = PowerBank(id: bank.id, capacity: capacity, percent: percent ?? 0)
                return next.valid && store.update { record in
                    if let index = record.banks.firstIndex(where: { $0.id == bank.id }) { record.banks[index] = next } else { record.banks.append(next) }
                }
            }
        }
        .sheet(isPresented: $editsPhone) {
            CapacityEditor(title: app.text("Battery of this iPhone", table: "Energy"), capacity: store.record.phone, percent: nil,
                           remove: store.record.phone == nil ? nil : { store.update { $0.phone = nil } }) { capacity, _ in store.update { $0.phone = capacity } }
        }
        .saveFailureAlert($failed)
    }

    private func now(at date: Date) -> some View {
        Section {
            LabeledContent(app.text("Battery level", table: "Energy"), value: store.level.map { app.percent($0.percent) } ?? app.text("No data"))
            if store.level?.onBattery == false {
                Text(app.text("Connected to power", table: "Energy"))
            } else if let estimate = store.record.estimate(at: date) {
                LabeledContent(app.text("Time left", table: "Energy"), value: app.remaining(estimate)).accessibilityIdentifier("energy.time")
                Text(app.text("The level fell by \(app.percent(estimate.usedPercent)) in \(app.decimal(Double(estimate.measuredMinutes) / 60, fraction: 0 ... 1)) h between the readings.", table: "Energy"))
            } else {
                Text(app.text("Not enough readings for the time left. The level must fall by at least 10 percent in 30 minutes or more without a charger.", table: "Energy"))
                    .accessibilityIdentifier("energy.noTime")
            }
        } footer: {
            Text(app.text("The time is an estimate for the same use as between the readings. Heavy use, cold and an old battery make it shorter. It is also shorter if you charged iPhone while the app was closed.", table: "Energy"))
        }
    }

    @ViewBuilder private func budget(at date: Date) -> some View {
        Section {
            Stepper(app.text("Days without power: \(String(store.record.days))", table: "Energy"),
                    value: Binding(get: { store.record.days }, set: { days in failed = !store.update { $0.days = days } }), in: 1 ... 30)
                .accessibilityIdentifier("energy.days")
            if let level = store.level, let budget = store.record.budget(percent: level.percent, at: date) {
                LabeledContent(app.text("Daily budget", table: "Energy"), value: app.percent(budget.percent)).accessibilityIdentifier("energy.budget")
                switch budget.pace {
                case .within: Label(app.text("Your measured use is within the budget.", table: "Energy"), systemImage: "checkmark.circle.fill")
                case .tooFast: Label(app.text("Your measured use is higher than the budget. Use iPhone less.", table: "Energy"), systemImage: "exclamationmark.triangle.fill")
                case .unclear: Text(app.text("The readings cannot show if your use is within the budget.", table: "Energy"))
                }
            }
        } header: {
            Text(app.text("Daily budget", table: "Energy"))
        } footer: {
            Text(app.text("The part of one full iPhone battery that you can use each day. The budget counts the lowest expected charge from external batteries.", table: "Energy"))
        }
    }

    private var external: some View {
        Section {
            ForEach(store.record.banks) { bank in
                Button { editing = bank } label: {
                    DetailLabel(title: app.capacity(bank.capacity) + " · " + app.percent(bank.percent),
                                detail: app.text("Entered \(app.timestamp(bank.updated))", table: "Energy"), symbol: "battery.100percent.bolt", color: .green)
                }.buttonStyle(.plain).accessibilityIdentifier("energy.bank")
            }
            if store.record.banks.count < EnergyRecord.bankLimit {
                Button(app.text("Add an external battery", table: "Energy"), systemImage: "plus.circle.fill") {
                    editing = PowerBank(capacity: Capacity(amount: 0), percent: 100)
                }.accessibilityIdentifier("energy.add")
            }
            Button { editsPhone = true } label: {
                LabeledContent(app.text("Battery of this iPhone", table: "Energy"), value: store.record.phone.map(app.capacity) ?? app.text("Not set"))
            }.accessibilityIdentifier("energy.phone")
            if let charge = store.record.external {
                LabeledContent(app.text("Expected charge for iPhone", table: "Energy"), value: app.percent(charge.low) + " – " + app.percent(charge.high))
                    .accessibilityIdentifier("energy.external")
            } else if !store.record.banks.isEmpty {
                Text(app.text("Enter the battery capacity of this iPhone. Without it the budget does not include external batteries.", table: "Energy"))
            }
        } header: {
            Text(app.text("External batteries", table: "Energy"))
        } footer: {
            Text(app.text("Part of the energy is lost during a charge. The app expects 50–75 percent of the capacity on the label. Update the charge after each use.", table: "Energy"))
        }
    }

    private func history(at date: Date) -> some View {
        Section {
            let lines = store.record.lines
            if lines.isEmpty {
                Text(app.text("No data"))
            } else {
                Chart(lines) { line in
                    ForEach(line.readings, id: \.time) { reading in
                        // A line connects only readings of one run of the app.
                        LineMark(x: .value(app.text("Time", table: "Energy"), reading.time), y: .value(app.text("Battery level", table: "Energy"), reading.percent),
                                 series: .value("", line.id))
                        PointMark(x: .value(app.text("Time", table: "Energy"), reading.time), y: .value(app.text("Battery level", table: "Energy"), reading.percent))
                            .symbolSize(20)
                    }
                    .foregroundStyle(.green)
                }
                .chartYScale(domain: 0 ... 100)
                .frame(height: 180)
                .environment(\.locale, app.locale)
                .accessibilityIdentifier("energy.history")
                deleteButton
            }
        } header: {
            Text(app.text("Charge history", table: "Energy"))
        } footer: {
            Text(app.text("The history has the levels of the last 7 days that the app read while it was open. A gap means that there is no record.", table: "Energy"))
        }
    }

    private var deleteButton: some View {
        Button(app.text("Delete the battery records", table: "Energy"), role: .destructive) { asksDeletion = true }
            .accessibilityIdentifier("energy.delete")
            .confirmationDialog(app.text("Delete the charge history, the external batteries and the budget?", table: "Energy"), isPresented: $asksDeletion, titleVisibility: .visible) {
                Button(app.text("Delete the battery records", table: "Energy"), role: .destructive) { failed = !store.delete() }
            }
    }

    private func lowPower(at date: Date) -> some View {
        Section {
            LabeledContent(app.text("Low power mode", table: "Energy"), value: store.lowPower ? app.text("On", table: "Energy") : app.text("Off", table: "Energy"))
                .accessibilityIdentifier("energy.lowPower")
            if !store.lowPower { Text(app.text("You can turn on this mode in the iOS settings under Battery.", table: "Energy")) }
            Text(app.text("When this mode turns on while the app is open, the app pauses running package downloads. In this mode the compass measures the position less accurately after the first good position.", table: "Energy"))
            Text(contact(at: date)).accessibilityIdentifier("energy.contact")
        } header: {
            Text(app.text("Save energy", table: "Energy"))
        } footer: {
            Text(app.text("The app does not contact anyone in the background. Open it at the agreed time.", table: "Energy"))
        }
    }

    private func contact(at date: Date) -> String {
        guard let plan = session?.household, session?.hidden == false, phase == .active else {
            return app.text("Turn on the connection only at the contact times of your family plan. Unlock the plan to see the next time.", table: "Energy")
        }
        guard let next = plan.nextWindow(at: date) else {
            return app.text("Your family plan has no contact time. Agree on one to save energy between contacts.", table: "Energy")
        }
        return app.text("Turn on the connection only at the agreed contact time: \(app.interval(next.time, in: .current)).", table: "Energy")
    }
}

extension AppLocale {
    func capacity(_ value: Capacity) -> String {
        decimal(value.amount, fraction: 0 ... 1) + " " + (value.unit == .wattHours ? text("Wh") : text("mAh", table: "Energy"))
    }
}

struct HistoryLine: Identifiable {
    let id: Int
    var readings: [EnergyRecord.Reading]
}

extension EnergyRecord {
    /// One line for each run of the app, so the chart shows no value for a time without a record.
    var lines: [HistoryLine] {
        readings.reduce(into: []) { lines, reading in
            if reading.resumed || lines.isEmpty { lines.append(HistoryLine(id: lines.count, readings: [])) }
            lines[lines.count - 1].readings.append(reading)
        }
    }
}

/// The private `Editor` closes with a locked plan. These values are available without the plan.
private struct CapacityEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let title: String
    let capacity: Capacity?
    /// No value for the battery of the iPhone, because iOS gives its level.
    let percent: Int?
    let remove: (() -> Bool)?
    let save: (Capacity, Int?) -> Bool
    @State private var amount = ""
    @State private var charge = ""
    @State private var unit = Capacity.Unit.milliampHours
    @State private var loaded = false
    @State private var failed = false

    private var value: Capacity? {
        guard let number = amount.number(in: app.locale), number > 0 else { return nil }
        let value = Capacity(amount: number, unit: unit)
        // The limits of the calculation.
        return (percent == nil ? 1 ... 100 : 0.1 ... 100_000).contains(value.wattHours) ? value : nil
    }

    private var level: Int? { charge.number(in: app.locale).flatMap { Int(exactly: $0) }.flatMap { (0 ... 100).contains($0) ? $0 : nil } }
    private var changed: Bool {
        loaded && (amount != (capacity.map(text) ?? "") || unit != (capacity?.unit ?? .milliampHours) || charge != (percent.map(String.init) ?? ""))
    }

    private func text(_ value: Capacity) -> String { app.decimal(value.amount, fraction: 0 ... 3) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    EntryField(title: app.text("Capacity", table: "Energy"), prompt: app.decimal(percent == nil ? 4000 : 10000), text: $amount, keyboard: .decimalPad, fieldID: "energy.capacity")
                    Picker(app.text("Unit", table: "Energy"), selection: $unit) {
                        Text(app.text("mAh", table: "Energy")).tag(Capacity.Unit.milliampHours)
                        Text(app.text("Wh")).tag(Capacity.Unit.wattHours)
                    }.pickerStyle(.segmented)
                    if percent != nil {
                        EntryField(title: app.text("Charge now in percent", table: "Energy"), prompt: "100", text: $charge, keyboard: .numberPad, fieldID: "energy.charge")
                    }
                } footer: {
                    Text(percent == nil
                        ? app.text("iOS does not give this value to an app. Look for it in the technical data or on the energy label of your model.", table: "Energy")
                        : app.text("Read the capacity on the label. Enter the charge that the battery shows.", table: "Energy"))
                }
                if let remove {
                    // `RemoveButton` asks about the family plan. These values are easy to enter again.
                    Section {
                        Button(app.text("Remove"), role: .destructive) { if remove() { dismiss() } else { failed = true } }.accessibilityIdentifier("item.remove")
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CancelButton(changed: changed) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(app.text("Save"), systemImage: "checkmark") {
                        guard let value else { return }
                        if save(value, level) { dismiss() } else { failed = true }
                    }.disabled(value == nil || percent != nil && level == nil).accessibilityIdentifier("editor.save")
                }
            }
            .saveFailureAlert($failed)
        }
        .interactiveDismissDisabled(changed)
        .onAppear {
            guard !loaded else { return }
            if let capacity { (amount, unit) = (text(capacity), capacity.unit) }
            charge = percent.map(String.init) ?? ""
            loaded = true
        }
    }
}
