import Combine
import SwiftUI

enum Mode: String, Hashable, CaseIterable {
    case normal, preparing, offline, blackout, evacuating

    func title(_ app: AppLocale) -> String {
        switch self {
        case .normal: app.text("Normal mode")
        case .preparing: app.text("Preparation")
        case .offline: app.text("No internet")
        case .blackout: app.text("Power outage")
        case .evacuating: app.text("Evacuation")
        }
    }

    var symbol: String {
        switch self {
        case .normal: "sun.max.fill"
        case .preparing: "checklist"
        case .offline: "wifi.slash"
        case .blackout: "bolt.slash.fill"
        case .evacuating: "figure.walk.motion"
        }
    }

    func next(_ app: AppLocale) -> (title: String, tab: SectionTab) {
        switch self {
        case .normal: (app.text("Check household supplies"), .stocks)
        case .preparing: (app.text("Review the next 24 hours"), .family)
        case .offline: (app.text("Check the next contact time"), .family)
        case .blackout: (app.text("Check water and power"), .stocks)
        case .evacuating: (app.text("Confirm the meeting point"), .map)
        }
    }
}

extension StatusKind: Identifiable {
    var id: Self { self }
    var symbol: String {
        switch self {
        case .safe: "checkmark.circle.fill"
        case .help: "hand.raised.fill"
        case .moving: "figure.walk"
        case .arrived: "flag.checkered"
        case .changedPlan: "arrow.triangle.branch"
        case .lost: "antenna.radiowaves.left.and.right.slash"
        case .unknown: "questionmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .help: .red
        case .lost: .orange
        case .unknown: .secondary
        default: .blue
        }
    }
}

struct ModeTitle: View {
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(.primary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            Image(systemName: "chevron.up.chevron.down")
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
                .fixedSize()
        }
    }
}

