import SwiftUI

extension QuakeCheck.Mark {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .todo: app.text("To do", table: "Quake")
        case .done: app.text("Done")
        case .notApplicable: app.text("Not applicable", table: "Quake")
        }
    }

    var symbol: String {
        switch self {
        case .todo: "circle"
        case .done: "checkmark.circle.fill"
        case .notApplicable: "minus.circle"
        }
    }
}

extension QuakeTopic {
    /// What to do. The sources of each line are in docs/EARTHQUAKE_CHECK.md.
    func advice(_ app: AppLocale) -> String {
        switch self {
        case .tall: app.text("Fix tall furniture to the wall", table: "Quake")
        case .fridge: app.text("Fix the fridge to the wall", table: "Quake")
        case .television: app.text("Fix the television", table: "Quake")
        case .bedWindow: app.text("Move the bed away from the window", table: "Quake")
        case .bedTall: app.text("Keep tall furniture away from the bed", table: "Quake")
        case .seatWindow: app.text("Look at the seats near the window", table: "Quake")
        case .seatTall: app.text("Keep tall furniture away from the seats", table: "Quake")
        case .door: app.text("Keep the way out clear", table: "Quake")
        case .pictures: app.text("Take heavy pictures and mirrors down from above beds and seats", table: "Quake")
        case .shelves: app.text("Move heavy and breakable things to low shelves", table: "Quake")
        case .hanging: app.text("Look at heavy lamps and hanging plants", table: "Quake")
        case .waterHeater: app.text("Fix the water heater to the wall", table: "Quake")
        case .walls: app.text("Find out what the wall can hold", table: "Quake")
        }
    }

    func reason(_ app: AppLocale) -> String {
        switch self {
        case .tall: app.text("It can tip over. The brackets or straps must go into a stud or another solid part of the wall.", table: "Quake")
        case .fridge: app.text("It can tip over or move. Use a strap for appliances and follow the manual of the fridge.", table: "Quake")
        case .television: app.text("It can fall. Fix it to its stand or to the wall. Fix the stand too.", table: "Quake")
        case .bedWindow: app.text("The glass can break.", table: "Quake")
        case .bedTall, .seatTall: app.text("It could fall on a person. Move it, or fix it to the wall if you cannot move it.", table: "Quake")
        case .seatWindow: app.text("The glass can break. The sources give this advice for beds. The app also uses it for seats.", table: "Quake")
        case .door: app.text("Tall furniture could fall across the door. Move it, or fix it to the wall if you cannot move it.", table: "Quake")
        case .pictures: app.text("Hang other heavy pictures on closed hooks in a solid part of the wall.", table: "Quake")
        case .shelves: app.text("Fit latches on the cupboard doors, so that things do not fall out.", table: "Quake")
        case .hanging: app.text("Check that they are held firmly. Use light pots for hanging plants.", table: "Quake")
        case .waterHeater: app.text("Use metal straps in a solid part of the wall. Leave work on gas pipes to a qualified gas specialist.", table: "Quake")
        case .walls: app.text("Plasterboard alone does not hold heavy furniture. If you are not sure, ask a specialist. If you rent, ask the owner first.", table: "Quake")
        }
    }

    /// A line of the check without a scan.
    func question(_ app: AppLocale) -> String {
        switch self {
        case .tall: app.text("Tall cupboard, wardrobe or shelves", table: "Quake")
        case .fridge: app.text("Fridge", table: "Quake")
        case .television: app.text("Television", table: "Quake")
        case .bedWindow: app.text("Bed near a window", table: "Quake")
        case .bedTall: app.text("Bed that tall furniture could fall on", table: "Quake")
        case .seatWindow: app.text("Sofa or chair near a window", table: "Quake")
        case .seatTall: app.text("Sofa or chair that tall furniture could fall on", table: "Quake")
        case .door: app.text("Tall furniture that could fall across a door", table: "Quake")
        case .pictures, .shelves, .hanging, .waterHeater, .walls: advice(app)
        }
    }
}

