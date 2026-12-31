import Foundation

/// The parts of the plan that the user can take separately. People and contact times refer to each other.
enum PlanPart: String, CaseIterable, Identifiable {
    case people, contacts, points, rules
    var id: Self { self }
}

/// The shared part of the plan. It has no supplies, medicines, reports, devices or keys.
struct Agreement: Codable, Equatable {
    let revision: PlanRevision
    let city: String
    let members: [Member]
    let pets: [Pet]
    let groups: [FamilyGroup]
    let contacts: [TrustedContact]
    let windows: [ContactWindow]
    let windowNote: String
    let rules: [MissedRule]
    let points: [MeetingPoint]

    init(_ plan: Household) {
        revision = plan.revision
        city = plan.city
        // Consent to share a location is a choice on the iPhone of that person. Each home counts its own supplies.
        members = plan.members.map { member in
            var member = member
            member.sharesLocation = false
            member.sharesSupplies = true
            return member
        }
        pets = plan.pets
        groups = plan.groups
        contacts = plan.contacts
        // Each iPhone sets these dates locally.
        windows = plan.windows.map { window in
            var window = window
            window.agreed = .distantPast
            window.joined = [:]
            window.missed = [:]
            return window
        }
        windowNote = plan.windowNote
        rules = plan.rules
        points = plan.points
    }

    var line: PlanLine { revision.line }

    /// A repeated save of the same point changes only its date.
    private var undatedPoints: [MeetingPoint] {
        points.map { point in var point = point; point.updated = .distantPast; return point }
    }

    func matches(_ other: Agreement, in part: PlanPart) -> Bool {
        switch part {
        case .people:
            city == other.city && members == other.members && pets == other.pets && groups == other.groups &&
                windows == other.windows && windowNote == other.windowNote
        case .contacts: contacts == other.contacts
        case .points: undatedPoints == other.undatedPoints
        case .rules: rules == other.rules
        }
    }

    func matches(_ other: Agreement) -> Bool { PlanPart.allCases.allSatisfy { matches(other, in: $0) } }

    /// Checks data from another iPhone in the same way as a saved plan.
    var valid: Bool {
        var plan = Household()
        let part = Set(PlanPart.allCases)
        plan.take(self, part)
        guard let first = members.first else { return false }
        plan.setOwner(first.id)
        return plan.valid && (revision.ancestors ?? []).count <= 64 && (1 ... PlanRevision.last).contains(revision.number) &&
            revision.date?.plausible != false && points.allSatisfy(\.updated.plausible)
    }

    /// A new installation has one member without a name and no plan.
    var isBlank: Bool {
        guard members.count == 1, let first = members.first else { return false }
        var empty = Member()
        empty.id = first.id
        return first == empty && city.isEmpty && pets.isEmpty && groups.isEmpty && contacts.isEmpty && windows.isEmpty &&
            windowNote.isEmpty && rules.isEmpty && points.isEmpty
    }
}

extension PlanRevision {
    /// The number is only for display. The ID identifies the version.
    static let last = 1_000_000

    var line: PlanLine { PlanLine(id: id.data, ancestors: (ancestors ?? []).map(\.data)) }

    static func ancestors(of lines: [PlanLine]) -> [UUID] {
        planAncestors(replaced: lines).compactMap(UUID.init(data:))
    }
}

extension Household {
    func relation(to other: Agreement) -> PlanRelation {
        let relation = comparePlans(local: revision.line, other: other.line)
        return relation == .conflict && Agreement(self).isBlank ? .newer : relation
    }

    /// The plans that still need a decision.
    var openOffers: [PlanOffer] {
        (exchange?.offers ?? []).filter { [.newer, .conflict].contains(relation(to: $0.agreement)) }
    }

    mutating func offer(_ offer: PlanOffer) throws {
        if let known = exchange?.offers.first(where: { $0.peer == offer.peer }), known.counter > offer.counter { return }
        exchange?.offers.removeAll { $0.peer == offer.peer }
        guard [.newer, .conflict].contains(relation(to: offer.agreement)) else { return }
        guard offer.agreement.matches(Agreement(self)) else {
            exchange?.offers.append(offer)
            return
        }
        // Two people made the same change. Both iPhones select the same version without a question.
        let lines = [revision.line, offer.agreement.line]
        let old = revision
        if offer.agreement.revision.id.uuidString < revision.id.uuidString { revision = offer.agreement.revision }
        revision.number = max(old.number, offer.agreement.revision.number)
        revision.ancestors = PlanRevision.ancestors(of: lines).filter { $0 != revision.id }
        moveConfirmations(from: old.id)
    }

