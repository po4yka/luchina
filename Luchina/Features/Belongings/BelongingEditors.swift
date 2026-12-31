import SwiftUI

struct RecordedRoomEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var room: RecordedRoom
    @State private var photos: PhotoDraft
    @State private var deleting = false
    @State private var failed = false

    init(_ room: RecordedRoom) {
        _room = State(initialValue: room)
        _photos = State(initialValue: PhotoDraft(room.photos))
    }

    private var saved: Bool { session.household?.belongings?.rooms.contains { $0.id == room.id } == true }

    var body: some View {
        Editor(title: app.text("Room", table: "Belongings"), draft: Draft(value: room, photos: photos), valid: room.valid && photos.loading == 0, remove: saved ? { remove() } : nil, save: save) {
            Section {
                EntryField(title: app.text("Name", table: "Belongings"), prompt: app.text("For example, kitchen", table: "Belongings"),
                           text: $room.name.limited(Belonging.nameLimit), fieldID: "room.name")
            } footer: {
                if saved { Text(app.text("If you remove the room, its photos are deleted. Its things stay in the record without a room.", table: "Belongings")) }
                if saved, room.plan != nil { Text(app.text("If you remove the room, its plan stays in the home. Delete the plan first if you do not need it.", table: "Belongings")) }
            }
            if let plans = session.household?.rooms, !plans.isEmpty {
                Section {
                    Picker(app.text("Room plan", table: "Belongings"), selection: $room.plan) {
                        Text(app.text("Not set")).tag(UUID?.none)
                        ForEach(plans) { Text($0.title(app)).tag(Optional($0.id)) }
                    }.accessibilityIdentifier("room.planPicker")
                    if let id = room.plan, plans.contains(where: { $0.id == id }) {
                        Button(app.text("Delete the room plan", table: "Belongings"), systemImage: "trash", role: .destructive) { deleting = true }
                            .accessibilityIdentifier("room.deletePlan")
                            .confirmationDialog(app.text("Delete the room plan", table: "Belongings"), isPresented: $deleting, titleVisibility: .visible) {
                                Button(app.text("Delete the room plan", table: "Belongings"), role: .destructive) {
                                    if session.update({ $0.removeRoom(id) }) { room.plan = nil } else { failed = true }
                                }.accessibilityIdentifier("room.deletePlan.confirm")
                            } message: {
                                Text(app.text("The plan is deleted from the whole home plan. The room, its photos and its things stay in the record.", table: "Belongings"))
                            }
                            .modifier(SaveFailure(failed: $failed))
                    }
                } footer: {
                    Text(app.text("A room plan shows the size and the large furniture. It does not replace photos.", table: "Belongings"))
                }
            }
            PhotoSection(draft: $photos, role: .before, title: app.text("General photos", table: "Belongings"),
                         footer: app.text("The app makes a smaller copy and removes the place from it. The original stays in Photos.", table: "Belongings"))
        }
    }

    private func save() -> Bool {
        var room = room
        room.photos = photos.photos
        guard let files = try? photos.sealed() else { return false }
        return session.update(files: files) { $0.changeBelongings { $0.save(room) } }
    }

    private func remove() -> Bool { session.update { $0.changeBelongings { $0.removeRoom(room.id) } } }
}

private struct Draft<Value: Equatable>: Equatable {
    let value: Value
    let photos: PhotoDraft
    var price = ""
    var currency = ""
}

