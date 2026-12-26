import SwiftUI

struct CallTarget: Identifiable, Equatable {
    let id: UUID
    let name: String
    let phone: String

    /// iOS asks before each call from a link.
    var url: URL? {
        // An extension or a second number must not become a part of this number.
        let text = phone.trimmingCharacters(in: .whitespaces)
        let isInternational = text.hasPrefix("+")
        let number = text.dropFirst(isInternational ? 1 : 0).prefix { !"+,;*#".contains($0) && !$0.isLetter }
        let digits = number.filter { ("0" ... "9").contains($0) }
        // An international number has a maximum of 15 digits.
        return (1 ... 15).contains(digits.count) ? URL(string: "tel:" + (isInternational ? "+" : "") + digits) : nil
    }
}

extension Household {
    /// Members and trusted contacts with a number that the iPhone can call.
    func callable(_ app: AppLocale) -> [CallTarget] {
        let people = members.filter { $0.id != me }.map { CallTarget(id: $0.id, name: name(of: $0.id, app), phone: $0.phone) }
        let others = contacts.map { CallTarget(id: $0.id, name: $0.name.isEmpty ? $0.phone : $0.name, phone: $0.phone) }
        return (people + others).filter { $0.url != nil }
    }
}

struct TrustedCallView: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        PlanGate { plan in
            let targets = plan.callable(app)
            List {
                Section {
                    ForEach(targets) { target in
                        if let url = target.url {
                            Link(destination: url) { DetailLabel(title: target.name, detail: target.phone, symbol: "phone.fill", color: .green) }
                                .buttonStyle(.plain).accessibilityIdentifier("call.person")
                        }
                    }
                    if targets.isEmpty { Text(app.text("No person in the plan has a phone number.", table: "Experience")).foregroundStyle(.secondary) }
                } footer: {
                    Text(app.text("iOS asks before it starts the call.", table: "Experience"))
                }
                NavigationLink { PlanGate { _ in ContactsView() } } label: { Label(app.text("Trusted contacts", table: "Family"), systemImage: "person.crop.circle") }
            }
            .navigationTitle(app.text("Call a trusted person", table: "Experience"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        }
    }
}

/// The rows of the simple view below the status buttons.
struct SimpleSections: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var simple: Bool
    @State private var urgent = false

    var body: some View {
        Section {
            NavigationLink { TrustedCallView() } label: { row(app.text("Call a trusted person", table: "Experience"), "phone.fill", .green) }
                .accessibilityIdentifier("simple.call")
            NavigationLink { PointsScreen() } label: { row(session.household?.firstPoint?.name ?? app.text("Meeting point"), "flag.fill", .blue) }
                .accessibilityIdentifier("simple.point")
            // The rhythm for CPR hides the tabs, so the guides open above them.
            Button { urgent = true } label: { row(app.text("Urgent guides", table: "Experience"), "cross.case.fill", .red) }
                .buttonStyle(.plain).accessibilityIdentifier("simple.urgent")
                .urgentGuides(isPresented: $urgent)
        }
        Section {
            Button(app.text("Show the full view", table: "Experience"), systemImage: "rectangle.expand.vertical") { simple = false }
                .accessibilityIdentifier("simple.off")
        }
    }

    private func row(_ title: String, _ symbol: String, _ color: Color) -> some View {
        Label { Text(title).font(.title3.bold()).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: symbol).foregroundStyle(color) }
            .frame(minHeight: 60)
    }
}
