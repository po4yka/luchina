import SwiftUI

extension Leaving {
    /// The guides of each stage. A withdrawn guide is not in the library, so it does not show.
    var guides: [String] {
        switch stage {
        case .before: pace == .prepared ? ["evacuate-or-shelter", "cannot-evacuate", "evacuation-by-car", "evacuation-no-car"]
            : ["leave-now", "evacuate-or-shelter", "cannot-evacuate"]
        case .underway: ["evacuation-route-blocked", "family-separated"]
        case .arrived: ["family-separated", "evacuation-shelter", "return-home"]
        }
    }

    func title(_ app: AppLocale) -> String {
        switch stage {
        case .before: app.text("Before you leave", table: "Leaving")
        case .underway: app.text("On the way", table: "Family")
        case .arrived: app.text("After you arrive", table: "Leaving")
        }
    }

    func detail(_ app: AppLocale) -> String {
        if let arrived { return app.text("Arrived — \(app.timestamp(arrived))", table: "Leaving") }
        if let left { return app.text("Left — \(app.timestamp(left))", table: "Leaving") }
        return app.text("Started — \(app.timestamp(started))", table: "Leaving")
    }
}

/// The way from Now to the steps. It stays visible in each mode until the user finishes them.
struct LeavingLink: View {
    @Environment(\.appLocale) private var app
    @Binding var tab: SectionTab
    let map: MapModel

    var body: some View {
        let current = LeavingStore.shared.current
        NavigationLink { LeavingView(tab: $tab, map: map) } label: {
            DetailLabel(title: app.text("We are leaving", table: "Leaving"),
                        detail: current.map { $0.title(app) + " · " + $0.detail(app) } ?? app.text("Before you leave, on the way and after you arrive", table: "Leaving"),
                        symbol: "figure.walk.departure", color: .orange)
        }.accessibilityIdentifier("now.leaving")
    }
}

