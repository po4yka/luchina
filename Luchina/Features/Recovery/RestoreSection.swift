import SwiftUI

extension Session {
    /// Replaces the plan and its documents in one transaction. A failure keeps the current plan.
    func restore(_ content: PlanBackup.Content) -> Bool {
        update(files: content.files) { plan in
            plan = content.code.map { content.plan.recovered(over: plan, code: $0, created: content.created) } ?? content.plan.restored(over: plan)
        }
    }
}

/// What a checked file contains, and the choice to replace the plan with it.
struct RestoreSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let content: PlanBackup.Content
    /// True after the replacement.
    let close: (Bool) -> Void
    @State private var confirming = false
    @State private var failed = false

    var body: some View {
        let plan = content.plan
        Section {
            LabeledContent(app.text("State of the plan on", table: "Recovery"),
                           value: content.created.map { app.timestamp($0) } ?? app.text("Not set"))
            Text(app.text("People — \(plan.people) · Pets — \(plan.pets.count)"))
            LabeledContent(app.text("Medicine cabinet"), value: String(plan.medicines.count))
            LabeledContent(app.text("Inventory"), value: String(plan.inventory.batches.count))
            LabeledContent(app.text("Documents", table: "Documents"), value: String(plan.documents?.count ?? 0))
            LabeledContent(app.text("Rooms and belongings", table: "Belongings"), value: String((plan.belongings?.rooms.count ?? 0) + (plan.belongings?.things.count ?? 0)))
            if session.household?.belongings?.isEmpty == false {
                Label(app.text("The record of belongings on this iPhone and its photos are deleted too.", table: "Belongings"), systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("restore.belongings")
            }
            if session.household?.privateBook != nil {
                Text(app.text("Communication tools", table: "Communication")).bold()
                Text(app.text("Only on this iPhone. These tools are excluded from backups and family copies. Restoring a plan clears their data.", table: "Communication"))
            }
            Button(app.text("Replace plan"), role: .destructive) { confirming = true }.accessibilityIdentifier("restore.replace")
                .confirmationDialog(app.text("Replace plan"), isPresented: $confirming, titleVisibility: .visible) {
                    Button(app.text("Replace plan"), role: .destructive) {
                        if session.restore(content) { close(true) } else { failed = true }
                    }.accessibilityIdentifier("restore.confirm")
                } message: {
                    Text(app.text("The plan on this iPhone and its documents are deleted. Changes after the date above are not in the file.", table: "Recovery"))
                }
            Button(app.text("Cancel")) { close(false) }
        }
        .alert(app.text("Backup or restore failed. The plan is unchanged."), isPresented: $failed) {
            Button(app.text("OK")) { session.error = nil }
        }
    }
}
