import SwiftUI

extension Category {
    func stockEntryHint(_ app: AppLocale) -> String {
        if self == .medicine {
            return app.text("The estimate includes the expiration date. Enter whole days. Update the estimate manually after use.")
        }
        return app.text("The estimate includes the expiration date. Enter up to three decimal places. Update quantities manually after use.")
    }

    var color: Color {
        switch self {
        case .water: .blue
        case .food: .orange
        case .medicine: .pink
        case .cash: .indigo
        case .power: .yellow
        }
    }
}

struct StocksView: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    @State private var selected: Category?

    @State private var adding: StockGroup?
    @State private var goal = false

    var body: some View {
        TimelineView(.everyMinute) { time in
            let report = plan.report(at: time.date)
            List {
                Section {
                    SupplySummary(report: report, target: plan.inventory.target)
                    Button(app.text("Set target"), systemImage: "target") { goal = true }
                    NavigationLink { MedicineCabinet() } label: {
                        Label(app.text("Medicine cabinet"), systemImage: "pills")
                    }.accessibilityIdentifier("cabinet.open")
                    NavigationLink { ShoppingView() } label: {
                        Label(app.text("Shopping list"), systemImage: "cart")
                    }
                }
                Section {
                    ForEach(Category.allCases) { kind in
                        Button {
                            if let group = missingBatch(kind) { adding = group }
                            else { selected = kind }
                        } label: {
                            let warning = expiryWarning(kind, at: time.date)
                            DetailLabel(title: [kind.title(app), warning].compactMap { $0 }.joined(separator: " · "),
                                        detail: detail(kind, report, time.date),
                                        symbol: warning == nil ? kind.icon : "exclamationmark.triangle.fill",
                                        color: warning == nil ? kind.color : .red)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(missingBatch(kind) == nil ? app.text("Edit quantity or daily use") : app.text("Add batch"))
                        .accessibilityIdentifier("inventory.category.\(kind.rawValue)")
                    }
                } header: {
                    Text(app.text("Daily needs"))
                } footer: {
                    Text(app.text("People — \(plan.people) · Pets — \(plan.pets). Change your household in Family."))
                }
                Section(app.text("Inventory")) {
                    Button(app.text("Add batch"), systemImage: "plus.circle") { adding = .water }.accessibilityIdentifier("inventory.add")
                    NavigationLink { BatchList() } label: {
                        Label(app.text("Items and history"), systemImage: "archivebox")
                    }
                    NavigationLink { ReviewView() } label: {
                        Label(app.text("Review and reminders"), systemImage: "bell")
                    }
                    NavigationLink { RecoveryView() } label: {
                        Label(app.text("Backup and restore"), systemImage: "externaldrive")
                    }
                }
            }
        }
        .sheet(item: $selected) { kind in
            if kind == .cash || kind == .medicine { StockEditor(kind: kind, plan: plan) }
            else { RateEditor(kind: kind, plan: plan, app: app) }
        }
        .sheet(item: $adding) { ItemEditor(initialGroup: $0) }
        .sheet(isPresented: $goal) { TargetEditor(days: plan.inventory.target) }
    }

    private func missingBatch(_ kind: Category) -> StockGroup? {
        guard plan.stocks[kind] != nil, !plan.hasBatches(kind) else { return nil }
        return StockGroup(rawValue: kind.rawValue)
    }

    private func expiryWarning(_ kind: Category, at date: Date) -> String? {
        if plan.stocks[kind]?.expires?.inclusiveDays(from: date) == 0 { return app.text("Expired") }
        let count = plan.inventory.batches.count {
            $0.item.group.category == kind && $0.amount > 0 && $0.expires?.inclusiveDays(from: date) == 0
        }
        return count > 0 ? app.text("Expired") + " · " + String(count) : nil
    }

    private func detail(_ kind: Category, _ report: Readiness, _ date: Date) -> String {
        guard let entry = plan.stocks[kind] else { return app.text("Not set") }
        guard let value = report.known.first(where: { $0.resource == kind.resource }) else {
            return plan.hasBatches(kind) ? app.text("Check daily use") : app.text("Add batch")
        }
        var parts = [app.days(Int(value.days))]
        if value.shortfallMilli > 0 {
            let gap = app.quantity(Double(value.shortfallMilli) / 1000)
            parts.append(app.text("Shortfall") + " " + gap + " " + kind.unit(app, existing: entry))
        }
        if kind == .cash, value.shortfallMilli == 0 { parts.append(kind.unit(app, existing: entry)) }
        parts.append(app.text("Updated \(entry.updated.formatted(.dateTime.day().month().year().locale(app.locale)))"))
        return parts.joined(separator: " · ")
    }
}

