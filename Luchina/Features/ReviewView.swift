import SwiftUI
import UserNotifications

enum InventoryReminders {
    static let preference = "inventoryReminders"
    static let reviewID = "inventory.review"
    static let expiryID = "inventory.expiry"

    static func nextExpiry(_ plan: Household, after now: Date, zone: TimeZone = .current) -> Date? {
        let dates = plan.inventory.batches.filter { $0.amount > 0 }.compactMap(\.expires) +
            plan.stocks.values.compactMap(\.expires)
        return dates.compactMap { day -> Date? in
            guard let date = day.date(in: zone), date > now, let early = day.warningDate(in: zone) else { return nil }
            return early > now ? early : date
        }.min()
    }

    @concurrent static func accessDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    @concurrent static func refresh(_ plan: Household, app: AppLocale, enabled: Bool) async throws {
        let center = UNUserNotificationCenter.current()
        guard enabled else {
            center.removePendingNotificationRequests(withIdentifiers: [reviewID, expiryID])
            return
        }
        let pending = await center.pendingNotificationRequests()
        try Task.checkCancellation()
        let content = UNMutableNotificationContent()
        content.body = app.text("Time to review your plan.")
        let review = UNTimeIntervalNotificationTrigger(timeInterval: Double(plan.inventory.reviewDays) * 86400, repeats: true)
        let existing = pending.first { $0.identifier == reviewID }
        // Opening the app or recording a status must not postpone periodic reviews.
        if (existing?.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval != review.timeInterval ||
            existing?.content.body != content.body
        {
            try await center.add(UNNotificationRequest(identifier: reviewID, content: content, trigger: review))
        }
        try Task.checkCancellation()
        if let expiry = nextExpiry(plan, after: .now) {
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour], from: expiry)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try await center.add(UNNotificationRequest(identifier: expiryID, content: content, trigger: trigger))
        } else {
            center.removePendingNotificationRequests(withIdentifiers: [expiryID])
        }
    }
}

struct ReviewView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @AppStorage(InventoryReminders.preference) private var enabled = false
    @State private var denied = false
    @State private var days = 30
    @State private var asking = false

    var body: some View {
        if let plan = session.household {
            let inventory = plan.inventory
            TimelineView(.everyMinute) { tick in
                Form {
                    Section {
                        Stepper(app.days(days), value: $days, in: 1 ... 365)
                        if days != inventory.reviewDays {
                            Button(app.text("Save")) {
                                _ = session.update { $0.inventory.reviewDays = days }
                            }
                        }
                        Toggle(app.text("Local reminders"), isOn: Binding(get: { enabled }, set: toggle))
                            .disabled(asking)
                        if denied || session.reminderFailed {
                            Text(app.text("Check notification access in Settings."))
                        }
                        if let error = session.error { Text(app.text(error)) }
                    } header: {
                        Text(app.text("Review interval"))
                    } footer: {
                        Text(app.text("Reminders show no item names or quantities."))
                    }
                    Section(app.text("Needs attention")) {
                        let rows = inventory.batches.filter { $0.attention(at: tick.date, interval: inventory.reviewDays, app: app) != nil }
                        ForEach(rows) { batch in
                            NavigationLink { BatchDetail(id: batch.id) } label: {
                                BatchLabel(batch: batch, interval: inventory.reviewDays)
                            }
                        }
                        let due = plan.reviewCategories(at: tick.date)
                        ForEach(due) { kind in
                            Label(kind.title(app), systemImage: kind.icon)
                        }
                        if rows.isEmpty, due.isEmpty { Text(app.text("No items")) }
                    }
                }
            }.navigationTitle(app.text("Review and reminders"))
                .onAppear { days = inventory.reviewDays }
                .task {
                    if enabled {
                        denied = await InventoryReminders.accessDenied()
                    }
                }
        }
    }

    private func toggle(_ value: Bool) {
        denied = false
        guard value else { enabled = false; return }
        asking = true
        Task {
            defer { asking = false }
            let allowed = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            guard session.household != nil else { return }
            enabled = allowed == true
            denied = !enabled
        }
    }
}
