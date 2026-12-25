import SwiftUI

@main
struct LuchinaApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

enum SectionTab: String, CaseIterable, Identifiable {
    case now = "Сейчас", family = "Семья", stocks = "Запасы", map = "Карта", knowledge = "Знания"
    var id: Self { self }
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
    @Environment(\.scenePhase) private var phase
    @State private var session = Session()
    @State private var tab = SectionTab.now
    @State private var mode = Mode.normal
    @State private var generation = 0
    @State private var network = NetworkCheck()

    var body: some View {
        TabView(selection: $tab) {
            ForEach(SectionTab.allCases) { item in
                Tab(item.rawValue, systemImage: item.icon, value: item) {
                    NavigationStack {
                        content(item)
                            .navigationTitle(item.rawValue)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    UrgentButton()
                                }
                                if session.household != nil {
                                    ToolbarItem(placement: .topBarLeading) {
                                        Button("Заблокировать", systemImage: "lock.fill") { lock() }
                                    }
                                }
                            }
                    }
                }
            }
        }
        .id(generation)
        .environment(session)
        .environment(network)
        .tint(.accentColor)
        .overlay { if phase != .active { PrivacyCover() } }
        .onChange(of: phase) { _, next in
            if next == .background { lock() }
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
                UnlockView()
            }
        }
    }

    private func lock() {
        session.lock()
        generation += 1
        tab = .now
    }
}

struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            Label("Лучина", systemImage: "flame.fill").font(.title.bold())
        }
    }
}

struct UnlockView: View {
    @Environment(Session.self) private var session
    var body: some View {
        ContentUnavailableView {
            Label("Личные данные", systemImage: "lock.shield")
        } description: {
            Text(session.error ?? "Семейный план, точки и запасы хранятся на этом iPhone. Для доступа подтвердите свою личность.")
        } actions: {
            Button("Открыть") { Task { await session.unlock() } }
                .buttonStyle(.borderedProminent).controlSize(.large).disabled(session.opening)
        }
    }
}

struct Editor<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    let title: String
    var valid = true
    let save: () -> Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationStack {
            Form {
                if let error = session.error { Text(error).foregroundStyle(.red) }
                content()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить", systemImage: "checkmark") {
                        if save() { dismiss() }
                    }.disabled(!valid)
                }
            }
        }
        .overlay { if phase != .active { PrivacyCover() } }
        .onDisappear { session.error = nil }
    }
}

struct UrgentButton: View {
    @State private var urgent = false
    var body: some View {
        Button("Срочно") { urgent = true }
            .tint(.red).bold()
            .sheet(isPresented: $urgent) {
                NavigationStack {
                    KnowledgeView()
                        .navigationTitle("Срочно")
                        .toolbar {
                            Button("Закрыть", systemImage: "xmark") { urgent = false }
                        }
                }
            }
    }
}