struct NowView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(NetworkCheck.self) private var network
    @Binding var tab: SectionTab
    @Binding var mode: Mode
    @Bindable var now: NowState
    let map: MapModel
    @AppStorage(PublicSettings.simpleView, store: PublicSettings.store) private var simple = false
    @AppStorage(PublicSettings.preparationHidden, store: PublicSettings.store) private var preparationHidden = false
    @State private var status: StatusKind?
    @State private var saved: UUID?
    @State private var sending: CheckIn?
    @State private var battery = BatteryState.current

    var body: some View {
        // A timeline inside the list is one row for all its content, so it must be around the list.
        TimelineView(.everyMinute) { tick in list(at: tick.date) }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            battery = .current
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)).receive(on: RunLoop.main)) { _ in battery = .current }
        .onChange(of: mode) { now.declinedAction = nil }
        .navigationDestination(item: $now.destination) { place in
            switch place {
            case let .shortcut(item):
                item.tool?.screen()
            case .readiness: ReadinessView()
            case .preparation: PreparationView()
            }
        }
        .onDisappear { UIDevice.current.isBatteryMonitoringEnabled = false }
        .sheet(item: $status, onDismiss: {
            // With a trusted iPhone, the next step after saving is to select the recipient.
            defer { saved = nil }
            guard let plan = session.household, plan.exchange?.active.isEmpty == false else { return }
            sending = plan.history.first { $0.id == saved }
        }) { kind in CheckInEditor(kind: kind) { saved = $0 } }
        .sheet(item: $sending) { SendReportView(id: $0.id) }
    }

    private func list(at date: Date) -> some View {
        List {
            Section {
                modePicker
            }
            suggestion

            Section {
                statusButton(.safe)
                statusButton(.help)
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
                        .accessibilityIdentifier("now.send")
                }
            } header: {
                Text(app.text("My status"))
            } footer: {
                Text(session.error.map(app.text) ?? app.text("A status stays on this iPhone until you send it to a trusted iPhone or by SMS.", table: "Exchange"))
            }

            if simple {
                SimpleSections(simple: $simple)
            } else {
                fullSections(at: date)
            }
        }
    }

    @ViewBuilder private func fullSections(at date: Date) -> some View {
        MedicalCardLink()
        ShortcutSection(map: map) { item in
            if let kind = item.place {
                map.opening = .places(kind)
                tab = .map
            } else { now.destination = .shortcut(item) }
        }
        ModeSection(tab: $tab, mode: mode, map: map, battery: battery, date: date)
        if mode == .normal { invitation }
        if let plan = session.household, mode == .normal {
            let report = plan.report(at: date)
            let medicines = plan.medicines.filter { !$0.warnings(at: date, app: app).isEmpty }
            // Each link needs its own row. A touch on a row opens all links in it.
            Section {
                SupplySummary(report: report, target: plan.inventory.target)
                if !medicines.isEmpty {
                    NavigationLink { MedicineCabinet() } label: {
                        Label(app.text("Medicine cabinet") + " · " + String(medicines.count), systemImage: "exclamationmark.triangle")
                    }.accessibilityIdentifier("now.medicines")
                }
                if !plan.inventory.shopping(report).isEmpty {
                    NavigationLink(app.text("Shopping list")) { ShoppingView() }.accessibilityIdentifier("now.shopping")
                }
            }
        }
        Section(app.text("Overview")) {
            NavigationLink {
                NetworkView()
            } label: {
                DetailLabel(title: app.text("Communication"), detail: network.detail(app), symbol: "antenna.radiowaves.left.and.right", color: .indigo)
            }
            TimelineView(.everyMinute) { time in
                overviewButton(.stocks, detail: stockSummary(at: time.date), color: .orange)
            }
            overviewButton(.family, detail: familySummary, color: .purple)
            if !mode.priorities.contains(.battery), let text = battery.text(app) {
                DetailLabel(title: app.text("iPhone battery"), detail: text, symbol: battery.symbol, color: battery.isLow ? .red : .green)
            }
            Button(app.text("Simple view", table: "Experience"), systemImage: "rectangle.compress.vertical") { simple = true }
                .accessibilityIdentifier("now.simple")
        }
    }

    /// The optional setup. After "Not now" it stays available in the readiness check.
    @ViewBuilder private var invitation: some View {
        let level = PublicSettings.store.string(forKey: PublicSettings.storageLevel).flatMap(StorageLevel.init)
        let rehearsal = PublicSettings.date(PublicSettings.rehearsalDate)
        if !preparationHidden, PreparationStep.allCases.contains(where: { $0.isDone(plan: session.household, level: level, rehearsal: rehearsal) != true }) {
            Section {
                NavigationLink { PreparationView() } label: {
                    DetailLabel(title: app.text("Get ready", table: "Experience"),
                                detail: app.text("Household, contacts, meeting point, package size, second iPhone and rehearsal", table: "Experience"), symbol: "figure.2.and.child.holdinghands")
                }.accessibilityIdentifier("now.prepare")
                Button(app.text("Not now", table: "Experience")) { preparationHidden = true }.accessibilityIdentifier("prepare.decline")
            }
        }
    }

    /// Only the user changes the mode. The check gives the evidence.
    @ViewBuilder private var suggestion: some View {
        if let date = network.checkedAt, now.declinedCheck != date, mode.suggestsOffline(local: network.local, foreign: network.foreign) {
            Section {
                DetailLabel(title: app.text("Neither site responded", table: "Experience"), detail: app.timestamp(date) + " · " + app.text("The cause is not known.", table: "Experience"),
                            symbol: "wifi.slash", color: .orange)
                Button(app.text("Change the mode to No internet", table: "Experience")) { mode = .offline }.accessibilityIdentifier("suggestion.accept")
                Button(app.text("Not now", table: "Experience")) { now.declinedCheck = date }.accessibilityIdentifier("suggestion.decline")
            }
        }
    }

    private var modePicker: some View {
        VStack(spacing: 6) {
            Menu {
                Picker(app.text("Mode"), selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { item in
                        Label(item.title(app), systemImage: item.symbol).tag(item)
                    }
                }
            } label: {
                VStack(spacing: 10) {
                    Image(systemName: mode.symbol)
                        .font(.largeTitle).imageScale(.large)
                        .foregroundStyle(.orange.gradient)
                    ModeTitle(title: mode.title(app))
                }
                .frame(maxWidth: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("now.mode")
            .accessibilityLabel(app.text("Mode"))
            .accessibilityValue(mode.title(app))
            if !simple, now.declinedAction != mode {
                Button { tab = mode.next(app).tab } label: {
                    Text(mode.next(app).title).frame(minHeight: 44)
                }.buttonStyle(.borderless).accessibilityIdentifier("now.next")
                Button { now.declinedAction = mode } label: {
                    Text(app.text("Not now", table: "Experience")).font(.subheadline).frame(minHeight: 44)
                }.buttonStyle(.borderless).tint(.secondary).accessibilityIdentifier("now.declineNext")
            }
        }
        .multilineTextAlignment(.center)
        .padding(.top, 10)
    }

    private func statusButton(_ kind: StatusKind) -> some View {
        Button {
            Task {
                if session.household == nil { await session.unlock(app) }
                if session.household != nil { status = kind }
            }
        } label: {
            Label {
                Text(kind.title(app)).font(.headline)
            } icon: {
                Image(systemName: kind.symbol).foregroundStyle(kind.color)
            }
            .foregroundStyle(kind.color)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .disabled(session.opening)
        .accessibilityIdentifier("now.\(kind)")
        .accessibilityHint(app.text("Opens a form. It does not send a message"))
    }

    private func overviewButton(_ item: SectionTab, detail: String, color: Color) -> some View {
        Button { tab = item } label: {
            HStack {
                DetailLabel(title: item.title(app), detail: detail, symbol: item.icon, color: color)
                Image(systemName: session.household == nil ? "lock.fill" : "arrow.up.forward")
                    .font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .contentShape(.rect)
        }.buttonStyle(.plain)
    }

    private func stockSummary(at date: Date) -> String {
        guard let report = session.household?.report(at: date) else { return app.text("Supply estimate") }
        if let days = report.minimum { return app.text("Supplies for \(Int(days)) d") }
        return app.text("\(report.known.count) of \(Category.allCases.count) complete")
    }

    private var familySummary: String {
        guard let plan = session.household else { return app.text("Plan and meeting points") }
        return plan.firstPoint?.name ?? app.text("Set a meeting point")
    }
}

extension NetworkCheck {
    func detail(_ app: AppLocale) -> String {
        if running { return app.text("Checking network…") }
        guard let checkedAt else { return app.text("Check network") }
        return summary(app) + " · " + app.timestamp(checkedAt)
    }
}
