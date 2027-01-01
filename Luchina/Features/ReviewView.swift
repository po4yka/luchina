import SwiftUI
import UserNotifications

enum InventoryReminders {
    static let preference = "inventoryReminders"
    static let reviewID = "inventory.review"
    static let expiryID = "inventory.expiry"
    static let refillID = "inventory.refill"
    static let storageID = "inventory.storage"

    static func endOutage() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [storageID])
    }

    private static func reviewContent(_ app: AppLocale) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.body = app.text("Time to review your plan.")
        return content
    }

    static func medicineRequests(_ plan: Household, outage: Bool, app: AppLocale) -> [UNNotificationRequest] {
        let content = reviewContent(app)
        var requests: [UNNotificationRequest] = []
        if plan.medicines.contains(where: \.needsRefill) {
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 9, minute: 0), repeats: true)
            requests.append(UNNotificationRequest(identifier: refillID, content: content, trigger: trigger))
        }
        if outage && plan.medicines.contains(where: \.hasStock) {
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)
            requests.append(UNNotificationRequest(identifier: storageID, content: content, trigger: trigger))
        }
        return requests
    }

    static func nextExpiry(_ plan: Household, after now: Date, zone: TimeZone = .current, lists: [Checklist] = ChecklistCatalog.bundled.lists) -> Date? {
        let dates = plan.inventory.batches.filter { $0.amount > 0 }.compactMap(\.expires) +
            plan.stocks.values.compactMap(\.expires) +
            plan.medicines.filter(\.hasStock).compactMap(\.expires)
        let expiries = dates.compactMap { day -> Date? in
            guard let date = day.date(in: zone), date > now, let early = day.warningDate(in: zone) else { return nil }
            return early > now ? early : date
        }
        let renewals = (plan.documents ?? []).flatMap { [$0.reminder(in: zone), $0.renewal?.date(in: zone)].compactMap(\.self) }.filter { $0 > now }
        let checks = (lists + plan.ownLists).filter { !$0.isPublic }.compactMap { plan.nextCheck($0.id, in: zone) }.filter { $0 > now }
        return (expiries + renewals + checks).min()
    }

    @concurrent static func accessDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    @concurrent static func refresh(_ plan: Household, app: AppLocale, enabled: Bool, outage: Bool, lists: [Checklist]) async throws {
        let center = UNUserNotificationCenter.current()
        guard enabled else {
            center.removePendingNotificationRequests(withIdentifiers: [reviewID, expiryID, refillID, storageID])
            return
        }
        let pending = await center.pendingNotificationRequests()
        try Task.checkCancellation()
        let content = reviewContent(app)
        let requests = medicineRequests(plan, outage: outage, app: app)
        for id in [refillID, storageID] {
            try Task.checkCancellation()
            guard let request = requests.first(where: { $0.identifier == id }) else {
                center.removePendingNotificationRequests(withIdentifiers: [id])
                continue
            }
            if pending.contains(where: { $0.identifier == id && $0.content.body == content.body }) { continue }
            try await center.add(request)
        }
        try Task.checkCancellation()
        let review = UNTimeIntervalNotificationTrigger(timeInterval: Double(plan.inventory.reviewDays) * 86400, repeats: true)
        let existing = pending.first { $0.identifier == reviewID }
        // Opening the app or recording a status must not postpone periodic reviews.
        if (existing?.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval != review.timeInterval ||
            existing?.content.body != content.body
        {
            try await center.add(UNNotificationRequest(identifier: reviewID, content: content, trigger: review))
        }
        try Task.checkCancellation()
        if let expiry = nextExpiry(plan, after: .now, lists: lists) {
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
                        Text(app.text("Low stock triggers a daily reminder at 09:00. Power outage mode adds a storage check after one hour."))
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
                        let medicines = plan.medicines.filter { !$0.warnings(at: tick.date, app: app).isEmpty }
                        ForEach(medicines) { item in MedicineLink(item: item, date: tick.date) }
                        let documents = (plan.documents ?? []).filter { $0.needsRenewal(at: tick.date) }
                        ForEach(documents) { item in
                            NavigationLink { DocumentView(id: item.id) } label: { DocumentLabel(document: item, plan: plan, date: tick.date) }
                        }
                        let checks = plan.dueChecks(ChecklistCatalog.current(), at: tick.date)
                        ForEach(checks) { ChecklistLink(id: $0.id, identifier: "review.checklist.\($0.id)") }
                        if rows.isEmpty, due.isEmpty, medicines.isEmpty, documents.isEmpty, checks.isEmpty { Text(app.text("No items")) }
                    }
                }
            }.navigationTitle(app.text("Review and reminders"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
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
