import SwiftUI

struct FamilyView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let plan: Household
    /// A guide asked for this function.
    @Binding var function: GuideFunction?
    @State private var edit = false
    @State private var checkIn: StatusKind?
    @State private var sending: CheckIn?

    var body: some View {
        List {
            Section(app.text("Next contact", table: "Family")) {
                TimelineView(.everyMinute) { tick in NextContact(plan: plan, date: tick.date) }
                if plan.me == nil { OwnerPicker(plan: plan) }
                if !plan.windowNote.trimmed.isEmpty {
                    DetailLabel(title: app.text("Contact time from an earlier version", table: "Family"),
                                detail: plan.windowNote, symbol: "clock.badge.exclamationmark", color: .orange)
                }
                NavigationLink { ContactPlanView() } label: {
                    Label(app.text("Contact times and rules", table: "Family"), systemImage: "calendar.badge.clock")
                }.accessibilityIdentifier("family.windows")
                NavigationLink { CommunicationView() } label: {
                    Label(app.text("Communication tools", table: "Communication"), systemImage: "bubble.left.and.bubble.right")
                }.accessibilityIdentifier("family.communication")
                if session.contactAlarms == .failed {
                    Label(app.text("The alarms for contact times are not up to date. Open Contact times and rules.", table: "Family"),
                          systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                }
                if app.homeTimeZone != nil {
                    TimelineView(.everyMinute) { tick in
                        if let time = app.homeTimestamp(tick.date) { LabeledContent(app.text("Time at home"), value: time) }
                    }
                }
            }
            Section {
                ForEach(plan.members.filter { $0.id != plan.me }) { member in
                    NavigationLink { MemberStatusView(id: member.id) } label: {
                        TimelineView(.everyMinute) { tick in MemberStatusLabel(plan: plan, member: member.id, date: tick.date) }
                    }.accessibilityIdentifier("family.member")
                }
                ForEach(plan.history.filter { report in
                    report.member.map { id in !plan.members.contains { $0.id == id } } ?? false
                }) { report in
                    NavigationLink { ReportView(id: report.id) } label: {
                        VStack(alignment: .leading) {
                            Text(plan.name(of: report.member, app)).font(.subheadline).foregroundStyle(.secondary)
                            ReportLabel(plan: plan, report: report)
                        }
                    }
                }
                if plan.members.allSatisfy({ $0.id == plan.me }) {
                    Text(app.text("Add the other members of your family.", table: "Family")).foregroundStyle(.secondary)
                }
            } header: {
                Text(app.text("Family status", table: "Family"))
            } footer: {
                Text(app.text("Reports from this iPhone and trusted iPhones. After \(plan.freshHours) h or a missed contact, the state becomes unknown.", table: "Family"))
            }
            Section(app.text("Exchange", table: "Exchange")) {
                OfferLinks(plan: plan)
                NavigationLink { ExchangeView() } label: {
                    Label(app.text("Trusted iPhones", table: "Exchange"), systemImage: "iphone.badge.checkmark")
                }.accessibilityIdentifier("family.exchange")
                NavigationLink { FamilyRecoveryView() } label: {
                    Label(app.text("Recovery with a family iPhone", table: "Recovery"), systemImage: "person.badge.key")
                }.accessibilityIdentifier("family.recovery")
                ForEach(plan.exchange?.active ?? []) { peer in
                    NavigationLink { ThreadView(id: peer.id) } label: {
                        Label(app.text("Messages with \(peer.person)", table: "Exchange"), systemImage: "bubble.left.and.bubble.right")
                    }
                }
            }
            Section(app.text("Meeting points")) { PointList(plan: plan) }
            Section {
                Menu {
                    ForEach(StatusKind.own) { kind in
                        Button(kind.title(app), systemImage: kind.symbol) { checkIn = kind }
                    }
                } label: {
                    Label(app.text("Add status"), systemImage: "plus.circle.fill").menuRow()
                }.accessibilityIdentifier("family.addStatus")
                ForEach(plan.myUpdates.reversed()) { event in
                    NavigationLink { ReportView(id: event.id) } label: {
                        ReportLabel(plan: plan, report: event)
                    }.accessibilityIdentifier("family.update")
                    Button(app.text("Send the status", table: "Exchange"), systemImage: "paperplane") { sending = event }
                        .accessibilityHint(event.text(app, withLocation: false)).accessibilityIdentifier("family.send")
                }
            } header: {
                Text(app.text("My updates"))
            } footer: {
                Text(app.text("A status stays on this iPhone until you send it to a trusted iPhone or by SMS.", table: "Exchange"))
            }
            Section(app.text("Family plan")) {
                DetailLabel(title: plan.city.isEmpty ? app.text("Household") : plan.city,
                            detail: app.text("People — \(plan.people) · Pets — \(plan.pets.count)"), symbol: "person.2.fill", color: .purple)
                NavigationLink { MembersView() } label: {
                    Label(app.text("Members, pets and groups", table: "Family"), systemImage: "person.3")
                }.accessibilityIdentifier("family.members")
                NavigationLink { ContactsView() } label: {
                    Label(app.text("Trusted contacts", table: "Family"), systemImage: "person.crop.circle")
                }.accessibilityIdentifier("family.contacts")
                NavigationLink { HomePlanView() } label: {
                    Label(app.text("Home plan", table: "Home"), systemImage: "square.split.bottomrightquarter")
                }.accessibilityIdentifier("family.home")
                NavigationLink { DocumentsView() } label: {
                    Label(app.text("Documents", table: "Documents"), systemImage: "doc.on.doc")
                }.accessibilityIdentifier("family.documents")
                NavigationLink { BelongingsView() } label: {
                    Label(app.text("Belongings for insurance", table: "Belongings"), systemImage: "camera.on.rectangle")
                }.accessibilityIdentifier("family.belongings")
                NavigationLink { AgreementView() } label: {
                    DetailLabel(title: app.text("Plan confirmation", table: "Family"),
                                detail: app.text("Plan version \(plan.revision.number)", table: "Family"), symbol: "checkmark.seal")
                }.accessibilityIdentifier("family.agreement")
                NavigationLink { PaperView(plan: plan, app: app) } label: {
                    Label(app.text("Print or share PDF", table: "Family"), systemImage: "printer")
                }.accessibilityIdentifier("family.paper")
                Button(app.text("Edit plan"), systemImage: "pencil") { edit = true }
            }
        }
        .navigationDestination(item: $function) { $0.screen(app) }
        .sheet(isPresented: $edit) { PlanEditor(city: plan.city, note: plan.windowNote) }
        .sheet(item: $checkIn) { CheckInEditor(kind: $0) }
        .sheet(item: $sending) { SendReportView(id: $0.id) }
    }
}

