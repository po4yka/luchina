import SwiftUI

extension Tool {
    static let pack = Tool(
        id: "pack",
        symbol: "backpack.fill",
        title: { $0.text("Backpack weight", table: "Pack") },
        detail: { $0.text("Who carries too much and what to move", table: "Pack") },
        guides: ["go-bag"],
        terms: { $0.text("backpack, rucksack, bag, load, heavy, carry, kilograms", table: "Pack") },
        screen: { AnyView(PackView()) }
    )
}

/// The entered text of one plan. It stays in memory and never reaches the private plan.
struct PackForm {
    enum Basis: Hashable { case adult, child, own }
    enum Kind: Hashable { case weight, water }

    struct Person: Identifiable {
        let id = UUID()
        var name = ""
        var basis = Basis.adult {
            // A body weight is not a load, so the digits must not stay.
            didSet { if (basis == .own) != (oldValue == .own) { weight = "" } }
        }
        var weight = ""
    }

    struct Item: Identifiable {
        let id = UUID()
        var name = ""
        var kind = Kind.weight {
            didSet { if kind != oldValue { amount = "" } }
        }
        var amount = ""
        var carrier: UUID
        var fixed = false
    }

    var people: [Person]
    var items: [Item]

    init() {
        let person = Person()
        people = [person]
        items = [Item(carrier: person.id)]
    }

    mutating func addPerson() { people.append(Person()) }

    mutating func addItem() { items.append(Item(carrier: items.last?.carrier ?? people[0].id)) }

    /// The items of a removed person go to the first person, so that nothing disappears from the sum.
    mutating func remove(_ person: Person) {
        guard people.count > 1 else { return }
        people.removeAll { $0.id == person.id }
        for index in items.indices where items[index].carrier == person.id { items[index].carrier = people[0].id }
    }

    mutating func clearWeights() {
        for index in people.indices { people[index].weight = "" }
        for index in items.indices { items[index].amount = "" }
    }

    func output(_ units: CalculatorUnits, locale: Locale) -> CalculatorResult<PackPlan> {
        var limits: [Double?] = []
        for person in people {
            switch CalculatorResult<Double?>.optional(person.weight, locale: locale) {
            case .missing, .value(nil): limits.append(nil)
            case .invalid: return .invalid
            case let .value(.some(value)):
                guard let kilograms = convert(value: value, from: units.heavy, to: .kilogram) else { return .invalid }
                switch person.basis {
                case .own: limits.append(kilograms)
                case .adult, .child:
                    guard let limit = packLimit(body: kilograms, person: person.basis == .adult ? .adult : .child) else { return .invalid }
                    limits.append(limit)
                }
            }
        }
        var values: [PackItem] = []
        for item in items {
            guard let carrier = people.firstIndex(where: { $0.id == item.carrier }),
                  case let .value(value) = CalculatorResult<Double?>.optional(item.amount, locale: locale) else { return .invalid }
            let amount: PackAmount? = value.flatMap { value in
                item.kind == .water
                    ? convert(value: value, from: units.volume, to: .litre).map { .litres(value: $0) }
                    : convert(value: value, from: units.heavy, to: .kilogram).map { .kilograms(value: $0) }
            }
            if value != nil, amount == nil { return .invalid }
            values.append(PackItem(amount: amount, carrier: UInt32(carrier), fixed: item.fixed))
        }
        if values.allSatisfy({ $0.amount == nil }) { return .missing }
        return packPlan(limits: limits, items: values).map(CalculatorResult.value) ?? .invalid
    }

    func name(_ index: Int, app: AppLocale) -> String {
        // A removed row can still update once.
        let name = people.indices.contains(index) ? people[index].name.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return name.isEmpty ? app.text("Person \(app.decimal(Double(index + 1)))", table: "Pack") : name
    }

    func name(_ item: Item, app: AppLocale) -> String {
        let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let index = items.firstIndex { $0.id == item.id } ?? 0
        return name.isEmpty ? app.text("Item \(app.decimal(Double(index + 1)))", table: "Pack") : name
    }
}

