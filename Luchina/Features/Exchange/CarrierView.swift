import SwiftUI

/// Gives the waiting messages for one iPhone to another trusted iPhone.
struct CarrierSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    /// The recipient.
    let id: UUID
    @State private var carrier: Peer?
    @State private var problem: String?

    var body: some View {
        if let exchange = session.household?.exchange, let recipient = exchange.peer(id), recipient.removed == nil {
            let others = exchange.active.filter { $0.id != id }
            let given = exchange.relay?.given.filter { $0.recipient == id && !$0.events.isEmpty } ?? []
            if !others.isEmpty {
                Section {
                    ForEach(given) { CarrierLabel(item: $0, person: exchange.peer($0.carrier)?.person ?? "") }
                    Menu {
                        ForEach(others) { peer in Button(peer.person) { carrier = peer } }
                    } label: {
                        Label(app.text("Give the waiting messages to a carrier", table: "Sharing"), systemImage: "envelope.badge.person.crop").menuRow()
                    }
                    .disabled(exchange.relayable(to: id).isEmpty).accessibilityIdentifier("carrier.choose")
                    .confirmationDialog(question,
                                        isPresented: Binding(get: { carrier != nil }, set: { if !$0 { carrier = nil } }), titleVisibility: .visible, presenting: carrier) { peer in
                        Button(app.text("Give", table: "Sharing")) { give(peer.id) }.accessibilityIdentifier("carrier.confirm")
                    } message: { peer in
                        Text(app.text("Only \(recipient.person) can read them. \(peer.person) sees the size, the time and later who received them.", table: "Sharing"))
                    }
                } header: { Text(app.text("Through another iPhone", table: "Sharing")) } footer: {
                    Text(app.text("A trusted person can carry sealed statuses and messages for up to 3 days. The delivery is not certain. Only a receipt from \(recipient.person) shows it. The plan does not go this way.", table: "Sharing"))
                }
                .exchangeAlert($problem)
            }
        }
    }

    private var question: String {
        let person = carrier?.person ?? ""
        return app.text("Give the messages to \(person)?", table: "Sharing")
    }

    private func give(_ carrier: UUID) {
        do {
            try session.exchange { try $0.give(to: id, through: carrier) }
            nearby.start()
            nearby.flush()
        } catch { problem = error.exchangeText(app) }
    }
}

/// The state of one envelope. Each text says only what this iPhone knows.
struct CarrierLabel: View {
    @Environment(\.appLocale) private var app
    let item: GivenEnvelope
    let person: String

    private var state: (text: String, symbol: String, id: String) {
        if item.expires <= .now { return (app.text("\(person): the time ended without a receipt", table: "Sharing"), "clock.badge.xmark", "expired") }
        if let accepted = item.accepted { return (app.text("Given to \(person) · \(app.timestamp(accepted))", table: "Sharing"), "envelope.badge.person.crop", "given") }
        switch item.problem {
        case .notWanted: return (app.text("\(person) does not carry messages now", table: "Sharing"), "exclamationmark.circle", "refused")
        case .full: return (app.text("\(person) has no space for more messages", table: "Sharing"), "exclamationmark.circle", "refused")
        case .expired: return (app.text("\(person) refused the time limit. Check both clocks.", table: "Sharing"), "exclamationmark.circle", "refused")
        case .dropped: return (app.text("\(person) no longer has the messages", table: "Sharing"), "exclamationmark.circle", "dropped")
        case nil: return (app.text("Waiting to meet \(person)", table: "Sharing"), "tray", "waiting")
        }
    }

    var body: some View {
        Label(state.text, systemImage: state.symbol).font(.subheadline).foregroundStyle(.secondary)
            .accessibilityElement(children: .combine).accessibilityIdentifier("carrier.\(state.id)")
    }
}

/// The user permits the trusted iPhones to leave sealed messages on this iPhone.
struct CarryingSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby

    var body: some View {
        if let exchange = session.household?.exchange, !exchange.active.isEmpty {
            Section {
                Toggle(app.text("Carry messages for trusted iPhones", table: "Sharing"), isOn: Binding(get: { exchange.relay?.carries == true }, set: { on in
                    if session.update({ $0.setCarrying(on) }) { nearby.flush() }
                })).accessibilityIdentifier("carrier.permit")
                if let waiting = exchange.relay?.waiting, waiting > 0 {
                    LabeledContent(app.text("Sealed messages on this iPhone", table: "Sharing"), value: waiting, format: .number.locale(app.locale)).accessibilityIdentifier("carrier.waiting")
                }
            } footer: {
                Text(app.text("You cannot read these messages. This iPhone gives them only to iPhones that you trust, and only while you use Connect nearby. It deletes them after 3 days, when you next open the plan, or when you turn this off.", table: "Sharing"))
            }
        }
    }
}