struct ThingEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var thing: Belonging
    @State private var photos: PhotoDraft
    @State private var price: String?
    @State private var selectedCurrency: String?
    @State private var reading = false
    /// The alert can open only after the sheet closes.
    @State private var rejected: String?
    @State private var problem: String?

    init(_ thing: Belonging) {
        _thing = State(initialValue: thing)
        _photos = State(initialValue: PhotoDraft(thing.photos))
        _selectedCurrency = State(initialValue: thing.price?.currency)
    }

    private var record: BelongingsRecord { session.household?.belongings ?? BelongingsRecord() }
    private var saved: Bool { record.things.contains { $0.id == thing.id } }
    private var priceText: String { price ?? thing.price.map { $0.amount.formatted(.number.grouping(.never).precision(.fractionLength(0 ... 3)).locale(app.locale)) } ?? "" }
    private var currency: String { selectedCurrency ?? app.currency ?? "EUR" }

    /// The outer value is nil if the text is not a price.
    private var entered: Belonging.Price?? {
        if priceText.trimmed.isEmpty { return .some(nil) }
        return priceText.price(app, currency: currency).map { .some($0) }
    }

    var body: some View {
        Editor(title: app.text("Thing", table: "Belongings"), draft: Draft(value: thing, photos: photos, price: priceText, currency: selectedCurrency ?? ""),
               valid: thing.valid && entered != nil && photos.loading == 0, remove: saved ? { remove() } : nil, save: save) {
            Section {
                EntryField(title: app.text("Name", table: "Belongings"), prompt: app.text("For example, washing machine", table: "Belongings"),
                           text: $thing.name.limited(Belonging.nameLimit), fieldID: "thing.name")
                Picker(app.text("Room", table: "Belongings"), selection: $thing.room) {
                    Text(app.text("Not set")).tag(UUID?.none)
                    ForEach(record.rooms) { Text($0.name).tag(Optional($0.id)) }
                }
            }
            PhotoSection(draft: $photos, role: .before, title: app.text("Photos", table: "Belongings"),
                         footer: app.text("The app makes a smaller copy and removes the place from it. The original stays in Photos.", table: "Belongings"))
            Section {
                EntryField(title: app.text("Serial number", table: "Belongings"), prompt: app.text("Not set"),
                           text: $thing.serial.limited(Belonging.nameLimit), fieldID: "thing.serial")
                    .autocorrectionDisabled().textInputAutocapitalization(.characters)
                Button(app.text("Read the number from a photo", table: "Belongings"), systemImage: "text.viewfinder") { reading = true }
                    .accessibilityIdentifier("thing.readSerial")
            }
            Section {
                EntryField(title: app.text("Price", table: "Belongings"), prompt: app.text("Not set"), text: Binding(get: { priceText }, set: { price = $0 }),
                           keyboard: .decimalPad, fieldID: "thing.price")
                if entered == nil { Text(app.text("Enter a number with up to three decimal places, or leave the price empty.", table: "Belongings")).foregroundStyle(.red) }
                Picker(app.text("Currency"), selection: Binding(get: { currency }, set: { selectedCurrency = $0 })) {
                    ForEach(Set(Locale.commonISOCurrencyCodes + [currency]).sorted(), id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.navigationLink)
                Toggle(app.text("Purchase date is known", table: "Belongings"), isOn: Binding(
                    get: { thing.purchased != nil }, set: { thing.purchased = $0 ? ExpirationDay(.now) : nil }
                ))
                if let day = thing.purchased {
                    DatePicker(app.text("Purchase date", table: "Belongings"), selection: Binding(get: { day.date() ?? .now }, set: { thing.purchased = ExpirationDay($0) }),
                               in: ...Date.now, displayedComponents: .date)
                }
            } header: {
                Text(app.text("Purchase", table: "Belongings"))
            } footer: {
                Text(app.text("An empty price is not zero. The record shows how many things have no price.", table: "Belongings"))
            }
            PhotoSection(draft: $photos, role: .receipt, title: app.text("Receipt", table: "Belongings"))
            Section {
                EntryField(title: app.text("Note", table: "Belongings"), prompt: app.text("Not set"), text: $thing.note.limited(Belonging.noteLimit), fieldID: "thing.note")
            }
        }
        .alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button(app.text("OK")) {} }
        .sheet(isPresented: $reading, onDismiss: { (problem, rejected) = (rejected, nil) }) {
            SerialReader(current: thing.serial, photos: photos) { value, photo in
                thing.serial = value
                guard let photo else { return }
                do { try photos.add(photo, role: .before, saved: record) } catch { rejected = app.photoProblem(error) }
            }
        }
    }

    private func save() -> Bool {
        guard let entered, let files = try? photos.sealed() else { return false }
        var thing = thing
        thing.price = entered
        thing.photos = photos.photos
        return session.update(files: files) { $0.changeBelongings { $0.save(thing) } }
    }

    private func remove() -> Bool { session.update { $0.changeBelongings { $0.things.removeAll { $0.id == thing.id } } } }
}

