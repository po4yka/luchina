import Foundation

/// The steps from the decision to leave to a safe place. It contains no part of the plan, so it works while the plan is locked.
struct Leaving: Codable, Equatable {
    enum Pace: String, Codable { case now, prepared }
    enum Stage: Equatable { case before, underway, arrived }

    let started: Date
    /// No value until the user tells if there is time to prepare.
    private(set) var pace: Pace?
    private(set) var left: Date?
    private(set) var arrived: Date?

    init(started: Date = .now) { self.started = started }

    var stage: Stage { left == nil ? .before : arrived == nil ? .underway : .arrived }

    mutating func select(_ pace: Pace) {
        if stage == .before { self.pace = pace }
    }

    /// Each step has one way forward. A second touch does not change its time.
    mutating func advance(at date: Date = .now) {
        switch stage {
        case .before: if pace != nil { left = date }
        case .underway: arrived = date
        case .arrived: break
        }
    }

    /// Corrects a wrong touch.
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
    /// The storage is full or not readable. The steps continue in the memory, because a person who leaves must not wait for a file.
    private(set) var notSaved = false
    private let file: LocalFile<Leaving>

    init(folder: URL? = nil) {
        file = folder.map { LocalFile(folder: $0) } ?? LocalFile("Leaving")
        load()
    }

    /// Before the first unlock of the iPhone the file is not readable. Then the app reads it again later.
    func load() {
        if notSaved {
            // The steps in the memory are newer than the file. The storage can have space now.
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

    /// Without the file, the steps do not come back after a restart.
    func finish() throws {
        try file.delete()
        (current, notSaved) = (nil, false)
    }
}
