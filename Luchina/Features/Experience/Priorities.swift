import SwiftUI

/// One line of a mode on Now. `docs/SPECIFICATION.md` has the table of the modes.
enum Priority: CaseIterable {
    case readiness, expiring, updates
    case nextDay, battery, downloads, cash, confirmation
    case channels, exchange, family, contacts, points
    case water, food, medicines, guides
    case gathering, people, route, documents, things

    /// A private line is visible only with an unlocked plan.
    var isPrivate: Bool {
        switch self {
        case .readiness, .updates, .battery, .downloads, .channels, .guides: false
        default: true
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .readiness: app.text("Readiness check", table: "Experience")
        case .expiring: app.text("Review and reminders")
        case .updates: app.text("Updates", table: "Experience")
        case .nextDay: app.text("Next 24 hours", table: "Experience")
        case .battery: app.text("iPhone battery")
        case .downloads: app.text("Offline packages", table: "Packages")
        case .cash: app.text("Cash")
        case .confirmation: app.text("Plan confirmation", table: "Family")
        case .channels: app.text("Communication")
        case .exchange: app.text("Trusted iPhones", table: "Exchange")
        case .family: app.text("Family status", table: "Family")
        case .contacts: app.text("Trusted contacts", table: "Family")
        case .points: app.text("Meeting points")
        case .water: app.text("Water")
        case .food: app.text("Food")
        case .medicines: app.text("Check medicine storage")
        case .guides: app.text("Guides")
        case .gathering: app.text("Meeting point")
        case .people: app.text("Expected people", table: "Experience")
        case .route: app.text("Route", table: "Experience")
        case .documents: app.text("Documents", table: "Documents")
        case .things: app.text("Things to take", table: "Experience")
        }
    }
}

extension Mode {
    var priorities: [Priority] {
        switch self {
        case .normal: [.readiness, .expiring, .updates]
        case .preparing: [.nextDay, .battery, .downloads, .cash, .confirmation]
        case .offline: [.channels, .exchange, .family, .contacts, .points]
        case .blackout: [.battery, .water, .food, .medicines, .guides]
        case .evacuating: [.gathering, .people, .route, .documents, .things, .guides]
        }
    }

    /// The guides that apply to the mode. A guide without a complete review is not in the library, so it does not show here.
    var guides: [String] {
        switch self {
        case .blackout: ["power-cut", "carbon-monoxide-prevention", "generator-safety", "light-and-heat-without-power", "cook-without-power",
                         "fridge-without-power", "medical-devices-without-power"]
        case .evacuating: ["evacuation"]
        case .normal, .preparing, .offline: []
        }
    }

    /// Both sites gave no response to a check that the user started. This is only a suggestion: the user changes the mode.
    /// An outage or an evacuation is more important than the network.
    func suggestsOffline(local: Bool?, foreign: Bool?) -> Bool {
        (self == .normal || self == .preparing) && local == false && foreign == false
    }
}

/// The place on Now that a shortcut or another screen opens.
enum NowDestination: Hashable {
    case shortcut(Shortcut), readiness, preparation
}

/// The state of Now that stays after a lock. It contains no part of the plan.
@Observable @MainActor
final class NowState {
    var destination: NowDestination?
    /// The mode whose suggested action the user declined.
    var declinedAction: Mode?
    /// The time of the network check whose suggestion the user declined.
    var declinedCheck: Date?
}

/// A private screen that opens from a public one. After a lock it asks to unlock and shows no old content.
struct PlanGate<Content: View>: View {
    @Environment(Session.self) private var session
    /// Some screens of the plan have no urgent button of their own.
    var addsUrgent = false
    @ViewBuilder let content: (Household) -> Content

    var body: some View {
        if let plan = session.household {
            if addsUrgent {
                content(plan).toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            } else { content(plan) }
        } else {
            UnlockView(tab: .family).toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        }
    }
}

/// The meeting points outside the map.
struct PointsScreen: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        PlanGate { plan in
            PointsView(plan: plan)
                .navigationTitle(app.text("Meeting points"))
                .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        }
    }
}

extension Household {
    /// The place where the family meets first.
    var firstPoint: MeetingPoint? { points.first { $0.kind == .primary } ?? points.first }
}

