import Foundation

/// One subject of the earthquake check. The raw value is in saved plans, so do not change it.
enum QuakeTopic: String, Codable, CaseIterable, Identifiable {
    case tall, fridge, television, bedWindow, seatWindow, bedTall, seatTall, door
    /// A scan does not see these, so they are always in the list.
    case pictures, shelves, hanging, waterHeater, walls

    var id: Self { self }

    static let answers: [Self] = [.tall, .fridge, .television, .bedWindow, .bedTall, .seatWindow, .seatTall, .door]
    static let unseen: [Self] = [.pictures, .shelves, .hanging, .waterHeater, .walls]
}

/// The checklist of one room. It has no result for the room as a whole, because it does not judge safety.
struct QuakeCheck: Codable, Equatable {
    enum Mark: String, Codable, CaseIterable, Identifiable {
        case todo, done, notApplicable
        var id: Self { self }
    }

    struct Own: Identifiable, Codable, Equatable {
        private(set) var id = UUID()
        var text: String
    }

    struct Item: Identifiable, Equatable {
        enum Origin: Equatable { case scan(QuakeFinding), answer, unseen, own(String) }

        let id: String
        let topic: QuakeTopic?
        let origin: Origin
        let mark: Mark
    }

    static let ownLimit = 50
    static let textLimit = 200

    /// The things that the user says are in the room.
    var answers: Set<QuakeTopic> = [] {
        // A later answer can be about other furniture, so its old mark must not return.
        didSet { for topic in oldValue.subtracting(answers) { marks[topic.rawValue] = nil } }
    }
    /// An item without a mark is "to do". The key of a scan item has the ID of the furniture.
    private(set) var marks: [String: Mark] = [:]
    private(set) var own: [Own] = []

    var valid: Bool {
        answers.isSubset(of: QuakeTopic.answers) && own.count <= Self.ownLimit && Set(own.map(\.id)).count == own.count &&
            own.allSatisfy { !$0.text.trimmed.isEmpty && $0.text.count <= Self.textLimit }
    }

    /// The scan comes first. In a scanned room an answer is about a thing that the scan missed.
    func items(_ room: ScannedRoom?) -> [Item] {
        let found = room?.quakeFindings ?? []
        func item(_ id: String, _ topic: QuakeTopic?, _ origin: Item.Origin) -> Item {
            Item(id: id, topic: topic, origin: origin, mark: marks[id] ?? .todo)
        }
        return found.map { item($0.id, $0.topic, .scan($0)) } +
            QuakeTopic.answers.filter { answers.contains($0) }.map { item($0.rawValue, $0, .answer) } +
            QuakeTopic.unseen.map { item($0.rawValue, $0, .unseen) } +
            own.map { item($0.id.uuidString, nil, .own($0.text)) }
    }

    /// Also removes the marks of furniture that a new scan replaced.
    mutating func set(_ mark: Mark, for id: String, room: ScannedRoom?) {
        let known = Set(items(room).map(\.id))
        guard known.contains(id) else { return }
        marks[id] = mark == .todo ? nil : mark
        marks = marks.filter { known.contains($0.key) }
    }

    mutating func add(_ text: String) {
        let text = String(text.trimmed.prefix(Self.textLimit))
        guard !text.isEmpty, own.count < Self.ownLimit else { return }
        own.append(Own(text: text))
    }

    mutating func removeOwn(_ id: String) {
        own.removeAll { $0.id.uuidString == id }
        marks[id] = nil
    }
}

/// A room without a scan. The user answers what is in it.
struct QuakeRoom: Identifiable, Codable, Equatable {
    static let countLimit = 60
    static let nameLimit = 100

    private(set) var id = UUID()
    var name: String
    var check = QuakeCheck()

    mutating func change(_ edit: (inout QuakeCheck) -> Void) { edit(&check) }

    var valid: Bool { !name.trimmed.isEmpty && name.count <= Self.nameLimit && check.valid }
}

extension Household {
    var quakeValid: Bool {
        let own = quakeRooms ?? []
        return own.count <= QuakeRoom.countLimit && own.allSatisfy(\.valid) && Set(own.map(\.id)).count == own.count &&
            (rooms ?? []).allSatisfy { $0.quake?.valid != false }
    }
}
