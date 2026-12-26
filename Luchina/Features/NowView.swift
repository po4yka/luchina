import SwiftUI

enum Mode: Hashable, CaseIterable {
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
    @State private var status: StatusKind?
    @State private var saved: UUID?
    @State private var sending: CheckIn?
    @State private var battery = UIDevice.current.batteryLevel

    var body: some View {
        // A timeline inside the list is one row for all its content, so it must be around the list.
        TimelineView(.everyMinute) { tick in list(at: tick.date) }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            battery = UIDevice.current.batteryLevel
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in
            battery = UIDevice.current.batteryLevel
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

            MedicalCardLink()
            if mode == .blackout, let plan = session.household, plan.medicines.contains(where: \.hasStock) {
                Section {
                    NavigationLink { MedicineCabinet(outage: true) } label: {
                        Label(app.text("Check medicine storage"), systemImage: "pills")
                    }.accessibilityIdentifier("cabinet.outage")
                }
            }
            if let plan = session.household, mode == .normal {
                let report = plan.report(at: date)
                let review = plan.reviewCategories(at: date).count + plan.inventory.batches.filter {
                    $0.attention(at: date, interval: plan.inventory.reviewDays, app: app) != nil
                }.count
                let medicines = plan.medicines.filter { !$0.warnings(at: date, app: app).isEmpty }
                // Each link needs its own row. A touch on a row opens all links in it.
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        SupplySummary(report: report, target: plan.inventory.target)
                        if review > 0 {
                            Label(app.text("Needs attention") + " · " + String(review), systemImage: "exclamationmark.triangle")
                        }
                    }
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
                    DetailLabel(title: app.text("Communication"), detail: networkDetail, symbol: "antenna.radiowaves.left.and.right", color: .indigo)
                }
                NavigationLink { ToolsView() } label: {
                    DetailLabel(title: app.text("Tools", table: "Tools"),
                                detail: app.text("Work offline and without the family plan", table: "Tools"),
                                symbol: "wrench.and.screwdriver.fill", color: .teal)
                }.accessibilityIdentifier("now.tools")
                TimelineView(.everyMinute) { time in
                    overviewButton(.stocks, detail: stockSummary(at: time.date), color: .orange)
                }
                overviewButton(.family, detail: familySummary, color: .purple)
                if battery >= 0 {
                    LabeledContent {
                        Text(battery, format: .percent.precision(.fractionLength(0))).monospacedDigit()
                    } label: {
                        Label(app.text("iPhone battery"), systemImage: batteryIcon)
                    }
                }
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
            Button { tab = mode.next(app).tab } label: {
                Text(mode.next(app).title).frame(minHeight: 44)
            }.buttonStyle(.borderless)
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

    private var networkDetail: String {
        if network.running { return app.text("Checking network…") }
        guard let date = network.checkedAt else { return app.text("Check network") }
        return network.summary(app) + " · " + app.timestamp(date)
    }

    private func stockSummary(at date: Date) -> String {
        guard let report = session.household?.report(at: date) else { return app.text("Supply estimate") }
        if let days = report.minimum { return app.text("Supplies for \(Int(days)) d") }
        return app.text("\(report.known.count) of \(Category.allCases.count) complete")
    }

    private var familySummary: String {
        guard let plan = session.household else { return app.text("Plan and meeting points") }
        return (plan.points.first { $0.kind == .primary } ?? plan.points.first)?.name ?? app.text("Set a meeting point")
    }

    private var batteryIcon: String {
        switch battery {
        case ..<0.15: "battery.0percent"
        case ..<0.4: "battery.25percent"
        case ..<0.65: "battery.50percent"
        case ..<0.9: "battery.75percent"
        default: "battery.100percent"
        }
    }
}