/// The lines of the selected mode.
struct ModeSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(NetworkCheck.self) private var network
    @Binding var tab: SectionTab
    let mode: Mode
    let map: MapModel
    let battery: BatteryState
    let date: Date
    private var store: PackageStore { .shared }

    private var hidden: [Priority] { session.household == nil ? mode.priorities.filter(\.isPrivate) : [] }

    var body: some View {
        Section {
            if !hidden.isEmpty {
                Button { Task { await session.unlock(app) } } label: {
                    DetailLabel(title: app.text("Unlock your plan to see more", table: "Experience"),
                                detail: hidden.map { $0.title(app) }.joined(separator: " · "), symbol: "lock.fill")
                }
                .buttonStyle(.plain).disabled(session.opening).accessibilityIdentifier("now.unlock")
            }
            ForEach(mode.priorities.filter { !$0.isPrivate || session.household != nil }, id: \.self) { item in row(item) }
        } header: { Text(app.text("Priorities", table: "Experience")) }
    }

    @ViewBuilder private func row(_ item: Priority) -> some View {
        if let plan = session.household { privateRow(item, plan) }
        switch item {
        case .readiness:
            ReadinessLink(date: date)
        case .updates:
            if store.trust.canDownload {
                link(item, updates, "arrow.down.circle") { PackagesView() }
            }
        case .battery:
            if let text = battery.text(app) { DetailLabel(title: item.title(app), detail: text, symbol: battery.symbol, color: battery.isLow ? .red : .green) }
        case .downloads:
            link(item, store.transfers.isEmpty ? app.text("Installed — \(store.installed.count)", table: "Experience")
                : app.text("Not complete — \(store.transfers.count)", table: "Experience"), "arrow.down.circle") { PackagesView() }
        case .channels:
            link(item, network.detail(app), "antenna.radiowaves.left.and.right") { NetworkView() }
        case .guides:
            ForEach(Guide.catalog(app).filter { mode.guides.contains($0.id) }) { guide in
                NavigationLink { GuideView(guide: guide) } label: {
                    DetailLabel(title: guide.title, detail: app.text("Steps — \(guide.steps.count)"), symbol: guide.icon, color: guide.urgency == .immediate ? .red : .blue)
                }.accessibilityIdentifier("now.guide.\(guide.id)")
            }
        default: EmptyView()
        }
    }

    @ViewBuilder private func privateRow(_ item: Priority, _ plan: Household) -> some View {
        switch item {
        case .expiring:
            let count = plan.attentionCount(at: date, app: app)
            link(item, count == 0 ? app.text("No items") : app.text("Needs attention") + " · " + String(count), count == 0 ? "checkmark.circle" : "exclamationmark.triangle") {
                PlanGate(addsUrgent: true) { _ in ReviewView() }
            }
        case .updates:
            ForEach(plan.openOffers) { offer in
                link(item, app.text("Plans to check", table: "Exchange"), "doc.badge.ellipsis") { PlanGate { _ in OfferView(offer: offer) } }
            }
        case .nextDay:
            let next = plan.nextWindow(at: date).flatMap { $0.time.start <= date.addingTimeInterval(86400) ? $0.time : nil }
            link(item, next.map { app.text("Next contact", table: "Family") + " — " + app.interval($0, in: .current) }
                ?? app.text("No contact time in the next 24 hours", table: "Experience"), "clock") { PlanGate { _ in ContactPlanView() } }
        case .cash: supply(.cash, plan)
        case .water: supply(.water, plan)
        case .food: supply(.food, plan)
        case .confirmation:
            let confirmed = plan.members.count { plan.confirmation(of: $0.id)?.revision == plan.revision.id }
            link(item, app.text("Plan version \(plan.revision.number)", table: "Family") + " · " + app.text("Confirmed by \(confirmed) of \(plan.members.count)", table: "Experience"),
                 "checkmark.seal") { PlanGate { _ in AgreementView() } }
        case .exchange:
            let active = plan.exchange?.active ?? []
            link(item, active.isEmpty ? app.text("No trusted iPhones. You can add one in Family.", table: "Exchange")
                : active.compactMap(\.lastContact).max().map { app.text("Last exchange \(app.timestamp($0))", table: "Exchange") } ?? app.text("No exchange yet", table: "Exchange"),
                 "iphone.badge.checkmark") { PlanGate { _ in ExchangeView() } }
        case .family, .people:
            let others = plan.members.filter { $0.id != plan.me }
            ForEach(others) { member in
                NavigationLink { PlanGate { _ in MemberStatusView(id: member.id) } } label: { MemberStatusLabel(plan: plan, member: member.id, date: date) }
                    .accessibilityIdentifier("now.member")
            }
            if others.isEmpty {
                link(item, app.text("Add the other members of your family.", table: "Family"), "person.2") { PlanGate { _ in MembersView() } }
            }
        case .contacts:
            let count = plan.callable(app).count
            link(item, count == 0 ? (plan.contacts.isEmpty ? app.text("Not set") : app.text("No person in the plan has a phone number.", table: "Experience")) : app.text("With a phone number — \(count)", table: "Experience"), "phone") { TrustedCallView() }
        case .points, .gathering:
            let point = plan.firstPoint
            link(item, point.map { [$0.name, $0.kind?.title(app)].compactMap(\.self).joined(separator: " · ") } ?? app.text("Set a meeting point"), "flag.fill") { PointsScreen() }
        case .medicines:
            if plan.medicines.contains(where: \.hasStock) {
                NavigationLink { PlanGate(addsUrgent: true) { _ in MedicineCabinet(outage: true) } } label: { Label(item.title(app), systemImage: "pills") }
                    .accessibilityIdentifier("cabinet.outage")
            }
        case .route: route(item, plan)
        case .documents:
            link(item, app.text("Saved — \((plan.documents ?? []).count)", table: "Experience"), "doc.on.doc") { PlanGate { _ in DocumentsView() } }
        case .things:
            link(item, app.text("Items in your supplies — \(plan.inventory.batches.count { $0.amount > 0 })", table: "Experience"), "backpack") { PlanGate(addsUrgent: true) { _ in BatchList() } }
        case .readiness, .battery, .downloads, .channels, .guides: EmptyView()
        }
    }

    @ViewBuilder private func route(_ item: Priority, _ plan: Household) -> some View {
        let point = plan.firstPoint
        if let point, let latitude = point.latitude, let longitude = point.longitude {
            if store.savedMaps.isEmpty {
                DetailLabel(title: item.title(app), detail: app.text("No saved map", table: "Maps"), symbol: "map", color: .secondary)
            } else {
                // The map finds and draws the route, so it also shows the screen of the route.
                Button {
                    map.opening = .route(Destination(name: point.name, coordinate: .init(latitude: latitude, longitude: longitude), isPrivate: true))
                    tab = .map
                } label: { otherTab(DetailLabel(title: item.title(app), detail: point.name, symbol: "arrow.triangle.turn.up.right.diamond.fill")) }
                    .buttonStyle(.plain).accessibilityIdentifier("now.route")
            }
        } else {
            DetailLabel(title: item.title(app), detail: point == nil ? app.text("Set a meeting point") : app.text("No coordinates"), symbol: "map", color: .secondary)
        }
    }

    private func supply(_ kind: Category, _ plan: Household) -> some View {
        let value = plan.report(at: date).known.first { $0.resource == kind.resource }
        let entry = plan.stocks[kind]
        return Button { tab = .stocks } label: {
            otherTab(DetailLabel(title: kind.title(app), detail: value.map { app.days(Int($0.days)) + (entry.map { " · " + app.text("Updated \($0.updated.formatted(.dateTime.day().month().year().locale(app.locale)))") } ?? "") }
                ?? plan.missingEstimate(kind, app), symbol: kind.icon, color: kind.color))
        }.buttonStyle(.plain).accessibilityIdentifier("now.supply.\(kind.rawValue)")
    }

    private func otherTab(_ label: DetailLabel) -> some View {
        HStack {
            label
            Image(systemName: "arrow.up.forward").font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
        }.contentShape(.rect)
    }

    private func link(_ item: Priority, _ detail: String, _ symbol: String, @ViewBuilder _ screen: () -> some View) -> some View {
        NavigationLink(destination: screen) { DetailLabel(title: item.title(app), detail: detail, symbol: symbol) }.accessibilityIdentifier("now.\(item)")
    }

    private var updates: String {
        switch store.check {
        case .none: app.text("Not checked. The app checks only when you ask.", table: "Experience")
        case .running: app.text("Checking…")
        case .done: app.text("Available — \(store.available.count)", table: "Experience")
        case let .failed(error): PackagesView.message(error, app)
        }
    }
}