/// Missed contacts need to know which member is the user.
struct OwnerPicker: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let plan: Household
    @State private var failed = false

    var body: some View {
        Menu {
            ForEach(plan.members) { member in
                Button(plan.name(of: member.id, app)) { failed = !session.update { $0.setOwner(member.id) } }
            }
        } label: {
            Label(app.text("Who uses this iPhone?", table: "Family"), systemImage: "iphone").menuRow()
        }.accessibilityIdentifier("family.owner").saveFailureAlert($failed)
    }
}

private struct NextContact: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let date: Date

    var body: some View {
        if let next = plan.nextWindow(at: date) {
            let open = next.time.contains(date)
            DetailLabel(title: open ? app.text("Contact time is now", table: "Family") : app.interval(next.time, in: .current),
                        detail: [next.window.name, next.window.method,
                                 app.text("Agreed time — \(app.clock(next.window)) \(next.window.zone)", table: "Family")]
                            .filter { !$0.trimmed.isEmpty }.joined(separator: " · "),
                        symbol: "clock.fill", color: open ? .green : .orange)
                .accessibilityIdentifier("family.next")
        } else {
            DetailLabel(title: app.text("Next contact", table: "Family"), detail: plan.windows.isEmpty ? app.text("Not set") : app.text("Unknown"), symbol: "clock.fill", color: .orange)
        }
        ForEach(plan.members.compactMap { plan.missedContact($0.id, at: date) }) { missed in
            DetailLabel(title: app.text("No news from \(plan.name(of: missed.member, app))", table: "Family"),
                        detail: app.text("Contact time ended \(app.timestamp(missed.ended))", table: "Family") + "\n" + step(missed),
                        symbol: "exclamationmark.triangle", color: .orange)
        }
    }

    private func step(_ missed: MissedContact) -> String {
        let due = plan.dueRules(missed, at: date)
        if !due.isEmpty {
            return due.map { rule in
                let action = rule.action.trimmed.isEmpty ? app.text("Not set") : rule.action
                return app.text("Do this now — \(action)", table: "Family")
            }.joined(separator: "\n")
        }
        guard let hours = plan.rules.map(\.hours).min() else { return app.text("What to do next") + " — " + app.text("Not set") }
        return app.text("Wait \(hours) h after the contact time.", table: "Family")
    }
}

private struct PlanEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var city: String
    @State var note: String
    @State private var hadNote = false

    var body: some View {
        Editor(title: app.text("Family plan"), draft: [city, note], save: {
            session.update { $0.city = city; $0.windowNote = note }
        }) {
            Section { EntryField(title: app.text("City"), prompt: app.text("City name"), text: $city) }
            if hadNote || !note.isEmpty {
                Section {
                    EntryField(title: app.text("Contact time from an earlier version", table: "Family"), prompt: app.text("Optional"), text: $note)
                } footer: {
                    Text(app.text("The app cannot read this text as a time. Add a contact time, then clear this text.", table: "Family"))
                }.onAppear { hadNote = true }
            }
        }
    }
}
