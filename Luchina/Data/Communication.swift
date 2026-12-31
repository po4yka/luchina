import Foundation

/// Private working notes. These are independent of family check-ins, agreement revisions and the relay.
struct CommunicationBook: Codable, Equatable {
    var log: [ContactEntry] = []
    var alerts: [AlertEntry] = []
    var sessions: [RadioSlot] = []
    var power: StoredPowerPlan?

    var valid: Bool {
        func unique<T: Identifiable>(_ items: [T], limit: Int) -> Bool {
            items.count <= limit && Set(items.map(\.id)).count == items.count
        }
        return unique(log, limit: 500) && log.allSatisfy(\.valid) &&
            unique(alerts, limit: 250) && alerts.allSatisfy(\.valid) &&
            unique(sessions, limit: 50) && sessions.allSatisfy(\.valid) && power?.valid != false
    }

    func upcoming(at date: Date) -> [RadioSlot] {
        sessions.sorted {
            let first = $0.window.next(at: date)?.start ?? .distantFuture
            let second = $1.window.next(at: date)?.start ?? .distantFuture
            return first < second
        }
    }

    /// Save before showing Messages. An interruption must not offer the same draft for a blind retry.
    mutating func begin(_ draft: ContactEntry, at date: Date) throws {
        guard draft.state == .queued, let index = log.firstIndex(of: draft) else { throw VaultError.corrupted }
        log[index].state = .review
        log[index].attempt = date
    }

    mutating func finish(_ id: UUID, result: Outcome) throws {
        guard let index = log.firstIndex(where: { $0.id == id && $0.state == .review }) else { throw VaultError.corrupted }
        switch result {
        case .cancelled:
            log[index].state = .queued
            log[index].attempt = nil
        case .submitted: log[index].state = .waiting
        case .failed: log[index].state = .failed
        }
    }

    enum Outcome { case cancelled, submitted, failed }
}

struct ContactEntry: Identifiable, Codable, Equatable {
    enum State: String, Codable, CaseIterable {
        case queued, review, waiting, failed, replied, received
    }

    var id = UUID()
    var date = Date.now
    var person = ""
    var channel = ""
    var body = ""
    var state = State.queued
    var attempt: Date?
    var reply = ""
    var replyDate: Date?

    func retry() -> ContactEntry {
        ContactEntry(person: person, channel: "SMS", body: body)
    }

    var valid: Bool {
        !body.trimmed.isEmpty && body.count <= 2000 && person.count <= 160 && channel.count <= 160 &&
            !channel.trimmed.isEmpty && date.plausible && attempt?.plausible != false && replyDate?.plausible != false &&
            reply.count <= 2000 && (state == .replied ? !reply.trimmed.isEmpty && replyDate != nil : reply.isEmpty && replyDate == nil) &&
            (state != .queued || (attempt == nil && channel == "SMS")) && (state != .review || (attempt != nil && channel == "SMS"))
    }
}

struct ShortUpdate: Equatable {
    var sender = ""
    var status: StatusKind?
    var time = Date.now
    var needs = ""
    var next: Date?
    var language: AppLanguage

    func message(_ locale: AppLocale) -> String {
        let app = locale.with(language)
        func stamp(_ date: Date) -> String { app.timestamp(date) + " " + app.zoneOffset(.current, at: date) }
        return [sender.trimmed, stamp(time), status?.title(app) ?? "", needs.trimmed,
                next.map { app.text("Next contact", table: "Family") + " — " + stamp($0) } ?? "",
                app.text("Please confirm receipt.", table: "Communication")]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var valid: Bool { status != nil && next.map { $0 > time } != false && !sender.trimmed.isEmpty }
}

struct AlertEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var source = ""
    var area = ""
    var date = Date.now
    var body = ""
    var cancelled: Date?
    var cancellationSource = ""

    var valid: Bool {
        date.plausible && [source, area, body].allSatisfy { !$0.trimmed.isEmpty && $0.count <= 2000 } &&
            cancellationSource.count <= 2000 &&
            (cancelled.map { $0.plausible && $0 >= date && !cancellationSource.trimmed.isEmpty } ?? cancellationSource.isEmpty)
    }
}

struct RadioSlot: Identifiable, Codable, Equatable {
    var window: ContactWindow
    var backup = ""
    var id: UUID { window.id }

    var valid: Bool {
        window.valid && window.group == nil && window.joined.isEmpty && window.missed.isEmpty &&
            window.zone.count <= 128 && !window.zone.isEmpty && window.name.count <= 160 &&
            [window.method, backup].allSatisfy { !$0.trimmed.isEmpty && $0.count <= 160 }
    }
}

extension Household {
    var communication: CommunicationBook {
        get { privateBook ?? CommunicationBook() }
        set { privateBook = newValue == CommunicationBook() ? nil : newValue }
    }
}

extension Session {
    @discardableResult
    func changeBook(_ edit: (inout CommunicationBook) throws -> Void) -> Bool {
        guard !hidden else { return false }
        return update { try edit(&$0.communication) }
    }
}
