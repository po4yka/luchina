import Foundation

enum StockGroup: String, Codable, CaseIterable, Identifiable {
    case water, food, power, fuel, hygiene, baby, pets, equipment, other
    var id: Self { self }

    var category: Category? { Category(rawValue: rawValue) }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .water: app.text("Water")
        case .food: app.text("Food")
        case .power: app.text("Power")
        case .fuel: app.text("Fuel")
        case .hygiene: app.text("Hygiene")
        case .baby: app.text("Baby supplies")
        case .pets: app.text("Pet supplies")
        case .equipment: app.text("Equipment")
        case .other: app.text("Other")
        }
    }

    var units: [StockUnit] {
        switch self {
        case .water: [.litre]
        case .food: [.serving]
        case .power: [.wattHour]
        default: StockUnit.allCases
        }
    }
}

enum StockUnit: String, Codable, CaseIterable {
    case piece, kilogram, litre, serving, wattHour
    func title(_ app: AppLocale) -> String {
        switch self {
        case .piece: app.text("pcs")
        case .kilogram: app.text("kg")
        case .litre: app.text("L")
        case .serving: app.text("servings")
        case .wattHour: app.text("Wh")
        }
    }
}

extension AppLocale {
    func quantity(_ value: Double) -> String {
        value.formatted(.number.grouping(.never).precision(.fractionLength(0 ... 3)).locale(locale))
    }

    func days(_ count: Int) -> String { text("\(count) d") }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    func stockNumber(_ app: AppLocale) -> Double? {
        guard let value = number(in: app.locale), value.isStockNumber else { return nil }
        return value
    }
}

extension Double {
    var isStockNumber: Bool {
        (0 ... 1_000_000_000).contains(self) && (self * 1000).rounded() / 1000 == self
    }
}

struct StockItem: Codable, Hashable {
    var name: String
    var group: StockGroup
    var unit: StockUnit

    func title(_ app: AppLocale) -> String { name.isEmpty ? group.title(app) : name }
    var valid: Bool { group.units.contains(unit) && (!name.trimmed.isEmpty || group.category != nil) }
}

struct Movement: Identifiable, Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        case receipt, use, disposal
        func title(_ app: AppLocale) -> String {
            switch self {
            case .receipt: app.text("Receipt")
            case .use: app.text("Use")
            case .disposal: app.text("Disposal")
            }
        }
    }

    let id: UUID
    let kind: Kind
    let amount: Double
    let date: Date

    init(_ kind: Kind, amount: Double, date: Date = .now) {
        id = UUID()
        self.kind = kind
        self.amount = amount
        self.date = date
    }
}

struct Batch: Identifiable, Codable, Equatable {
    let id: UUID
    var item: StockItem
    var place: String
    var expires: ExpirationDay?
    var reviewed: Date
    private(set) var history: [Movement]

    init(item: StockItem, place: String, expires: ExpirationDay?, amount: Double, date: Date = .now) {
        id = UUID()
        self.item = item
        self.place = place
        self.expires = expires
        reviewed = date
        history = [Movement(.receipt, amount: amount, date: date)]
    }

    /// A batch is the receipt of one lot. Replenishment creates a separate lot.
    private var balance: Double? {
        guard let first = history.first, first.kind == .receipt, first.amount.isStockNumber else { return nil }
        var remaining = Int64((first.amount * 1000).rounded())
        for operation in history.dropFirst() {
            guard operation.kind != .receipt, operation.amount.isStockNumber, operation.amount > 0 else { return nil }
            remaining -= Int64((operation.amount * 1000).rounded())
            guard remaining >= 0 else { return nil }
        }
        return Double(remaining) / 1000
    }

    var amount: Double { balance ?? 0 }
    var valid: Bool { item.valid && balance != nil && Set(history.map(\.id)).count == history.count }

    mutating func withdraw(_ kind: Movement.Kind, amount: Double, at date: Date = .now) throws {
        guard kind != .receipt, amount.isStockNumber, amount > 0, amount <= self.amount else { throw VaultError.corrupted }
        history.append(Movement(kind, amount: amount, date: date))
        reviewed = date
    }

    func attention(at date: Date, interval: Int, app: AppLocale) -> String? {
        guard amount > 0 else { return nil }
        if let days = expires?.inclusiveDays(from: date), days <= ExpirationDay.warningDays {
            return days == 0 ? app.text("Expired") : app.text("Expires soon")
        }
        if let next = Calendar.current.date(byAdding: .day, value: interval, to: reviewed), next <= date {
            return app.text("Review overdue")
        }
        return nil
    }
}

