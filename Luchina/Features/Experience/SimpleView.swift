import SwiftUI

struct CallTarget: Identifiable, Equatable {
    let id: UUID
    let name: String
    let phone: String

    /// iOS asks before each call from a link. A wrong number is worse than no link, so text that is not clear gives none.
    var url: URL? {
        // The marks for the text direction are invisible and come with a number from Contacts.
        let visible = String(String.UnicodeScalarView(phone.unicodeScalars.filter { !$0.properties.isBidiControl }))
        // A comma or a word for an extension ends the number. Other text can be a second number or a code of the network.
        let pattern = /(\+?)([0-9 ().\-‐‑–\u{A0}\u{202F}]+?)( *[,;].*| *(?:ext|x|доб)\.? *[0-9]+)?/.ignoresCase()
        guard let match = visible.trimmingCharacters(in: .whitespacesAndNewlines).wholeMatch(of: pattern) else { return nil }
        let isInternational = !match.1.isEmpty
        let digits = match.2.filter(\.isNumber)
        // Some countries keep the zero in "+44 (0)20", others do not.
        if isInternational, digits.hasPrefix("0") || match.2.contains("(0)") { return nil }
        // More digits are two numbers. Fewer digits are a part of a number.
        let length = isInternational ? 7 ... 15 : digits.hasPrefix("00") ? 9 ... 17 : digits.hasPrefix("0") ? 5 ... 12 : 5 ... 11
        guard length.contains(digits.count), match.3 == nil || digits.count >= 7 else { return nil }
        return URL(string: "tel:" + match.1 + digits)
    }
}

extension Household {
    /// Members and trusted contacts with a phone number, also if the app cannot read it.
    func callable(_ app: AppLocale) -> [CallTarget] {
        let people = members.filter { $0.id != me }.map { CallTarget(id: $0.id, name: name(of: $0.id, app), phone: $0.phone) }
        let others = contacts.map { CallTarget(id: $0.id, name: $0.name.isEmpty ? $0.phone : $0.name, phone: $0.phone) }
        return (people + others).filter { !$0.phone.trimmed.isEmpty }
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
                        } else {
                            DetailLabel(title: target.name, detail: target.phone + "\n" + app.text("No call button, because the number is not clear. Check it in the plan.", table: "Experience"),
                                        symbol: "exclamationmark.triangle", color: .orange).accessibilityIdentifier("call.unclear")
                        }
                    }
                    if targets.isEmpty { Text(app.text("No person in the plan has a phone number.", table: "Experience")).foregroundStyle(.secondary) }
                } footer: {
                    Text(app.text("iOS asks before it starts the call.", table: "Experience"))
                }
                NavigationLink { PlanGate { _ in ContactsView() } } label: { Label(app.text("Trusted contacts", table: "Family"), systemImage: "person.crop.circle") }
            }
            .navigationTitle(app.text("Calls", table: "Experience"))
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
