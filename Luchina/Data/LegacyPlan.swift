import Foundation

/// The private plan of versions 1 to 4. Do not change these fields.
struct LegacyHousehold: Decodable {
    private struct Entry: Decodable {
        let id: UUID
        let kind: StatusKind
        let place: String
        let created: Date
    }

    private struct Supplies: Decodable {
        let target: Int
        let reviewDays: Int
        let batches: [Batch]
        let purchases: [Purchase]
        let individual: [Category: PositionalUse]
    }

    private let city: String
    private let people: Int
    private let pets: Int
    private let contact: String
    private let internationalPhone: String?
    private let window: String
    private let hours: Int
    private let fallback: String
    private let points: [MeetingPoint]
    private let history: [Entry]
    private let stocks: [Category: Stock]
    private let otherCash: [String: Stock]?
    private let cabinetData: [Medicine]?
    private let inventoryData: Supplies?

    func upgraded(from version: Int) throws -> Household {
        guard (1 ... 99).contains(people), (0 ... 99).contains(pets), (1 ... 168).contains(hours),
              history.allSatisfy({ [.safe, .help, .moving].contains($0.kind) }),
              version >= 4 ? cabinetData != nil : (cabinetData ?? []).isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        var plan = Household()
        plan.city = city
        plan.members = (0 ..< people).map { _ in Member() }
        plan.pets = (0 ..< pets).map { _ in Pet() }
        // With several people the plan does not say who uses this iPhone.
        plan.devices[0].owner = people == 1 ? plan.members[0].id : nil
        let phone = (internationalPhone ?? "").trimmed
        if !contact.trimmed.isEmpty || !phone.isEmpty {
            plan.contacts = [TrustedContact(name: contact, phone: phone, anotherRegion: true)]
        }
        plan.windowNote = window
        if !fallback.isEmpty || hours != 6 { plan.rules = [MissedRule(hours: hours, action: fallback)] }
        plan.points = points
        plan.history = history.map { entry in
            var report = CheckIn(kind: entry.kind, place: entry.place, created: entry.created, source: .earlier)
            report.id = entry.id
            return report
        }
        plan.stocks = stocks
        plan.otherCash = otherCash
        plan.medicines = cabinetData ?? []
        if version < 3 {
            try plan.migrateStock()
            return plan
        }
        guard let supplies = inventoryData else { throw CocoaError(.fileReadCorruptFile) }
        plan.inventory = Inventory(target: supplies.target, reviewDays: supplies.reviewDays,
                                   batches: supplies.batches, purchases: supplies.purchases)
        for (kind, use) in supplies.individual {
            guard use.valid else { throw CocoaError(.fileReadCorruptFile) }
            // The new members take the positions that the old form showed. A pending review makes the match uncertain.
            guard use.needsReview != true, use.people.count == people, use.pets.count == pets else {
                plan.inventory.individual[kind] = IndividualUse(rates: [], needsReview: true, unlinked: use)
                continue
            }
            let ids = plan.members.map(\.id) + plan.pets.map(\.id)
            plan.inventory.individual[kind] = IndividualUse(
                rates: zip(ids, use.people + use.pets).map { ConsumerRate(id: $0, value: $1) }
            )
        }
        return plan
    }
}
