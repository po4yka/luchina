import SwiftUI

/// One line of a mode on Now. `docs/SPECIFICATION.md` has the table of the modes.
enum Priority: CaseIterable {
    case readiness, expiring, updates
    case nextDay, battery, downloads, cash, confirmation, threats
    case channels, exchange, family, contacts, points
    case water, food, medicines, guides
    case gathering, people, route, documents, things

    /// A private line is visible only with an unlocked plan.
    var isPrivate: Bool {
        switch self {
        case .readiness, .updates, .battery, .downloads, .channels, .guides, .things, .threats: false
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
        case .threats: app.text("Prepare for a threat", table: "Checklists")
        }
    }
}

enum OutageGroup: CaseIterable {
    case danger, first, prolonged, backup, restored, preparation

    var ids: [String] {
        switch self {
        case .danger: ["medical-devices-without-power", "electrical-fire", "electricity-water", "electric-shock",
                       "power-line-down", "carbon-monoxide", "battery-fire", "battery-warning", "storage-fire"]
        case .first: ["power-cut", "local-outage", "stuck-in-lift"]
        case .prolonged: ["light-and-heat-without-power", "fridge-without-power", "cold-medicines", "insulin-outage",
                          "cook-without-power", "outage-communications"]
        case .backup: ["backfeed", "generator-safety", "generator-fuel", "power-station", "ups", "power-bank",
                       "extension-cords", "vehicle-charging", "solar-outage"]
        case .restored: ["power-restored", "food-after-power-cut"]
        case .preparation: ["outage-plan", "power-budget", "power-saving", "carbon-monoxide-prevention"]
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .danger: app.text("Immediate danger", table: "Outage")
        case .first: app.text("First steps", table: "Outage")
        case .prolonged: app.text("Long outage", table: "Outage")
        case .backup: app.text("Backup power", table: "Outage")
        case .restored: app.text("Power restored", table: "Outage")
        case .preparation: app.text("Prepare in advance", table: "Outage")
        }
    }

    func visible(in catalog: [Guide]) -> [Guide] {
        ids.compactMap { id in catalog.first { $0.id == id } }
    }
}

extension Mode {
    var priorities: [Priority] {
        switch self {
        case .normal: [.readiness, .expiring, .updates]
        case .preparing: [.threats, .nextDay, .battery, .downloads, .cash, .confirmation]
        case .offline: [.channels, .guides, .exchange, .family, .contacts, .points]
        case .blackout: [.battery, .water, .food, .medicines, .guides]
        case .evacuating: [.guides, .gathering, .people, .route, .documents, .things]
        }
    }

    /// The guides that apply to the mode. A withdrawn guide is not in the library, so it does not show here.
    var guides: [String] {
        switch self {
        case .blackout: OutageGroup.allCases.flatMap(\.ids)
        case .evacuating: ["evacuate-or-shelter", "leave-now", "cannot-evacuate", "evacuation", "travel-food", "family-separated", "meeting-point", "share-status"]
        case .offline: ["no-communication", "offline-communication", "overloaded-networks", "missed-check-in", "meeting-point", "share-status",
                        "short-message", "verify-alert", "offline-phone"]
        case .normal, .preparing: []
        }
    }

    func availableGuides(in catalog: [Guide]) -> [Guide] {
        let selection = guides
        return catalog.filter { selection.contains($0.id) }
    }