struct Purchase: Identifiable, Codable, Equatable {
    var id = UUID()
    var item: StockItem
    var amount: Double
    var cost: Double?
    var currency: String?
    var bought = false
    /// Linked quantities cover part of the current gap until receipt or removal.
    var linked = false

    var valid: Bool {
        item.valid && amount.isStockNumber && amount > 0 &&
            (!linked || item.group.category != nil) &&
            ((cost == nil && currency == nil) || (cost?.isStockNumber == true && currency?.wholeMatch(of: /[A-Z]{3}/) != nil))
    }
}

/// What the user confirmed for a barcode. It has no date, because each package has its own.
struct KnownProduct: Codable, Equatable, Identifiable {
    let code: String
    var item: StockItem
    var amount: Double
    var id: String { code }

    var valid: Bool { ProductCode.normalized(code) == code && item.valid && amount.isStockNumber && amount > 0 }
}

struct ConsumerRate: Codable, Equatable, Identifiable {
    /// The ID of a member or a pet.
    let id: UUID
    let value: Double
}

/// Rates by position from versions 3 and 4. A position does not identify a person.
struct PositionalUse: Codable, Equatable {
    let people: [Double]
    let pets: [Double]
    var needsReview: Bool?

    var valid: Bool {
        (1 ... 99).contains(people.count) && pets.count <= 99 &&
            (people + pets).allSatisfy(\.isStockNumber) && (people + pets).contains { $0 > 0 }
    }
}

struct IndividualUse: Codable, Equatable {
    var rates: [ConsumerRate]
    var needsReview: Bool?
    /// Old rates without a certain match. The rate form shows them until the next save.
    var unlinked: PositionalUse?

    var valid: Bool {
        if let unlinked { return rates.isEmpty && needsReview == true && unlinked.valid }
        return (1 ... 198).contains(rates.count) && Set(rates.map(\.id)).count == rates.count &&
            rates.allSatisfy(\.value.isStockNumber) && rates.contains { $0.value > 0 }
    }
}

struct Inventory: Codable, Equatable {
    var target = 3
    var reviewDays = 30
    var batches: [Batch] = []
    var purchases: [Purchase] = []
    var individual: [Category: IndividualUse] = [:]
    /// No value before the user saves the first barcode.
    private(set) var products: [KnownProduct]?

    var valid: Bool {
        return (1 ... 365).contains(target) && (1 ... 365).contains(reviewDays) &&
            batches.allSatisfy(\.valid) && purchases.allSatisfy(\.valid) &&
            Set(batches.map(\.id)).count == batches.count &&
            Set(purchases.map(\.id)).count == purchases.count &&
            products?.allSatisfy(\.valid) != false && Set((products ?? []).map(\.code)).count == (products ?? []).count &&
            individual.allSatisfy { $0.key != .medicine && $0.key != .cash && $0.value.valid }
    }

    func product(_ code: String) -> KnownProduct? { products?.first { $0.code == code } }

    mutating func remember(_ product: KnownProduct) {
        forget(product.code)
        products = (products ?? []) + [product]
    }

    mutating func forget(_ code: String) {
        products?.removeAll { $0.code == code }
        if products?.isEmpty == true { products = nil }
    }

    mutating func receive(_ id: UUID, place: String, expires: ExpirationDay?) throws {
        guard let index = purchases.firstIndex(where: { $0.id == id && $0.bought && $0.valid }) else {
            throw VaultError.corrupted
        }
        let row = purchases.remove(at: index)
        batches.append(Batch(item: row.item, place: place, expires: expires, amount: row.amount))
    }

    func shopping(_ report: Readiness) -> [Purchase] {
        purchases + suggestions(report)
    }

    func suggestions(_ report: Readiness) -> [Purchase] {
        StockGroup.allCases.compactMap { group -> Purchase? in
            guard let kind = group.category,
                  let coverage = report.known.first(where: { $0.resource == kind.resource }) else { return nil }
            var remaining = coverage.shortfallMilli
            for row in purchases where row.linked && row.item.group == group {
                remaining -= min(remaining, UInt64((row.amount * 1000).rounded()))
            }
            guard remaining > 0 else { return nil }
            let item = StockItem(name: "", group: group, unit: group.units[0])
            return Purchase(item: item, amount: Double(remaining) / 1000, linked: true)
        }
    }
}

extension Household {
    func reviewCategories(at date: Date) -> [Category] {
        Category.allCases.filter { kind in
            guard let entry = stocks[kind] else { return false }
            if let days = entry.expires?.inclusiveDays(from: date), days <= ExpirationDay.warningDays { return true }
            guard let next = Calendar.current.date(byAdding: .day, value: inventory.reviewDays, to: entry.updated) else { return false }
            return next <= date
        }
    }
}
