import Combine
import SwiftUI

@main
struct LuchinaApp: App {
    init() {
        // The last run can end before a lock.
        removeSharedFiles()
        #if DEBUG && targetEnvironment(simulator)
        // The long inventory tests spend a third of their time on transitions. AccessTests keep the animations.
        if Vault.usesTestStore {
            UIView.setAnimationsEnabled(false)
            FunctionRequests.shared.listenToTests()
        }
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
    var isPrivate: Bool { self == .family || self == .stocks }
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

enum StartScreen: Equatable {
    case main(AppLocale), setup, waiting

    /// iOS can start the app for a download before the first unlock after a restart. The saved selection is then not readable.
    /// That is not a first run: the setup would replace the saved selection.
    init(identifier: String, isReadable: Bool) {
        self = AppLocale(identifier: identifier).map(Self.main) ?? (isReadable ? .setup : .waiting)
    }
}

/// Knows if the saved settings are readable. The first unlock and the start of the use both end the wait.
@Observable @MainActor
final class SavedSelection {
    private(set) var isReadable: Bool
    /// The value after the wait. `AppStorage` can still have the empty value of the start.
    private(set) var identifier = ""
    @ObservationIgnored private var unlock: AnyCancellable?

    init(isReadable: Bool = UIApplication.shared.isProtectedDataAvailable, center: NotificationCenter = .default, settings: UserDefaults = .standard) {
        self.isReadable = isReadable
        guard !isReadable else { return }
        // UIKit posts both on the main thread.
        unlock = center.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)
            .merge(with: center.publisher(for: UIApplication.didBecomeActiveNotification))
            .first()
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    CFPreferencesAppSynchronize(kCFPreferencesCurrentApplication)
                    self?.identifier = settings.string(forKey: "appLocale") ?? ""
                    self?.isReadable = true
                }
            }
    }
}

struct RootView: View {
    @AppStorage("appLocale") private var identifier = ""
    @State private var saved = SavedSelection()

    var body: some View {
        switch StartScreen(identifier: identifier.isEmpty ? saved.identifier : identifier, isReadable: saved.isReadable) {
        case let .main(app):
            MainTabs { identifier = $0.identifier }
                .environment(\.appLocale, app)
                .environment(\.locale, app.currentLocale)
        case .setup:
            SettingsView(draft: .suggested, firstRun: true) {
                PublicSettings.store.set(true, forKey: PublicSettings.tourPending)
                identifier = $0.identifier
            }
            .modifier(SystemRequests(prepare: { _ in
                // The urgent guides of the setup can be open. A quick close would also cancel this request.
                NotificationCenter.default.post(name: .closeUrgentGuides, object: nil)
                return nil
            }))
            // The setup can show a discreet guide.
            .modifier(SceneCover())
            .environment(\.appLocale, .suggested)
        case .waiting:
            // Nobody sees this screen, because the iPhone is locked.
            Color(uiColor: .systemGroupedBackground)
        }
    }
}

private struct MainTabs: View {
    @Environment(\.appLocale) private var app
    let save: (AppLocale) -> Void
    @AppStorage(InventoryReminders.preference) private var reminders = false
    @AppStorage(ContactAlarms.preference) private var alarms = false
    @State private var showSettings = false
    @Environment(\.scenePhase) private var phase
    @State private var session: Session
    @State private var nearby: Nearby
    @State private var tab = SectionTab.now
    // Only the user changes the mode, so it stays after a restart.
    @AppStorage(PublicSettings.mode, store: PublicSettings.store) private var mode = Mode.normal
    @AppStorage(PublicSettings.tourPending, store: PublicSettings.store) private var tour = false
    @State private var now = NowState()
    @State private var generation = 0
    @State private var network = NetworkCheck()
    @State private var map = MapModel()
    @State private var interrupted: OpenGuide?
    @State private var resumed: OpenGuide?
    /// The returned guide that a request for Urgent or for another guide replaced. It opens again after that screen closes.
    @State private var replaced: OpenGuide?
    /// The private function that a guide opened in the Family tab. It waits there until the user opens the plan.
    @State private var function: GuideFunction?
    /// Each request starts the Family tab again, because it can already show another screen.
    @State private var requests = 0