struct SupplySummary: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    let report: Readiness
    let target: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if textSize.isAccessibilitySize {
                Text(app.text("Supplies")).font(.headline)
                    .accessibilityLabel(app.text("Time on supplies"))
            } else {
                Label(app.text("Time on supplies"), systemImage: "shippingbox.fill").font(.headline)
            }
            if let days = report.minimum {
                Text(app.days(Int(days))).font(.largeTitle.bold()).monospacedDigit()
                    .accessibilityLabel(app.text("Full days of supplies — \(Int(days))"))
                ProgressView(value: min(Double(days) / Double(target), 1))
                    .accessibilityLabel(app.text("Target"))
            } else {
                let progress = app.text("\(report.known.count) of \(Category.allCases.count) complete")
                Text(textSize.isAccessibilitySize ? "\(report.known.count) / \(Category.allCases.count)" : progress)
                    .font(.title2.bold()).accessibilityLabel(progress)
                Text(app.text("Enter all five categories to see the estimate.")).font(.subheadline)
            }
            Text(app.text("Target") + " · " + app.days(target))
            if let lowest = report.known.first, let kind = Category.allCases.first(where: { $0.resource == lowest.resource }) {
                let description = app.text("Lowest supply — \(kind.title(app).lowercased()) for \(Int(lowest.days)) d")
                Text(textSize.isAccessibilitySize ? kind.title(app) + " · " + app.days(Int(lowest.days)) : description)
                    .foregroundStyle(textSize.isAccessibilitySize ? Color.primary : Color.secondary)
                    .accessibilityLabel(description)
            }
        }.padding(.vertical, 6)
    }
}

private struct TargetEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var days: Int

    var body: some View {
        Editor(title: app.text("Target"), save: { session.update { $0.inventory.target = days } }) {
            ForEach([1, 3, 7, 14, 30], id: \.self) { value in
                Button {
                    days = value
                } label: {
                    LabeledContent(value == 1 ? app.text("24 h") : value == 3 ? app.text("72 h") : app.days(value)) {
                        if days == value { Image(systemName: "checkmark") }
                    }
                }.accessibilityAddTraits(days == value ? .isSelected : []).accessibilityIdentifier("target.\(value)")
            }
            Stepper(app.days(days), value: $days, in: 1 ... 365)
        }
    }
}

private struct RateEditor: View {
    @Environment(Session.self) private var session
    let kind: Category
    let plan: Household
    let app: AppLocale
    @State private var separate: Bool
    @State private var humans: [String]
    @State private var animals: [String]

    init(kind: Category, plan: Household, app: AppLocale) {
        self.kind = kind
        self.plan = plan
        self.app = app
        let old = plan.inventory.individual[kind]
        _separate = State(initialValue: old != nil)
        func rates(_ saved: [Double]?, _ fallback: Double?, _ count: Int) -> [String] {
            (0 ..< count).map { index in
                if let saved { return saved.indices.contains(index) ? app.quantity(saved[index]) : "" }
                return fallback.map(app.quantity) ?? ""
            }
        }
        _humans = State(initialValue: rates(old?.people, plan.stocks[kind]?.person, plan.people))
        _animals = State(initialValue: rates(old?.pets, plan.stocks[kind]?.pet, plan.pets))
    }

    private var rates: IndividualUse? {
        let people = humans.prefix(separate ? plan.people : 1).compactMap { $0.stockNumber(app) }
        let pets = animals.prefix(separate ? plan.pets : 1).compactMap { $0.stockNumber(app) }
        let values = IndividualUse(people: people, pets: pets)
        guard values.valid, people.count == (separate ? plan.people : 1),
              pets.count == (separate ? plan.pets : min(plan.pets, 1)), separate || people[0] > 0 else { return nil }
        return values
    }

    var body: some View {
        Editor(title: kind.title(app), valid: rates != nil, save: {
            guard let rates else { return false }
            return session.update {
                $0.inventory.individual[kind] = separate ? rates : nil
                $0.stocks[kind] = Stock(amount: 0, person: rates.people[0], pet: rates.pets.first, expires: nil)
            }
        }) {
            Section(app.text("Daily use, \(kind.unit(app, existing: nil))")) {
                Toggle(app.text("Individual rates"), isOn: $separate)
                ForEach(0 ..< (separate ? plan.people : 1), id: \.self) { i in
                    EntryField(title: app.text("Per person") + (separate ? " · \(i + 1)" : ""), prompt: "0", text: $humans[i], keyboard: .decimalPad, fieldID: "rate.person.\(i)")
                }
                ForEach(0 ..< (separate ? plan.pets : min(plan.pets, 1)), id: \.self) { i in
                    EntryField(title: app.text("Per pet") + (separate ? " · \(i + 1)" : ""), prompt: "0", text: $animals[i], keyboard: .decimalPad)
                }
                if rates == nil { Text(app.text("Check the quantity and daily use. Enter up to three decimal places.")) }
            }
        }
    }
}

