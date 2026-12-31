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
    @State private var scanning = false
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
                        if kind == .water {
                            NavigationLink { ContainerView() } label: {
                                Label(app.text("Measure water in a container", table: "Container"), systemImage: "waterbottle")
                            }.accessibilityIdentifier("inventory.container")
                        }
                    }
                } header: {
                    Text(app.text("Daily needs"))
                } footer: {
                    Text(app.text("People — \(plan.people) · Pets — \(plan.pets.count). Change your household in Family."))
                }
                Section(app.text("Inventory")) {
                    Button(app.text("Add batch"), systemImage: "plus.circle") { adding = .water }.accessibilityIdentifier("inventory.add")
                    Button(app.text("Scan package"), systemImage: "barcode.viewfinder") { scanning = true }.accessibilityIdentifier("inventory.scan")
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
        .sheet(isPresented: $scanning) { ItemEditor(scanning: true) }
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
        guard let entry = plan.stocks[kind], let value = report.known.first(where: { $0.resource == kind.resource }) else {
            return plan.missingEstimate(kind, app)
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
        Editor(title: app.text("Target"), draft: days, save: { session.update { $0.inventory.target = days } }) {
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
    private let people: [UUID]
    private let pets: [UUID]
    @State private var separate: Bool
    @State private var humans: [String]
    @State private var animals: [String]

    init(kind: Category, plan: Household, app: AppLocale) {
        self.kind = kind
        self.plan = plan
        self.app = app
        let old = plan.inventory.individual[kind]
        _separate = State(initialValue: old != nil)
        func rates(_ ids: [UUID], _ fallback: Double?) -> [String] {
            ids.map { id in
                if let old { return old.rates.first { $0.id == id }.map { app.quantity($0.value) } ?? "" }
                return fallback.map(app.quantity) ?? ""
            }
        }
        people = plan.members.filter(\.sharesSupplies).map(\.id)
        pets = plan.pets.map(\.id)
        _humans = State(initialValue: rates(people, plan.stocks[kind]?.person))
        _animals = State(initialValue: rates(pets, plan.stocks[kind]?.pet))
    }

    /// Values in the order of the people, then of the pets. One common value each if the rates are not separate.
    private var values: (people: [Double], pets: [Double])? {
        let first = humans.prefix(separate ? people.count : 1).map { $0.stockNumber(app) }
        let second = animals.prefix(separate ? pets.count : 1).map { $0.stockNumber(app) }
        let result = (people: first.compactMap(\.self), pets: second.compactMap(\.self))
        guard result.people.count == first.count, result.pets.count == second.count,
              separate ? (result.people + result.pets).contains(where: { $0 > 0 }) : result.people[0] > 0 else { return nil }
        return result
    }

    var body: some View {
        Editor(title: kind.title(app), draft: [separate, humans, animals] as [AnyHashable], valid: values != nil, save: {
            guard let values else { return false }
            return session.update {
                let rates = zip(people + pets, values.people + values.pets).map { ConsumerRate(id: $0, value: $1) }
                $0.inventory.individual[kind] = separate ? IndividualUse(rates: rates) : nil
                $0.stocks[kind] = Stock(amount: 0, person: values.people[0], pet: values.pets.first, expires: nil)
            }
        }) {
            if let old = plan.inventory.individual[kind]?.unlinked {
                Section {
                    LabeledContent(app.text("Per person"), value: old.people.map(app.quantity).joined(separator: " · "))
                    if !old.pets.isEmpty {
                        LabeledContent(app.text("Per pet"), value: old.pets.map(app.quantity).joined(separator: " · "))
                    }
                } header: {
                    Text(app.text("Earlier rates", table: "Family"))
                } footer: {
                    Text(app.text("The app cannot match these rates to people. Enter each rate again. Saving removes this list.", table: "Family"))
                }
            }
            Section(app.text("Daily use, \(kind.unit(app, existing: nil))")) {
                Toggle(app.text("Individual rates"), isOn: $separate)
                ForEach(0 ..< (separate ? people.count : 1), id: \.self) { i in
                    EntryField(title: app.text("Per person") + (separate ? " · " + plan.name(of: people[i], app) : ""), prompt: "0", text: $humans[i], keyboard: .decimalPad, fieldID: "rate.person.\(i)")
                }
                ForEach(0 ..< (separate ? pets.count : min(pets.count, 1)), id: \.self) { i in
                    EntryField(title: app.text("Per pet") + (separate ? " · " + plan.name(of: pets[i], app) : ""), prompt: "0", text: $animals[i], keyboard: .decimalPad)
                }
                if values == nil { Text(app.text("Check the quantity and daily use. Enter up to three decimal places.")) }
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
              let animal = plan.pets.isEmpty ? 0.0 : pet.stockNumber(app) else { return nil }
        let value = Stock(amount: count, person: human, pet: plan.pets.isEmpty ? nil : animal, expires: expires, currency: kind == .cash ? currency : nil)
        let report = readiness(supplies: [value.input(kind, at: .now)], people: UInt32(plan.people), pets: UInt32(plan.pets.count), targetDays: UInt32(plan.inventory.target))
        return report.known.isEmpty ? nil : value
    }

    var body: some View {
        Editor(title: kind.title(app), draft: loaded ? [amount, person, pet, (dated ? expiry : nil) as Date?, currency] as [AnyHashable] : nil,
               valid: entry != nil, save: save) {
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
                    if !plan.pets.isEmpty { EntryField(title: app.text("Per pet"), prompt: app.text("Zero is allowed"), text: $pet, keyboard: .decimalPad) }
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