    /// The text is the same, so a confirmation stays valid.
    private mutating func moveConfirmations(from old: UUID) {
        confirmations = confirmations.map { item in
            item.revision == old
                ? PlanConfirmation(id: item.id, member: item.member, revision: revision.id, number: revision.number, date: item.date, source: item.source)
                : item
        }
    }

    /// The person who uses this iPhone must be in the plan. The offered plan can have another ID for this person.
    func canTakePeople(from offer: PlanOffer) -> Bool {
        let people = offer.agreement.members.map(\.id)
        return me.map(people.contains) == true || exchange?.peer(offer.peer).map { people.contains($0.knowsMeAs) } == true
    }

    /// Takes the selected parts. The plan that remains replaces both earlier plans.
    mutating func resolve(_ offer: PlanOffer, taking parts: Set<PlanPart>, at date: Date = .now) throws {
        guard openOffers.contains(offer) else { throw ExchangeError.planReplaced }
        let other = offer.agreement
        let mine = Agreement(self)
        let relation = relation(to: other)
        if parts.contains(.people), !mine.matches(other, in: .people) {
            guard canTakePeople(from: offer) else { throw ExchangeError.planWithoutMe }
            if let me, !other.members.contains(where: { $0.id == me }), let peer = exchange?.peer(offer.peer) { replaceMember(me, with: peer.knowsMeAs) }
        }
        take(other, parts, at: date)
        let result = Agreement(self)
        let lines = mine.isBlank ? [other.line] : [other.line, mine.line]
        if result.matches(other) {
            revision = other.revision
            if relation == .conflict { revision.ancestors = PlanRevision.ancestors(of: lines).filter { $0 != other.revision.id } }
        } else {
            revision = PlanRevision(number: min(PlanRevision.last, max(mine.revision.number, other.revision.number) + 1), date: date,
                                    ancestors: PlanRevision.ancestors(of: lines))
        }
        if result.matches(mine) { moveConfirmations(from: mine.revision.id) }
        exchange?.offers.removeAll { $0.id == offer.id }
    }

    /// Keeps the values that belong to this iPhone.
    fileprivate mutating func take(_ other: Agreement, _ parts: Set<PlanPart>, at date: Date = .now) {
        if parts.contains(.people) {
            let sharing = Set(members.filter(\.sharesLocation).map(\.id))
            let apart = Set(members.filter { !$0.sharesSupplies }.map(\.id))
            let known = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            let left = Set(members.map(\.id) + pets.map(\.id)).subtracting(other.members.map(\.id) + other.pets.map(\.id))
            for id in left { removeMember(id); removePet(id) }
            city = other.city
            var people = other.members
            for index in people.indices {
                people[index].sharesLocation = sharing.contains(people[index].id)
                // A new person counts until the user changes it here. A person who is left out would make the supplies look larger.
                people[index].sharesSupplies = !apart.contains(people[index].id)
            }
            if !people.contains(where: \.sharesSupplies), !people.isEmpty { people[people.firstIndex { $0.id == me } ?? 0].sharesSupplies = true }
            members = people
            pets = other.pets
            groups = other.groups
            windows = other.windows.map { window in
                var window = window
                // A new schedule starts now, as in the editor. Its earlier times are not missed contacts.
                window.agreed = known[window.id].flatMap { window.hasSameSchedule(as: $0) ? $0.agreed : nil } ?? date
                window.joined = known[window.id]?.joined ?? [:]
                window.missed = known[window.id]?.missed ?? [:]
                return window
            }
            windowNote = other.windowNote
        }
        if parts.contains(.contacts) { contacts = other.contacts }
        if parts.contains(.points) { points = other.points }
        if parts.contains(.rules) { rules = other.rules }
    }

    /// The same person can have another ID in the plan of the person who sent the invitation.
    mutating func replaceMember(_ old: UUID, with new: UUID) {
        for index in history.indices { history[index].replaceMember(old, with: new) }
        inventory.individual = inventory.individual.mapValues { use in
            var use = use
            if use.rates.contains(where: { $0.id == old }) { use.rates.removeAll { $0.id == new } }
            use.rates = use.rates.map { $0.id == old ? ConsumerRate(id: new, value: $0.value) : $0 }
            return use
        }
        for index in devices.indices where devices[index].owner == old { devices[index].owner = new }
        for index in medicines.indices where medicines[index].ownerID == old { medicines[index].ownerID = new }
        for index in members.indices where members[index].id == old { members[index].id = new }
        for index in pets.indices where pets[index].caregiver == old { pets[index].caregiver = new }
        for index in groups.indices { groups[index].members = groups[index].members.map { $0 == old ? new : $0 } }
        confirmations = confirmations.map { item in
            item.member == old
                ? PlanConfirmation(id: item.id, member: new, revision: item.revision, number: item.number, date: item.date, source: item.source)
                : item
        }
    }
}
