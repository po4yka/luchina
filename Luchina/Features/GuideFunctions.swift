import SwiftUI

/// A function of the app that does the action of a guide step.
enum GuideFunction: String, CaseIterable {
    case exchange, sharing, contactTimes, communication, satellite

    /// The zero-based steps that describe the function. `GuideFunctionTests` compares them with the bundled guides.
    static let steps: [String: [Int: [GuideFunction]]] = [
        "trusted-iphones": [1: [.exchange], 2: [.exchange], 3: [.exchange], 4: [.exchange], 5: [.exchange], 6: [.exchange], 7: [.exchange]],
        "nearby-messengers": [3: [.exchange]],
        "offline-communication": [4: [.exchange]],
        "offline-file-transfer": [0: [.exchange]],
        "local-network": [2: [.sharing]],
        "backup-communication": [5: [.contactTimes, .communication]],
        "communication-schedule": [0: [.contactTimes], 1: [.communication]],
        "communication-log": [1: [.communication]],
        "short-message": [1: [.communication]],
        "satellite-communication": [4: [.satellite]],
    ]

    func title(_ app: AppLocale) -> String {
        switch self {
        case .exchange: app.text("Trusted iPhones", table: "Exchange")
        case .sharing: app.text("Share nearby", table: "Sharing")
        case .contactTimes: app.text("Contact times", table: "Family")
        case .communication: app.text("Communication tools", table: "Communication")
        case .satellite: app.text("Satellite connection", table: "Satellite")
        }
    }

    var symbol: String {
        switch self {
        case .exchange: "iphone.badge.checkmark"
        case .sharing: "antenna.radiowaves.left.and.right"
        case .contactTimes: "clock"
        case .communication: "bubble.left.and.bubble.right"
        case .satellite: "globe"
        }
    }

    func detail(_ app: AppLocale) -> String {
        // This function sends only books and bulletins, not the files of the step.
        self == .sharing ? app.text("Give books and bulletins to other iPhones without internet", table: "Sharing") : app.text("Open in Luchina", table: "Experience")
    }

    /// The Family tab shows these functions, because it locks and covers private screens. Knowledge does not.
    var isPrivate: Bool {
        switch self {
        case .exchange, .contactTimes, .communication: true
        case .sharing, .satellite: false
        }
    }

    @MainActor @ViewBuilder func screen(_ app: AppLocale) -> some View {
        switch self {
        case .exchange: PlanGate { _ in ExchangeView() }
        case .sharing: SharingView()
        case .contactTimes: PlanGate { _ in ContactPlanView() }
        case .communication: PlanGate { _ in CommunicationView() }
        case .satellite: SatelliteView()
        }
    }
}

extension EnvironmentValues {
    /// Opens a private function in the Family tab. Without a value, such as in Urgent or above another screen, a guide has no links to functions.
    @Entry var openFunction: ((GuideFunction) -> Void)?
}

struct GuideFunctionLinks: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openFunction) private var open
    let guide: String
    let step: Int

    var body: some View {
        if let open {
            ForEach(GuideFunction.steps[guide]?[step] ?? [], id: \.self) { function in
                Group {
                    if function.isPrivate {
                        // The tint makes the detail text too light.
                        Button { open(function) } label: { label(function) }.tint(.primary)
                    } else {
                        NavigationLink { function.screen(app) } label: { label(function) }
                    }
                }
                .accessibilityIdentifier("guide.function.\(function.rawValue)")
            }
        }
    }

    private func label(_ function: GuideFunction) -> some View {
        DetailLabel(title: function.title(app), detail: function.detail(app), symbol: function.symbol)
    }
}
