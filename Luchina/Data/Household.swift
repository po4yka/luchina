import Foundation

enum Category: String, Codable, CaseIterable, Identifiable {
    case water, food, medicine, cash, power
    var id: Self { self }

    var resource: Resource {
        switch self {
        case .water: .water
        case .food: .food
        case .medicine: .medicine
        case .cash: .cash
        case .power: .power
        }
    }

    var title: String {
        switch self {
        case .water: "Вода"
        case .food: "Еда"
        case .medicine: "Аптечка"
        case .cash: "Наличные"
        case .power: "Энергия"
        }
    }

    var unit: String {
        switch self {
        case .water: "л"
        case .food: "порций"
        case .medicine: "дн."
        case .cash: "₾"
        case .power: "Вт·ч"
        }
    }

    var icon: String {
        switch self {
        case .water: "drop.fill"
        case .food: "fork.knife"
        case .medicine: "cross.case.fill"
        case .cash: "banknote.fill"
        case .power: "bolt.fill"
        }
    }
}

struct Stock: Codable, Equatable {
    var amount: Double
    var person: Double
    var pet: Double?
    var expires: Date?
    var updated = Date.now

    func input(_ kind: Category, at date: Date) -> Supply {
        let calendar = Calendar.current
        let validDays = expires.map { expiry in
            let distance = calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                                   to: calendar.startOfDay(for: expiry)).day ?? -1
            return UInt32(clamping: distance + 1)
        }
        return Supply(resource: kind.resource, amount: amount, perPerson: person, perPet: pet ?? 0, validDays: validDays)
    }
}

struct MeetingPoint: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var latitude: Double?
    var longitude: Double?
    var updated = Date.now
}

enum StatusKind: String, Codable {
    case safe, help, moving

    var title: String {
        switch self {
        case .safe: "Я в порядке"
        case .help: "Нужна помощь"
        case .moving: "Иду к точке сбора"
        }
    }
}

struct CheckIn: Identifiable, Codable, Equatable {
    var id = UUID()
    let kind: StatusKind
    let place: String
    let created: Date

    var text: String {
        [kind.title, place, created.formatted(date: .abbreviated, time: .shortened)]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

struct Household: Codable, Equatable {
    var city = ""
    var people = 1
    var pets = 0
    var contact = ""
    var window = ""
    var hours = 6
    var fallback = ""
    var points: [MeetingPoint] = []
    var history: [CheckIn] = []
    var stocks: [Category: Stock] = [:]

    func report(at date: Date) -> Readiness {
        let applicable = stocks.filter { pets == 0 || $0.value.pet != nil || $0.key == .medicine }
        return readiness(supplies: applicable.map { $0.value.input($0.key, at: date) },
                         people: UInt32(people), pets: UInt32(pets))
    }
}