struct LeavingView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var tab: SectionTab
    let map: MapModel
    var navigator = Navigator.shared
    @State private var status: StatusKind?
    @State private var sending: CheckIn?
    @State private var failed = false
    private var store: LeavingStore { .shared }

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        let leaving = store.current ?? Leaving()
        List {
            if store.notSaved {
                Label(app.text("This step is not saved. It stays only until the app closes.", table: "Leaving"), systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                    .accessibilityIdentifier("leaving.notSaved")
            }
            switch leaving.stage {
            case .before: before(leaving)
            case .underway: underway(leaving)
            case .arrived: arrived(leaving)
            }
            if store.current != nil { correction(leaving) }
        }
        // The next step starts at the top, also after a long list.
        .id(leaving.stage)
        .navigationTitle(app.text("We are leaving", table: "Leaving"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .statusFlow(kind: $status, sending: $sending, place: status == .moving ? session.household?.firstPoint?.name ?? "" : "")
        .alert(app.text("Could not save"), isPresented: $failed) { Button(app.text("OK")) {} } message: {
            Text(app.text("Changes were not saved. Check available storage and try again."))
        }
    }

    // MARK: Stages

    @ViewBuilder private func before(_ leaving: Leaving) -> some View {
        // The guides are first, because a person in danger must not read the rest.
        if leaving.pace != .prepared { guides(leaving) }
        Section {
            ForEach([Leaving.Pace.now, .prepared], id: \.self) { pace in
                Button { store.change { $0.select(pace) } } label: {
                    HStack {
                        Text(pace == .now ? app.text("We must leave now", table: "Leaving") : app.text("There is time to prepare", table: "Leaving"))
                            .foregroundStyle(.primary)
                        Spacer()
                        if leaving.pace == pace { Image(systemName: "checkmark") }
                    }.frame(minHeight: 44).contentShape(.rect)
                }
                .accessibilityAddTraits(leaving.pace == pace ? .isSelected : [])
                .accessibilityIdentifier("leaving.pace.\(pace.rawValue)")
            }
        } header: { Text(app.text("How much time do you have?", table: "Leaving")) }
        if leaving.pace == .now { next(app.text("We left", table: "Leaving"), leaving) }
        if leaving.pace == .prepared {
            Section {
                if let list = ChecklistCatalog.current().first(where: { $0.id == ChecklistCatalog.leavingHome }) {
                    Label(app.checklist(list.note.text), systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("leaving.note")
                }
                ChecklistLink(id: ChecklistCatalog.leavingHome, identifier: "leaving.things")
                if let plan = session.household {
                    NavigationLink { PlanGate { _ in DocumentsView() } } label: {
                        DetailLabel(title: app.text("Documents", table: "Documents"), detail: app.text("Saved — \((plan.documents ?? []).count)", table: "Experience"), symbol: "doc.on.doc")
                    }.accessibilityIdentifier("leaving.documents")
                }
            }
            place
            next(app.text("We left", table: "Leaving"), leaving)
            guides(leaving)
        }
    }

    @ViewBuilder private func underway(_ leaving: Leaving) -> some View {
        next(app.text("We arrived", table: "Leaving"), leaving)
        place
        report(.moving)
        track
        guides(leaving)
    }

    @ViewBuilder private func arrived(_ leaving: Leaving) -> some View {
        Section { header(leaving) }
        report(.arrived)
        if let plan = session.household {
            let others = plan.members.filter { $0.id != plan.me }
            if !others.isEmpty {
                Section(app.text("Expected people", table: "Experience")) {
                    ForEach(others) { member in
                        NavigationLink { PlanGate { _ in MemberStatusView(id: member.id) } } label: {
                            TimelineView(.everyMinute) { tick in MemberStatusLabel(plan: plan, member: member.id, date: tick.date) }
                        }.accessibilityIdentifier("leaving.member")
                    }
                }
            }
        }
        if navigator.recording != nil || navigator.notSaved { track }
        guides(leaving)
        Section {
            Button(app.text("Finish", table: "Leaving"), systemImage: "checkmark.circle") {
                do { try store.finish() } catch { failed = true }
            }.accessibilityIdentifier("leaving.finish")
        } footer: {
            Text(app.text("This clears the steps. The statuses, the marks and the track stay.", table: "Leaving"))
        }
    }

    // MARK: Parts

    private func header(_ leaving: Leaving) -> some View {
        DetailLabel(title: leaving.title(app), detail: leaving.detail(app), symbol: "clock", color: .orange)
            .accessibilityElement(children: .combine).accessibilityIdentifier("leaving.stage")
    }

    private func next(_ title: String, _ leaving: Leaving) -> some View {
        Section {
            if leaving.stage != .before { header(leaving) }
            Button { store.change { $0.advance() } } label: {
                Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(.borderedProminent).accessibilityIdentifier("leaving.next")
        }
    }

    @ViewBuilder private func guides(_ leaving: Leaving) -> some View {
        let catalog = Guide.catalog(app)
        let cards = leaving.guides.compactMap { id in catalog.first { $0.id == id } }
        if !cards.isEmpty {
            Section(app.text("Guides")) {
                ForEach(cards) { card in
                    NavigationLink { GuideView(guide: card) } label: {
                        DetailLabel(title: card.title, detail: card.stepSummary(app), symbol: card.icon, color: card.urgency == .immediate ? .red : .blue)
                    }.accessibilityIdentifier("leaving.guide.\(card.id)")
                }
            }
        }
    }

    /// The status section shows an error of the unlock too.
    private var leavingHasNoStatus: Bool { store.current?.stage != .underway }

    /// The place and the way to it are private.
    @ViewBuilder private var place: some View {
        Section {
            if let plan = session.household {
                let point = plan.firstPoint
                NavigationLink { PointsScreen() } label: {
                    DetailLabel(title: app.text("Meeting point"), detail: point.map { [$0.name, $0.kind?.title(app)].compactMap(\.self).joined(separator: " · ") } ?? app.text("Set a meeting point"),
                                symbol: "flag.fill")
                }.accessibilityIdentifier("leaving.point")
                if point != nil { MeetingRouteRow(plan: plan, map: map, tab: $tab, identifier: "leaving.route") }
            } else {
                Button { Task { await session.unlock(app) } } label: {
                    DetailLabel(title: app.text("Unlock your plan to see more", table: "Experience"),
                                detail: [app.text("Meeting point"), app.text("My status"), app.text("Tracks", table: "Navigation")].joined(separator: " · "), symbol: "lock.fill")
                }.buttonStyle(.plain).disabled(session.opening).accessibilityIdentifier("leaving.unlock")
            }
        } footer: { if leavingHasNoStatus, session.household == nil, let error = session.error { Text(app.text(error)) } }
    }

    private func report(_ kind: StatusKind) -> some View {
        Section {
            Button {
                Task {
                    if session.household == nil { await session.unlock(app) }
                    if session.household != nil { status = kind }
                }
            } label: {
                Label(kind.title(app), systemImage: kind.symbol).font(.headline).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .disabled(session.opening).accessibilityIdentifier("leaving.status")
            .accessibilityHint(app.text("Opens a form. It does not send a message"))
            LatestReportRows(identifier: "leaving.send", sending: $sending)
        } header: {
            Text(app.text("My status"))
        } footer: {
            Text(session.error.map(app.text) ?? app.text("A status stays on this iPhone until you send it to a trusted iPhone or by SMS.", table: "Exchange"))
        }
    }

    /// Only the user starts a recording, because it uses much battery power.
    @ViewBuilder private var track: some View {
        let key = session.hidden ? nil : session.trackKey
        if key != nil || navigator.recording != nil || navigator.notSaved {
            Section {
                if let problem = navigator.problem { Label(problem.text(app), systemImage: "location.slash.fill").foregroundStyle(.orange) }
                if navigator.notSaved {
                    Label(app.text("The track cannot be saved. Free some storage, and start again.", table: "Navigation"), systemImage: "externaldrive.badge.exclamationmark").foregroundStyle(.orange)
                }
                if let recording = navigator.recording {
                    // With a locked plan, the row tells only that the app reads the position.
                    Label(app.text("A track is recorded", table: "Navigation") + (navigator.recorded == nil ? "" : " · " + app.distance(recording.meters)), systemImage: "record.circle")
                        .accessibilityIdentifier("leaving.recording")
                    Button(app.text("Stop recording", table: "Navigation"), systemImage: "stop.fill") { Task { await navigator.stopRecording(key: key) } }
                        .accessibilityIdentifier("leaving.stopTrack")
                } else if let key {
                    Button(app.text("Record a new track", table: "Navigation"), systemImage: "record.circle") { navigator.record(key: key) }
                        .accessibilityIdentifier("leaving.track")
                }
                NavigationLink { TracksView(navigator: navigator, close: { tab = .map }) } label: { Label(app.text("Tracks", table: "Navigation"), systemImage: "point.bottomleft.forward.to.point.topright.scurvepath") }
                    .accessibilityIdentifier("leaving.tracks")
            } footer: {
                Text(app.text("The recording continues while the iPhone is locked or another app is open, until you stop it. This uses much battery power. If you close the app completely, the track has a gap.", table: "Navigation"))
            }
        }
    }

    private func correction(_ leaving: Leaving) -> some View {
        Section {
            if leaving.stage != .before || leaving.pace != nil {
                Button(app.text("Go back one step", table: "Leaving"), systemImage: "arrow.uturn.backward") { store.change { $0.goBack() } }
                    .accessibilityIdentifier("leaving.back")
            }
            if leaving.stage == .before {
                Button(app.text("We are not leaving", table: "Leaving"), systemImage: "xmark") { do { try store.finish() } catch { failed = true } }
                    .accessibilityIdentifier("leaving.cancel")
            }
        } footer: {
            Text(app.text("The app saves only the step and its time. A person who holds your unlocked iPhone can see them.", table: "Leaving"))
        }
    }
}

/// My last status, its deliveries and the way to send it. The rows are empty while the plan is locked.
struct LatestReportRows: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let identifier: String
    @Binding var sending: CheckIn?

    var body: some View {
        if let plan = session.household, let latest = plan.latest(plan.myUpdates) {
            TimelineView(.everyMinute) { tick in
                let current = plan.state(latest, at: tick.date).kind != .unknown
                DetailLabel(title: current ? latest.kind.title(app) : app.text("Last report — \(latest.kind.title(app))", table: "Family"),
                            detail: latest.textDetails(app, at: tick.date), symbol: "clock")
            }
            ForEach(plan.exchange?.deliveries(of: latest.id) ?? []) { item in
                DeliveryLabel(item: item, prefix: plan.exchange?.peer(item.peer)?.person ?? "")
            }
            Button(app.text("Send the status", table: "Exchange"), systemImage: "paperplane") { sending = latest }
                .accessibilityIdentifier(identifier)
        }
    }
}

/// Saves a status, and then offers to send it. Nothing is sent without the user.
private struct StatusFlow: ViewModifier {
    @Environment(Session.self) private var session
    @Binding var kind: StatusKind?
    @Binding var sending: CheckIn?
    let place: String
    @State private var saved: UUID?

    func body(content: Content) -> some View {
        content
            .sheet(item: $kind, onDismiss: {
                // With a trusted iPhone, the next step after saving is to select the recipient.
                defer { saved = nil }
                guard let plan = session.household, plan.exchange?.active.isEmpty == false else { return }
                sending = plan.history.first { $0.id == saved }
            }) { kind in CheckInEditor(kind: kind, onSave: { saved = $0 }, place: place) }
            .sheet(item: $sending) { SendReportView(id: $0.id) }
    }
}

extension View {
    func statusFlow(kind: Binding<StatusKind?>, sending: Binding<CheckIn?>, place: String = "") -> some View {
        modifier(StatusFlow(kind: kind, sending: sending, place: place))
    }
}