struct PackView: View {
    private static let sources: [(name: String, url: String)] = [
        ("American Academy of Pediatrics · Backpack Safety",
         "https://www.healthychildren.org/English/safety-prevention/at-play/Pages/Backpack-Safety.aspx"),
        ("Scouting America · Health and Safety FAQ", "https://www.scouting.org/health-and-safety/gen-faq/"),
        ("US National Park Service · Isle Royale Packing Guide", "https://www.nps.gov/isro/planyourvisit/packing-guide.htm"),
        ("USGS · Water Density", "https://www.usgs.gov/water-science-school/science/water-density"),
    ]

    @Environment(\.appLocale) private var app
    @State private var form = PackForm()
    @State private var selected: CalculatorUnits?

    private var units: CalculatorUnits { selected ?? CalculatorUnits(locale: app.locale) }

    var body: some View {
        Form {
            CalculatorUnitsPicker(units: Binding { units } set: { selected = $0 }, id: "pack") { form.clearWeights() }
            ForEach(Array(form.people.enumerated()), id: \.element.id) { index, person in
                personSection(index, person)
            }
            Section {
                Button { form.addPerson() } label: { Label(app.text("Add a person", table: "Pack"), systemImage: "person.badge.plus") }
                    .disabled(form.people.count >= 20)
                    .accessibilityIdentifier("pack.addPerson")
            } footer: {
                Text(app.text("The suggested limit is 20% of the body weight for an adult and 15% for a child. Illness, an injury, pregnancy or little practice can make the limit lower. The best limit is a weight that the person carried without difficulty on a test walk.", table: "Pack"))
            }
            ForEach(Array(form.items.enumerated()), id: \.element.id) { index, item in
                itemSection(index, item)
            }
            Section {
                Button { form.addItem() } label: { Label(app.text("Add an item", table: "Pack"), systemImage: "plus") }
                    .disabled(form.items.count >= 200)
                    .accessibilityIdentifier("pack.addItem")
            } footer: {
                Text(app.text("Add the empty backpack and the water containers as items. One litre of water weighs 1 kg (2.2 lb).", table: "Pack"))
            }
            results
            CalculatorReferences(id: "pack", guides: ["go-bag", "water-transport", "evacuation"], sources: Self.sources, checked: "2027-01-01")
        }
        .calculatorScreen(app.text("Backpack weight", table: "Pack"))
    }

    private func personSection(_ index: Int, _ person: PackForm.Person) -> some View {
        Section(form.name(index, app: app)) {
            // A removed row can still update once, so the binding finds the person again.
            let binding = Binding { form.people.first { $0.id == person.id } ?? person } set: { value in
                if let index = form.people.firstIndex(where: { $0.id == person.id }) { form.people[index] = value }
            }
            EntryField(title: app.text("Name (optional)", table: "Pack"), prompt: "", text: binding.name, fieldID: "pack.person.\(index).name")
            Picker(app.text("Limit", table: "Pack"), selection: binding.basis) {
                Text(app.text("Adult, from the body weight", table: "Pack")).tag(PackForm.Basis.adult)
                Text(app.text("Child, from the body weight", table: "Pack")).tag(PackForm.Basis.child)
                Text(app.text("Own tested limit", table: "Pack")).tag(PackForm.Basis.own)
            }
            .accessibilityIdentifier("pack.person.\(index).basis")
            CalculatorField(title: app.title(person.basis == .own ? app.text("Weight that the person can carry", table: "Pack")
                                : app.text("Body weight", table: "Pack"), units.heavy),
                            prompt: "", text: binding.weight, id: "pack.person.\(index).weight")
            if form.people.count > 1 {
                Button(app.text("Remove this person", table: "Pack"), role: .destructive) { form.remove(person) }
                    .accessibilityIdentifier("pack.person.\(index).remove")
            }
        }
    }

