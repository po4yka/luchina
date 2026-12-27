import SwiftUI

enum TourStep: CaseIterable {
    case urgent, modes, tools, places, plan, readiness

    @MainActor static var available: [Self] {
        allCases.filter { step in
            switch step {
            case .tools: Tool.all.contains { $0.isAvailable() }
            // Without a saved map and without downloads, this build has no places to show.
            case .places: PackageStore.shared.trust.canDownload || !PackageStore.shared.savedMaps.isEmpty
            case .urgent, .modes, .plan, .readiness: true
            }
        }
    }

    var symbol: String {
        switch self {
        case .urgent: "cross.case.fill"
        case .modes: "sun.max.fill"
        case .tools: "wrench.and.screwdriver.fill"
        case .places: "map.fill"
        case .plan: "lock.shield.fill"
        case .readiness: "checklist"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .urgent: app.text("Urgent is always open", table: "Experience")
        case .modes: app.text("You select the mode", table: "Experience")
        case .tools: app.text("Tools without internet", table: "Experience")
        case .places: app.text("Saved maps", table: "Experience")
        case .plan: app.text("The family plan is locked", table: "Experience")
        case .readiness: app.text("Check your readiness", table: "Experience")
        }
    }

    func text(_ app: AppLocale) -> String {
        switch self {
        case .urgent: app.text("Urgent is at the top of the screens. It opens the guides and the emergency numbers of your region, also with a locked plan.", table: "Experience")
        case .modes: app.text("Now shows what is important in the selected mode. The app never changes the mode. You can decline each suggestion.", table: "Experience")
        case .tools: app.text("Quick access on Now opens the tools that this iPhone supports.", table: "Experience")
        case .places: app.text("A saved map shows water and hospitals. It cannot confirm that a place is open.", table: "Experience")
        case .plan: app.text("People, supplies and meeting points stay encrypted on this iPhone. The app asks for Face ID, Touch ID or the passcode to open them.", table: "Experience")
        case .readiness: app.text("The readiness check on Now shows what is old, missing or unknown.", table: "Experience")
        }
    }
}

struct TourView: View {
    @Environment(\.appLocale) private var app
    @AccessibilityFocusState private var focused: Bool
    @State private var index = 0
    /// The parameter is true if the user selects the optional setup.
    let close: (Bool) -> Void
    @State private var position = ScrollPosition(edge: .top)
    /// Settings cannot open the setup, because it must show no part of the plan.
    var offersSetup = true

    var body: some View {
        let steps = TourStep.available
        let step = steps[min(index, steps.count - 1)]
        let isLast = index >= steps.count - 1
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: step.symbol).font(.largeTitle).imageScale(.large).foregroundStyle(.tint).accessibilityHidden(true)
                Text(step.title(app)).font(.title2.bold()).accessibilityAddTraits(.isHeader).accessibilityFocused($focused).accessibilityIdentifier("tour.title")
                Text(step.text(app)).foregroundStyle(.secondary)
                Text(app.text("Step \(index + 1) of \(steps.count)")).font(.footnote).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .scrollPosition($position)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if isLast {
                    if offersSetup {
                        Button { close(true) } label: { wide(app.text("Get ready", table: "Experience")) }
                            .buttonStyle(.borderedProminent).accessibilityIdentifier("tour.setup")
                    }
                    Button { close(false) } label: { wide(app.text("Done")) }.buttonStyle(.bordered).accessibilityIdentifier("tour.done")
                } else {
                    Button { move(1) } label: { wide(app.text("Next")) }.buttonStyle(.borderedProminent).accessibilityIdentifier("tour.next")
                }
                if index > 0 { Button { move(-1) } label: { wide(app.text("Back")) }.buttonStyle(.borderless).accessibilityIdentifier("tour.back") }
            }
            .controlSize(.large).padding().background(.bar)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isLast {
                ToolbarItem(placement: .cancellationAction) { Button(app.text("Skip", table: "Experience")) { close(false) }.accessibilityIdentifier("tour.skip") }
            }
            ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
        }
    }

    private func wide(_ title: String) -> some View { Text(title).frame(maxWidth: .infinity, minHeight: 28) }

    private func move(_ value: Int) {
        index += value
        // A long step can be scrolled. The next step must start with its title.
        position.scrollTo(edge: .top)
        focused = true
    }
}
