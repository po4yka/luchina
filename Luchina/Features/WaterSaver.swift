import SwiftUI

/// The purpose decides if the water counts in the estimate of the household.
enum WaterUse: CaseIterable {
    case drinking, other

    func title(_ app: AppLocale) -> String {
        switch self {
        case .drinking: app.text("Drinking and cooking", table: "Container")
        case .other: app.text("Only other uses", table: "Container")
        }
    }

    /// Only the water group counts as drinking water. The name keeps the difference visible in the list.
    func item(_ app: AppLocale) -> StockItem {
        switch self {
        case .drinking: StockItem(name: "", group: .water, unit: .litre)
        case .other: StockItem(name: app.text("Water, not for drinking", table: "Container"), group: .other, unit: .litre)
        }
    }
}

/// Saves water that the user measured. Only this step needs the plan, so it asks to unlock it.
struct WaterSaver: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    /// The low end of the estimate. No value for a printed volume.
    let litres: Double?
    let saved: () -> Void

    var body: some View {
        Group {
            if session.household == nil {
                NavigationStack {
                    UnlockView(tab: .stocks)
                        .navigationTitle(app.text("Save in Supplies", table: "Container"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(app.text("Close"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("container.close")
                            }
                            ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                        }
                }
                .onDisappear { session.error = nil }
            } else {
                WaterEditor(litres: litres, saved: saved)
            }
        }
        // The editor cannot keep its draft over a lock, so the sheet closes as the other editors do.
        .onChange(of: session.household == nil) { _, locked in if locked { dismiss() } }
    }
}

private struct WaterEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let litres: Double?
    let saved: () -> Void
    @State private var use: WaterUse?
    @State private var quantity = ""
    @State private var place = ""
    @State private var dated = false
    @State private var expiry = Date.now
    @State private var loaded = false

    private var amount: Double? {
        guard let value = quantity.stockNumber(app), value > 0 else { return nil }
        return value
    }

    var body: some View {
        Editor(title: app.text("Save in Supplies", table: "Container"),
               draft: loaded ? [use, quantity, place, (dated ? expiry : nil) as Date?] as [AnyHashable] : nil,
               valid: use != nil && amount != nil, save: save) {
            Section {
                EntryField(title: app.text("Quantity") + " · " + app.text("L"), prompt: "0", text: $quantity, keyboard: .decimalPad, fieldID: "container.quantity")
                if !quantity.isEmpty, amount == nil {
                    Label(app.text("Enter litres above zero, with up to three decimal places.", table: "Container"), systemImage: "exclamationmark.circle").font(.callout)
                }
            } footer: {
                if litres == nil {
                    Text(app.text("Enter only the water in the container now. The printed volume is for a full container.", table: "Container"))
                } else if litres == 0 {
                    Text(app.text("The low end of the range is zero, because the possible error is as large as a size. Enter the amount yourself.", table: "Container"))
                } else {
                    Text(app.text("This is the low end of the range, so that you do not count too much water. Correct the number if you know a better one.", table: "Container"))
                }
            }
            Section {
                Picker(app.text("What is this water for?", table: "Container"), selection: $use) {
                    ForEach(WaterUse.allCases, id: \.self) { value in
                        Text(value.title(app)).tag(WaterUse?.some(value)).accessibilityIdentifier("container.use.\(value)")
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(app.text("What is this water for?", table: "Container"))
            } footer: {
                Text(app.text("Water for other uses is saved in Other and never counts as drinking water. The app does not check the water. If you are not sure, select other uses.", table: "Container"))
            }
            Section {
                EntryField(title: app.text("Storage place"), prompt: app.text("Optional"), text: $place)
                Toggle(app.text("Has an expiration date"), isOn: $dated)
                if dated { DatePicker(app.text("Expiration date"), selection: $expiry, displayedComponents: .date) }
            }
        }
        .onAppear {
            guard !loaded else { return }
            quantity = litres.flatMap { $0 > 0 ? app.quantity($0) : nil } ?? ""
            loaded = true
        }
    }

    private func save() -> Bool {
        guard let use, let amount else { return false }
        let batch = Batch(item: use.item(app), place: place.trimmed, expires: dated ? ExpirationDay(expiry) : nil, amount: amount)
        guard session.update({ $0.inventory.batches.append(batch) }) else { return false }
        saved()
        return true
    }
}
