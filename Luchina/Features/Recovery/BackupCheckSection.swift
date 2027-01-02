import SwiftUI

extension Tool {
    static let backupCheck = Tool(
        id: "backupCheck",
        symbol: "externaldrive.badge.checkmark",
        title: { $0.text("Check a backup", table: "Recovery") },
        detail: { $0.text("Compare a file with your plan. Nothing is changed.", table: "Recovery") },
        terms: { $0.text("Backup and restore") + " " + $0.text("Recovery key") },
        screen: { AnyView(PlanGate { _ in RecoveryView() }) }
    )
}

struct BackupCheckSection: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let checked: CheckedBackup
    let isNewest: Bool
    let close: () -> Void

    var body: some View {
        Section {
            Label(app.text("The file and key are correct. Your plan was not changed.", table: "Recovery"), systemImage: "checkmark.seal")
                .accessibilityIdentifier("check.result")
            if !isNewest {
                Label(app.text("This file is not confirmed as the newest backup saved from this iPhone.", table: "Recovery"), systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("check.notNewest")
            }
            LabeledContent(app.text("State of the plan on", table: "Recovery"),
                           value: checked.created.map { app.timestamp($0) } ?? app.text("Not set"))
            LabeledContent(app.text("File format", table: "Recovery"), value: String(checked.fileFormat))
            LabeledContent(app.text("Plan format", table: "Recovery"), value: String(checked.planFormat))
        }
        Section {
            ForEach(plan.differences(from: checked.plan)) { item in
                let state: ReadinessLine.State = item.isSame ? .good : .attention
                DetailLabel(title: item.id.title(app), detail: item.detail(app), symbol: state.symbol, color: state.color)
                    .accessibilityIdentifier("check.\(item.id)")
            }
            Button(app.text("Close"), action: close).accessibilityIdentifier("check.close")
        } header: {
            Text(app.text("Comparison with the plan on this iPhone", table: "Recovery"))
        } footer: {
            Text(app.text("A backup never contains communication tools, trusted iPhones, recovery codes and kept copies, the medical card, recorded tracks, app settings or downloaded packages.", table: "Recovery") + " " +
                app.text("Spoken announcements, received files and other records that open without the plan are not in a backup either.", table: "Recovery"))
        }
    }
}

extension PlanDifference {
    func detail(_ app: AppLocale) -> String {
        let parts = [
            (onlyHere, app.text("Only on this iPhone", table: "Recovery")),
            (onlyInCopy, app.text("Only in the copy", table: "Recovery")),
            (older, app.text("Older in the copy", table: "Recovery")),
            (different, app.text("Different", table: "Recovery")),
            (same, app.text("Same", table: "Recovery")),
        ]
        return parts.filter { $0.0 > 0 }.map { id == .other ? $0.1 : "\($0.1) — \($0.0)" }.joined(separator: "\n")
    }
}

extension PlanDifference.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .members: app.text("Household members")
        case .pets: app.text("Pets", table: "Family")
        case .contacts: app.text("Trusted contacts", table: "Family")
        case .points: app.text("Meeting points")
        case .supplies: app.text("Supplies")
        case .medicines: app.text("Medicine cabinet")
        case .inventory: app.text("Inventory")
        case .purchases: app.text("Shopping list")
        case .documents: app.text("Documents", table: "Documents")
        case .belongings: app.text("Rooms and belongings", table: "Belongings")
        case .home: app.text("Home plan", table: "Home")
        case .checklists: app.text("Checklists", table: "Checklists")
        case .other: app.text("Other data of the plan", table: "Recovery")
        }
    }
}
