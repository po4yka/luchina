import SwiftUI

struct BatchList: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var query = ""
    @State private var adding = false

    var body: some View {
        if let inventory = session.household?.inventory {
            let rows = inventory.batches.filter {
                query.isEmpty || [$0.item.title(app), $0.place, $0.item.group.title(app)].contains { $0.localizedStandardContains(query) }
            }
            List {
                Button(app.text("Add batch"), systemImage: "plus.circle") { adding = true }
                if rows.isEmpty { Text(app.text("No results")).foregroundStyle(.secondary) }
                ForEach(StockGroup.allCases) { group in
                    let matches = rows.filter { $0.item.group == group }
                    if !matches.isEmpty {
                        Section(group.title(app)) {
                            ForEach(matches) { batch in
                                NavigationLink { BatchDetail(id: batch.id) } label: {
                                    BatchLabel(batch: batch, interval: inventory.reviewDays)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(app.text("Items and history"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .searchable(text: $query, prompt: app.text("Item or storage place"))
            .sheet(isPresented: $adding) { ItemEditor() }
        }
    }
}

struct BatchLabel: View {
    @Environment(\.appLocale) private var app
    let batch: Batch
    let interval: Int

    var body: some View {
        TimelineView(.everyMinute) { tick in
            label(at: tick.date)
        }
    }

    private func label(at date: Date) -> some View {
        let flag = batch.attention(at: date, interval: interval, app: app)
        let expiry = batch.expires?.date().map { $0.formatted(.dateTime.day().month().year().locale(app.locale)) }
        let parts = [app.quantity(batch.amount) + " " + batch.item.unit.title(app), batch.place, expiry, flag]
        return DetailLabel(title: batch.item.title(app), detail: parts.compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · "),
                    symbol: flag == nil ? "shippingbox" : "exclamationmark.triangle", color: flag == nil ? .blue : .orange)
    }
}

struct BatchDetail: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var adjusting = false
    @State private var editing = false
    @State private var failed = false

    var body: some View {
        if let inventory = session.household?.inventory, let batch = inventory.batches.first(where: { $0.id == id }) {
            List {
                Section {
                    BatchLabel(batch: batch, interval: inventory.reviewDays)
                    LabeledContent(app.text("Last review"), value: app.timestamp(batch.reviewed))
                    Button(app.text("Edit and review"), systemImage: "pencil") { editing = true }
                    if batch.amount > 0 {
                        Button(app.text("Use or discard"), systemImage: "minus.circle") { adjusting = true }
                    }
                }
                Section(app.text("History")) {
                    ForEach(batch.history.reversed()) { entry in
                        LabeledContent {
                            Text(app.quantity(entry.amount) + " " + batch.item.unit.title(app))
                        } label: {
                            Text(entry.kind.title(app))
                            Text(app.timestamp(entry.date))
                        }.accessibilityIdentifier("movement.\(entry.kind.rawValue)")
                    }
                }
                RemoveButton {
                    if session.update({ $0.inventory.batches.removeAll { $0.id == id } }) { dismiss() } else { failed = true }
                }
            }
            .saveFailureAlert($failed)
            .navigationTitle(batch.item.title(app))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $adjusting) { WithdrawalEditor(batch: batch) }
            .sheet(isPresented: $editing) { ItemEditor(batch: batch) }
        }
    }
}

private struct WithdrawalEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let batch: Batch
    @State private var kind = Movement.Kind.use
    @State private var amount = ""

    var body: some View {
        let value = amount.stockNumber(app) ?? 0
        Editor(title: batch.item.title(app), draft: [kind, amount] as [AnyHashable], valid: value > 0 && value <= batch.amount, save: {
            session.update { plan in
                guard let index = plan.inventory.batches.firstIndex(where: { $0.id == batch.id }) else { throw VaultError.corrupted }
                try plan.inventory.batches[index].withdraw(kind, amount: value)
            }
        }) {
            Picker(app.text("Use or discard"), selection: $kind) {
                ForEach([Movement.Kind.use, .disposal], id: \.self) { action in
                    Text(action.title(app)).tag(action)
                }
            }
            EntryField(title: app.text("Quantity") + " · " + batch.item.unit.title(app), prompt: app.quantity(batch.amount), text: $amount, keyboard: .decimalPad, fieldID: "withdraw.quantity")
            LabeledContent(app.text("Available"), value: app.quantity(batch.amount))
        }
    }
}

struct ItemEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    var batch: Batch?
    var purchase: Purchase?
    var shopping = false
    var initialGroup: StockGroup = .water
    @State private var item = StockItem(name: "", group: .water, unit: .litre)
    @State private var place = ""
    @State private var dated = false
    @State private var expiry = Date.now
    @State private var quantity = ""
    @State private var cost = ""
    @State private var currency = "XXX"
    @State private var loaded = false

    private var title: String {
        if batch != nil { return app.text("Edit and review") }
        if shopping { return app.text("Shopping list") }
        return purchase == nil ? app.text("Add batch") : app.text("Add to inventory")
    }

    private var removePurchase: (() -> Bool)? {
        guard shopping, let row = session.household?.inventory.purchases.first(where: { $0.id == purchase?.id }) else { return nil }
        return { session.update { $0.inventory.purchases.removeAll { $0.id == row.id } } }
    }

    private var amount: Double? {
        if let batch { return batch.amount }
        if !shopping, let purchase { return purchase.amount }
        return quantity.stockNumber(app)
    }

    private var valid: Bool {
        guard item.valid, let value = amount else { return false }
        return !shopping || (value > 0 && (cost.isEmpty || cost.stockNumber(app) != nil))
    }

    var body: some View {
        Editor(title: title, draft: loaded ? [item, place, (dated ? expiry : nil) as Date?, quantity, cost, currency] as [AnyHashable] : nil,
               valid: valid, remove: removePurchase, save: save) {
            Section {
                if batch == nil, purchase == nil || shopping && purchase?.linked == false {
                    Picker(app.text("Category"), selection: $item.group) {
                        ForEach(StockGroup.allCases) { group in Text(group.title(app)).tag(group) }
                    }.onChange(of: item.group) {
                        if !item.group.units.contains(item.unit) { item.unit = item.group.units[0] }
                    }
                    if item.group.units.count > 1 {
                        Picker(app.text("Unit"), selection: $item.unit) {
                            ForEach(item.group.units, id: \.self) { unit in Text(unit.title(app)).tag(unit) }
                        }
                    }
                }
                EntryField(title: app.text("Item"), prompt: item.group.title(app), text: $item.name)

                EntryField(title: app.text("Quantity") + " · " + item.unit.title(app), prompt: "0", text: $quantity, keyboard: .decimalPad, fieldID: "batch.quantity")
                    .disabled(batch != nil || (!shopping && purchase != nil))
            }
            if shopping {
                Section {
                    EntryField(title: app.text("Estimated cost"), prompt: app.text("Optional"), text: $cost, keyboard: .decimalPad, fieldID: "purchase.cost")
                    Picker(app.text("Currency"), selection: $currency) {
                        ForEach(Set(Locale.commonISOCurrencyCodes + [currency]).sorted(), id: \.self) { code in Text(code).tag(code) }
                    }.pickerStyle(.navigationLink)
                }
            } else {
                Section {
                    EntryField(title: app.text("Storage place"), prompt: app.text("Optional"), text: $place)
                    Toggle(app.text("Has an expiration date"), isOn: $dated)
                    if dated { DatePicker(app.text("Expiration date"), selection: $expiry, displayedComponents: .date) }
                }
            }
        }.onAppear {
            guard !loaded else { return }
            loaded = true
            item = batch?.item ?? purchase?.item ?? StockItem(name: "", group: initialGroup, unit: initialGroup.units[0])
            place = batch?.place ?? ""
            dated = batch?.expires != nil
            expiry = batch?.expires?.date() ?? .now
            quantity = (batch?.amount ?? purchase?.amount).map(app.quantity) ?? ""
            currency = purchase?.currency ?? app.currency ?? "XXX"
            cost = purchase?.cost.map(app.quantity) ?? ""
        }
    }

    private func save() -> Bool {
        guard valid, let amount else { return false }
        let day = dated ? ExpirationDay(expiry) : nil
        return session.update { plan in
            if shopping {
                var row = purchase ?? Purchase(item: item, amount: amount)
                row.item = item
                row.amount = amount
                row.cost = cost.stockNumber(app)
                row.currency = row.cost == nil ? nil : currency
                plan.inventory.purchases.removeAll { $0.id == row.id }
                plan.inventory.purchases.append(row)
            } else if let purchase {
                guard let index = plan.inventory.purchases.firstIndex(where: { $0.id == purchase.id }) else { throw VaultError.corrupted }
                plan.inventory.purchases[index].item = item
                try plan.inventory.receive(purchase.id, place: place.trimmed, expires: day)
            } else if var batch {
                guard let index = plan.inventory.batches.firstIndex(where: { $0.id == batch.id }) else { throw VaultError.corrupted }
                batch.item = item
                batch.place = place.trimmed
                batch.expires = day
                batch.reviewed = .now
                plan.inventory.batches[index] = batch
            } else {
                plan.inventory.batches.append(Batch(item: item, place: place.trimmed, expires: day, amount: amount))
            }
        }
    }
}