extension QuakeFinding {
    /// The measured sizes, so that the user can find the furniture.
    func measure(_ app: AppLocale) -> String? {
        switch measure {
        case let .size(width, top): app.text("The furniture is about \(app.length(width)) wide. Its top is about \(app.length(top)) above the floor.", table: "Quake")
        case let .gap(gap): app.text("The distance to the window is about \(app.length(gap)).", table: "Quake")
        case .none: nil
        }
    }
}

/// The limits of the check. Each screen of the check shows them.
struct QuakeLimitNote: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        Label(app.text("This is a list of things to look at. It does not show that a room, a place in it or the building is safe.", table: "Quake"),
              systemImage: "info.circle")
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("quake.limit")
    }
}

/// The rooms that the user can check.
struct QuakeRoomsView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var adding = false
    @State private var scanning = false
    @State private var failed = false

    var body: some View {
        PlanGate { plan in
            List {
                Section { QuakeLimitNote() }
                Section {
                    ForEach(plan.rooms ?? []) { room in row(room.id, room.title(app), room.quake ?? QuakeCheck(), room) }
                    ForEach(plan.quakeRooms ?? []) { room in
                        row(room.id, room.name, room.check, nil)
                            .swipeRemoval { failed = !session.update { $0.quakeRooms?.removeAll { $0.id == room.id } } }
                    }
                    if RoomScanner.isSupported, (plan.rooms ?? []).count < ScannedRoom.countLimit {
                        Button(app.text("Scan a room", table: "Quake"), systemImage: "camera.viewfinder") { scanning = true }
                            .accessibilityIdentifier("quake.scan")
                    }
                    Button(app.text("Add a room without a scan", table: "Quake"), systemImage: "plus") { adding = true }
                        .disabled((plan.quakeRooms ?? []).count >= QuakeRoom.countLimit)
                        .accessibilityIdentifier("quake.addRoom")
                } header: {
                    Text(app.text("Rooms", table: "Quake"))
                } footer: {
                    Text(app.text("Rooms from the home plan are here too. Without a scan, you answer what is in the room. The list stays encrypted on this iPhone.", table: "Quake"))
                }
            }
            .navigationTitle(app.text("Earthquake check", table: "Quake"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $adding) { QuakeRoomEditor() }
            .fullScreenCover(isPresented: $scanning) {
                RoomScanner(limit: ScannedRoom.countLimit - (plan.rooms ?? []).count) { rooms in
                    session.update { plan in
                        for room in rooms { plan.saveRoom(room) }
                        plan.updateHome { _ in }
                    }
                }
            }
            .saveFailureAlert($failed)
        }
        .overlay { if session.hidden { PrivacyCover() } }
    }

    private func row(_ id: UUID, _ name: String, _ check: QuakeCheck, _ room: ScannedRoom?) -> some View {
        let items = check.items(room)
        return NavigationLink { QuakeRoomView(id: id) } label: {
            DetailLabel(title: name, detail: app.text("Left to look at — \(items.count { $0.mark == .todo }) of \(items.count)", table: "Quake"),
                        symbol: room == nil ? "square.dashed" : "square.split.bottomrightquarter")
        }.accessibilityIdentifier("quake.room")
    }
}

/// The check of a scanned room or a room without a scan.
struct QuakeRoomView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let id: UUID

    private var removed: Bool {
        guard let plan = session.household else { return false }
        return plan.room(id) == nil && plan.quakeRooms?.contains { $0.id == id } != true
    }

    var body: some View {
        PlanGate { plan in
            if let room = plan.room(id) {
                QuakeCheckView(name: room.title(app), check: room.quake ?? QuakeCheck(), room: room) { edit in
                    session.update { plan in
                        guard let index = plan.rooms?.firstIndex(where: { $0.id == id }) else { return }
                        var check = plan.rooms?[index].quake ?? QuakeCheck()
                        edit(&check)
                        plan.rooms?[index].quake = check
                    }
                }
            } else if let room = plan.quakeRooms?.first(where: { $0.id == id }) {
                QuakeCheckView(name: room.name, check: room.check, room: nil, manual: room) { edit in
                    session.update { plan in
                        guard let index = plan.quakeRooms?.firstIndex(where: { $0.id == id }) else { return }
                        plan.quakeRooms?[index].change(edit)
                    }
                }
            } else {
                ContentUnavailableView(app.text("This room is not in the plan.", table: "Quake"), systemImage: "square.dashed")
            }
        }
        .overlay { if session.hidden { PrivacyCover() } }
        .onChange(of: removed) { _, removed in if removed { dismiss() } }
    }
}

