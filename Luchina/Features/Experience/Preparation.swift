import Network
import SwiftUI

/// The size of the optional packages that the user plans for. `docs/SPECIFICATION.md` has the budgets.
enum StorageLevel: String, CaseIterable, Identifiable {
    case essential, personal, prepared, extended, expedition
    var id: Self { self }

    /// The upper limit of the budget. The last level has no limit, so this is the start of its open range.
    var bytes: Int64 {
        switch self {
        case .essential: 500_000_000
        case .personal: 5_000_000_000
        case .prepared: 15_000_000_000
        case .extended: 80_000_000_000
        case .expedition: 150_000_000_000
        }
    }

    /// The free storage for the rest of the budget and for the work of iOS.
    @MainActor static func need(_ level: Self?, used: Int64) -> Int64 { max(0, (level?.bytes ?? 0) - used) + PackageStore.reserve }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .essential: app.text("Essential", table: "Experience")
        case .personal: app.text("Personal", table: "Experience")
        case .prepared: app.text("Prepared", table: "Experience")
        case .extended: app.text("Extended", table: "Experience")
        case .expedition: app.text("Expedition", table: "Experience")
        }
    }

    func content(_ app: AppLocale) -> String {
        switch self {
        case .essential: app.text("Built-in guides and tools", table: "Experience")
        case .personal: app.text("Local map and more guides", table: "Experience")
        case .prepared: app.text("Country map, routes and reference books", table: "Experience")
        case .extended: app.text("Several countries and a library", table: "Experience")
        case .expedition: app.text("Large archives and more maps", table: "Experience")
        }
    }
}

enum PreparationStep: CaseIterable {
    case household, contact, point, size, secondPhone, rehearsal

    /// `nil` if the plan is locked, because the app then does not know.
    func isDone(plan: Household?, level: StorageLevel?, rehearsal: Date?) -> Bool? {
        switch self {
        case .household: plan.map { $0.members.count > 1 }
        case .contact: plan.map { $0.contacts.contains { $0.anotherRegion && $0.valid } }
        case .point: plan.map { !$0.points.isEmpty }
        case .size: level != nil
        case .secondPhone: plan.map { !($0.exchange?.active ?? []).isEmpty }
        case .rehearsal: rehearsal != nil
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .household: app.text("Household members")
        case .contact: app.text("Contact in another region")
        case .point: app.text("First meeting point", table: "Experience")
        case .size: app.text("Package size", table: "Experience")
        case .secondPhone: app.text("Second iPhone", table: "Experience")
        case .rehearsal: app.text("Offline rehearsal", table: "Experience")
        }
    }

    func detail(_ app: AppLocale) -> String {
        switch self {
        case .household: app.text("Add the people who use the same plan.", table: "Experience")
        case .contact: app.text("Select a person who lives outside your area and can pass on news.", table: "Experience")
        case .point: app.text("Agree where you meet if you cannot call.", table: "Experience")
        case .size: app.text("Select how much storage the packages can use.", table: "Experience")
        case .secondPhone: app.text("Connect the iPhone of a family member for exchange without internet.", table: "Experience")
        case .rehearsal: app.text("Try the app without a connection.", table: "Experience")
        }
    }
}

