import SwiftUI

struct StocksView: View {
    let plan: Household
    @State private var selected: Category?

    var body: some View {
        TimelineView(.everyMinute) { time in
            let report = plan.report(at: time.date)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        if let days = report.minimum {
                            Text("\(days) полн. дн.").font(.largeTitle.bold())
                        } else {
                            Text("Не хватает данных").font(.title2.bold())
                            Text("Заполнено \(report.known.count) из \(Category.allCases.count) категорий")
                        }
                        if let lowest = report.known.first,
                           let kind = Category.allCases.first(where: { $0.resource == lowest.resource })
                        {
                            Text("Минимум среди заполненных — \(kind.title.lowercased()), \(lowest.days) дн.")
                        }
                    }.padding(.vertical, 6)
                } footer: {
                    Text("Люди: \(plan.people) · Питомцы: \(plan.pets). Состав меняется в разделе «Семья». Учитываются полные дни при указанном расходе.")
                }
                Section("Остатки") {
                    ForEach(Category.allCases) { kind in
                        Button { selected = kind } label: {
                            HStack {
                                Label(kind.title, systemImage: kind.icon)
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    if let entry = plan.stocks[kind] {
                                        if entry.input(kind, at: time.date).validDays == 0 {
                                            Text("Срок истёк").foregroundStyle(.red)
                                        } else if let value = report.known.first(where: { $0.resource == kind.resource }) {
                                            Text("\(value.days) дн.").bold()
                                        } else {
                                            Text("Проверьте расход")
                                        }
                                        Text(entry.updated, format: .dateTime.day().month().year()).font(.caption)
                                    } else {
                                        Text("Указать").foregroundStyle(.secondary)
                                    }
                                }
                                Image(systemName: "chevron.right").font(.caption)
                            }.padding(.vertical, 6)
                        }
                    }
                }
            }
        }
        .sheet(item: $selected) { StockEditor(kind: $0, plan: plan) }
    }
}

private struct StockEditor: View {
    @Environment(Session.self) private var session
    let kind: Category
    let plan: Household
    @State private var amount = ""
    @State private var person = ""
    @State private var pet = ""
    @State private var dated = false
    @State private var expiry = Date.now

    private var entry: Stock? {
        guard let count = amount.number, (0 ... 1_000_000_000).contains(count) else { return nil }
        let expires = dated ? expiry : nil
        if kind == .medicine {
            guard count.rounded(.down) == count else { return nil }
            return Stock(amount: count, person: 0, pet: 0, expires: expires)
        }
        guard let human = person.number, human > 0,
              let animal = plan.pets == 0 ? 0.0 : pet.number, animal >= 0 else { return nil }
        let value = Stock(amount: count, person: human, pet: plan.pets == 0 ? nil : animal, expires: expires)
        let report = readiness(supplies: [value.input(kind, at: .now)], people: UInt32(plan.people), pets: UInt32(plan.pets))
        return report.known.isEmpty ? nil : value
    }

    var body: some View {
        Editor(title: kind.title, valid: entry != nil, save: save) {
            if kind == .medicine {
                Section {
                    TextField("На сколько полных дней хватит", text: $amount).keyboardType(.numberPad)
                } footer: {
                    Text("Укажите собственную оценку для всей семьи и питомцев. Приложение не рассчитывает дозы.")
                }
            } else {
                Section("Остаток на семью, \(kind.unit)") {
                    TextField("Количество", text: $amount)
                }.keyboardType(.decimalPad)
                Section("Расход в сутки, \(kind.unit)") {
                    TextField("На человека", text: $person)
                    if plan.pets > 0 { TextField("На питомца (можно 0)", text: $pet) }
                }.keyboardType(.decimalPad)
            }
            Section {
                Toggle("Есть срок годности", isOn: $dated)
                if dated { DatePicker("Годен до", selection: $expiry, displayedComponents: .date) }
            } footer: {
                Text("Расчёт ограничен сроком годности включительно. Вводите до трёх знаков после запятой. При расходовании обновите остаток вручную.")
            }
        }.onAppear {
            guard let old = plan.stocks[kind] else { return }
            amount = String(old.amount)
            person = String(old.person)
            pet = old.pet.map { String($0) } ?? ""
            dated = old.expires != nil
            expiry = old.expires ?? .now
        }
    }

    private func save() -> Bool {
        guard let entry else { return false }
        return session.update { $0.stocks[kind] = entry }
    }
}