/// Adds or changes a room without a scan.
private struct QuakeRoomEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var room: QuakeRoom
    private let isNew: Bool

    init(_ room: QuakeRoom? = nil) {
        isNew = room == nil
        _room = State(initialValue: room ?? QuakeRoom(name: ""))
    }

    var body: some View {
        Editor(title: app.text("Room", table: "Quake"), draft: room, valid: room.valid, remove: isNew ? nil : { [id = room.id] in
            session.update { $0.quakeRooms?.removeAll { $0.id == id } }
        }, save: {
            session.update { plan in
                var rooms = plan.quakeRooms ?? []
                if let index = rooms.firstIndex(where: { $0.id == room.id }) { rooms[index] = room } else { rooms.append(room) }
                plan.quakeRooms = rooms
            }
        }) {
            Section {
                EntryField(title: app.text("Name", table: "Quake"), prompt: app.text("For example, bedroom", table: "Quake"), text: $room.name, fieldID: "quake.name")
            }
            QuakeAnswerRows(scanned: false, answers: $room.check.answers)
        }
    }
}

/// The questions of the check without LiDAR.
private struct QuakeAnswerRows: View {
    @Environment(\.appLocale) private var app
    let scanned: Bool
    @Binding var answers: Set<QuakeTopic>

    var body: some View {
        Section {
            ForEach(QuakeTopic.answers) { topic in
                Toggle(topic.question(app), isOn: Binding(get: { answers.contains(topic) }, set: { on in
                    if on { answers.insert(topic) } else { answers.remove(topic) }
                }))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("quake.answer.\(topic.rawValue)")
            }
        } header: {
            Text(app.text("What is in the room", table: "Quake"))
        } footer: {
            Text(scanned ? app.text("Turn on only the lines for things that the scan did not find.", table: "Quake")
                : app.text("Turn on each line that is true for this room. The app adds it to the list.", table: "Quake"))
        }
    }
}

/// The checklist of one room. `room` has a value only for a scanned room.
private struct QuakeCheckView: View {
    @Environment(\.appLocale) private var app
    let name: String
    let check: QuakeCheck
    let room: ScannedRoom?
    var manual: QuakeRoom?
    /// Saves a change and returns false if the save failed.
    let update: ((inout QuakeCheck) -> Void) -> Bool
    @State private var failed = false
    @State private var answering = false
    @State private var adding = false
    @State private var removing: String?

