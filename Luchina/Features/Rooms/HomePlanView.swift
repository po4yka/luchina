import SwiftUI

/// The home plan with exits: the drawing, and the same data as text. It needs an unlocked family plan.
struct HomePlanView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session

    var body: some View {
        Group {
            if let plan = session.household { HomePlanList(plan: plan) }
        }
        .navigationTitle(app.text("Home plan", table: "Home"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct HomePlanList: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let plan: Household
    @State private var editing: RoomEditor.Draft?
    @State private var marking: HomePlan.Mark?
    @State private var arranging = false
    @State private var scanning = false
    /// The user chose to draw in the scanner. The editor opens after the scanner closes.
    @State private var drawsNext = false
    @State private var failed = false

    private var rooms: [ScannedRoom] { plan.rooms ?? [] }

    var body: some View {
        let home = plan.homePlan
        List {
            drawingSection
            missing(home)
            Section {
                ForEach(Array(rooms.enumerated()), id: \.element.id) { index, room in row(index + 1, room, home) }
                if rooms.count < ScannedRoom.countLimit {
                    Button(app.text("Scan rooms", table: "Home"), systemImage: "camera.viewfinder") { scanning = true }.accessibilityIdentifier("home.scan")
                    Button(app.text("Draw a room", table: "Home"), systemImage: "square.and.pencil") { editing = .new(in: plan) }.accessibilityIdentifier("home.draw")
                }
            } header: {
                Text(app.text("Rooms", table: "Home"))
            } footer: {
                Text(app.text("One plan shows one floor. A scan needs an iPhone with LiDAR. You can draw rooms on any iPhone.", table: "Home"))
            }
            Section(app.text("Exits, extinguisher and shutoffs", table: "Home")) {
                ForEach(home.marks) { mark in
                    Button { marking = mark } label: {
                        DetailLabel(title: mark.kind.title(app), detail: plan.location(of: mark, app), symbol: mark.kind.symbol, color: .primary)
                    }.buttonStyle(.plain).accessibilityHint(app.text("Edit", table: "Home")).accessibilityIdentifier("home.mark")
                        .swipeRemoval { failed = !session.update { $0.updateHome { $0.marks.removeAll { $0.id == mark.id } } } }
                }
                if home.marks.count < HomePlan.markLimit {
                    Menu {
                        ForEach(HomePlan.Mark.Kind.allCases, id: \.self) { kind in
                            Button(kind.title(app), systemImage: kind.symbol) { marking = newMark(kind) }
                        }
                    } label: {
                        Label(app.text("Mark a place", table: "Home"), systemImage: "plus.circle.fill").menuRow()
                    }.accessibilityIdentifier("home.addMark")
                }
            }
            meeting(home)
            Section {
                NavigationLink { HomePaperView(plan: plan, app: app) } label: {
                    Label(app.text("Print or share PDF", table: "Family"), systemImage: "printer")
                }.disabled(rooms.isEmpty).accessibilityIdentifier("home.paper")
                if let guide = Guide.destination("home-fire-plan", in: Guide.catalog(app)), !session.urgent {
                    NavigationLink { GuideView(place: guide) } label: { Label(guide.guide.title, systemImage: guide.guide.icon) }
                        .accessibilityIdentifier("home.guide")
                }
            } footer: {
                Text(app.text("The plan stays encrypted on this iPhone. It is also in your backups and in the family copy, if you make them. A family copy can go to a trusted iPhone, but the plan that you agree on together does not contain it.", table: "Home"))
            }
        }
        .sheet(item: $editing) { RoomEditor($0) }
        .sheet(item: $marking) { MarkEditor(mark: $0, plan: plan) }
        .sheet(isPresented: $arranging) { ArrangeView(plan: plan) }
        .fullScreenCover(isPresented: $scanning, onDismiss: {
            if drawsNext { editing = .new(in: session.household ?? plan) }
            drawsNext = false
        }) {
            RoomScanner(draw: { drawsNext = true }, limit: ScannedRoom.countLimit - rooms.count) { new in
                session.update { plan in
                    for room in new { plan.saveRoom(room) }
                    plan.updateHome { _ in }
                }
            }
        }
        .saveFailureAlert($failed)
    }

    @ViewBuilder private var drawingSection: some View {
        Section {
            if rooms.isEmpty {
                ContentUnavailableView {
                    Label(app.text("No rooms yet", table: "Home"), systemImage: "square.split.bottomrightquarter")
                } description: {
                    Text(app.text("Scan or draw each room. Then mark two ways out of it, the exits and the shutoffs.", table: "Home"))
                }
            } else {
                HomeCanvas { HomeDrawing(plan, colors: $0) }.frame(height: 340).listRowInsets(EdgeInsets())
                Button(app.text("Arrange the rooms", table: "Home"), systemImage: "arrow.up.and.down.and.arrow.left.and.right") { arranging = true }
                    .accessibilityIdentifier("home.arrange")
            }
        } footer: {
            if !rooms.isEmpty {
                Text(app.text("An arrow shows a way out that you marked. The app does not calculate a route and does not know if a way is safe.", table: "Home"))
            }
        }
    }

    /// Only missing entries. The app never says that the plan is complete or safe.
    @ViewBuilder private func missing(_ home: HomePlan) -> some View {
        let open = plan.roomsWithoutSecondWay
        let hasExit = home.marks.contains { $0.kind == .exit }
        if !rooms.isEmpty, !open.isEmpty || !hasExit || plan.homeMeeting == nil {
            Section(app.text("Not marked yet", table: "Home")) {
                ForEach(open) { room in
                    Button { edit(room) } label: {
                        DetailLabel(title: name(of: room), detail: home.place(of: room.id)?.missingWays(app) ?? "", symbol: "exclamationmark.triangle", color: .orange)
                    }.buttonStyle(.plain).accessibilityIdentifier("home.missingWay")
                }
                if !hasExit { Label(app.text("No exit from the home is marked.", table: "Home"), systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
                if plan.homeMeeting == nil { Label(app.text("No meeting point is selected.", table: "Home"), systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
            }
        }
    }

    private func row(_ number: Int, _ room: ScannedRoom, _ home: HomePlan) -> some View {
        Button { edit(room) } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "\(number) · " + room.title(app)).font(.headline)
                Text(room.summary(app)).font(.subheadline).foregroundStyle(.secondary)
                if let text = plan.neighbourNames(of: room.id, app) { Text(text).font(.subheadline).foregroundStyle(.secondary) }
                if let place = home.place(of: room.id) {
                    let names = place.wayNames(in: room, app)
                    Text(names.isEmpty ? app.text("No way out is marked.", table: "Home") : app.text("Ways out", table: "Home") + ": " + names.joined(separator: "; ")).font(.subheadline)
                }
            }
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
        .accessibilityHint(app.text("Edit", table: "Home")).accessibilityIdentifier("home.room")
        .swipeRemoval { failed = !session.update { $0.removeRoom(room.id) } }
    }

    private func meeting(_ home: HomePlan) -> some View {
        Section {
            if !plan.points.isEmpty {
                Picker(app.text("Meeting point"), selection: Binding { plan.homeMeeting?.id } set: { id in failed = !session.update { $0.updateHome { $0.meeting = id } } }) {
                    Text(app.text("Not set")).tag(UUID?.none)
                    ForEach(plan.points) { Text($0.name).tag(UUID?.some($0.id)) }
                }.pickerStyle(.navigationLink).accessibilityIdentifier("home.meeting")
            }
            NavigationLink {
                PointsView(plan: plan).navigationTitle(app.text("Meeting points")).navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            } label: { Label(app.text("Meeting points"), systemImage: "mappin.and.ellipse") }.accessibilityIdentifier("home.points")
        } header: {
            Text(app.text("Meeting point"))
        } footer: {
            Text(app.text("Select the place outside where everyone meets after leaving the home.", table: "Home"))
        }
    }

    private func name(of room: ScannedRoom) -> String { plan.number(of: room.id).map { "\($0) · " + room.title(app) } ?? room.title(app) }

    private func edit(_ room: ScannedRoom) { editing = RoomEditor.Draft(room, in: plan) }

    private func newMark(_ kind: HomePlan.Mark.Kind) -> HomePlan.Mark {
        let room = rooms.first
        return HomePlan.Mark(kind: kind, room: room?.id, spot: room?.openings.first?.center ?? room?.middle ?? FloorPoint(x: 0, y: 0))
    }
}

extension Household {
    func number(of room: UUID) -> Int? { rooms?.firstIndex { $0.id == room }.map { $0 + 1 } }

    /// The room, the place in it and the note of a mark as text.
    func location(of mark: HomePlan.Mark, _ app: AppLocale) -> String {
        var parts = [app.text("Outside the drawn rooms", table: "Home")]
        if let id = mark.room, let room = room(id), let place = homePlan.place(of: id) {
            parts = ["\(number(of: id) ?? 0) · " + room.title(app)]
            if (mark.spot - room.middle).length < 0.3 {
                parts.append(app.text("Middle of the room", table: "Home"))
            } else if let part = room.nearest(to: mark.spot) {
                let name = room.openings.firstIndex { $0.id == part.id }.map { room.name(ofOpening: $0, app) } ?? part.kind.title(app)
                let position = name + ", " + place.side(of: part, in: room).title(app)
                parts.append(app.text("Near: \(position)", table: "Home"))
            }
        }
        return (parts + [mark.note]).filter { !$0.trimmed.isEmpty }.joined(separator: " — ")
    }

    func neighbourNames(of id: UUID, _ app: AppLocale) -> String? {
        let names = neighbours(of: id).map { "\(number(of: $0.room.id) ?? 0) · " + $0.room.title(app) + ", " + $0.side.title(app) }
        let list = names.joined(separator: "; ")
        return names.isEmpty ? nil : app.text("Next to it: \(list)", table: "Home")
    }
}

extension ScannedRoom {
    /// A door or a window within one metre, or the nearest wall.
    func nearest(to point: FloorPoint) -> Surface? {
        func first(_ parts: [Surface]) -> Surface? { parts.min { $0.distance(to: point) < $1.distance(to: point) } }
        if let opening = first(openings), opening.distance(to: point) <= 1 { return opening }
        return first(walls)
    }
}

/// Marks one exit, extinguisher or shutoff.
private struct MarkEditor: View {
    /// Places that VoiceOver users can select without a tap on the drawing.
    private enum Spot: Hashable { case middle, wall(UUID), opening(UUID), own }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var mark: HomePlan.Mark
    let plan: Household

    private var room: ScannedRoom? { mark.room.flatMap(plan.room) }

    var body: some View {
        Editor(title: mark.kind.title(app), draft: mark, valid: mark.note.count <= HomePlan.noteLimit && (room != nil || !mark.note.trimmed.isEmpty),
               remove: plan.homePlan.marks.contains { $0.id == mark.id } ? { session.update { $0.updateHome { $0.marks.removeAll { $0.id == mark.id } } } } : nil, save: save) {
            Section {
                Picker(app.text("Type", table: "Home"), selection: $mark.kind) {
                    ForEach(HomePlan.Mark.Kind.allCases, id: \.self) { Text($0.title(app)).tag($0) }
                }.pickerStyle(.navigationLink)
                Picker(app.text("Room", table: "Rooms"), selection: Binding { mark.room } set: { id in
                    mark.room = id
                    mark.spot = room?.middle ?? FloorPoint(x: 0, y: 0)
                }) {
                    ForEach(Array((plan.rooms ?? []).enumerated()), id: \.element.id) { index, room in Text(verbatim: "\(index + 1) · " + room.title(app)).tag(UUID?.some(room.id)) }
                    Text(app.text("Outside the drawn rooms", table: "Home")).tag(UUID?.none)
                }.pickerStyle(.navigationLink).accessibilityIdentifier("mark.room")
            }
            if let room {
                Section {
                    GeometryReader { geo in
                        RoomPreview(room: room, marks: [mark], numbers: .openings).contentShape(.rect).onTapGesture { location in
                            let drawing = HomeDrawing(room, colors: .print)
                            // The canvas has a margin of 4 points.
                            let point = HomeDrawing.Scale(drawing.bounds, in: CGRect(origin: .zero, size: geo.size).insetBy(dx: 4, dy: 4)).plan(location)
                            if let spot = room.spot(near: point) { mark.spot = spot }
                        }
                    }.frame(height: 240)
                    Picker(app.text("Place in the room", table: "Home"), selection: Binding { spot(in: room) } set: { move(to: $0, in: room) }) {
                        Text(app.text("Middle of the room", table: "Home")).tag(Spot.middle)
                        ForEach(Array(room.openings.enumerated()), id: \.element.id) { index, part in Text(room.name(ofOpening: index, app)).tag(Spot.opening(part.id)) }
                        ForEach(Array(room.walls.enumerated()), id: \.element.id) { index, wall in
                            Text(app.text("Wall", table: "Rooms") + " \(index + 1) · " + app.metres(wall.width)).tag(Spot.wall(wall.id))
                        }
                        if spot(in: room) == .own { Text(app.text("Own place", table: "Home")).tag(Spot.own) }
                    }.pickerStyle(.navigationLink)
                } footer: {
                    Text(app.text("Tap the drawing or select a place from the list.", table: "Home"))
                }
            }
            Section {
                EntryField(title: app.text("Note", table: "Home"), prompt: app.text("For example, behind the panel next to the door", table: "Home"), text: $mark.note, fieldID: "mark.note")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if room == nil { Text(app.text("Describe where it is, for example in the stairwell.", table: "Home")) }
                    if [.gas, .water, .electricity].contains(mark.kind) {
                        Text(app.text("Ask your building manager or supplier how to use this shutoff before you need it.", table: "Home"))
                    }
                }
            }
        }
    }

    private func spot(in room: ScannedRoom) -> Spot {
        if let part = room.openings.first(where: { ($0.center - mark.spot).length < 0.01 }) { return .opening(part.id) }
        if let wall = room.walls.first(where: { ($0.center - mark.spot).length < 0.01 }) { return .wall(wall.id) }
        return (room.middle - mark.spot).length < 0.01 ? .middle : .own
    }

    private func move(to spot: Spot, in room: ScannedRoom) {
        switch spot {
        case .middle: mark.spot = room.middle
        case let .opening(id), let .wall(id): mark.spot = room.surfaces.first { $0.id == id }?.center ?? mark.spot
        case .own: break
        }
    }

    private func save() -> Bool {
        session.update { plan in
            plan.updateHome { home in
                if let index = home.marks.firstIndex(where: { $0.id == mark.id }) { home.marks[index] = mark } else { home.marks.append(mark) }
            }
        }
    }
}

/// Moves and turns the rooms. The buttons do the same as a drag.
private struct ArrangeView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(Session.self) private var session
    @State private var plan: Household
    @State private var selected: UUID
    @State private var bounds: CGRect
    /// The position at the start of a drag.
    @State private var start: FloorPoint?
    @State private var missed = false
    /// It becomes false also when the system cancels the drag.
    @GestureState private var touching = false

    init(plan: Household) {
        var plan = plan
        plan.updateHome { _ in }
        _plan = State(initialValue: plan)
        _selected = State(initialValue: plan.rooms?.first?.id ?? UUID())
        _bounds = State(initialValue: Self.area(plan))
    }

    private static func area(_ plan: Household) -> CGRect { HomeDrawing(plan, colors: .print).bounds.insetBy(dx: -1, dy: -1) }

    var body: some View {
        Editor(title: app.text("Arrange the rooms", table: "Home"), draft: plan.home, save: {
            let places = plan.home?.places ?? []
            return session.update { $0.updateHome { home in home.places = places } }
        }) {
            Section { canvas } footer: { Text(app.text("Drag a room, or select it and use the buttons. Put rooms with a common wall next to each other.", table: "Home")) }
            Section {
                Picker(app.text("Room", table: "Rooms"), selection: $selected) {
                    ForEach(Array((plan.rooms ?? []).enumerated()), id: \.element.id) { index, room in Text(verbatim: "\(index + 1) · " + room.title(app)).tag(room.id) }
                }.pickerStyle(.navigationLink)
                Text(position).font(.subheadline).foregroundStyle(.secondary).accessibilityIdentifier("arrange.position")
                MoveButtons { move in
                    change { place, room in
                        place.position = (place.position + move).rounded
                        // Less than half a step, so a room can reach a wall with any size and can leave it again.
                        place.position = place.snapped(room, to: others, within: 0.05)
                    }
                    bounds = Self.area(plan)
                    AccessibilityNotification.Announcement(position).post()
                }
                Button(app.text("Turn the room", table: "Home"), systemImage: "rotate.right") {
                    change { place, room in place.turn(room) }
                    bounds = Self.area(plan)
                    AccessibilityNotification.Announcement(position).post()
                }.accessibilityIdentifier("arrange.turn")
            }
        }
    }

    private var others: [(start: FloorPoint, end: FloorPoint)] {
        let home = plan.homePlan
        return (plan.rooms ?? []).filter { $0.id != selected }.compactMap { room in home.place(of: room.id)?.box(of: room) }
    }

    /// The place of the selected room as text.
    private var position: String {
        let home = plan.homePlan
        let starts = home.places.map(\.position)
        guard let own = home.place(of: selected)?.position, let left = starts.map(\.x).min(), let top = starts.map(\.y).min() else { return "" }
        return [app.edges(own - FloorPoint(x: left, y: top)), plan.neighbourNames(of: selected, app)].compactMap(\.self).joined(separator: " ")
    }

    private func change(_ edit: (inout HomePlan.Place, ScannedRoom) -> Void) {
        guard let room = plan.room(selected) else { return }
        plan.updateHome { home in
            guard let index = home.places.firstIndex(where: { $0.room == selected }) else { return }
            edit(&home.places[index], room)
        }
    }

    private var canvas: some View {
        GeometryReader { geo in
            // The canvas has a margin of 4 points.
            let scale = HomeDrawing.Scale(bounds, in: CGRect(origin: .zero, size: geo.size).insetBy(dx: 4, dy: 4))
            HomeCanvas(make: { HomeDrawing(plan, colors: $0, selected: selected) }, bounds: bounds)
                .contentShape(.rect)
                .highPriorityGesture(DragGesture(minimumDistance: 0).updating($touching) { _, state, _ in state = true }.onChanged { value in
                    if start == nil, !missed {
                        guard let id = HomeDrawing(plan, colors: .print).room(at: scale.plan(value.startLocation)) else { return missed = true }
                        selected = id
                        start = plan.homePlan.place(of: id)?.position
                    }
                    guard let start, hypot(value.translation.width, value.translation.height) > 4 else { return }
                    let others = others
                    change { place, room in
                        place.position = start + FloorPoint(x: value.translation.width / scale.factor, y: value.translation.height / scale.factor)
                        place.position = place.snapped(room, to: others)
                    }
                })
                .onChange(of: touching) { _, touching in
                    guard !touching else { return }
                    (start, missed) = (nil, false)
                    // The area changes only without a finger, so the drawing does not move below it.
                    bounds = Self.area(plan)
                }
        }.frame(height: 340)
    }
}