extension Household {
    /// Tells why a category has no estimate. An entered category is not "not set".
    func missingEstimate(_ kind: Category, _ app: AppLocale) -> String {
        guard stocks[kind] != nil else { return app.text("Not set") }
        return hasBatches(kind) ? app.text("Check daily use") : app.text("Add batch")
    }

    /// Supplies, medicines and documents that need a look.
    func attentionCount(at date: Date, app: AppLocale) -> Int {
        reviewCategories(at: date).count + inventory.batches.count { $0.attention(at: date, interval: inventory.reviewDays, app: app) != nil }
            + medicines.count { !$0.warnings(at: date, app: app).isEmpty } + (documents ?? []).count { $0.needsRenewal(at: date) }
    }
}

struct BatteryState: Equatable {
    /// Below zero if iOS does not give the level, for example in the simulator.
    var level: Float = -1
    var state = UIDevice.BatteryState.unknown

    var isLow: Bool { level >= 0 && level < 0.2 && state != .charging }

    @MainActor static var current: Self { Self(level: UIDevice.current.batteryLevel, state: UIDevice.current.batteryState) }

    func text(_ app: AppLocale) -> String? {
        guard level >= 0 else { return nil }
        let value = Double(level).formatted(.percent.precision(.fractionLength(0)).locale(app.locale))
        return switch state {
        case .charging: value + " · " + app.text("Charging", table: "Experience")
        case .full: value
        case .unplugged: value + " · " + app.text("Not charging", table: "Experience")
        default: value
        }
    }

    var symbol: String {
        if state == .charging { return "battery.100percent.bolt" }
        return switch level {
        case ..<0.15: "battery.0percent"
        case ..<0.4: "battery.25percent"
        case ..<0.65: "battery.50percent"
        case ..<0.9: "battery.75percent"
        default: "battery.100percent"
        }
    }
}
