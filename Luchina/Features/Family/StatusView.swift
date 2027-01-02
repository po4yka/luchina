import SwiftUI

extension CheckIn {
    func textDetails(_ app: AppLocale, at date: Date) -> String {
        [place, app.timestamp(created), app.text("\(app.age(of: time, at: date)) ago", table: "Family")]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// My own text is in the first person.
    func title(in plan: Household, _ app: AppLocale) -> String {
        member == nil || member == plan.me ? kind.title(app) : kind.memberTitle(app)
    }
}

/// Never shows an old report as the state now.
struct ReportLabel: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let report: CheckIn

    var body: some View {
        TimelineView(.everyMinute) { tick in
            let current = plan.isCurrent(report, at: tick.date)
            let title = report.title(in: plan, app)
            DetailLabel(title: current ? title : app.text("Earlier report — \(title)", table: "Family"),
                        detail: report.textDetails(app, at: tick.date) + (report.location == nil ? "" : " · " + app.text("Location", table: "Exchange")),
                        symbol: current ? report.kind.symbol : "clock", color: current ? report.kind.color : .gray)
        }
    }
}

struct MemberStatusLabel: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let member: UUID
    let date: Date

    var body: some View {
        let state = plan.state(of: member, at: date)
        DetailLabel(title: plan.name(of: member, app) + " — " + state.kind.memberTitle(app),
                    detail: detail(state), symbol: state.kind.symbol, color: state.kind.color)
    }

    private func detail(_ state: MemberState) -> String {
        guard let last = state.last else { return app.text("No reports", table: "Family") }
        let details = last.textDetails(app, at: date)
        if let help = state.help { return details + "\n" + earlier(help) }
        if state.current { return details }
        return earlier(last)
    }

    private func earlier(_ last: CheckIn) -> String {
        let details = last.textDetails(app, at: date)
        return app.text("Last report — \(last.kind.memberTitle(app))", table: "Family") + "\n" + details
    }
}

struct MemberStatusView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: UUID
    @State private var adding = false

    var body: some View {
        if let plan = session.household, let member = plan.members.first(where: { $0.id == id }) {
            List {
                Section {
                    TimelineView(.everyMinute) { tick in MemberStatusLabel(plan: plan, member: id, date: tick.date) }
                    Button(app.text("Enter a report", table: "Family"), systemImage: "square.and.pencil") { adding = true }
                        .accessibilityIdentifier("status.report")
                }
                MemberTime(member: member)
                Section(app.text("Reports", table: "Family")) {
                    ForEach(plan.history.filter { $0.member == id }.sorted { $0.time > $1.time }) { event in
                        NavigationLink { ReportView(id: event.id) } label: {
                            ReportLabel(plan: plan, report: event)
                        }.accessibilityIdentifier("status.entry")
                    }
                }
            }
            .navigationTitle(plan.name(of: id, app))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $adding) { ReportEditor(member: id, plan: plan, author: id) }
        }
    }
}

private struct MemberTime: View {
    @Environment(\.appLocale) private var app
    let member: Member

    var body: some View {
        if member.zone != nil || !member.phone.isEmpty || !member.duties.trimmed.isEmpty {
            Section {
                if !member.phone.isEmpty { LabeledContent(app.text("Phone"), value: member.phone) }
                if let zone = member.zone.flatMap(TimeZone.init(identifier:)) {
                    TimelineView(.everyMinute) { tick in
                        LabeledContent(app.text("Local time", table: "Family"), value: app.time(tick.date, in: zone))
                    }
                }
                if !member.duties.trimmed.isEmpty {
                    LabeledContent(app.text("Responsibilities", table: "Family")) { Text(member.duties) }
                }
            }
        }
    }
}

