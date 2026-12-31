import MessageUI
import SwiftUI

struct CommunicationView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var compose = false

    var body: some View {
        List {
            if let plan = session.household {
                Section {
                    Button(app.text("Short message", table: "Communication"), systemImage: "square.and.pencil") {
                        compose = true
                    }.accessibilityIdentifier("comms.compose")
                    NavigationLink { ContactLog(queue: true) } label: {
                        Label(app.text("Brief connection", table: "Communication"), systemImage: "tray.full")
                    }.badge(plan.communication.log.filter { $0.state == .queued }.count)
                        .accessibilityIdentifier("comms.queue")
                    NavigationLink { ContactLog(queue: false) } label: {
                        Label(app.text("Communication log", table: "Communication"), systemImage: "list.clipboard")
                    }.accessibilityIdentifier("comms.log")
                    NavigationLink { AlertLog() } label: {
                        Label(app.text("Alert log", table: "Communication"), systemImage: "bell")
                    }.accessibilityIdentifier("comms.alerts")
                } footer: {
                    Text(app.text("Only on this iPhone. These tools are excluded from backups and family copies. Restoring a plan clears their data.", table: "Communication"))
                }
                Section {
                    NavigationLink { RadioSchedule() } label: {
                        Label(app.text("Radio schedule", table: "Communication"), systemImage: "antenna.radiowaves.left.and.right")
                    }.accessibilityIdentifier("comms.radio")
                    NavigationLink { PaperView(plan: plan, app: app, communication: true) } label: {
                        Label(app.text("Print a contact card", table: "Communication"), systemImage: "printer")
                    }.accessibilityIdentifier("comms.card")
                    PowerPlannerLink(communication: true)
                }
                Section {
                    let _ = PackageStore.shared.guideRevision
                    let catalog = Guide.catalog(app)
                    ForEach(["short-message", "communication-log", "radio-procedure", "verify-alert",
                             "communication-power", "shared-offline-library"], id: \.self) { id in
                        if let guide = catalog.first(where: { $0.id == id }) {
                            NavigationLink { GuideView(guide: guide) } label: {
                                Label(guide.title, systemImage: guide.icon)
                            }.accessibilityIdentifier("comms.guide.\(id)")
                        }
                    }
                }
            }
        }
        .navigationTitle(app.text("Communication tools", table: "Communication"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .privacySensitive()
        .sheet(isPresented: $compose) {
            ShortMessageEditor(update: ShortUpdate(language: app.language)).environment(\.locale, app.locale)
        }
    }
}

private struct ShortMessageEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var update: ShortUpdate
    @State private var recipient = ""

    var body: some View {
        let body = update.message(app)
        let entry = ContactEntry(date: update.time, person: recipient, channel: "SMS", body: body)
        Editor(title: app.text("Short message", table: "Communication"), draft: Draft(update: update, recipient: recipient),
               valid: update.valid && entry.valid, save: {
            session.changeBook { $0.log.insert(entry, at: 0) }
        }) {
            Section {
                EntryField(title: app.text("From", table: "Exchange"), prompt: app.text("Name", table: "Family"),
                           text: $update.sender, fieldID: "comms.sender")
                Picker(app.text("Status", table: "Family"), selection: $update.status) {
                    Text(app.text("Not set")).tag(StatusKind?.none)
                    ForEach(StatusKind.own) { kind in Text(kind.title(app)).tag(Optional(kind)) }
                }.accessibilityIdentifier("comms.status")
                DatePicker(app.text("Time of the report", table: "Family"), selection: $update.time, in: ...Date.now)
                EntryField(title: app.text("What you need", table: "Communication"), prompt: app.text("Optional"),
                           text: $update.needs, fieldID: "comms.needs")
                Toggle(app.text("Next contact", table: "Family"), isOn: Binding(
                    get: { update.next != nil }, set: { update.next = $0 ? update.time.addingTimeInterval(3600) : nil }
                ))
                if let next = Binding($update.next) {
                    DatePicker(app.text("Next contact", table: "Family"), selection: next, in: update.time.addingTimeInterval(60)...)
                }
                Picker(app.text("Language of the text", table: "Exchange"), selection: $update.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { Text($0.nativeName).tag($0) }
                }
            }
            Section {
                EntryField(title: app.text("Recipient", table: "Exchange"), prompt: app.text("Optional"), text: $recipient)
                Text(body).textSelection(.enabled).accessibilityIdentifier("comms.preview")
            } header: {
                Text(app.text("Preview", table: "Family"))
            } footer: {
                Text(app.text("Save adds a draft to Brief connection. The recipient is a private note. Nothing is sent.", table: "Communication"))
            }
        }
    }

    private struct Draft: Equatable {
        var update: ShortUpdate
        var recipient: String
    }
}

extension ContactEntry.State {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .queued: app.text("Saved, not sent", table: "Exchange")
        case .review: app.text("Check Messages before retrying", table: "Communication")
        case .waiting: app.text("No acknowledgement", table: "Family")
        case .failed: app.text("Failed to send", table: "Exchange")
        case .replied: app.text("Reply received", table: "Communication")
        case .received: app.text("Received", table: "Family")
        }
    }
}