    private func itemSection(_ index: Int, _ item: PackForm.Item) -> some View {
        Section(form.name(item, app: app)) {
            let binding = Binding { form.items.first { $0.id == item.id } ?? item } set: { value in
                if let index = form.items.firstIndex(where: { $0.id == item.id }) { form.items[index] = value }
            }
            EntryField(title: app.text("Item name (optional)", table: "Pack"), prompt: "", text: binding.name, fieldID: "pack.item.\(index).name")
            Picker(app.text("Type", table: "Pack"), selection: binding.kind) {
                Text(app.text("Item", table: "Pack")).tag(PackForm.Kind.weight)
                Text(app.text("Water", table: "Pack")).tag(PackForm.Kind.water)
            }
            .accessibilityIdentifier("pack.item.\(index).kind")
            CalculatorField(title: item.kind == .water ? app.title(app.text("Amount of water", table: "Pack"), units.volume)
                                : app.title(app.text("Weight", table: "Pack"), units.heavy),
                            prompt: "", text: binding.amount, id: "pack.item.\(index).amount")
            Picker(app.text("Carried by", table: "Pack"), selection: binding.carrier) {
                ForEach(Array(form.people.enumerated()), id: \.element.id) { index, person in
                    Text(form.name(index, app: app)).tag(person.id)
                }
            }
            .accessibilityIdentifier("pack.item.\(index).carrier")
            Toggle(app.text("Must stay with this person", table: "Pack"), isOn: binding.fixed)
                .accessibilityIdentifier("pack.item.\(index).fixed")
            Button(app.text("Remove this item", table: "Pack"), role: .destructive) { form.items.removeAll { $0.id == item.id } }
                .accessibilityIdentifier("pack.item.\(index).remove")
        }
    }

    private func weight(_ kilograms: Double, _ side: Rounding) -> String {
        app.amount(kilograms, units.heavy, from: .kilogram, side, digits: 2)
    }

    @ViewBuilder private var results: some View {
        let result = form.output(units, locale: app.locale)
        Section {
            CalculatorOutput(result: result, id: "pack") { plan in
                ForEach(Array(plan.before.enumerated()), id: \.offset) { index, load in
                    CalculatorRow(title: form.name(index, app: app), value: text(load), id: "pack.load.\(index)")
                }
                if plan.before.contains(where: { !$0.complete }) {
                    Label(app.text("Some items have no weight. The app gives nothing more to their carriers until you enter it.", table: "Pack"),
                          systemImage: "questionmark.circle")
                        .accessibilityIdentifier("pack.incomplete")
                }
            }
        } header: {
            Text(app.text("Load of each person", table: "Pack"))
        }
        if let plan = result.value, plan.before.contains(where: { ($0.excess ?? 0) > 0 }) { moves(plan) }
    }

    private func moves(_ plan: PackPlan) -> some View {
        Section {
            ForEach(Array(plan.moves.enumerated()), id: \.offset) { index, move in
                let item = form.items.indices.contains(Int(move.item)) ? form.name(form.items[Int(move.item)], app: app) : ""
                let (from, to) = (form.name(Int(move.from), app: app), form.name(Int(move.to), app: app))
                Label(app.text("Move “\(item)” from \(from) to \(to)", table: "Pack"), systemImage: "arrow.right")
                    .accessibilityIdentifier("pack.move.\(index)")
            }
            ForEach(Array(plan.after.enumerated()), id: \.offset) { index, load in
                if let excess = load.excess, excess > 0 {
                    Label(app.text("\(form.name(index, app: app)): still \(weight(excess, .up)) above the limit. Leave something out, divide an item or find wheels.", table: "Pack"),
                          systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("pack.rest.\(index)")
                }
            }
        } header: {
            Text(app.text("What to move", table: "Pack"))
        } footer: {
            Text(app.text("This is one possible division. Each person should keep their own medicines, documents, warm clothes and some water. Mark these items so that they stay.", table: "Pack"))
        }
    }

    private func text(_ load: PackLoad) -> String {
        if !load.complete {
            guard let excess = load.excess, excess > 0 else {
                return app.text("At least \(weight(load.weight, .up)), weights are missing", table: "Pack")
            }
            return app.text("At least \(weight(load.weight, .up)), too heavy by at least \(weight(excess, .up))", table: "Pack")
        }
        guard let limit = load.limit, let excess = load.excess else {
            return app.text("\(weight(load.weight, .up)), limit unknown", table: "Pack")
        }
        return excess > 0
            ? app.text("\(weight(load.weight, .up)), too heavy by \(weight(excess, .up))", table: "Pack")
            : app.text("\(weight(load.weight, .up)), limit \(weight(limit, .down))", table: "Pack")
    }
}