    init(save: @escaping (AppLocale) -> Void) {
        self.save = save
        let session = Session()
        _session = State(initialValue: session)
        _nearby = State(initialValue: Nearby(session: session))
    }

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
                    .environment(\.openFunction, openFunction)
                    .environment(\.showOnMap) { destination in
                        map.opening = .point(destination)
                        tab = .map
                    }
                    .id(item == .map ? map.openings : item.isPrivate && session.household != nil ? 1 + (item == .family ? requests : 0) : 0)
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
                try await InventoryReminders.refresh(plan, app: app, enabled: reminders, outage: mode == .blackout,
                                                     lists: ChecklistCatalog.current())
                session.reminderFailed = false
            } catch is CancellationError {
                return
            } catch { session.reminderFailed = true }
        }
        .task(id: AlarmSettings(plan: session.household, enabled: alarms, app: app)) {
            guard let plan = session.household else { return }
            let state = await ContactAlarms.refresh(plan, app: app, enabled: alarms, store: ContactAlarms.system)
            if !Task.isCancelled { session.contactAlarms = state }
        }
        .task(id: GuideSelection(app: app, revision: PackageStore.shared.guideRevision)) {
            // Urgent and the guides must open without a wait.
            await GuideSearch.prepare(app)
            // The iPhone search must not get the names of the earlier language after the current ones.
            guard !Task.isCancelled else { return }
            #if DEBUG && targetEnvironment(simulator)
            if Vault.usesTestStore { return }
            #endif
            await SystemGuides.shared.update(app)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(draft: app, firstRun: false, save: save)
        }
        .sheet(isPresented: $tour) {
            NavigationStack {
                TourView { setup in
                    tour = false
                    if setup { now.destination = .preparation }
                }
            }
        }
        // A tool can lock the plan without `lock()`.
        .onChange(of: session.household == nil) { _, locked in if locked { nearby.stop(); removeSharedFiles(); map.forgetPrivateRoute(); Navigator.shared.lock(); function = nil } }
        // The user did not open the plan, so the request ends.
        .onChange(of: tab) { _, next in if next != .family, session.household == nil { function = nil } }
        .onChange(of: session.hidden) { _, hidden in if hidden { nearby.stop(); map.forgetPrivateRoute(); Navigator.shared.lock() } }
        .sheet(item: $resumed) { place in resumedGuide(place) }
        .modifier(SystemRequests(prepare: closeForRequest, guidesClosed: { if let place = replaced { (replaced, resumed) = (nil, place) } }, openPlace: open))
        .onReceive(NotificationCenter.default.publisher(for: .quickClose)) { _ in
            // No other guide opens instead of the closed one.
            (showSettings, tour, interrupted, resumed, replaced) = (false, false, nil, nil, nil)
            // The voice and the map must not tell another person the way.
            Navigator.shared.stopDrive()
            Navigator.shared.stopBack()
            lock()
            map.forgetAll()
        }
        .onChange(of: app) {
            network = NetworkCheck()
            session.error = nil
            generation += 1
        }
        .environment(session)
        .environment(network)
        .environment(nearby)
        .overlay { if phase != .active { PrivacyCover() } }
        .modifier(SceneCover())
        .modifier(ShelterUpkeep())
        .modifier(SharingNotice())
        .onChange(of: phase) { _, next in
            if next == .background {
                Navigator.shared.enterBackground()
                // A guide can tell the user to call, so show the same step after the call.
                interrupted = session.guide ?? replaced
                replaced = nil
                resumed = nil
                lock(keepsMap: true)
            } else if next == .active {
                Navigator.shared.enterForeground()
                // A start before the first unlock of the iPhone cannot read the packages.
                PackageStore.shared.refresh()
                MedicalCardStore.shared.load()
                ChecklistStore.shared.load()
                LeavingStore.shared.load()
                // Let closeForRequest keep this step until the requested guide closes. Two sheets cannot open together.
                if let place = interrupted, !replacesGuide(FunctionRequests.shared.next) {
                    interrupted = nil
                    // The guide was open before. A sheet that moves in loses the first touch.
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { resumed = place }
                }
            }
        }
    }

    @ViewBuilder private func content(_ item: SectionTab) -> some View {
        switch item {
        case .now: NowView(tab: $tab, mode: $mode, now: now, map: map)
        case .knowledge: KnowledgeView()
        case .map: MapScreen(model: map)
        case .family, .stocks:
            if let household = session.household {
                if item == .family { FamilyView(plan: household, function: $function) } else { StocksView(plan: household) }
            } else {
                UnlockView(tab: item)
            }
        }
    }

    private func resumedGuide(_ place: OpenGuide) -> some View {
        var action: ((GuideFunction) -> Void)?
        if !place.fromUrgentGuides { action = { target in openFunction(target) } }
        return NavigationStack {
            GuideView(place: place)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(app.text("Close"), systemImage: "xmark") { resumed = nil }.accessibilityIdentifier("public.close")
                    }
                }
        }
        .environment(\.inUrgentGuides, place.fromUrgentGuides)
        .environment(\.openFunction, action)
    }

    /// The function must be visible, so the app closes the other screens, as it does in the background.
    private func closeForRequest(_ target: SystemRequest) -> OpenGuide? {
        let place = replacesGuide(target) ? interrupted ?? (resumed == nil ? nil : session.guide ?? resumed) ?? replaced : nil
        // The user can come back from a call through the search of the iPhone. Keep the step of the same guide.
        let isSame = place.map { target == .guide($0.guide.id) } ?? false
        replaced = isSame ? nil : place
        (showSettings, tour, interrupted, resumed) = (false, false, nil, nil)
        lock()
        return isSame ? place : nil
    }

    private func replacesGuide(_ target: SystemRequest?) -> Bool {
        switch target {
        case .guide: true
        case let .function(item): item == .urgent
        case nil: false
        }
    }

    private func open(_ kind: PlaceKind) {
        // Without a map, the tab tells how to get one. The list tells if it is empty or damaged.
        if !PackageStore.shared.savedMaps.isEmpty { map.opening = .places(kind) }
        tab = .map
    }

    private func openFunction(_ target: GuideFunction) {
        resumed = nil
        requests += 1
        function = target
        tab = .family
    }

    private func lock(keepsMap: Bool = false) {
        // Settings and the tour contain no data of the plan. Settings keeps its unsaved choice. The medical card removes its own unsaved text. No private panel can be above it.
        if !showSettings, !tour { closePaperPanels() }
        removeSharedFiles()
        nearby.stop(forLock: true)
        session.lock()
        Navigator.shared.lock()
        generation += 1
        now.destination = nil
        function = nil
        // A person who follows a route needs the map again after a call.
        tab = keepsMap && Navigator.shared.isGuiding ? .map : .now
    }
}