struct ReportView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: UUID
    @State private var failed = false
    @State private var sending = false

    var body: some View {
        if let plan = session.household, let report = plan.history.first(where: { $0.id == id }) {
            List {
                Section {
                    ReportLabel(plan: plan, report: report)
                    if let member = report.member { LabeledContent(app.text("Member", table: "Family"), value: plan.name(of: member, app)) }
                    TimelineView(.everyMinute) { tick in
                        LabeledContent(app.text("Age", table: "Family"), value: app.age(of: report.time, at: tick.date))
                    }
                    if !report.place.isEmpty { LabeledContent(app.text("Place", table: "Family"), value: report.place) }
                    LabeledContent(app.text("Author", table: "Family"),
                                   value: report.author == nil ? app.text("Not recorded", table: "Family") : plan.name(of: report.author, app))
                    LabeledContent(app.text("Created", table: "Family"), value: app.timestamp(report.created))
                    LabeledContent(app.text("Received", table: "Family"),
                                   value: report.received.map(app.timestamp) ?? app.text("Not recorded", table: "Family"))
                    LabeledContent(app.text("Source", table: "Family"), value: report.source.title(app))
                    if let peer = report.device.flatMap({ plan.exchange?.peer($0) }) {
                        LabeledContent(app.text("Sent by the iPhone of", table: "Exchange"), value: peer.person)
                    }
                }
                if let location = report.location {
                    ReportLocation(location: location, time: report.locationTime ?? location.date, name: plan.name(of: report.member ?? plan.me, app))
                }
                Section {
                    ForEach(plan.exchange?.deliveries(of: id) ?? []) { item in
                        DeliveryLabel(item: item, prefix: plan.exchange?.peer(item.peer)?.person ?? "")
                    }
                    if report.source != .exchange {
                        Button(app.text("Send the status", table: "Exchange"), systemImage: "paperplane") { sending = true }
                            .accessibilityIdentifier("report.send")
                    }
                }
                Section {
                    ForEach(report.acknowledgements, id: \.member) { item in
                        LabeledContent(plan.name(of: item.member, app), value: app.timestamp(item.date))
                    }
                    if report.acknowledgements.isEmpty {
                        Text(app.text("No acknowledgement", table: "Family")).foregroundStyle(.secondary)
                    }
                    let waiting = plan.members.filter { member in
                        member.id != report.author && !report.acknowledgements.contains { $0.member == member.id }
                    }
                    if !waiting.isEmpty {
                        Menu {
                            ForEach(waiting) { member in
                                Button(plan.name(of: member.id, app)) { acknowledge(member.id) }
                            }
                        } label: {
                            Label(app.text("Record an acknowledgement", table: "Family"), systemImage: "checkmark.message").menuRow()
                        }.accessibilityIdentifier("report.acknowledge")
                    }
                } header: {
                    Text(app.text("Acknowledgement", table: "Family"))
                } footer: {
                    Text(app.text("Record it only after the person confirms that they know this report. A receipt from a trusted iPhone is not an acknowledgement.", table: "Family"))
                }
            }
            .sheet(isPresented: $sending) { SendReportView(id: id) }
            .navigationTitle(app.text("Report", table: "Family"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .saveFailureAlert($failed)
        }
    }

    private func acknowledge(_ member: UUID) {
        failed = !session.update { plan in
            guard let index = plan.history.firstIndex(where: { $0.id == id }) else { throw VaultError.corrupted }
            plan.history[index].acknowledge(member)
        }
    }
}

/// A report that reached the user by phone, message or in person.
private struct ReportEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let member: UUID
    let plan: Household
    @State private var kind: StatusKind?
    @State private var place = ""
    @State private var created = Date.now
    @State private var source: ReportSource?
    @State var author: UUID?

    var body: some View {
        Editor(title: plan.name(of: member, app), draft: [kind, place, created, source, author] as [AnyHashable], valid: kind != nil && (kind == .lost || source != nil), save: save) {
            Section {
                Picker(app.text("Status", table: "Family"), selection: $kind) {
                    ForEach(StatusKind.reported) { Text($0.memberTitle(app)).tag(StatusKind?.some($0)) }
                }.pickerStyle(.inline).labelsHidden()
            } header: {
                Text(app.text("Status", table: "Family"))
            }
            if kind != .lost {
                Section {
                    Picker(app.text("Source", table: "Family"), selection: $source) {
                        Text(app.text("Not set")).tag(ReportSource?.none)
                        ForEach(ReportSource.external, id: \.self) { Text($0.title(app)).tag(ReportSource?.some($0)) }
                    }.pickerStyle(.navigationLink).accessibilityIdentifier("report.source")
                    Picker(app.text("Author", table: "Family"), selection: $author) {
                        Text(app.text("Another person", table: "Family")).tag(UUID?.none)
                        ForEach(plan.members) { Text(plan.name(of: $0.id, app)).tag(UUID?.some($0.id)) }
                    }.pickerStyle(.navigationLink)
                    DatePicker(app.text("Time of the report", table: "Family"), selection: $created, in: ...Date.now)
                    EntryField(title: app.text("Place", table: "Family"), prompt: app.text("Optional"), text: $place)
                } footer: {
                    Text(app.text("Enter the time when the person gave this status, not the time when you heard it.", table: "Family"))
                }
            }
        }
    }

    private func save() -> Bool {
        guard let kind else { return false }
        return session.update { plan in
            plan.history.append(kind == .lost
                ? CheckIn(kind: kind, place: "", created: .now, member: member, author: plan.me, device: plan.thisDevice)
                : CheckIn(kind: kind, place: place, created: created, member: member, author: author,
                          device: plan.thisDevice, source: source ?? .other, received: .now))
        }
    }
}

