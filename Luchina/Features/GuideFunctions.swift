import SwiftUI

enum GuideFunction: String, CaseIterable {
    case exchange, sharing, contactTimes, communication, satellite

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
        self == .sharing ? app.text("Give books and bulletins to other iPhones without internet", table: "Sharing") : app.text("Open in Luchina", table: "Experience")
    }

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
