import SwiftUI

struct ShoppingView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var editing: Purchase?
    @State private var receiving: Purchase?
    @State private var adding = false
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            TimelineView(.everyMinute) { tick in
                let suggestions = plan.inventory.suggestions(plan.report(at: tick.date))
                let rows = plan.inventory.purchases + suggestions
                List {
                    Section {
                        Button(app.text("Add item"), systemImage: "plus.circle") { adding = true }
                        if rows.isEmpty { Text(app.text("No items")).foregroundStyle(.secondary) }
                    } footer: {
                        Text(app.text("Suggestions cover water, food and power. Check cash and medicines separately."))
                    }
                    ForEach(StockGroup.allCases) { group in
                        let saved = plan.inventory.purchases.filter { $0.item.group == group }
                        let suggestion = suggestions.first { $0.item.group == group }
                        if !saved.isEmpty || suggestion != nil {
                            Section(group.title(app)) {
                                ForEach(saved) { row in
                                    purchaseRow(row, saved: true)
                                }
                                if let suggestion {
                                    purchaseRow(suggestion, saved: false)
                                }
                            }
                        }
                    }
                    let remaining = rows.filter { !$0.bought }
                    if !remaining.isEmpty {
                        NavigationLink(app.text("Share list")) {
                            let text = remaining.map { row in
                                row.item.title(app) + " · " + app.quantity(row.amount) + " " + row.item.unit.title(app)
                            }.joined(separator: "\n")
                            List {
                                Text(text)
                                ShareLink(item: text) {
                                    Label(app.text("Share list"), systemImage: "square.and.arrow.up")
                                }
                            }.navigationTitle(app.text("Share list"))
                        }
                    }
                    let currencies = Set(rows.compactMap(\.currency)).sorted()
                    if !currencies.isEmpty {
                        Section(app.text("Estimated cost")) {
                            ForEach(currencies, id: \.self) { code in
                                let total = rows.filter { $0.currency == code }.compactMap(\.cost).reduce(0, +)
                                LabeledContent(code, value: app.quantity(total))
                            }
                        }
                    }
                }
            }.navigationTitle(app.text("Shopping list"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                .sheet(isPresented: $adding) { ItemEditor(shopping: true) }
                .sheet(item: $editing) { ItemEditor(purchase: $0, shopping: true) }
                .sheet(item: $receiving) { ItemEditor(purchase: $0) }
                .alert(app.text("Could not save"), isPresented: $failed) { Button(app.text("OK")) {} }
        }
    }

    private func purchaseRow(_ row: Purchase, saved: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { editing = row } label: {
                let detail = app.quantity(row.amount) + " " + row.item.unit.title(app)
                DetailLabel(title: row.item.title(app), detail: detail + (saved ? "" : " · " + app.text("Shortfall")),
                            symbol: row.bought ? "checkmark.circle.fill" : "cart", color: row.bought ? .green : .blue)
            }.accessibilityIdentifier(saved ? "purchase.saved" : "purchase.suggestion")
            Button {
                failed = !session.update { plan in
                    var changed = row
                    changed.bought.toggle()
                    plan.inventory.purchases.removeAll { $0.id == row.id }
                    plan.inventory.purchases.append(changed)
                }
            } label: {
                Text(row.bought ? app.text("Undo purchase") : app.text("Mark as bought")).frame(minHeight: 44).contentShape(.rect)
            }.accessibilityIdentifier("purchase.toggle")
            if row.bought {
                Button { receiving = row } label: { Text(app.text("Add to inventory")).frame(minHeight: 44).contentShape(.rect) }
            }
        }.buttonStyle(.borderless)
            .swipeRemoval(saved ? {
                failed = !session.update { $0.inventory.purchases.removeAll { $0.id == row.id } }
            } : nil)
    }
}