struct CheckInEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let kind: StatusKind
    var onSave: (UUID) -> Void = { _ in }
    /// The caller can suggest a place. The user can change it.
    @State var place = ""
    @State private var location: GeoPoint?
    @State private var owner: UUID?

    var body: some View {
        Editor(title: app.text("My status"), draft: [place, owner, location] as [AnyHashable], valid: kind != .moving || !place.trimmed.isEmpty, save: {
            var report: UUID?
            let saved = session.update { plan in
                if plan.me == nil, let owner { plan.setOwner(owner) }
                var entry = CheckIn(kind: kind, place: place, created: .now, member: plan.me, author: plan.me, device: plan.thisDevice)
                // The consent can change while this screen is open.
                if plan.sharesMyLocation { entry.location = location }
                plan.history.append(entry)
                report = entry.id
            }
            if saved, let report { onSave(report) }
            return saved
        }) {
            if kind == .help { EmergencyCall() }
            Section {
                Label { Text(kind.title(app)).font(.headline) } icon: {
                    Image(systemName: kind.symbol).foregroundStyle(kind.color)
                }
                EntryField(title: kind == .moving ? app.text("Destination") : app.text("Your location"),
                           prompt: kind == .moving ? app.text("Enter a meeting point") : app.text("Optional"), text: $place)
                if let plan = session.household, plan.me == nil {
                    Picker(app.text("Who uses this iPhone?", table: "Family"), selection: $owner) {
                        Text(app.text("Not set")).tag(UUID?.none)
                        ForEach(plan.members) { Text(plan.name(of: $0.id, app)).tag(UUID?.some($0.id)) }
                    }
                }
            } footer: {
                Text(app.text("Saving does not notify anyone. After that, you can send the status to a trusted iPhone or prepare an SMS.", table: "Exchange"))
            }
            if session.household?.sharesMyLocation == true {
                LocationField(location: $location)
            }
            if let points = session.household?.points, !points.isEmpty {
                Section(app.text("Meeting points")) {
                    ForEach(points) { point in
                        Button {
                            place = point.name
                        } label: {
                            HStack {
                                Text(point.name).foregroundStyle(.primary)
                                Spacer()
                                if place == point.name { Image(systemName: "checkmark") }
                            }
                        }.accessibilityAddTraits(place == point.name ? .isSelected : [])
                    }
                }
            }
        }
    }
}

private struct SaveFailureAlert: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var failed: Bool

    func body(content: Content) -> some View {
        content.alert(app.text("Could not save"), isPresented: $failed) {
            Button(app.text("OK")) { session.error = nil }
        } message: {
            Text(session.error.map(app.text) ?? app.text("Unlock your family plan and try again."))
        }
    }
}

extension View {
    func saveFailureAlert(_ failed: Binding<Bool>) -> some View { modifier(SaveFailureAlert(failed: failed)) }
}
