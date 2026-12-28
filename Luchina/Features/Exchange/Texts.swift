import SwiftUI

extension ExchangeError {
    func text(_ app: AppLocale) -> String {
        switch self {
        case .damaged: app.text("The data is damaged or comes from another version of the app. The plan did not change.", table: "Exchange")
        case .notForThisDevice: app.text("This code is for another iPhone.", table: "Exchange")
        case .unknownDevice: app.text("This iPhone does not trust the sender.", table: "Exchange")
        case .removedDevice: app.text("You removed this iPhone. The app does not accept its data.", table: "Exchange")
        case .wrongSignature: app.text("The signature is wrong. The app did not accept the data.", table: "Exchange")
        case .expired: app.text("This invitation is no longer valid. Start again.", table: "Exchange")
        case .ownCode: app.text("This code is from this iPhone.", table: "Exchange")
        case .changedKeys: app.text("The keys of this iPhone changed. Do not trust it until you check it with its owner.", table: "Exchange")
        case .tooMuch: app.text("The text is too long or too many items wait for this iPhone.", table: "Exchange")
        case .notSaved: app.text("Changes were not saved. Check available storage and try again.")
        case .ownerMissing: app.text("First select in Family who uses this iPhone.", table: "Exchange")
        case .planReplaced: app.text("A newer plan replaced this one. Open the new one.", table: "Exchange")
        case .planWithoutMe: app.text("You are not in the other plan. Ask for a new invitation.", table: "Exchange")
        }
    }
}

extension Error {
    func exchangeText(_ app: AppLocale) -> String { ((self as? ExchangeError) ?? .damaged).text(app) }
}

extension Delivery {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .saved: app.text("Saved, not sent", table: "Exchange")
        case .sent: app.text("Sent, no receipt", table: "Exchange")
        case .received: app.text("Received", table: "Exchange")
        case .failed: app.text("Failed to send", table: "Exchange")
        }
    }

    var symbol: String {
        switch self {
        case .saved: "tray"
        case .sent: "paperplane"
        case .received: "checkmark.circle.fill"
        case .failed: "exclamationmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .saved, .sent: .secondary
        case .received: .green
        case .failed: .orange
        }
    }
}

struct DeliveryLabel: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let item: Outgoing
    var prefix = ""

    /// A carrier that confirmed the message. A failed direct search is then not the last known state.
    private var carrier: (item: GivenEnvelope, person: String)? {
        guard item.state == .saved || item.state == .failed, let exchange = session.household?.exchange, let given = exchange.envelope(with: item.id),
              given.accepted != nil, given.expires > .now else { return nil }
        return (given, exchange.peer(given.carrier)?.person ?? "")
    }

    var body: some View {
        if let carrier { CarrierLabel(item: carrier.item, person: carrier.person) } else { label }
    }

    private var label: some View {
        Label {
            Text((prefix.isEmpty ? "" : prefix + " — ") + item.state.title(app) + " · " + app.timestamp(item.changed))
        } icon: {
            Image(systemName: item.state.symbol).foregroundStyle(item.state.color)
        }
        .font(.subheadline).foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("delivery.\(item.state)")
    }
}

/// Shows an error of the exchange.
struct ExchangeAlert: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var problem: String?

    func body(content: Content) -> some View {
        content.alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button(app.text("OK")) { session.error = nil }
        }
    }
}

extension View {
    func exchangeAlert(_ problem: Binding<String?>) -> some View { modifier(ExchangeAlert(problem: problem)) }
}