private struct StockEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let kind: Category
    let plan: Household
    @State private var amount = ""
    @State private var person = ""
    @State private var pet = ""
    @State private var dated = false
    @State private var expiry = Date.now

    @State private var selectedCurrency: String?
    @State private var loaded = false

    private var currency: String {
        selectedCurrency ?? Category.cashCode(app, existing: plan.stocks[.cash])
    }

    private var unit: String {
        if kind == .cash { return currency == "XXX" ? app.text("currency units") : currency }
        return kind.unit(app, existing: plan.stocks[kind])
    }

    private var currencies: [String] {
        var codes = Set(Locale.commonISOCurrencyCodes)
        codes.formUnion(plan.otherCash?.keys.map(\.self) ?? [])
        codes.insert(Category.cashCode(app, existing: plan.stocks[.cash]))
        codes.insert(app.currency ?? "XXX")
        return codes.sorted()
    }

    private var entry: Stock? {
        guard let count = amount.stockNumber(app) else { return nil }
        let expires = dated ? ExpirationDay(expiry) : nil
        if kind == .medicine {
            guard count.rounded(.down) == count else { return nil }
            return Stock(amount: count, person: 0, pet: 0, expires: expires)
        }
        guard let human = person.stockNumber(app), human > 0,
              let animal = plan.pets == 0 ? 0.0 : pet.stockNumber(app) else { return nil }
        let value = Stock(amount: count, person: human, pet: plan.pets == 0 ? nil : animal, expires: expires, currency: kind == .cash ? currency : nil)
        let report = readiness(supplies: [value.input(kind, at: .now)], people: UInt32(plan.people), pets: UInt32(plan.pets), targetDays: UInt32(plan.inventory.target))
        return report.known.isEmpty ? nil : value
    }

    var body: some View {
        Editor(title: kind.title(app), valid: entry != nil, save: save) {
            if kind == .cash {
                Section {
                    Picker(app.text("Currency"), selection: Binding(get: { currency }, set: { code in
                        selectedCurrency = code
                        load(plan.cash(in: code))
                    })) {
                        ForEach(currencies, id: \.self) { code in
                            Text(code + (plan.cash(in: code) == nil ? "" : " •")).tag(code)
                        }
                    }.pickerStyle(.navigationLink)
                } footer: {
                    Text(app.text("A dot marks a saved balance. Saving uses only the selected currency for the estimate. Other balances stay on this iPhone."))
                }
            }
            if kind == .medicine {
                Section {
                    EntryField(title: app.text("Supply for the household"), prompt: app.text("Full days"), text: $amount, keyboard: .numberPad)
                } footer: {
                    Text(app.text("Enter your own estimate for all people and pets. The app does not calculate doses."))
                }
            } else {
                Section(app.text("Household supply, \(unit)")) {
                    EntryField(title: app.text("Quantity"), prompt: "0", text: $amount, keyboard: .decimalPad)
                }
                Section(app.text("Daily use, \(unit)")) {
                    EntryField(title: app.text("Per person"), prompt: app.text("Greater than zero"), text: $person, keyboard: .decimalPad)
                    if plan.pets > 0 { EntryField(title: app.text("Per pet"), prompt: app.text("Zero is allowed"), text: $pet, keyboard: .decimalPad) }
                }
            }
            if !amount.isEmpty, entry == nil {
                Section {
                    Label(kind == .medicine ? app.text("Enter a whole number of days, zero or more.") : app.text("Check the quantity and daily use. Enter up to three decimal places."), systemImage: "exclamationmark.circle")
                        .font(.callout)
                }
            }
            Section {
                Toggle(app.text("Has an expiration date"), isOn: $dated)
                if dated { DatePicker(app.text("Expiration date"), selection: $expiry, displayedComponents: .date) }
            } footer: {
                Text(kind.stockEntryHint(app))
            }
        }.onAppear {
            if !loaded { load(plan.stocks[kind]); loaded = true }
        }
    }

    private func load(_ old: Stock?) {
        let format = FloatingPointFormatStyle<Double>.number.grouping(.never).locale(app.locale)
        amount = old.map { $0.amount.formatted(format) } ?? ""
        person = old.map { $0.person.formatted(format) } ?? ""
        pet = old?.pet.map { $0.formatted(format) } ?? ""
        dated = old?.expires != nil
        expiry = old?.expires?.date() ?? .now
    }

    private func save() -> Bool {
        guard let entry else { return false }
        return session.update {
            if kind == .cash { $0.selectCash(entry) }
            else { $0.stocks[kind] = entry }
        }
    }
}
