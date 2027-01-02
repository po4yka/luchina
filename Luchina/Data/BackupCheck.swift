import Foundation

struct CheckedBackup {
    let plan: Household
    let created: Date?
    let fileFormat: Int
    let planFormat: Int
    let identity: Data
}

struct BackupCheck: Equatable {
    let date: Date
    let isNewest: Bool

    static func saved(_ identity: Data?, at date: Date, in store: UserDefaults = PublicSettings.store) {
        guard let identity else {
            store.removeObject(forKey: PublicSettings.backupDate)
            store.removeObject(forKey: PublicSettings.backupIdentity)
            return
        }
        store.set(date, forKey: PublicSettings.backupDate)
        store.set(identity, forKey: PublicSettings.backupIdentity)
    }

    static func record(_ identity: Data, at date: Date, in store: UserDefaults = PublicSettings.store) {
        guard isNewest(identity, in: store) || last(in: store)?.isNewest != true else { return }
        store.set(["date": date, "identity": identity] as [String: Any], forKey: PublicSettings.backupCheck)
    }

    static func last(in store: UserDefaults = PublicSettings.store) -> BackupCheck? {
        guard let value = store.dictionary(forKey: PublicSettings.backupCheck),
              let date = value["date"] as? Date, let identity = value["identity"] as? Data else { return nil }
        return BackupCheck(date: date, isNewest: isNewest(identity, in: store))
    }

    static func isNewest(_ identity: Data, in store: UserDefaults = PublicSettings.store) -> Bool {
        store.data(forKey: PublicSettings.backupIdentity) == identity
    }
}

extension Session {
    func check(_ url: URL, code: String, at date: Date = .now, in store: UserDefaults = PublicSettings.store) async throws -> CheckedBackup? {
        let opened = generation
        guard household != nil else { return nil }
        let checked = try await PlanBackup.check(url, code: code)
        guard !Task.isCancelled, household != nil, opened == generation else { return nil }
        BackupCheck.record(checked.identity, at: date, in: store)
        return checked
    }
}

struct PlanDifference: Identifiable, Equatable {
    enum Kind: CaseIterable {
        case members, pets, contacts, points, supplies, medicines, inventory, purchases, documents, belongings, home, checklists, other
    }

    let id: Kind
    private(set) var same = 0
    private(set) var onlyHere = 0
    private(set) var onlyInCopy = 0
    private(set) var older = 0
    private(set) var different = 0

    var isSame: Bool { onlyHere + onlyInCopy + older + different == 0 }
    var isEmpty: Bool { isSame && same == 0 }

    init(_ id: Kind) { self.id = id }

    fileprivate init<Item: Identifiable & Equatable>(_ id: Kind, _ here: [Item]?, _ copy: [Item]?, date: (Item) -> Date? = { _ in nil }) {
        self.id = id
        add(here, copy, date: date)
    }

    fileprivate mutating func add<Item: Identifiable & Equatable>(_ here: [Item]?, _ copy: [Item]?, date: (Item) -> Date? = { _ in nil }) {
        func items(_ list: [Item]?) -> [Item.ID: Item] { Dictionary((list ?? []).map { ($0.id, $0) }) { first, _ in first } }
        add(items(here), items(copy), date: date)
    }

    fileprivate mutating func add<ID: Hashable, Item: Equatable>(_ here: [ID: Item], _ copy: [ID: Item], date: (Item) -> Date? = { _ in nil }) {
        onlyInCopy += copy.keys.count { here[$0] == nil }
        for (id, item) in here {
            guard let other = copy[id] else { onlyHere += 1; continue }
            if item == other { same += 1 }
            else if let current = date(item), let saved = date(other), saved < current { older += 1 }
            else { different += 1 }
        }
    }
}

extension Household {
    private struct Estimate: Equatable {
        let stock: Stock
        let use: IndividualUse?
    }

    private var estimates: [String: Estimate] {
        var values: [String: Estimate] = [:]
        for (kind, stock) in stocks {
            values[kind == .cash ? "cash.\(stock.currency ?? "GEL")" : kind.rawValue] = Estimate(stock: stock, use: inventory.individual[kind])
        }
        for (code, stock) in otherCash ?? [:] { values["cash.\(code)"] = Estimate(stock: stock, use: nil) }
        return values
    }

    private var otherContents: Household {
        var plan = backupContents
        (plan.devices, plan.thisDevice, plan.restoredDate, plan.revision) = ([], Self.noID, nil, PlanRevision(id: Self.noID))
        (plan.members, plan.pets, plan.contacts, plan.points) = ([], [], [], [])
        (plan.stocks, plan.otherCash, plan.medicines) = ([:], nil, [])
        (plan.inventory.batches, plan.inventory.purchases, plan.inventory.individual) = ([], [], [:])
        (plan.documents, plan.belongings, plan.home, plan.rooms, plan.quakeRooms, plan.checklists) = (nil, nil, nil, nil, nil, nil)
        return plan
    }

    private static let noID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))

    func differences(from copy: Household) -> [PlanDifference] {
        func single<Value>(_ value: Value?) -> [Int: Value] { value.map { [0: $0] } ?? [:] }
        var supplies = PlanDifference(.supplies)
        supplies.add(estimates, copy.estimates) { $0.stock.updated }
        var things = PlanDifference(.belongings, belongings?.rooms, copy.belongings?.rooms)
        things.add(belongings?.things, copy.belongings?.things)
        things.add(single(belongings?.event), single(copy.belongings?.event))
        var homePlan = PlanDifference(.home, rooms, copy.rooms)
        homePlan.add(quakeRooms, copy.quakeRooms)
        homePlan.add(single(home), single(copy.home))
        var other = PlanDifference(.other)
        other.add([0: otherContents], [0: copy.otherContents])
        return [
            PlanDifference(.members, members, copy.members),
            PlanDifference(.pets, pets, copy.pets),
            PlanDifference(.contacts, contacts, copy.contacts),
            PlanDifference(.points, points, copy.points) { $0.updated },
            supplies,
            PlanDifference(.medicines, medicines, copy.medicines),
            PlanDifference(.inventory, inventory.batches, copy.inventory.batches) { batch in (batch.history.map(\.date) + [batch.reviewed]).max() },
            PlanDifference(.purchases, inventory.purchases, copy.inventory.purchases),
            PlanDifference(.documents, documents, copy.documents),
            things,
            homePlan,
            PlanDifference(.checklists, checklists, copy.checklists) { $0.checked },
            other,
        ].filter { !$0.isEmpty }
    }
}
