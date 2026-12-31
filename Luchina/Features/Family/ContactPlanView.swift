import SwiftUI

extension AppLocale {
    func time(_ date: Date, in zone: TimeZone) -> String {
        var style = Date.FormatStyle.dateTime.weekday().day().month().hour().minute().locale(locale)
        style.timeZone = zone
        return date.formatted(style)
    }

    func interval(_ time: DateInterval, in zone: TimeZone) -> String {
        self.time(time.start, in: zone) + " – " + clock(time.end, in: zone)
    }

    func clock(_ date: Date, in zone: TimeZone) -> String {
        var style = Date.FormatStyle.dateTime.hour().minute().locale(locale)
        style.timeZone = zone
        return date.formatted(style)
    }

    func clock(hour: Int, minute: Int) -> String {
        clock(Date(timeIntervalSinceReferenceDate: Double(hour * 3600 + minute * 60)), in: .gmt)
    }

    func clock(_ window: ContactWindow) -> String { clock(hour: window.hour, minute: window.minute) }

    func weekdays(_ window: ContactWindow) -> String {
        if window.weekdays.count == 7 { return text("Every day", table: "Family") }
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = currentLocale
        let names = calendar.shortWeekdaySymbols
        return (0 ..< 7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
            .filter(window.weekdays.contains).map { names[$0 - 1] }.joined(separator: ", ")
    }

    /// The same contact time in another zone, with each clock change of the next year.
    func localTimes(_ window: ContactWindow, in zone: TimeZone, from date: Date) -> [String] {
        window.localTimes(in: zone, from: date).enumerated().map { index, value in
            var time = clock(hour: value.hour, minute: value.minute)
            if value.dayOffset > 0 { time += " " + text("(next day)", table: "Family") }
            if value.dayOffset < 0 { time += " " + text("(previous day)", table: "Family") }
            guard index > 0 else { return time }
            var style = Date.FormatStyle.dateTime.day().month().year().locale(locale)
            style.timeZone = zone
            return text("From \(value.from.formatted(style)) — \(time)", table: "Family")
        }
    }
}

extension Household {
    /// Other zones of the members who expect this contact.
    func otherZones(for window: ContactWindow, selected: Set<UUID>? = nil) -> [TimeZone] {
        var zones: [TimeZone] = []
        for member in members where expects(member.id, in: window) && selected?.contains(member.id) != false {
            guard let zone = member.zone.flatMap(TimeZone.init(identifier:)), zone.identifier != window.zone,
                  !zones.contains(zone) else { continue }
            zones.append(zone)
        }
        return zones
    }
}

struct ContactPlanView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var window: ContactWindow?
    @State private var rule: MissedRule?
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            List {
                Section {
                    ForEach(plan.windows) { item in
                        Button { window = item } label: { WindowLabel(plan: plan, window: item) }
                            .buttonStyle(.plain).accessibilityIdentifier("window.row")
                            .swipeRemoval { failed = !session.update { $0.windows.removeAll { $0.id == item.id } } }
                    }
                    Button(app.text("Add contact time", table: "Family"), systemImage: "plus.circle.fill") {
                        window = ContactWindow(zone: app.homeTimeZone ?? TimeZone.current.identifier)
                    }.accessibilityIdentifier("window.add")
                } header: {
                    Text(app.text("Contact times", table: "Family"))
                } footer: {
                    Text(app.text("The clock time belongs to the agreed time zone. All members enter the same time and zone. Each iPhone then shows the same moment in local time.", table: "Family")
                        + "\n\n" + app.text("A report up to \(ContactWindow.earlyMinutes) min before a contact time also counts for it.", table: "Family"))
                }
                ContactAlarmSection()
                Section {
                    ForEach(plan.rules.sorted { $0.hours < $1.hours }) { item in
                        Button { rule = item } label: {
                            DetailLabel(title: app.text("Wait \(item.hours) h after the contact time.", table: "Family"),
                                        detail: item.action.trimmed.isEmpty ? app.text("Not set") : item.action, symbol: "bell.fill", color: .indigo)
                        }.buttonStyle(.plain)
                        .swipeRemoval { failed = !session.update { $0.rules.removeAll { $0.id == item.id } } }
                    }
                    Button(app.text("Add rule", table: "Family"), systemImage: "plus.circle.fill") { rule = MissedRule() }
                        .accessibilityIdentifier("rule.add")
                } header: {
                    Text(app.text("If there is no news"))
                } footer: {
                    Text(app.text("The app counts from the end of a contact time without a report. It does not contact anyone.", table: "Family"))
                }
                Section {
                    Stepper(app.text("A report is current for \(plan.freshHours) h", table: "Family"), value: Binding(
                        get: { plan.freshHours }, set: { hours in failed = !session.update { $0.freshHours = hours } }
                    ), in: 1 ... 168)
                } footer: {
                    Text(app.text("An older report does not show that a person is safe now.", table: "Family"))
                }
            }
            .navigationTitle(app.text("Contact times and rules", table: "Family"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $window) { WindowEditor(draft: $0, plan: plan) }
            .sheet(item: $rule) { RuleEditor(draft: $0) }
            .saveFailureAlert($failed)
        }
    }
}

