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

    var body: some View {
        TimelineView(.everyMinute) { time in
            let report = plan.report(at: time.date)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(app.text("Time on supplies"), systemImage: "shippingbox.fill")
                            .font(.headline).foregroundStyle(.secondary)
                        if let days = report.minimum {
                            Text(app.text("\(Int(days)) d")).font(.largeTitle.bold()).monospacedDigit()
                                .accessibilityLabel(app.text("Full days of supplies — \(Int(days))"))
                        } else {
                            Text(app.text("\(report.known.count) of \(Category.allCases.count) complete")).font(.title2.bold())
                            ProgressView(value: Double(report.known.count), total: Double(Category.allCases.count))
                                .accessibilityHidden(true)
                            Text(app.text("Enter all five categories to see the estimate."))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        if let lowest = report.known.first,
                           let kind = Category.allCases.first(where: { $0.resource == lowest.resource })
                        {
                            Text(app.text("Lowest supply — \(kind.title(app).lowercased()) for \(Int(lowest.days)) d"))
                        }
                    }
                    .padding(.vertical, 8)
                } footer: {
                    Text(app.text("People — \(plan.people) · Pets — \(plan.pets). Change your household in Family."))
                }
                Section(app.text("Quantities")) {
                    ForEach(Category.allCases) { kind in
                        Button { selected = kind } label: {
                            stockLabel(kind, report: report, date: time.date)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(app.text("Edit quantity"))
                    }
                }
            }
        }
        .sheet(item: $selected) { StockEditor(kind: $0, plan: plan) }
    }

    @ViewBuilder private func stockLabel(_ kind: Category, report: Readiness, date: Date) -> some View {
        if let entry = plan.stocks[kind] {
            let days = report.known.first { $0.resource == kind.resource }?.days
            let expired = entry.input(kind, at: date).validDays == 0
            let detail = app.text("Updated \(entry.updated.formatted(.dateTime.day().month().year().locale(app.locale)))")
            LabeledContent {
                if expired {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
                        Text(app.text("Expired"))
                    }
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                } else if let days {
                    Text(app.text("\(Int(days)) d")).monospacedDigit().foregroundStyle(.primary)
                } else {
                    Text(app.text("Check daily use"))
                }
            } label: {
                DetailLabel(title: kind == .cash ? kind.title(app) + " · " + kind.unit(app, existing: entry) : kind.title(app), detail: detail, symbol: kind.icon, color: kind.color)
            }.contentShape(.rect)
        } else {
            LabeledContent {
                Text(app.text("Set")).foregroundStyle(.tint)
            } label: {
                Label { Text(kind.title(app)) } icon: { Image(systemName: kind.icon).foregroundStyle(kind.color) }
            }.frame(minHeight: 44).contentShape(.rect)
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
        guard let count = amount.number(in: app.locale), (0 ... 1_000_000_000).contains(count) else { return nil }
        let expires = dated ? ExpirationDay(expiry) : nil
        if kind == .medicine {
            guard count.rounded(.down) == count else { return nil }
            return Stock(amount: count, person: 0, pet: 0, expires: expires)
        }
        guard let human = person.number(in: app.locale), human > 0,
              let animal = plan.pets == 0 ? 0.0 : pet.number(in: app.locale), animal >= 0 else { return nil }
        let value = Stock(amount: count, person: human, pet: plan.pets == 0 ? nil : animal, expires: expires, currency: kind == .cash ? currency : nil)
        let report = readiness(supplies: [value.input(kind, at: .now)], people: UInt32(plan.people), pets: UInt32(plan.pets))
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
