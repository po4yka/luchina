import SwiftUI

/// The state after an event. The user compares the photos and selects each condition.
struct ComparisonView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var editingEvent = false
    @State private var removing = false
    @State private var failed = false
    @State private var edit: ComparisonTarget?

    var body: some View {
        if let record = session.household?.belongings {
            List {
                if let event = record.event {
                    Section {
                        DetailLabel(title: event.name.trimmed.isEmpty ? app.text("Event", table: "Belongings") : event.name, detail: app.day(event.day) ?? "", symbol: "calendar")
                        ForEach(Belonging.Condition.allCases, id: \.self) { condition in
                            LabeledContent { Text(String(record.things.count { $0.condition == condition })) } label: {
                                Label { Text(condition.title(app)) } icon: { Image(systemName: condition.symbol).foregroundStyle(condition.color) }
                            }.accessibilityIdentifier("comparison.\(condition.rawValue)")
                        }
                        Button(app.text("Edit the event", table: "Belongings"), systemImage: "pencil") { editingEvent = true }
                    } footer: {
                        Text(app.text("You compare the photos and select the condition. The app does not judge damage or estimate a value.", table: "Belongings"))
                    }
                    ForEach(record.rooms) { room in
                        let count = room.photos.count { $0.role == .after }
                        Section(room.name) {
                            Button { edit = .room(room) } label: {
                                DetailLabel(title: app.text("General photos", table: "Belongings"),
                                            detail: app.text("New photos — \(count)", table: "Belongings"), symbol: "photo.on.rectangle")
                            }.buttonStyle(.plain).accessibilityIdentifier("comparison.room")
                            things(record.things(in: room.id))
                        }
                    }
                    let loose = record.things(in: nil)
                    if !loose.isEmpty { Section(app.text("Things without a room", table: "Belongings")) { things(loose) } }
                    Section {
                        Button(app.text("Delete the comparison", table: "Belongings"), systemImage: "trash", role: .destructive) { removing = true }
                            .confirmationDialog(app.text("Delete the comparison", table: "Belongings"), isPresented: $removing, titleVisibility: .visible) {
                                Button(app.text("Delete the comparison", table: "Belongings"), role: .destructive) {
                                    failed = !session.update { $0.changeBelongings { $0.removeComparison() } }
                                }.accessibilityIdentifier("comparison.delete.confirm")
                            } message: {
                                Text(app.text("The new photos, the conditions and the damage notes are deleted. The record from before the event stays.", table: "Belongings"))
                            }
                            .modifier(SaveFailure(failed: $failed))
                            .accessibilityIdentifier("comparison.delete")
                    }
                } else {
                    Section {
                        Button(app.text("Start a comparison", table: "Belongings"), systemImage: "rectangle.split.2x1") { editingEvent = true }
                            .accessibilityIdentifier("comparison.start")
                    } footer: {
                        Text(app.text("First make sure that people are safe and that you may enter the building. Then add new photos and select the condition of each thing. The photos from before the event stay.", table: "Belongings"))
                    }
                }
            }
            .navigationTitle(app.text("After an event", table: "Belongings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $editingEvent) { EventEditor(event: record.event) }
            .sheet(item: $edit) { ComparisonEditor(target: $0) }
        }
    }

    private func things(_ things: [Belonging]) -> some View {
        ForEach(things) { thing in
            Button { edit = .thing(thing) } label: { ThingLabel(thing: thing, showsCondition: true) }.buttonStyle(.plain).accessibilityIdentifier("comparison.thing")
        }
    }
}

private struct EventEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var event: RecordedEvent

    init(event: RecordedEvent?) { _event = State(initialValue: event ?? RecordedEvent(day: ExpirationDay(.now))) }

    var body: some View {
        Editor(title: app.text("Event", table: "Belongings"), draft: event, valid: event.valid, save: { session.update { $0.changeBelongings { $0.event = event } } }) {
            EntryField(title: app.text("What happened", table: "Belongings"), prompt: app.text("For example, water from the apartment above", table: "Belongings"),
                       text: $event.name.limited(Belonging.nameLimit), fieldID: "event.name")
            DatePicker(app.text("Date of the event", table: "Belongings"), selection: Binding(get: { event.day.date() ?? .now }, set: { event.day = ExpirationDay($0) }),
                       in: ...Date.now, displayedComponents: .date)
        }
    }
}