private struct WindowLabel: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let window: ContactWindow

    var body: some View {
        TimelineView(.everyMinute) { tick in
            let group = window.group.flatMap { id in plan.groups.first { $0.id == id }?.name }
            let next = window.next(at: tick.date).map { app.text("Next — \(app.interval($0, in: .current))", table: "Family") }
            DetailLabel(title: [app.clock(window) + " " + window.zone, window.name].filter { !$0.trimmed.isEmpty }.joined(separator: " · "),
                        detail: [app.weekdays(window), group, window.method, next ?? app.text("Unknown time zone", table: "Family")]
                            .compactMap(\.self).filter { !$0.trimmed.isEmpty }.joined(separator: "\n"),
                        symbol: "clock.fill", color: .orange)
        }
    }
}

struct ContactClock: View {
    @Environment(\.appLocale) private var app
    @Binding var draft: ContactWindow

    /// The picker edits a clock time without a zone.
    private var time: Binding<Date> {
        Binding {
            Date(timeIntervalSinceReferenceDate: Double(draft.hour * 3600 + draft.minute * 60))
        } set: { date in
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            draft.hour = calendar.component(.hour, from: date)
            draft.minute = calendar.component(.minute, from: date)
        }
    }

    var body: some View {
        DatePicker(app.text("Time", table: "Family"), selection: time, displayedComponents: .hourAndMinute)
            .environment(\.timeZone, .gmt).environment(\.locale, app.locale)
        NavigationLink {
            ZonePicker(app: app, title: app.text("Agreed time zone", table: "Family"), selection: Binding(
                get: { draft.zone }, set: { if let zone = $0 { draft.zone = zone } }
            ))
        } label: {
            LabeledContent(app.text("Agreed time zone", table: "Family"), value: draft.zone)
        }.accessibilityIdentifier("window.zone")
        Stepper(app.text("Duration — \(draft.minutes) min", table: "Family"), value: $draft.minutes, in: 5 ... 1440, step: 5)
    }
}

struct ContactDays: View {
    @Environment(\.appLocale) private var app
    @Binding var draft: ContactWindow

    private var symbols: [String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = app.currentLocale
        return calendar.weekdaySymbols
    }

    var body: some View {
        Section(app.text("Days of the week", table: "Family")) {
            ForEach(1 ... 7, id: \.self) { day in
                Toggle(symbols[day - 1], isOn: Binding(
                    get: { draft.weekdays.contains(day) },
                    set: { on in
                        draft.weekdays.removeAll { $0 == day }
                        if on { draft.weekdays = (draft.weekdays + [day]).sorted() }
                    }
                ))
            }
        }
    }
}

private struct WindowEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: ContactWindow
    let plan: Household

    var body: some View {
        Editor(title: app.text("Contact time", table: "Family"), draft: draft, valid: draft.valid && draft.timeZone != nil,
               remove: plan.windows.contains { $0.id == draft.id } ? { session.update { $0.windows.removeAll { $0.id == draft.id } } } : nil,
               save: save) {
            Section {
                EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.name, fieldID: "window.name")
                ContactClock(draft: $draft)
                Picker(app.text("Group", table: "Family"), selection: $draft.group) {
                    Text(app.text("All members", table: "Family")).tag(UUID?.none)
                    ForEach(plan.groups) { Text($0.name).tag(UUID?.some($0.id)) }
                }.pickerStyle(.navigationLink)
                EntryField(title: app.text("Method", table: "Family"), prompt: app.text("For example, call first, then SMS", table: "Family"),
                           text: $draft.method, fieldID: "window.method")
            }
            ContactDays(draft: $draft)
            if draft.valid, let zone = draft.timeZone {
                Section {
                    let now = Date.now
                    if let next = draft.next(at: now) {
                        LabeledContent(app.text("On this iPhone", table: "Family"), value: app.interval(next, in: .current))
                        LabeledContent(draft.zone, value: app.interval(next, in: zone))
                    }
                    ForEach(plan.otherZones(for: draft), id: \.identifier) { zone in
                        LabeledContent(zone.identifier) {
                            Text(app.localTimes(draft, in: zone, from: now).joined(separator: "\n"))
                        }
                    }
                } header: {
                    Text(app.text("Next contact", table: "Family"))
                } footer: {
                    Text(app.text("The list shows clock changes for one year. A skipped time moves to the end of the clock change.", table: "Family"))
                }
            }
        }
    }

    private func save() -> Bool {
        session.update { plan in
            if let index = plan.windows.firstIndex(where: { $0.id == draft.id }) {
                if !draft.hasSameSchedule(as: plan.windows[index]) { draft.agreed = .now }
                plan.windows[index] = draft
            } else {
                draft.agreed = .now
                plan.windows.append(draft)
            }
        }
    }
}