    var body: some View {
        let items = check.items(room)
        let found = items.filter { if case .scan = $0.origin { true } else { false } }
        let left = items.count { $0.mark == .todo }
        List {
            Section {
                QuakeLimitNote()
                Text(app.text("Left to look at — \(left) of \(items.count)", table: "Quake")).accessibilityIdentifier("quake.left")
            }
            if room?.source == .scan || !found.isEmpty {
                Section {
                    ForEach(found) { row($0) }
                    // The limits below are most important when the rules find nothing.
                    if found.isEmpty { Text(app.text("The app selected nothing in this scan. Look around the room yourself.", table: "Quake")).accessibilityIdentifier("quake.nothing") }
                } header: {
                    Text(app.text("Found in the scan", table: "Quake"))
                } footer: {
                    Text(app.text("The scan can miss things or give a wrong size. The app selects each fridge and television, furniture with its top at \(app.length(QuakeLimits.tall)) or higher, beds and seats up to \(app.length(QuakeLimits.window)) from a window, and places that falling furniture could reach. These limits are not safety limits.", table: "Quake"))
                }
            }
            section(items.filter { $0.origin == .answer }, app.text("From your answers", table: "Quake")) { EmptyView() }
            Section {
                Button(manual == nil ? app.text("What is in the room", table: "Quake") : app.text("Edit the room", table: "Quake"), systemImage: "checklist") { answering = true }
                    .accessibilityIdentifier("quake.answers")
            } footer: {
                if room?.source == .scan { Text(app.text("Add the things that the scan did not find.", table: "Quake")) }
            }
            section(items.filter { $0.origin == .unseen }, app.text("Look at these yourself", table: "Quake")) {
                Text(app.text("A scan does not find these things, so they are always in the list.", table: "Quake"))
            }
            Section(app.text("Your items", table: "Quake")) {
                ForEach(items.filter { $0.topic == nil }) { item in
                    row(item).swipeRemoval { change { $0.removeOwn(item.id) } }
                }
                Button(app.text("Add an item", table: "Quake"), systemImage: "plus") { adding = true }
                    .disabled(check.own.count >= QuakeCheck.ownLimit)
                    .accessibilityIdentifier("quake.add")
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(isPresented: $answering) { if let manual { QuakeRoomEditor(manual) } else { QuakeAnswersEditor(answers: check.answers, update: update) } }
        .sheet(isPresented: $adding) { QuakeItemEditor(update: update) }
        .confirmationDialog(app.text("Remove from the plan?"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible, presenting: removing) { id in
            Button(app.text("Remove"), role: .destructive) { change { $0.removeOwn(id) } }
        }
        .saveFailureAlert($failed)
    }

    private func change(_ edit: (inout QuakeCheck) -> Void) { failed = !update(edit) }

    @ViewBuilder private func section(_ items: [QuakeCheck.Item], _ title: String, @ViewBuilder footer: () -> some View) -> some View {
        if !items.isEmpty {
            Section { ForEach(items) { row($0) } } header: { Text(title) } footer: { footer() }
        }
    }

    private func row(_ item: QuakeCheck.Item) -> some View {
        Menu {
            Picker(app.text("Status", table: "Quake"), selection: Binding(get: { item.mark }, set: { mark in change { $0.set(mark, for: item.id, room: room) } })) {
                ForEach(QuakeCheck.Mark.allCases) { Label($0.title(app), systemImage: $0.symbol).tag($0) }
            }
            if item.topic == nil {
                Button(app.text("Remove"), systemImage: "trash", role: .destructive) { removing = item.id }
            }
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title(item)).foregroundStyle(.primary)
                    if let reason = reason(item) { Text(reason).font(.subheadline).foregroundStyle(.secondary) }
                    Text(item.mark.title(app)).font(.subheadline.bold()).foregroundStyle(item.mark == .todo ? .orange : .secondary)
                }.fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: item.mark.symbol).foregroundStyle(item.mark == .todo ? .orange : .secondary)
            }.menuRow()
        }
        .accessibilityIdentifier("quake.item.\(item.topic?.rawValue ?? "own")")
    }

    private func title(_ item: QuakeCheck.Item) -> String {
        if case let .own(text) = item.origin { return text }
        return item.topic?.advice(app) ?? ""
    }

    private func reason(_ item: QuakeCheck.Item) -> String? {
        guard let topic = item.topic else { return nil }
        guard case let .scan(finding) = item.origin, let measure = finding.measure(app) else { return topic.reason(app) }
        return measure + " " + topic.reason(app)
    }
}

/// Adds what the scan missed.
private struct QuakeAnswersEditor: View {
    @Environment(\.appLocale) private var app
    @State var answers: Set<QuakeTopic>
    let update: ((inout QuakeCheck) -> Void) -> Bool

    var body: some View {
        Editor(title: app.text("What is in the room", table: "Quake"), draft: answers, save: { update { $0.answers = answers } }) {
            QuakeAnswerRows(scanned: true, answers: $answers)
        }
    }
}

private struct QuakeItemEditor: View {
    @Environment(\.appLocale) private var app
    let update: ((inout QuakeCheck) -> Void) -> Bool
    @State private var text = ""

    var body: some View {
        Editor(title: app.text("Your item", table: "Quake"), draft: text, valid: !text.trimmed.isEmpty && text.count <= QuakeCheck.textLimit,
               save: { update { $0.add(text) } }) {
            EntryField(title: app.text("What to look at or fix", table: "Quake"), prompt: app.text("For example, a heavy vase on a shelf", table: "Quake"),
                       text: $text, fieldID: "quake.text")
        }
    }
}

extension AppLocale {
    /// A length in a room. The number format follows the region.
    func length(_ meters: Double) -> String {
        Measurement(value: meters, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))).locale(locale))
    }
}