    /// The result of a check that the user started. This is only a suggestion: the user changes the mode.
    /// An outage or an evacuation is more important than the network.
    func suggestsOffline(_ conclusion: Connectivity?) -> Bool {
        guard self == .normal || self == .preparing, let conclusion else { return false }
        return [.noPath, .noneRespond, .namesFail].contains(conclusion)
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
    @ViewBuilder let content: (Household) -> Content

    var body: some View {
        if let plan = session.household {
            content(plan)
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

/// A row that opens another tab.
struct OtherTabLabel: View {
    let label: DetailLabel

    var body: some View {
        HStack {
            label
            Image(systemName: "arrow.up.forward").font(.footnote).foregroundStyle(.secondary).accessibilityHidden(true)
        }.contentShape(.rect)
    }
}

/// The way to the first meeting point. Without a map or coordinates, the row tells what is missing.
struct MeetingRouteRow: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    let map: MapModel
    @Binding var tab: SectionTab
    let identifier: String

    var body: some View {
        let title = app.text("Route", table: "Experience")
        let point = plan.firstPoint
        if let point, let latitude = point.latitude, let longitude = point.longitude {
            if PackageStore.shared.savedMaps.isEmpty {
                DetailLabel(title: title, detail: app.text("No saved map", table: "Maps"), symbol: "map", color: .secondary)
            } else {
                // The map finds and draws the route, so it also shows the screen of the route.
                Button {
                    map.opening = .route(Destination(name: point.name, coordinate: .init(latitude: latitude, longitude: longitude), isPrivate: true, isMeetingPoint: true))
                    tab = .map
                } label: { OtherTabLabel(label: DetailLabel(title: title, detail: point.name, symbol: "arrow.triangle.turn.up.right.diamond.fill")) }
                    .buttonStyle(.plain).accessibilityIdentifier(identifier)
            }
        } else {
            DetailLabel(title: title, detail: point == nil ? app.text("Set a meeting point") : app.text("No coordinates"), symbol: "map", color: .secondary)
        }
    }
}

/// The lines of the selected mode.
struct ModeSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(NetworkCheck.self) private var network
    @Binding var tab: SectionTab
    let mode: Mode
    let map: MapModel
    let date: Date
    private var store: PackageStore { .shared }

    private var hidden: [Priority] { session.household == nil ? mode.priorities.filter(\.isPrivate) : [] }
    @State private var prepared: GuideSelection?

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
            BatteryBudgetCard()
            if mode == .blackout { PowerPlannerLink() }
        case .downloads:
            link(item, store.transfers.isEmpty ? app.text("Installed — \(store.installed.count)", table: "Experience")
                : app.text("Not complete — \(store.transfers.count)", table: "Experience"), "arrow.down.circle") { PackagesView() }
        case .channels:
            link(item, network.detail(app), "antenna.radiowaves.left.and.right") { NetworkView() }
        case .guides:
            let selection = GuideSelection(app: app, revision: store.guideRevision)
            let catalog = prepared == selection ? Guide.catalog(app) : Guide.ready(app)
            if catalog == nil { GuidesLoading { prepared = selection }.id(selection) }
            if mode == .blackout {
                ForEach(OutageGroup.allCases, id: \.self) { group in
                    let cards = group.visible(in: catalog ?? [])
                    if !cards.isEmpty {
                        Text(group.title(app)).font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(cards) { card in guideRow(card) }
                    }
                }
            } else {
                ForEach(mode.availableGuides(in: catalog ?? [])) { card in guideRow(card) }
            }
        case .things: ChecklistLink(id: ChecklistCatalog.leavingHome, identifier: "now.things")
        case .threats: ForEach(ChecklistCatalog.threats, id: \.self) { ChecklistLink(id: $0, identifier: "now.checklist.\($0)") }
        default: EmptyView()
        }
    }

    private func guideRow(_ card: Guide) -> some View {
        NavigationLink { GuideView(guide: card) } label: {
            DetailLabel(title: card.title, detail: card.stepSummary(app), symbol: card.icon,
                        color: card.urgency == .immediate ? .red : .blue)
        }.accessibilityIdentifier("now.guide.\(card.id)")
    }

    @ViewBuilder private func privateRow(_ item: Priority, _ plan: Household) -> some View {
        switch item {
        case .expiring:
            let count = plan.attentionCount(at: date, app: app) + plan.dueChecks(ChecklistCatalog.current(), at: date).count
            link(item, count == 0 ? app.text("No items") : app.text("Needs attention") + " · " + String(count), count == 0 ? "checkmark.circle" : "exclamationmark.triangle") {
                PlanGate { _ in ReviewView() }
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
            let count = plan.medicines.count(where: \.hasStock)
            NavigationLink { PlanGate { _ in MedicineCabinet(outage: true) } } label: {
                DetailLabel(title: item.title(app), detail: count == 0 ? app.text("No items") : String(count), symbol: "pills")
            }.accessibilityIdentifier("cabinet.outage")
        case .route: MeetingRouteRow(plan: plan, map: map, tab: $tab, identifier: "now.route")
        case .documents:
            link(item, app.text("Saved — \((plan.documents ?? []).count)", table: "Experience"), "doc.on.doc") { PlanGate { _ in DocumentsView() } }
        case .readiness, .battery, .downloads, .channels, .guides, .things, .threats: EmptyView()
        }
    }

    private func supply(_ kind: Category, _ plan: Household) -> some View {
        let value = plan.report(at: date).known.first { $0.resource == kind.resource }
        let entry = plan.stocks[kind]
        return Button { tab = .stocks } label: {
            OtherTabLabel(label: DetailLabel(title: kind.title(app), detail: value.map { app.days(Int($0.days)) + (entry.map { " · " + app.text("Updated \($0.updated.formatted(.dateTime.day().month().year().locale(app.locale)))") } ?? "") }
                ?? plan.missingEstimate(kind, app), symbol: kind.icon, color: kind.color))
        }.buttonStyle(.plain).accessibilityIdentifier("now.supply.\(kind.rawValue)")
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