/// The optional setup. The user can do the steps in any order and leave at any time.
struct PreparationView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @AppStorage(PublicSettings.storageLevel, store: PublicSettings.store) private var level: StorageLevel?
    @State private var rehearsal: Date?

    var body: some View {
        List {
            Section {
                ForEach(PreparationStep.allCases, id: \.self) { step in
                    let done = step.isDone(plan: session.household, level: level, rehearsal: rehearsal)
                    let state = done.map { $0 ? app.text("Done") : app.text("Not done", table: "Experience") } ?? app.text("Locked")
                    NavigationLink { screen(step) } label: {
                        DetailLabel(title: step.title(app), detail: state + " · " + step.detail(app),
                                    symbol: done == true ? "checkmark.circle.fill" : done == nil ? "lock.fill" : "circle", color: done == true ? .green : .secondary)
                    }.accessibilityIdentifier("prepare.\(step)")
                }
            } footer: {
                Text(app.text("Each step is optional. The plan stays on this iPhone.", table: "Experience"))
            }
            NavigationLink { SatelliteView() } label: {
                DetailLabel(title: app.text("Satellite connection", table: "Satellite"),
                            detail: app.text("Check before a trip what works without mobile coverage.", table: "Satellite"), symbol: "antenna.radiowaves.left.and.right")
            }.accessibilityIdentifier("prepare.satellite")
            NavigationLink { QuakeRoomsView() } label: {
                DetailLabel(title: app.text("Earthquake check", table: "Quake"),
                            detail: app.text("Look for things in your rooms that can fall.", table: "Quake"), symbol: "checklist")
            }.accessibilityIdentifier("prepare.quake")
        }
        .onAppear { rehearsal = PublicSettings.date(PublicSettings.rehearsalDate) }
        .navigationTitle(app.text("Get ready", table: "Experience"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    @ViewBuilder private func screen(_ step: PreparationStep) -> some View {
        switch step {
        case .household: PlanGate { _ in MembersView() }
        case .contact: PlanGate { _ in ContactsView() }
        case .point: PointsScreen()
        case .size: StorageLevelView()
        case .secondPhone: PlanGate { _ in ExchangeView() }
        case .rehearsal: RehearsalView()
        }
    }
}

private struct StorageLevelView: View {
    @Environment(\.appLocale) private var app
    @AppStorage(PublicSettings.storageLevel, store: PublicSettings.store) private var level: StorageLevel?
    private var store: PackageStore { .shared }

    var body: some View {
        let free = store.freeSpace
        let used = store.installed.values.reduce(0) { $0 + $1.manifest.size }
        List {
            Section {
                ForEach(StorageLevel.allCases) { item in
                    Button { level = item } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title(app)).foregroundStyle(.primary)
                                Text(item.content(app)).font(.subheadline).foregroundStyle(.secondary)
                                Text(item == .expedition ? app.text("\(app.bytes(item.bytes)) or more", table: "Experience") : app.text("Up to \(app.bytes(item.bytes))", table: "Experience"))
                                    .font(.subheadline).foregroundStyle(.secondary)
                                if free > 0, free < StorageLevel.need(item, used: used) {
                                    Label(app.text("Not enough free storage", table: "Experience"), systemImage: "exclamationmark.triangle").font(.subheadline)
                                }
                            }.fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            if level == item { Image(systemName: "checkmark").foregroundStyle(.tint) }
                        }.frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(level == item ? .isSelected : [])
                    .accessibilityIdentifier("size.\(item.rawValue)")
                }
            } footer: {
                Text((free > 0 ? app.text("Free — \(app.bytes(free))", table: "Experience") : app.text("Free storage is unknown.", table: "Experience")) + "\n"
                    + app.text("The selection is only a budget for the readiness check. It downloads nothing.", table: "Experience"))
            }
            NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView() }
        }
        .navigationTitle(app.text("Package size", table: "Experience"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

enum RehearsalStep: String, CaseIterable {
    case disconnect, guide, tools, map, plan

    static func steps(hasMap: Bool) -> [Self] { allCases.filter { $0 != .map || hasMap } }

    /// The rehearsal is complete only if iOS reports no connection and the user did each step.
    static func canFinish(_ done: Set<String>, hasMap: Bool, offline: Bool?) -> Bool {
        offline == true && steps(hasMap: hasMap).allSatisfy { done.contains($0.rawValue) }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .disconnect: app.text("Turn on Airplane Mode and turn off Wi-Fi", table: "Experience")
        case .guide: app.text("Open Urgent and read one guide", table: "Experience")
        case .tools: app.text("Open one tool, for example the light", table: "Experience")
        case .map: app.text("Open the saved map and find your home", table: "Experience")
        case .plan: app.text("Unlock the plan and find the meeting point", table: "Experience")
        }
    }
}

struct RehearsalView: View {
    @Environment(\.appLocale) private var app
    @State private var failed = false
    private var store: ChecklistStore { .shared }
    @State private var last = PublicSettings.date(PublicSettings.rehearsalDate)
    @State private var offline: Bool?

    var body: some View {
        let hasMap = !PackageStore.shared.savedMaps.isEmpty
        let done = store.done(ChecklistStore.rehearsal)
        List {
            Section {
                DetailLabel(title: app.text("Connection"), detail: connection, symbol: offline == true ? "wifi.slash" : "wifi", color: offline == true ? .green : .secondary)
                    .accessibilityIdentifier("rehearsal.connection")
                ForEach(RehearsalStep.steps(hasMap: hasMap), id: \.self) { step in
                    // The rehearsal needs each step, so a step cannot be "not needed".
                    ChecklistRow(id: "rehearsal.\(step.rawValue)", text: step.title(app), detail: nil, mark: done.contains(step.rawValue) ? .done : nil,
                                 enabled: true, skippable: false) { mark in
                        do { try store.set(mark, item: step.rawValue, in: ChecklistStore.rehearsal) } catch { failed = true }
                    }
                }
                ClearPublicMarks(list: ChecklistStore.rehearsal)
            } footer: {
                Text(app.text("Do not send messages and do not call emergency services during the rehearsal. In Airplane Mode this iPhone cannot receive calls.", table: "Experience"))
            }
            Section {
                Button(app.text("Finish the rehearsal", table: "Experience")) {
                    let now = Date.now
                    PublicSettings.store.set(now, forKey: PublicSettings.rehearsalDate)
                    last = now
                    do { try store.clear(ChecklistStore.rehearsal) } catch { failed = true }
                }
                .disabled(!RehearsalStep.canFinish(done, hasMap: hasMap, offline: offline))
                .accessibilityIdentifier("rehearsal.finish")
            } footer: {
                Text(last.map { app.text("Completed \(app.timestamp($0))", table: "Experience") }
                    ?? app.text("You can finish after all steps while the iPhone has no connection. Then turn off Airplane Mode.", table: "Experience"))
            }
        }
        .publicMarksAlert($failed)
        // This reads the state of the connection. It sends nothing.
        .task { for await path in NWPathMonitor() { offline = path.status != .satisfied } }
        .navigationTitle(app.text("Rehearsal", table: "Experience"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private var connection: String {
        switch offline {
        case true?: app.text("No active connection")
        case false?: app.text("The iPhone has a connection", table: "Experience")
        case nil: app.text("Unknown")
        }
    }
}
