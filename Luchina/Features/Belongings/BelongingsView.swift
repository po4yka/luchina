import SwiftUI

extension Belonging.Condition {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .unknown: app.text("Unknown", table: "Belongings")
        case .undamaged: app.text("Undamaged", table: "Belongings")
        case .damaged: app.text("Damaged", table: "Belongings")
        case .lost: app.text("Lost", table: "Belongings")
        }
    }

    var symbol: String {
        switch self {
        case .unknown: "questionmark.circle"
        case .undamaged: "checkmark.circle"
        case .damaged: "exclamationmark.triangle"
        case .lost: "xmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .unknown: .gray
        case .undamaged: .green
        case .damaged: .orange
        case .lost: .red
        }
    }
}

extension AppLocale {
    /// The code stays visible, because many currencies have the same symbol.
    func price(_ price: Belonging.Price) -> String {
        price.amount.formatted(.number.precision(.fractionLength(0 ... 3)).locale(locale)) + " " + price.currency
    }

    func day(_ day: ExpirationDay) -> String? {
        day.date().map { $0.formatted(.dateTime.day().month().year().locale(locale)) }
    }
}

extension Binding where Value == String {
    /// A longer text loses its end, also when the user pastes it.
    func limited(_ count: Int) -> Binding<String> {
        Binding(get: { wrappedValue }, set: { wrappedValue = String($0.prefix(count)) })
    }
}

/// What a sheet edits. A new room or thing has a fresh ID.
private enum RecordEdit: Identifiable {
    case room(RecordedRoom), thing(Belonging)

    var id: UUID {
        switch self {
        case let .room(room): room.id
        case let .thing(thing): thing.id
        }
    }
}

struct ThingLabel: View {
    @Environment(\.appLocale) private var app
    let thing: Belonging
    var showsCondition = false

    var body: some View {
        if showsCondition {
            DetailLabel(title: thing.name, detail: thing.condition.title(app), symbol: thing.condition.symbol, color: thing.condition.color)
        } else {
            DetailLabel(title: thing.name, detail: details, symbol: "shippingbox")
        }
    }

    private var details: String {
        let count = thing.photos.count { $0.role == .before }
        return [thing.price.map(app.price) ?? app.text("No price", table: "Belongings"), app.text("Photos — \(count)", table: "Belongings")].joined(separator: " · ")
    }
}

/// Shows why a change outside a form was not saved.
struct SaveFailure: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var failed: Bool

    func body(content: Content) -> some View {
        content.alert(app.text("Could not save"), isPresented: $failed) {
            Button(app.text("OK")) { session.error = nil }
        } message: {
            Text(session.error.map(app.text) ?? app.text("Unlock your family plan and try again."))
        }
    }
}

/// The record of rooms and valuable things.
struct BelongingsView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var edit: RecordEdit?
    @State private var scanning = false
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            let record = plan.belongings ?? BelongingsRecord()
            List {
                if !record.isEmpty, !record.copyAdviceSeen { advice }
                Section {
                    ForEach(record.rooms) { room in
                        NavigationLink { RoomRecordView(id: room.id) } label: {
                            DetailLabel(title: room.name, detail: details(room, record), symbol: "door.left.hand.open")
                        }.accessibilityIdentifier("record.room")
                    }
                    if record.rooms.count < BelongingsRecord.roomLimit {
                        Button(app.text("Add a room", table: "Belongings"), systemImage: "plus") { edit = .room(RecordedRoom()) }.accessibilityIdentifier("record.addRoom")
                        if RoomScanner.isSupported, (plan.rooms?.count ?? 0) >= ScannedRoom.countLimit {
                            Text(app.text("There is no space for more room plans. To delete a plan, open a room and select the plan.", table: "Belongings")).foregroundStyle(.secondary)
                        } else if RoomScanner.isSupported {
                            Button(app.text("Scan rooms", table: "Belongings"), systemImage: "viewfinder") { scanning = true }.accessibilityIdentifier("record.scan")
                        }
                    }
                } header: {
                    Text(app.text("Rooms", table: "Belongings"))
                } footer: {
                    Text(app.text("Take general photos of each room and photos of valuable things while everything is in order. Only the name is necessary.", table: "Belongings"))
                }
                Section(app.text("Things without a room", table: "Belongings")) {
                    ForEach(record.things(in: nil)) { thing in
                        Button { edit = .thing(thing) } label: { ThingLabel(thing: thing) }.buttonStyle(.plain).accessibilityIdentifier("record.thing")
                    }
                    if record.things.count < BelongingsRecord.thingLimit {
                        Button(app.text("Add a thing", table: "Belongings"), systemImage: "plus") { edit = .thing(Belonging()) }.accessibilityIdentifier("record.addThing")
                    }
                }
                if !record.things.isEmpty { TotalsSection(things: record.things) }
                if !record.isEmpty {
                    Section {
                        NavigationLink { ComparisonView() } label: {
                            Label(app.text("After an event", table: "Belongings"), systemImage: "rectangle.split.2x1")
                        }.accessibilityIdentifier("record.compare")
                        NavigationLink { BelongingsReportView(plan: plan, record: record, app: app) } label: {
                            Label(app.text("Create a PDF", table: "Belongings"), systemImage: "doc.richtext")
                        }.accessibilityIdentifier("record.export")
                    }
                }
                Section {
                    let photos = record.photos
                    let used = app.bytes(Int64(photos.reduce(0) { $0 + $1.size }))
                    let limit = app.bytes(Int64(BelongingPhoto.totalLimit))
                    LabeledContent(app.text("Photos", table: "Belongings"), value: app.text("\(photos.count) of \(BelongingPhoto.countLimit)", table: "Belongings"))
                    LabeledContent(app.text("Storage", table: "Belongings"), value: app.text("\(used) of \(limit)", table: "Belongings"))
                    NavigationLink { RecoveryView() } label: { Label(app.text("Backup and restore"), systemImage: "externaldrive") }
                } footer: {
                    Text(app.text("The record is encrypted on this iPhone and is not in iPhone backups. A backup file from this app includes the record and all its photos. A copy on a family iPhone includes them only if you select them.", table: "Belongings"))
                }
            }
            .navigationTitle(app.text("Belongings for insurance", table: "Belongings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(item: $edit) { RecordEditor(edit: $0) }
            .modifier(SaveFailure(failed: $failed))
            .fullScreenCover(isPresented: $scanning) {
                RoomScanner(limit: min(ScannedRoom.countLimit - (plan.rooms?.count ?? 0), BelongingsRecord.roomLimit - record.rooms.count)) { rooms in session.update { $0.recordRooms(rooms) { $0.title(app) } } }
            }
        }
    }

    private var advice: some View {
        Section {
            DetailLabel(title: app.text("Keep a copy in another place", table: "Belongings"),
                        detail: app.text("A fire or a flood can destroy this iPhone together with the things. Create a backup file or a PDF and keep it outside your home.", table: "Belongings"),
                        symbol: "externaldrive.badge.exclamationmark", color: .orange)
                .accessibilityIdentifier("record.advice")
            NavigationLink { RecoveryView() } label: { Text(app.text("Create backup")) }.accessibilityIdentifier("record.advice.backup")
            Button(app.text("Do not show this again", table: "Belongings")) { failed = !session.update { $0.changeBelongings { $0.copyAdviceSeen = true } } }
                .accessibilityIdentifier("record.advice.close")
        }
    }

    private func details(_ room: RecordedRoom, _ record: BelongingsRecord) -> String {
        let things = record.things(in: room.id).count
        let photos = room.photos.count { $0.role == .before }
        return [app.text("Things — \(things)", table: "Belongings"), app.text("Photos — \(photos)", table: "Belongings")].joined(separator: " · ")
    }
}