private struct ContactLog: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let queue: Bool
    @State private var draft: ContactEntry?
    @State private var pendingOnly = false
    @State private var canSend = MFMessageComposeViewController.canSendText()
    @State private var composer: ContactEntry?
    @State private var failed = false

    private var entries: [ContactEntry] {
        (session.household?.communication.log ?? []).filter {
            if queue { return $0.state == .queued || $0.state == .review }
            return $0.state != .queued && (!pendingOnly || [.waiting, .review, .failed].contains($0.state))
        }.sorted { ($0.attempt ?? $0.date) > ($1.attempt ?? $1.date) }
    }

    var body: some View {
        List {
            Section {
                Button(app.text("Add entry", table: "Communication"), systemImage: "plus") {
                    draft = ContactEntry(channel: queue ? "SMS" : "", state: queue ? .queued : .waiting)
                }.accessibilityIdentifier("comms.add")
                if !queue {
                    Toggle(app.text("Awaiting confirmation", table: "Communication"), isOn: $pendingOnly)
                }
            } footer: {
                if queue {
                    Text(app.text("Check the time and text. Choose the recipient and confirm each SMS in Messages. The log keeps the draft and cannot confirm delivery.", table: "Communication"))
                    if !canSend {
                        Text(app.text("SMS is unavailable. You can select the text and copy it. Check who can see it before you share it.", table: "Exchange"))
                    }
                }
            }
            if entries.isEmpty { Text(app.text("No messages", table: "Exchange")).foregroundStyle(.secondary) }
            ForEach(entries) { entry in
                Section {
                    Button { draft = entry } label: {
                        DetailLabel(title: entry.state.title(app),
                                    detail: [entry.person, entry.channel, app.timestamp(entry.attempt ?? entry.date)]
                                        .filter { !$0.isEmpty }.joined(separator: " · "), symbol: "pencil")
                    }.accessibilityIdentifier("comms.entry")
                    Text(entry.body).textSelection(.enabled)
                    if let date = entry.replyDate {
                        DetailLabel(title: app.timestamp(date), detail: entry.reply, symbol: "arrowshape.turn.up.left")
                    }
                    if !queue && [.waiting, .failed].contains(entry.state) {
                        Button(app.text("New draft", table: "Communication"), systemImage: "doc.on.doc") {
                            draft = entry.retry()
                        }.accessibilityIdentifier("comms.retry")
                    }
                    if queue && entry.state == .queued && canSend {
                        Button(app.text("Prepare SMS"), systemImage: "message") {
                            guard composer == nil, MFMessageComposeViewController.canSendText() else {
                                canSend = MFMessageComposeViewController.canSendText()
                                return
                            }
                            if session.changeBook({ try $0.begin(entry, at: .now) }) { composer = entry }
                            else { failed = true }
                        }.disabled(composer != nil).accessibilityIdentifier("comms.prepare")
                    }
                }
            }
        }
        .navigationTitle(queue ? app.text("Brief connection", table: "Communication") : app.text("Communication log", table: "Communication"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onReceive(NotificationCenter.default.publisher(for: .MFMessageComposeViewControllerTextMessageAvailabilityDidChange)) { _ in
            canSend = MFMessageComposeViewController.canSendText()
        }
        .sheet(item: $draft) { ContactEntryEditor(draft: $0).environment(\.locale, app.locale) }
        .sheet(item: $composer) { entry in
            MessageComposer(text: entry.body) { result in
                guard session.household != nil, !session.hidden else { return }
                let outcome: CommunicationBook.Outcome
                switch result {
                case .sent: outcome = .submitted
                case .cancelled: outcome = .cancelled
                case .failed: outcome = .failed
                @unknown default: return
                }
                failed = !session.changeBook { try $0.finish(entry.id, result: outcome) }
            }.interactiveDismissDisabled()
        }
        .saveFailureAlert($failed)
    }
}

private struct ContactEntryEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: ContactEntry

    var body: some View {
        let saved = session.household?.communication.log.first { $0.id == draft.id }
        let exists = saved != nil
        let canQueue = saved?.state == .queued || saved?.state == .review || (!exists && draft.channel == "SMS")
        Editor(title: app.text("Communication log", table: "Communication"), draft: draft, valid: draft.valid,
               remove: exists ? { session.changeBook { $0.log.removeAll { $0.id == draft.id } } } : nil, save: {
            session.changeBook { book in
                if let index = book.log.firstIndex(where: { $0.id == draft.id }) { book.log[index] = draft }
                else { book.log.insert(draft, at: 0) }
            }
        }) {
            Section {
                DatePicker(app.text("Time", table: "Family"), selection: $draft.date)
                EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.person)
                if draft.state == .queued || draft.state == .review {
                    LabeledContent(app.text("Method", table: "Family"), value: "SMS")
                } else {
                    EntryField(title: app.text("Method", table: "Family"), prompt: "SMS", text: $draft.channel, fieldID: "comms.method")
                }
                EntryField(title: app.text("Message", table: "Family"), prompt: "…", text: $draft.body, fieldID: "comms.body")
                if let attempt = draft.attempt {
                    LabeledContent(app.text("Attempt", table: "Communication"), value: app.timestamp(attempt))
                }
                Picker(app.text("Status", table: "Family"), selection: $draft.state) {
                    ForEach(ContactEntry.State.allCases.filter { ($0 != .review || saved?.state == .review) && ($0 != .queued || canQueue) }, id: \.self) {
                        Text($0.title(app)).tag($0)
                    }
                }.pickerStyle(.navigationLink).accessibilityIdentifier("comms.outcome")
                    .onChange(of: draft.state) { _, state in
                        if state == .queued { draft.attempt = nil; draft.channel = "SMS" }
                        if state == .review { draft.attempt = saved?.attempt; draft.channel = "SMS" }
                        if state == .replied { draft.replyDate = .now }
                        else { draft.reply = ""; draft.replyDate = nil }
                    }
                if let replyDate = Binding($draft.replyDate) {
                    DatePicker(app.text("Received", table: "Family"), selection: replyDate)
                    EntryField(title: app.text("Reply", table: "Communication"), prompt: "…", text: $draft.reply, fieldID: "comms.reply")
                }
            }
        }
    }
}