private struct RuleEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: MissedRule

    var body: some View {
        Editor(title: app.text("If there is no news"), draft: draft, valid: !draft.action.trimmed.isEmpty,
               remove: session.household?.rules.contains { $0.id == draft.id } == true
                   ? { session.update { $0.rules.removeAll { $0.id == draft.id } } } : nil, save: {
            session.update { plan in
                if let index = plan.rules.firstIndex(where: { $0.id == draft.id }) { plan.rules[index] = draft }
                else { plan.rules.append(draft) }
            }
        }) {
            Stepper(app.text("Wait \(draft.hours) h"), value: $draft.hours, in: 1 ... 168)
            EntryField(title: app.text("What to do next"), prompt: app.text("Your plan"), text: $draft.action, fieldID: "rule.action")
        }
    }
}

struct ContactsView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var contact: TrustedContact?
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            List {
                Section {
                    ForEach(plan.contacts) { item in
                        Button { contact = item } label: {
                            DetailLabel(title: item.name.isEmpty ? item.phone : item.name,
                                        detail: [item.name.isEmpty ? "" : item.phone, item.anotherRegion ? app.text("Contact in another region") : "", item.note]
                                            .filter { !$0.trimmed.isEmpty }.joined(separator: " · "),
                                        symbol: "person.crop.circle.fill")
                        }.buttonStyle(.plain).accessibilityIdentifier("contact.row")
                        .swipeRemoval {
                            failed = !session.update { $0.contacts.removeAll { $0.id == item.id } }
                        }
                    }
                    Button(app.text("Add contact", table: "Family"), systemImage: "plus.circle.fill") { contact = TrustedContact() }
                        .accessibilityIdentifier("contact.add")
                } footer: {
                    Text(app.text("Add people outside your family who can pass on news. The app does not contact them.", table: "Family"))
                }
            }
            .navigationTitle(app.text("Trusted contacts", table: "Family"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $contact) { ContactEditor(draft: $0) }
            .saveFailureAlert($failed)
        }
    }
}

private struct ContactEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: TrustedContact

    var body: some View {
        Editor(title: app.text("Trusted contact", table: "Family"), draft: draft, valid: draft.valid && draft.phone.contactPhone != nil,
               remove: session.household?.contacts.contains { $0.id == draft.id } == true
                   ? { session.update { $0.contacts.removeAll { $0.id == draft.id } } } : nil, save: {
            draft.phone = draft.phone.contactPhone ?? draft.phone
            return session.update { plan in
                if let index = plan.contacts.firstIndex(where: { $0.id == draft.id }) { plan.contacts[index] = draft }
                else { plan.contacts.append(draft) }
            }
        }) {
            EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.name, fieldID: "contact.name")
            PhoneField(phone: $draft.phone)
            Toggle(app.text("Contact in another region"), isOn: $draft.anotherRegion)
            EntryField(title: app.text("Notes", table: "Family"), prompt: app.text("Optional"), text: $draft.note)
        }
    }
}

struct AgreementView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            List {
                Section {
                    LabeledContent(app.text("Plan version \(plan.revision.number)", table: "Family"),
                                   value: plan.revision.date.map(app.timestamp) ?? app.text("Not recorded", table: "Family"))
                } footer: {
                    Text(app.text("A change to members, contacts, meeting points, contact times or rules makes a new version. Each member must confirm it again.", table: "Family"))
                }
                Section {
                    ForEach(plan.members) { member in
                        VStack(alignment: .leading, spacing: 8) {
                            row(member.id, plan)
                            if plan.confirmation(of: member.id)?.revision != plan.revision.id {
                                confirmButton(member.id, plan)
                            }
                        }
                    }
                } header: {
                    Text(app.text("Plan confirmation", table: "Family"))
                } footer: {
                    Text(app.text("Record a confirmation after the person reads the current plan. This record stays on this iPhone.", table: "Family"))
                }
            }
            .navigationTitle(app.text("Plan confirmation", table: "Family"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .saveFailureAlert($failed)
        }
    }

    private func row(_ id: UUID, _ plan: Household) -> some View {
        let saved = plan.confirmation(of: id)
        let current = saved?.revision == plan.revision.id
        let detail = saved.map { item in
            (current ? app.text("Confirmed this version", table: "Family") : app.text("Confirmed version \(item.number) only", table: "Family"))
                + " · " + app.timestamp(item.date) + " · " + item.source.title(app)
        } ?? app.text("Not confirmed", table: "Family")
        return DetailLabel(title: plan.name(of: id, app), detail: detail,
                           symbol: current ? "checkmark.seal.fill" : "seal", color: current ? .blue : .secondary)
    }

    @ViewBuilder private func confirmButton(_ id: UUID, _ plan: Household) -> some View {
        if id == plan.me {
            Button(app.text("I read this plan", table: "Family")) { confirm(id, .device) }
                .buttonStyle(.bordered).accessibilityIdentifier("agreement.confirm")
        } else {
            Menu(app.text("Record a confirmation", table: "Family")) {
                ForEach(ReportSource.external, id: \.self) { source in
                    Button(source.title(app)) { confirm(id, source) }
                }
            }.buttonStyle(.bordered).accessibilityIdentifier("agreement.record")
        }
    }

    private func confirm(_ id: UUID, _ source: ReportSource) {
        failed = !session.update { $0.confirm(id, source: source) }
    }
}