/// Dialogs, menus and system sheets are above each SwiftUI overlay. A separate window covers them and closes nothing, so typed text stays.
struct SceneCover: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var window: UIWindow?

    func body(content: Content) -> some View {
        content.onChange(of: phase) { _, next in
            guard next != .active else {
                window?.isHidden = true
                window = nil
                return
            }
            guard window == nil, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
            let cover = UIWindow(windowScene: scene)
            cover.windowLevel = .alert + 1
            cover.rootViewController = UIHostingController(rootView: PrivacyCover().environment(\.appLocale, app))
            cover.isHidden = false
            window = cover
        }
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
                Button {
                    Task { await session.unlock(app) }
                } label: {
                    // A long word becomes smaller at large text sizes. Without the limit, it breaks before its last letters.
                    Text(session.error == nil ? app.text("Unlock") : app.text("Try again")).lineLimit(1).minimumScaleFactor(0.4)
                }.buttonStyle(.borderedProminent).controlSize(.large).accessibilityIdentifier("private.unlock")
            }
        }
        // At the largest size, a long word is wider than a small iPhone and breaks before its last letter.
        .dynamicTypeSize(...DynamicTypeSize.accessibility4)
    }
}

private struct AlarmSettings: Equatable {
    let windows: [ContactWindow]?
    let groups: [Set<UUID>]
    let me: UUID?
    let enabled: Bool
    let app: AppLocale

    init(plan: Household?, enabled: Bool, app: AppLocale) {
        windows = plan?.windows
        groups = plan?.groups.map { Set($0.members) } ?? []
        me = plan?.me
        self.enabled = enabled
        self.app = app
    }
}

private struct ReminderSettings: Equatable {
    let plan: Household?
    let enabled: Bool
    let app: AppLocale
    let outage: Bool
}
