import SwiftUI
import UserNotifications

extension Tool {
    static let shelter = Tool(
        id: "shelter",
        symbol: "timer",
        title: { $0.text("Shelter timer", table: "Shelter") },
        detail: { $0.text("After a nuclear explosion", table: "Shelter") },
        isAvailable: { ShelterReview.isVisible },
        screen: { AnyView(ShelterView()) }
    )
}

/// Records the time while the app is in use. Thus a restart adds as little as possible from the iPhone clock.
struct ShelterUpkeep: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @AppStorage(ShelterTimer.key) private var stored: Data?

    func body(content: Content) -> some View {
        content
            .onChange(of: phase, initial: true) { if phase != .inactive { update() } }
            .onChange(of: app) { update() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemClockDidChange).receive(on: RunLoop.main)) { _ in update() }
    }

    private func update() {
        guard let timer = ShelterTimer(stored: stored)?.advanced() else { return }
        stored = timer.data
        guard timer.notifies else { return }
        Task { try? await ShelterReminders.refresh(timer, app: app) }
    }
}

struct ShelterView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @AppStorage(ShelterTimer.key) private var stored: Data?
    @State private var entering = false
    @State private var entry = Date.now
    @State private var isFuture = false
    @State private var stopping = false
    @State private var asking = false
    @State private var remindersFailed = false
    @State private var refreshing: Task<Void, Never>?

    private var timer: ShelterTimer? { ShelterTimer(stored: stored) }

    var body: some View {
        Form {
            Section {
                Label(app.text("Follow local authorities and official broadcasts over this app.", table: "Shelter"),
                      systemImage: "megaphone.fill")
                    .font(.headline)
            }
            if let timer { running(timer) } else { start }
            instructions
            if let timer, timer.advanced().period.end != nil { reminders(timer) }
            sources
        }
        .navigationTitle(app.text("Shelter timer", table: "Shelter"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onChange(of: phase) {
            // The user can allow notifications in Settings and return.
            guard phase == .active, remindersFailed else { return }
            Task { if await !InventoryReminders.accessDenied() { remindersFailed = false } }
        }
    }

    private var start: some View {
        Section {
            Button(app.text("Start the timer now", table: "Shelter"), systemImage: "play.fill") { begin(at: .now) }
                .font(.headline)
                .frame(minHeight: 44)
                .accessibilityIdentifier("shelter.start")
            timeEntry
        } footer: {
            Text(app.text("Follow the steps below first. Start the timer when you are in shelter. It works without a network and after a restart.", table: "Shelter"))
        }
    }

    @ViewBuilder private var timeEntry: some View {
        if entering {
            DatePicker(app.text("Explosion time", table: "Shelter"), selection: $entry, in: ...Date.now)
                .accessibilityIdentifier("shelter.time")
                .onChange(of: entry) { isFuture = false }
            if isFuture {
                Label(app.text("The explosion time cannot be in the future.", table: "Shelter"), systemImage: "exclamationmark.triangle")
            }
            Button(app.text("Use this time", table: "Shelter")) { begin(at: entry) }
                .frame(minHeight: 44)
                .accessibilityIdentifier("shelter.use")
            Button(app.text("Cancel")) { entering = false }
                .frame(minHeight: 44)
        } else {
            Button(app.text("Enter the explosion time", table: "Shelter")) {
                entry = timer?.advanced().explosion ?? .now
                isFuture = false
                entering = true
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("shelter.enter")
        }
    }

    private func running(_ timer: ShelterTimer) -> some View {
        Section {
            TimelineView(.everyMinute) { _ in
                let current = timer.advanced()
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.text("Time since the explosion", table: "Shelter")).foregroundStyle(.secondary)
                        Text(ShelterView.duration(current.elapsed, app)).font(.largeTitle.bold())
                            .accessibilityIdentifier("shelter.elapsed")
                    }
                    .accessibilityElement(children: .combine)
                    LabeledContent(app.text("Explosion time", table: "Shelter"), value: app.timestamp(current.explosion))
                    if current.usedClock {
                        Label(app.text("The timer used the iPhone clock. Check the explosion time.", table: "Shelter"),
                              systemImage: "clock.badge.exclamationmark")
                    }
                    Text(current.period.title(app)).font(.title2.bold())
                    ShelterText(guide: .period(current.period))
                    Label(app.text("The end of a period does not mean that it is safe to go outside. Check official instructions.", table: "Shelter"),
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 4)
            }
            timeEntry
            Button(app.text("Stop the timer", table: "Shelter"), role: .destructive) { stopping = true }
                .frame(minHeight: 44)
                .accessibilityIdentifier("shelter.stop")
                .confirmationDialog(app.text("Stop the timer", table: "Shelter"), isPresented: $stopping, titleVisibility: .visible) {
                    Button(app.text("Stop the timer", table: "Shelter"), role: .destructive) { save(nil) }
                        .accessibilityIdentifier("shelter.stop.confirm")
                    Button(app.text("Cancel"), role: .cancel) {}
                } message: {
                    Text(app.text("The explosion time will be deleted.", table: "Shelter"))
                }
        } footer: {
            Text(app.text("This app does not measure radiation or predict fallout.", table: "Shelter"))
        }
    }

    private var instructions: some View {
        Section(app.text("What to do", table: "Shelter")) {
            if app.guides.language != app.language {
                LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
            }
            ForEach(ShelterGuide.steps.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: "\(index + 1)").font(.headline).foregroundStyle(.secondary)
                    ShelterText(guide: ShelterGuide.steps[index])
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func reminders(_ timer: ShelterTimer) -> some View {
        Section {
            Toggle(app.text("Remind me to check official instructions", table: "Shelter"),
                   isOn: Binding(get: { timer.notifies }, set: setReminders))
                .disabled(asking)
                .accessibilityIdentifier("shelter.reminders")
            if remindersFailed {
                Text(app.text("Reminders are not available. The timer and the instructions still work. Open this screen to see the current period. You can allow notifications for Luchina in iPhone Settings.", table: "Shelter"))
            }
        } footer: {
            Text(app.text("The reminders come 24 and 48 hours after the explosion. They show no private data and do not mean that it is safe to go outside.", table: "Shelter"))
        }
    }

    private var sources: some View {
        Section {
            ForEach(ShelterSource.allCases, id: \.self) { source in
                if let url = source.url {
                    Link([source.name, app.regionName(source.country), source.date].compactMap(\.self).joined(separator: " · "), destination: url)
                        .frame(minHeight: 44)
                }
            }
        } header: {
            Text(app.text("Sources (online)", table: "Shelter"))
        } footer: {
            if let checked = ShelterReview.bundled?.checked {
                Text(app.text("Checked on \(checked). Not reviewed by a medical professional.", table: "Shelter"))
            }
        }
    }

    static func duration(_ elapsed: TimeInterval, _ app: AppLocale) -> String {
        // Complete minutes only, so the text never shows more time than has passed.
        Duration.seconds((elapsed / 60).rounded(.down) * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .wide).locale(app.currentLocale))
    }

    private func begin(at explosion: Date) {
        guard var value = ShelterTimer(explosion: explosion) else {
            isFuture = true
            AccessibilityNotification.Announcement(app.text("The explosion time cannot be in the future.", table: "Shelter")).post()
            return
        }
        value.notifies = timer?.notifies ?? false
        entering = false
        save(value)
    }

    private func save(_ value: ShelterTimer?) {
        stored = value?.data
        // Wait for the previous change. Otherwise a stopped timer could still add its reminder.
        let previous = refreshing
        previous?.cancel()
        refreshing = Task {
            await previous?.value
            do {
                if value?.notifies == true, await InventoryReminders.accessDenied() { throw CocoaError(.userCancelled) }
                try await ShelterReminders.refresh(value, app: app)
                if value?.notifies == true { remindersFailed = false }
            } catch is CancellationError {
                return
            } catch {
                if !Task.isCancelled { remindersFailed = true }
            }
        }
    }

    private func setReminders(_ on: Bool) {
        remindersFailed = false
        guard on else { update(notifies: false); return }
        asking = true
        Task {
            defer { asking = false }
            let allowed = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            if allowed == true { update(notifies: true) } else { remindersFailed = true }
        }
    }

    private func update(notifies: Bool) {
        // The timer can stop while the system asks for permission.
        guard var value = timer?.advanced() else { return }
        value.notifies = notifies
        save(value)
    }
}

private struct ShelterText: View {
    @Environment(\.appLocale) private var app
    let guide: ShelterGuide

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(guide.text(app)).fixedSize(horizontal: false, vertical: true)
            Text(guide.sources.map(\.name).formatted(.list(type: .and, width: .narrow).locale(app.currentLocale)))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}
