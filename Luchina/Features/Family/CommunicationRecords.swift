import SwiftUI

struct AlertLog: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var draft: AlertEntry?

    var body: some View {
        List {
            Section {
                Button(app.text("Add entry", table: "Communication"), systemImage: "plus") {
                    draft = AlertEntry()
                }.accessibilityIdentifier("alert.add")
            } footer: {
                Text(app.text("Manual notes only. Check current warnings with the issuing authority.", table: "Communication"))
            }
            ForEach((session.household?.communication.alerts ?? []).sorted { $0.date > $1.date }) { alert in
                Section {
                    Button { draft = alert } label: {
                        DetailLabel(title: alert.area, detail: alert.source + " · " + app.timestamp(alert.date), symbol: "pencil")
                    }.accessibilityIdentifier("alert.entry")
                    Text(alert.body)
                    if let date = alert.cancelled {
                        DetailLabel(title: app.text("Cancellation", table: "Communication"),
                                    detail: app.timestamp(date) + " · " + alert.cancellationSource, symbol: "bell.slash")
                    }
                }
            }
        }
        .navigationTitle(app.text("Alert log", table: "Communication"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(item: $draft) { AlertEditor(draft: $0).environment(\.locale, app.locale) }
    }
}

private struct AlertEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: AlertEntry

    var body: some View {
        let exists = session.household?.communication.alerts.contains { $0.id == draft.id } == true
        Editor(title: app.text("Alert log", table: "Communication"), draft: draft, valid: draft.valid,
               remove: exists ? { session.changeBook { $0.alerts.removeAll { $0.id == draft.id } } } : nil, save: {
            session.changeBook { book in
                if let index = book.alerts.firstIndex(where: { $0.id == draft.id }) { book.alerts[index] = draft }
                else { book.alerts.insert(draft, at: 0) }
            }
        }) {
            Section {
                EntryField(title: app.text("Source", table: "Family"), prompt: "…", text: $draft.source, fieldID: "alert.source")
                DatePicker(app.text("Time", table: "Family"), selection: $draft.date, in: ...Date.now)
                EntryField(title: app.text("Area", table: "Communication"), prompt: "…", text: $draft.area, fieldID: "alert.area")
                EntryField(title: app.text("Message", table: "Family"), prompt: "…", text: $draft.body, fieldID: "alert.body")
            }
            Section {
                Toggle(app.text("Cancellation", table: "Communication"), isOn: Binding(
                    get: { draft.cancelled != nil },
                    set: { on in
                        draft.cancelled = on ? .now : nil
                        if !on { draft.cancellationSource = "" }
                    }
                )).accessibilityIdentifier("alert.cancelled")
                if let cancelled = Binding($draft.cancelled) {
                    DatePicker(app.text("Time", table: "Family"), selection: cancelled, in: ...Date.now)
                    EntryField(title: app.text("Source", table: "Family"), prompt: "…", text: $draft.cancellationSource, fieldID: "alert.cancelSource")
                }
            }
        }
    }
}

struct RadioSchedule: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var draft: RadioSlot?

    var body: some View {
        List {
            Section {
                Button(app.text("Add contact time", table: "Family"), systemImage: "plus") {
                    draft = RadioSlot(window: ContactWindow(zone: app.homeTimeZone ?? TimeZone.current.identifier))
                }.accessibilityIdentifier("radio.add")
            } footer: {
                Text(app.text("Use only permitted channels. This schedule does not set alarms or transmit.", table: "Communication"))
            }
            TimelineView(.everyMinute) { tick in
                let slots = session.household?.communication.upcoming(at: tick.date) ?? []
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(slots) { slot in
                        Button { draft = slot } label: {
                            DetailLabel(title: title(slot, at: tick.date), detail: slot.details(app),
                                        symbol: "antenna.radiowaves.left.and.right")
                        }.buttonStyle(.plain).accessibilityIdentifier("radio.slot")
                    }
                }
            }
        }
        .navigationTitle(app.text("Radio schedule", table: "Communication"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(item: $draft) { RadioEditor(slot: $0) }
    }

    private func title(_ slot: RadioSlot, at now: Date) -> String {
        guard let time = slot.window.next(at: now) else { return app.text("Unknown time zone", table: "Family") }
        let label = time.start <= now ? app.text("Contact time is now", table: "Family") : app.text("Next contact", table: "Family")
        return label + " · " + app.time(time.start, in: .current) + " – " + app.time(time.end, in: .current)
    }
}

extension RadioSlot {
    func details(_ app: AppLocale) -> String {
        [window.name, app.weekdays(window), app.clock(window) + " " + window.zone,
         app.text("Duration — \(window.minutes) min", table: "Family"),
         app.text("Channel", table: "Communication") + " — " + window.method,
         app.text("Backup channel or method", table: "Communication") + " — " + backup]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

private struct RadioEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var slot: RadioSlot

    var body: some View {
        let exists = session.household?.communication.sessions.contains { $0.id == slot.id } == true
        Editor(title: app.text("Radio schedule", table: "Communication"), draft: slot, valid: slot.valid && slot.window.timeZone != nil,
               remove: exists ? { session.changeBook { $0.sessions.removeAll { $0.id == slot.id } } } : nil, save: {
            session.changeBook { book in
                if let index = book.sessions.firstIndex(where: { $0.id == slot.id }) { book.sessions[index] = slot }
                else { book.sessions.append(slot) }
            }
        }) {
            Section {
                EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $slot.window.name)
                EntryField(title: app.text("Channel", table: "Communication"), prompt: "…", text: $slot.window.method, fieldID: "radio.channel")
                EntryField(title: app.text("Backup channel or method", table: "Communication"), prompt: "…", text: $slot.backup, fieldID: "radio.backup")
                ContactClock(draft: $slot.window)
            }
            ContactDays(draft: $slot.window)
        }
    }
}