/// One room with its general photos and its things.
struct RoomRecordView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: UUID
    @State private var edit: RecordEdit?
    @State private var viewing: PhotoToShow?

    var body: some View {
        if let record = session.household?.belongings, let room = record.rooms.first(where: { $0.id == id }) {
            let photos = room.photos.filter { $0.role == .before }
            let things = record.things(in: id)
            List {
                Section(app.text("General photos", table: "Belongings")) {
                    if photos.isEmpty { Text(app.text("No photos", table: "Belongings")).foregroundStyle(.secondary) } else {
                        ScrollView(.horizontal) {
                            LazyHStack {
                                ForEach(photos) { photo in
                                    Button {
                                        viewing = try? PhotoToShow(id: photo.id, jpeg: photo.open(session.file(photo.id)), label: photo.dateText(app))
                                    } label: { RecordImage(photo: photo).frame(width: 150, height: 120) }.buttonStyle(.plain)
                                }
                            }
                        }.frame(height: 120)
                    }
                    Button(app.text("Edit the room", table: "Belongings"), systemImage: "pencil") { edit = .room(room) }.accessibilityIdentifier("room.edit")
                }
                if let plan = room.plan.flatMap({ session.household?.room($0) }) {
                    Section(app.text("Room plan", table: "Belongings")) {
                        Image(uiImage: RoomSketch(room: plan).image(width: 600)).resizable().scaledToFit().frame(maxHeight: 220).frame(maxWidth: .infinity)
                            .accessibilityLabel(app.text("Plan of the room from above", table: "Belongings")).accessibilityIdentifier("room.plan")
                        Text(plan.summary(app))
                        Text(plan.origin(app)).foregroundStyle(.secondary)
                    }
                }
                Section(app.text("Things", table: "Belongings")) {
                    ForEach(things) { thing in
                        Button { edit = .thing(thing) } label: { ThingLabel(thing: thing) }.buttonStyle(.plain).accessibilityIdentifier("record.thing")
                    }
                    if record.things.count < BelongingsRecord.thingLimit {
                        Button(app.text("Add a thing", table: "Belongings"), systemImage: "plus") {
                            var thing = Belonging()
                            thing.room = id
                            edit = .thing(thing)
                        }.accessibilityIdentifier("room.addThing")
                    }
                }
                if !things.isEmpty { TotalsSection(things: things) }
            }
            .navigationTitle(room.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(item: $edit) { RecordEditor(edit: $0) }
            .sheet(item: $viewing) { PhotoViewer(jpeg: $0.jpeg, label: $0.label) }
        }
    }
}

private struct RecordEditor: View {
    let edit: RecordEdit

    var body: some View {
        switch edit {
        case let .room(room): RecordedRoomEditor(room)
        case let .thing(thing): ThingEditor(thing)
        }
    }
}

struct TotalsSection: View {
    @Environment(\.appLocale) private var app
    let things: [Belonging]

    var body: some View {
        let totals = BelongingTotals(things)
        Section {
            ForEach(totals.sums, id: \.currency) { sum in
                LabeledContent(sum.currency, value: app.price(sum)).accessibilityIdentifier("record.total.\(sum.currency)")
            }
            if totals.unpriced > 0 {
                LabeledContent(app.text("Things without a price", table: "Belongings"), value: String(totals.unpriced)).accessibilityIdentifier("record.unpriced")
            }
        } header: {
            Text(app.text("Sum of the entered prices", table: "Belongings"))
        } footer: {
            Text(app.text("The sum has only the prices that you entered. The app does not convert currencies and does not estimate the value. The insurer decides what it accepts.", table: "Belongings"))
        }
    }
}
