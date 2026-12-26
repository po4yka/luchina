import SwiftUI

@main
struct LuchinaApp: App {
    init() {
        // The last run can end before a lock.
        removeSharedFiles()
        #if DEBUG && targetEnvironment(simulator)
        // The long inventory tests spend a third of their time on transitions. AccessTests keep the animations.
        if Vault.usesTestStore { UIView.setAnimationsEnabled(false) }
        #endif
    }

    var body: some Scene {
        WindowGroup { RootView() }
            // iOS starts the app for these sessions when it finishes or stops the downloads.
            .backgroundTask(.urlSession(PackageStore.sessions[0])) { await PackageStore.shared.finishBackgroundWork(PackageStore.sessions[0]) }
            .backgroundTask(.urlSession(PackageStore.sessions[1])) { await PackageStore.shared.finishBackgroundWork(PackageStore.sessions[1]) }
    }
}

enum SectionTab: Hashable, CaseIterable, Identifiable {
    case now, family, stocks, map, knowledge

    func title(_ app: AppLocale) -> String {
        switch self {
        case .now: app.text("Now")
        case .family: app.text("Family")
        case .stocks: app.text("Supplies")
        case .map: app.text("Map")
        case .knowledge: app.text("Guides")
        }
    }

    var id: Self { self }
    var isPrivate: Bool { self == .family || self == .stocks || self == .map }
    var icon: String {
        switch self {
        case .now: "sun.horizon.fill"
        case .family: "person.2.fill"
        case .stocks: "shippingbox.fill"
        case .map: "map.fill"
        case .knowledge: "book.fill"
        }
    }
}

struct RootView: View {
    @AppStorage("appLocale") private var identifier = ""

    var body: some View {
        if let app = AppLocale(identifier: identifier) {
            MainTabs { identifier = $0.identifier }
                .environment(\.appLocale, app)
                .environment(\.locale, app.currentLocale)
        } else {
            SettingsView(draft: .suggested, firstRun: true) { identifier = $0.identifier }
        }
    }
}

private struct MainTabs: View {
    @Environment(\.appLocale) private var app
    let save: (AppLocale) -> Void
    @AppStorage(InventoryReminders.preference) private var reminders = false
    @State private var showSettings = false
    @Environment(\.scenePhase) private var phase
    @State private var session = Session()
    @State private var tab = SectionTab.now
    @State private var mode = Mode.normal
    @State private var generation = 0
    @State private var network = NetworkCheck()
    @State private var interrupted: OpenGuide?
    @State private var resumed: OpenGuide?

    var body: some View {
        TabView(selection: $tab) {
            ForEach(SectionTab.allCases) { item in
                Tab(item.title(app), systemImage: item.icon, value: item) {
                    NavigationStack {
                        content(item)
                            .navigationTitle(item.title(app))
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    UrgentButton()
                                }
                                if item == .now {
                                    ToolbarItem(placement: .topBarLeading) {
                                        Button(app.text("Settings"), systemImage: "gearshape") { showSettings = true }
                                    }
                                }
                                if session.household != nil {
                                    ToolbarItem(placement: .topBarLeading) {
                                        Button(app.text("Lock"), systemImage: "lock.fill") { lock() }
                                    }
                                }
                            }
                    }
                    // A tool can lock the plan without a full reset. Drop private screens in the other tabs.
                    .id(item.isPrivate && session.household != nil)
                    // Knowledge has no private data and can show the running rhythm.
                    .overlay { if session.hidden, item != .knowledge { PrivacyCover() } }
                }
            }
        }
        .id(generation)
        .task(id: ReminderSettings(plan: session.household, enabled: reminders, app: app, outage: mode == .blackout)) {
            #if DEBUG && targetEnvironment(simulator)
            if Vault.usesTestStore { return }
            #endif
            guard let plan = session.household else {
                if mode != .blackout { InventoryReminders.endOutage() }
                return
            }
            do {
                try await InventoryReminders.refresh(plan, app: app, enabled: reminders, outage: mode == .blackout)
                session.reminderFailed = false
            } catch is CancellationError {
                return
            } catch { session.reminderFailed = true }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(draft: app, firstRun: false, save: save)
        }
        // A tool can lock the plan without `lock()`.
        .onChange(of: session.household == nil) { _, locked in if locked { removeSharedFiles() } }
        .sheet(item: $resumed) { place in
            NavigationStack {
                GuideView(place: place)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(app.text("Close"), systemImage: "xmark") { resumed = nil }.accessibilityIdentifier("public.close")
                        }
                    }
            }
        }
        .onChange(of: app) {
            network = NetworkCheck()
            session.error = nil
            generation += 1
        }
        .environment(session)
        .environment(network)
        .overlay { if phase != .active { PrivacyCover() } }
        .modifier(ShelterUpkeep())
        .onChange(of: phase) { _, next in
            if next == .background {
                // A guide can tell the user to call, so show the same step after the call.
                interrupted = session.guide
                resumed = nil
                lock()
            } else if next == .active {
                // A start before the first unlock of the iPhone cannot read the packages.
                PackageStore.shared.refresh()
                if let place = interrupted {
                    interrupted = nil
                    resumed = place
                }
            }
        }
    }

    @ViewBuilder private func content(_ item: SectionTab) -> some View {
        switch item {
        case .now: NowView(tab: $tab, mode: $mode)
        case .knowledge: KnowledgeView()
        case .family, .stocks, .map:
            if let household = session.household {
                switch item {
                case .family: FamilyView(plan: household)
                case .stocks: StocksView(plan: household)
                default: PointsView(plan: household)
                }
            } else {
                UnlockView(tab: item)
            }
        }
    }

    private func lock() {
        // Settings contains no private data and keeps its unsaved choice. No private panel can be above it.
        if !showSettings { closePaperPanels() }
        removeSharedFiles()
        session.lock()
        generation += 1
        tab = .now
    }
}

struct PrivacyCover: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(.secondary).accessibilityLabel(app.text("Luchina is locked"))
        }
    }
}

struct UnlockView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let tab: SectionTab

    private var detail: String {
        switch tab {
        case .stocks: app.text("Verify your identity to check your supplies and estimate how long they will last.")
        case .map: app.text("Verify your identity to open your meeting points and diagram.")
        default: app.text("Verify your identity to open your family plan, contacts and updates.")
        }
    }

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(app.text("Locked"))
            } icon: {
                Image(systemName: "lock.shield.fill").symbolRenderingMode(.hierarchical).foregroundStyle(.blue)
            }
        } description: {
            Text(session.error.map(app.text) ?? detail)
        } actions: {
            if session.opening {
                ProgressView(app.text("Checking…"))
            } else {
                Button(session.error == nil ? app.text("Unlock") : app.text("Try again")) {
                    Task { await session.unlock(app) }
                }.buttonStyle(.borderedProminent).controlSize(.large).accessibilityIdentifier("private.unlock")
            }
        }
    }
}

private struct ReminderSettings: Equatable {
    let plan: Household?
    let enabled: Bool
    let app: AppLocale
    let outage: Bool
}