extension String {
    /// No value for text that is not a price. The caller handles an empty field.
    func price(_ app: AppLocale, currency: String) -> Belonging.Price? {
        guard let number = number(in: app.locale), number >= 0, (number * 1000).rounded() / 1000 == number,
              let amount = Decimal(string: String(number), locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        let price = Belonging.Price(amount: amount, currency: currency)
        return price.valid ? price : nil
    }
}

/// Finds text that can be the serial number. Nothing changes before the user confirms a value.
private struct SerialReader: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let current: String
    let photos: PhotoDraft
    let commit: (String, PreparedPhoto?) -> Void
    @State private var photo: LabelPhoto?
    /// Only a new photo can be kept with the thing.
    @State private var fresh: PreparedPhoto?
    @State private var keeps = true
    @State private var values: [String]?
    @State private var pending: String?
    @State private var loading = false
    @State private var failed = false

    var body: some View {
        PrivateSheet(title: app.text("Serial number", table: "Belongings")) {
            Section {
                PhotoSource(limit: 1, id: "serial") { data, taken in await read(data, taken) }
                ForEach(photos.photos(.before)) { saved in
                    Button { Task { await read(saved) } } label: {
                        HStack {
                            RecordImage(photo: saved, jpeg: photos.fresh[saved.id]).frame(width: 70, height: 56)
                            Text(app.text("Read this photo", table: "Belongings"))
                        }
                    }.disabled(loading)
                }
            } footer: {
                Text(app.text("The label with the number is often on the back or on the bottom of the thing.", table: "Belongings"))
            }
            if loading { ProgressView(app.text("Checking…")) }
            if failed { Text(app.text("Cannot read this photo.", table: "Belongings")) }
            if let photo, let image = UIImage(data: photo.jpeg) {
                Section {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220).privacySensitive()
                        .accessibilityLabel(app.text("Photo", table: "Belongings"))
                    if fresh != nil { Toggle(app.text("Keep photo"), isOn: $keeps) }
                }
            }
            if let values {
                Section {
                    ForEach(values, id: \.self) { value in
                        Button { pending = value } label: { Text(value).font(.body.monospaced()) }.accessibilityIdentifier("serial.value")
                    }
                    if values.isEmpty { Text(app.text("The app found no number. Enter it by hand.", table: "Belongings")) }
                } footer: {
                    if !values.isEmpty { Text(app.text("The app can read a character incorrectly. Compare each character with the label.", table: "Belongings")) }
                }
            }
        }
        .alert(app.text("Use this serial number?", table: "Belongings"), isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending) { value in
            Button(app.text("Confirm")) {
                commit(value, keeps ? fresh : nil)
                dismiss()
            }
            Button(app.text("Cancel"), role: .cancel) {}
        } message: { value in
            Text(verbatim: current.isEmpty ? value : current + "\n→ " + value)
        }
    }

    private func read(_ data: Data, _ taken: Date?) async {
        await recognize {
            let small = try await PreparedPhoto.make(data, taken: taken)
            // The recognition gets the better copy.
            return try await (LabelRecognition.prepare(data), small)
        }
    }

    private func read(_ saved: BelongingPhoto) async {
        await recognize { try (LabelPhoto(jpeg: photos.fresh[saved.id] ?? saved.open(session.file(saved.id))), nil) }
    }

    private func recognize(_ load: () async throws -> (LabelPhoto, PreparedPhoto?)) async {
        loading = true
        failed = false
        values = nil
        defer { loading = false }
        do {
            (photo, fresh) = try await load()
            guard session.household != nil, let photo else { return }
            values = try await SerialNumber.suggestions(LabelRecognition.candidates(photo))
        } catch { failed = true }
    }
}
