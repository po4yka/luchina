import SwiftUI

/// A record of the unlocked plan. The app makes it from the plan for each search and never saves it.
struct PlanRecord: Identifiable, Equatable {
    enum Target: Hashable {
        case members, contacts, points, medicines, home, belongings, quake
        case batch(UUID), document(UUID)
    }

    let id: String
    let title: String
    let group: String
    let symbol: String
    let target: Target
    fileprivate var words = ""

    /// Only in memory. The caller must show the result only while the plan is unlocked and visible.
    static func find(_ text: String, in plan: Household, _ app: AppLocale) -> [PlanRecord] {
        let records = all(plan, app).filter { !$0.title.trimmed.isEmpty }
        let index = SearchIndex(entries: records.map {
            SearchEntry(id: $0.id, title: $0.title, names: "", terms: $0.words, translated: "", text: "", urgent: false, general: false)
        }, language: app.language.rawValue)
        let found = Dictionary(records.map { ($0.id, $0) }) { first, _ in first }
        return index.search(query: text).compactMap { found[$0] }
    }

    private static func all(_ plan: Household, _ app: AppLocale) -> [PlanRecord] {
        func words(_ values: String?...) -> String { values.compactMap(\.self).joined(separator: " ") }
        let members = plan.members.filter { !$0.name.trimmed.isEmpty }.map {
            PlanRecord(id: "member.\($0.id)", title: $0.name, group: app.text("Household members"), symbol: "person", target: .members,
                       words: words($0.phone, $0.phone.filter(\.isNumber), $0.duties))
        }
        let pets = plan.pets.filter { !$0.name.trimmed.isEmpty }.map {
            PlanRecord(id: "pet.\($0.id)", title: $0.name, group: app.text("Pets", table: "Family"), symbol: "pawprint", target: .members, words: $0.note)
        }
        let contacts = plan.contacts.map {
            PlanRecord(id: "contact.\($0.id)", title: $0.name.trimmed.isEmpty ? $0.phone : $0.name, group: app.text("Trusted contacts", table: "Family"),
                       symbol: "phone", target: .contacts, words: words($0.phone, $0.phone.filter(\.isNumber), $0.note))
        }
        let points = plan.points.map {
            PlanRecord(id: "point.\($0.id)", title: $0.name, group: app.text("Meeting points"), symbol: "mappin.and.ellipse", target: .points)
        }
        let rooms = (plan.rooms ?? []).map {
            PlanRecord(id: "room.\($0.id)", title: $0.title(app), group: app.text("Home plan", table: "Home"), symbol: "square.split.bottomrightquarter", target: .home,
                       words: app.text("Home plan", table: "Home"))
        }
        let medicines = plan.medicines.map {
            PlanRecord(id: "medicine.\($0.id)", title: $0.name, group: app.text("Medicines"), symbol: "pills", target: .medicines,
                       words: words($0.genericName, $0.owner, $0.manufacturer, $0.package, $0.code, $0.place))
        }
        let batches = plan.inventory.batches.filter { $0.amount > 0 }.map {
            PlanRecord(id: "batch.\($0.id)", title: $0.item.title(app), group: app.text("Supplies"), symbol: "shippingbox", target: .batch($0.id),
                       words: words($0.item.group.title(app), $0.place))
        }
        let documents = (plan.documents ?? []).map {
            PlanRecord(id: "document.\($0.id)", title: $0.name, group: app.text("Documents", table: "Documents"), symbol: $0.kind.symbol, target: .document($0.id),
                       words: words($0.kind.title(app), $0.person.map { plan.name(of: $0, app) }))
        }
        let record = plan.belongings ?? BelongingsRecord()
        let things = record.things.map { thing in
            PlanRecord(id: "belonging.\(thing.id)", title: thing.name, group: app.text("Belongings for insurance", table: "Belongings"), symbol: "camera.on.rectangle",
                       target: .belongings, words: words(thing.serial, record.rooms.first { $0.id == thing.room }?.name))
        }
        return members + pets + contacts + points + rooms + medicines + batches + documents + things
    }
}

extension Session {
    /// The plan that the search can read: unlocked and not hidden.
    var searchable: Household? { hidden ? nil : household }
}

/// Opens the screen of a record. After a lock it asks for the identity, and it does not close a screen above it.
struct PlanRecordView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let target: PlanRecord.Target

    var body: some View {
        Group {
            if let plan = session.household {
                switch target {
                case .members: MembersView()
                case .contacts: ContactsView()
                case .points:
                    PointsView(plan: plan).navigationTitle(app.text("Meeting points")).navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                case .medicines: MedicineCabinet()
                case .home: HomePlanView()
                case .quake: QuakeRoomsView()
                case .belongings: BelongingsView()
                case let .batch(id): BatchDetail(id: id)
                case let .document(id): DocumentView(id: id)
                }
            } else {
                UnlockView(tab: .family)
            }
        }
    }
}