enum ComparisonTarget: Identifiable {
    case room(RecordedRoom), thing(Belonging)

    var id: UUID {
        switch self {
        case let .room(room): room.id
        case let .thing(thing): thing.id
        }
    }

    fileprivate var name: String {
        switch self {
        case let .room(room): room.name
        case let .thing(thing): thing.name
        }
    }

    fileprivate var photos: [BelongingPhoto] {
        switch self {
        case let .room(room): room.photos
        case let .thing(thing): thing.photos
        }
    }
}

private struct ComparisonEditor: View {
    private struct Draft: Equatable {
        var photos: PhotoDraft
        var condition = Belonging.Condition.unknown
        var damage = ""
    }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let target: ComparisonTarget
    @State private var draft: Draft

    init(target: ComparisonTarget) {
        self.target = target
        var draft = Draft(photos: PhotoDraft(target.photos))
        if case let .thing(thing) = target { (draft.condition, draft.damage) = (thing.condition, thing.damage) }
        _draft = State(initialValue: draft)
    }

    var body: some View {
        Editor(title: target.name, draft: draft, valid: draft.photos.loading == 0, save: save) {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    PhotoColumn(title: app.text("Before", table: "Belongings"), photos: draft.photos.photos(.before), fresh: draft.photos.fresh)
                        .accessibilityIdentifier("comparison.before")
                    PhotoColumn(title: app.text("After", table: "Belongings"), photos: draft.photos.photos(.after), fresh: draft.photos.fresh)
                        .accessibilityIdentifier("comparison.after")
                }
            }
            if case .thing = target {
                Section {
                    // A menu fits also with large text.
                    Picker(app.text("Condition", table: "Belongings"), selection: $draft.condition) {
                        ForEach(Belonging.Condition.allCases, id: \.self) { Text($0.title(app)).tag($0) }
                    }.accessibilityIdentifier("comparison.condition")
                    EntryField(title: app.text("What you see", table: "Belongings"), prompt: app.text("Not set"),
                               text: $draft.damage.limited(Belonging.noteLimit), fieldID: "comparison.damage")
                }
            }
            PhotoSection(draft: $draft.photos, role: .after, title: app.text("New photos", table: "Belongings"))
        }
    }

    private func save() -> Bool {
        guard let files = try? draft.photos.sealed() else { return false }
        return session.update(files: files) { plan in
            plan.changeBelongings { record in
                switch target {
                case var .room(room):
                    room.photos = draft.photos.photos
                    record.save(room)
                case var .thing(thing):
                    thing.photos = draft.photos.photos
                    thing.condition = draft.condition
                    thing.damage = draft.damage
                    record.save(thing)
                }
            }
        }
    }
}

/// One side of the comparison. The user selects the photo of each side separately.
private struct PhotoColumn: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let title: String
    let photos: [BelongingPhoto]
    let fresh: [UUID: Data]
    @State private var index = 0
    @State private var viewing: PhotoToShow?

    var body: some View {
        let position = min(index, max(photos.count - 1, 0))
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            if photos.isEmpty {
                Text(app.text("No photos", table: "Belongings")).foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 160)
                    .background(.quaternary, in: .rect(cornerRadius: 8))
            } else {
                let photo = photos[position]
                Button {
                    viewing = try? PhotoToShow(id: photo.id, jpeg: fresh[photo.id] ?? photo.open(session.file(photo.id)), label: photo.dateText(app))
                } label: { RecordImage(photo: photo, jpeg: fresh[photo.id], pixels: 800).frame(maxWidth: .infinity).frame(height: 160) }.buttonStyle(.plain)
                Text(photo.dateText(app)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if photos.count > 1 {
                    Button(app.text("Next photo, \(position + 1) of \(photos.count)", table: "Belongings"), systemImage: "chevron.right") { index = (position + 1) % photos.count }
                        .font(.footnote).buttonStyle(.borderless).frame(minHeight: 44)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .sheet(item: $viewing) { PhotoViewer(jpeg: $0.jpeg, label: $0.label) }
    }
}
