import Foundation

struct Leaving: Codable, Equatable {
    enum Pace: String, Codable { case now, prepared }
    enum Stage: Equatable { case before, underway, arrived }

    let started: Date
    private(set) var pace: Pace?
    private(set) var left: Date?
    private(set) var arrived: Date?

    init(started: Date = .now) { self.started = started }

    var stage: Stage { left == nil ? .before : arrived == nil ? .underway : .arrived }

    mutating func select(_ pace: Pace) {
        if stage == .before { self.pace = pace }
    }

    mutating func advance(at date: Date = .now) {
        switch stage {
        case .before: if pace != nil { left = date }
        case .underway: arrived = date
        case .arrived: break
        }
    }

    mutating func goBack() {
        switch stage {
        case .before: pace = nil
        case .underway: left = nil
        case .arrived: arrived = nil
        }
    }
}

@Observable @MainActor
final class LeavingStore {
    static let shared = LeavingStore()

    private(set) var current: Leaving?
    private(set) var notSaved = false
    private let file: LocalFile<Leaving>

    init(folder: URL? = nil) {
        file = folder.map { LocalFile(folder: $0) } ?? LocalFile("Leaving")
        load()
    }

    func load() {
        if notSaved {
            if let current { write(current) }
        } else if let saved = try? file.read() { current = saved }
    }

    func change(_ edit: (inout Leaving) -> Void) {
        var next = current ?? Leaving()
        edit(&next)
        current = next
        write(next)
    }

    private func write(_ value: Leaving) {
        do {
            try file.write(value)
            notSaved = false
        } catch { notSaved = true }
    }

    func finish() throws {
        try file.delete()
        (current, notSaved) = (nil, false)
    }
}
