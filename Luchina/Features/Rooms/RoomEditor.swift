import SwiftUI

extension AppLocale {
    /// A length for the user. The plan has no smaller unit than a centimetre.
    func metres(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(0 ... 2)).locale(locale))
        return text("\(number) m", table: "Home")
    }

    /// A place on a drawing for a user who does not see it.
    func edges(_ point: FloorPoint) -> String { text("From the left edge: \(metres(point.x)). From the top edge: \(metres(point.y)).", table: "Home") }
}

/// Edits one room: its name, walls, doors and ways out. A new room starts as a rectangle.
struct RoomEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var draft: Draft

    struct Draft: Equatable, Identifiable {
        var room: ScannedRoom
        var place: HomePlan.Place
        /// The move of the first corner. The marks in the room follow it.
        var shift = FloorPoint(x: 0, y: 0)
        var id: UUID { room.id }

        init(_ room: ScannedRoom, in plan: Household) {
            self.room = room
            var plan = plan
            plan.saveRoom(room)
            place = plan.homePlan.place(of: room.id) ?? HomePlan.Place(room: room.id)
        }

        /// A rectangle that the user changes.
        static func new(in plan: Household) -> Draft? {
            ScannedRoom(drawing: rectangle(4, 3)).map { Draft($0, in: plan) }
        }

        static func rectangle(_ width: Double, _ length: Double) -> [FloorPoint] {
            [FloorPoint(x: 0, y: 0), FloorPoint(x: width, y: 0), FloorPoint(x: width, y: length), FloorPoint(x: 0, y: length)]
        }

        mutating func redraw(_ outline: [FloorPoint]) {
            let old = room
            guard let move = room.redraw(outline) else { return }
            place.follow(move, from: old, to: room)
            shift = shift + move
            dropLostWays()
        }

        mutating func dropLostWays() {
            let openings = Set(room.openings.map(\.id))
            place.ways.removeAll { $0.opening.map { !openings.contains($0) } ?? false }
        }

        func save(in plan: inout Household) {
            var room = room
            // The check opens from this editor and saves its own changes, so the draft can have an old value.
            room.quake = plan.room(room.id)?.quake
            plan.saveRoom(room)
            plan.updateHome { home in
                if let index = home.places.firstIndex(where: { $0.room == room.id }) { home.places[index] = place }
                for index in home.marks.indices where home.marks[index].room == room.id { home.marks[index].spot = home.marks[index].spot - shift }
            }
        }
    }

    init(_ draft: Draft) { _draft = State(initialValue: draft) }

    private var saved: Bool { session.household?.room(draft.room.id) != nil }

    var body: some View {
        Editor(title: app.text("Room", table: "Rooms"), draft: draft, valid: draft.room.valid && draft.place.ways.allSatisfy { $0.note.count <= HomePlan.noteLimit },
               remove: saved ? { session.update { $0.removeRoom(draft.room.id) } } : nil, save: { session.update { draft.save(in: &$0) } }) {
            Section {
                RoomPreview(room: draft.room, ways: draft.place.ways, numbers: .openings)
            } footer: {
                Text(draft.room.summary(app))
            }
            Section {
                EntryField(title: app.text("Name", table: "Home"), prompt: app.text("For example, a child’s room", table: "Home"), text: $draft.room.name, fieldID: "room.name")
                Picker(app.text("Room type", table: "Rooms"), selection: $draft.room.use) {
                    Text(app.text("Not set")).tag(ScannedRoom.Use?.none)
                    ForEach(ScannedRoom.Use.allCases, id: \.self) { Text($0.title(app)).tag(ScannedRoom.Use?.some($0)) }
                }.pickerStyle(.navigationLink).accessibilityIdentifier("room.use")
                if draft.room.source == .drawing {
                    NavigationLink { OutlineEditor(draft: $draft) } label: {
                        Label(app.text("Walls and corners", table: "Home"), systemImage: "skew")
                    }.accessibilityIdentifier("room.outline")
                }
            } footer: {
                if draft.room.source == .scan {
                    Text(app.text("The walls come from a scan. To change them, remove the room and scan or draw it again.", table: "Home"))
                }
            }
            openings
            ways
            if saved {
                Section {
                    NavigationLink { QuakeRoomView(id: draft.room.id) } label: { Label(app.text("Earthquake check", table: "Quake"), systemImage: "checklist") }
                        .accessibilityIdentifier("room.quake")
                } footer: {
                    Text(app.text("The check uses the saved room.", table: "Quake"))
                }
            }
        }
    }

    private var openings: some View {
        Section(app.text("Doors and windows", table: "Home")) {
            ForEach(Array(draft.room.openings.enumerated()), id: \.element.id) { index, part in
                NavigationLink { OpeningEditor(draft: $draft, id: part.id) } label: {
                    LabeledContent(draft.room.name(ofOpening: index, app), value: app.metres(part.width) + ", " + HomePlan.Place(room: draft.room.id).side(of: part, in: draft.room).title(app))
                }.accessibilityIdentifier("room.opening")
            }
            Menu {
                ForEach([ScannedRoom.Surface.Kind.door, .window, .opening], id: \.self) { kind in
                    Button(kind.title(app)) { add(kind) }
                }
            } label: {
                Label(app.text("Add a door or a window", table: "Home"), systemImage: "plus.circle.fill").menuRow()
            }.accessibilityIdentifier("room.addOpening")
        }
    }

    private var ways: some View {
        Section {
            ForEach(Array(draft.room.openings.enumerated()), id: \.element.id) { index, part in
                Toggle(draft.room.name(ofOpening: index, app), isOn: way(part.id)).accessibilityIdentifier("room.way")
            }
            EntryField(title: app.text("Another way out", table: "Home"), prompt: app.text("For example, through the balcony", table: "Home"), text: otherWay, fieldID: "room.otherWay")
        } header: {
            Text(app.text("Ways out", table: "Home"))
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if let text = draft.place.missingWays(app) { Label(text, systemImage: "exclamationmark.triangle").foregroundStyle(.orange).accessibilityIdentifier("room.missingWay") }
                Text(app.text("Select what you will use to leave the room. Check yourself that each door and window opens and that you can get out through it. The app cannot check this.", table: "Home"))
            }
        }
    }

    private func way(_ id: UUID) -> Binding<Bool> {
        Binding {
            draft.place.ways.contains { $0.opening == id }
        } set: { on in
            if !on { draft.place.ways.removeAll { $0.opening == id } } else { draft.place.ways.append(HomePlan.Way(opening: id)) }
        }
    }

    private var otherWay: Binding<String> {
        Binding {
            draft.place.ways.first { $0.opening == nil }?.note ?? ""
        } set: { text in
            let index = draft.place.ways.firstIndex { $0.opening == nil }
            if text.trimmed.isEmpty { draft.place.ways.removeAll { $0.opening == nil } }
            else if let index { draft.place.ways[index].note = text }
            else { draft.place.ways.append(HomePlan.Way(note: text)) }
        }
    }

    private func add(_ kind: ScannedRoom.Surface.Kind) {
        // The first wall without a part gives a place that nothing covers.
        let used = Set(draft.room.openings.compactMap(\.wall))
        guard draft.room.surfaces.count < ScannedRoom.partLimit,
              let wall = draft.room.walls.first(where: { !used.contains($0.id) }) ?? draft.room.walls.first else { return }
        draft.room.surfaces.append(ScannedRoom.opening(kind, on: wall, distance: wall.width / 2, width: kind == .window ? 1.2 : 0.9))
    }
}

extension ScannedRoom {
    /// The number in the drawing and the kind.
    func name(ofOpening index: Int, _ app: AppLocale) -> String { "\(index + 1) · " + openings[index].kind.title(app) }
}

extension PlanSide {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .left: app.text("on the left", table: "Home")
        case .right: app.text("on the right", table: "Home")
        case .top: app.text("at the top", table: "Home")
        case .bottom: app.text("at the bottom", table: "Home")
        }
    }
}

extension HomePlan.Place {
    /// A list of what is not marked yet. It says nothing about the safety of the marked ways.
    func missingWays(_ app: AppLocale) -> String? {
        switch ways.count {
        case 0: app.text("No way out is marked.", table: "Home")
        case 1: app.text("No second way out is marked.", table: "Home")
        default: nil
        }
    }

    func wayNames(in room: ScannedRoom, _ app: AppLocale) -> [String] {
        ways.compactMap { way in
            guard let id = way.opening else { return way.note }
            return room.openings.firstIndex { $0.id == id }.map { room.name(ofOpening: $0, app) + ", " + side(of: room.openings[$0], in: room).title(app) }
        }
    }
}

struct RoomPreview: View {
    enum Numbers { case openings, walls, none }

    @Environment(\.appLocale) private var app
    let room: ScannedRoom
    var ways: [HomePlan.Way] = []
    var marks: [HomePlan.Mark] = []
    var numbers = Numbers.none
    var selected: UUID?

    var body: some View {
        HomeCanvas { colors in
            var drawing = HomeDrawing(room, ways: ways, marks: marks, colors: colors)
            drawing.labels = labels
            return drawing
        }.frame(height: 240)
    }

    /// The numbers are inside the room, so that they do not cover the arrows.
    private var labels: [(point: FloorPoint, text: String, strong: Bool)] {
        let parts = switch numbers {
        case .openings: room.openings
        case .walls: room.walls
        case .none: [ScannedRoom.Surface]()
        }
        return parts.enumerated().map { index, part in
            (part.center - room.outward(part) * 0.45, "\(index + 1)", part.id == selected)
        }
    }
}

/// The kind, wall, width and position of one door or window.
private struct OpeningEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Binding var draft: RoomEditor.Draft
    let id: UUID

    private var part: ScannedRoom.Surface? { draft.room.surfaces.first { $0.id == id } }

    var body: some View {
        Form {
            if let part, let wall = draft.room.wall(of: part) {
                Section { RoomPreview(room: draft.room, ways: draft.place.ways, numbers: .walls, selected: wall.id) } footer: {
                    Text(app.text("The numbers show the walls.", table: "Home"))
                }
                Section {
                    Picker(app.text("Type", table: "Home"), selection: Binding { part.kind } set: { change(part, kind: $0) }) {
                        ForEach([ScannedRoom.Surface.Kind.door, .window, .opening], id: \.self) { Text($0.title(app)).tag($0) }
                    }.pickerStyle(.navigationLink)
                    Picker(app.text("Wall", table: "Rooms"), selection: Binding { wall.id } set: { id in change(part, wall: draft.room.walls.first { $0.id == id }) }) {
                        ForEach(Array(draft.room.walls.enumerated()), id: \.element.id) { index, wall in
                            Text(verbatim: "\(index + 1) · " + app.metres(wall.width)).tag(wall.id)
                        }
                    }.pickerStyle(.navigationLink)
                    slider(app.text("Width", table: "Home"), part.width, 0.3 ... max(0.4, wall.width)) { change(part, width: $0) }
                    let start = part.width / 2
                    if wall.width - part.width > 0.1 {
                        slider(app.text("Position on the wall", table: "Home"), draft.room.distance(of: part, on: wall), start ... wall.width - start) { change(part, distance: $0) }
                    }
                }
                Section { RemoveButton(remove: remove) }
            }
        }
        .navigationTitle(part?.kind.title(app) ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private func slider(_ title: String, _ value: Double, _ range: ClosedRange<Double>, _ change: @escaping (Double) -> Void) -> some View {
        VStack(alignment: .leading) {
            LabeledContent(title, value: app.metres(value)).accessibilityHidden(true)
            Slider(value: Binding { min(max(value, range.lowerBound), range.upperBound) } set: { change(($0 * 20).rounded() / 20) }, in: range)
                .accessibilityLabel(title).accessibilityValue(app.metres(value))
        }
    }

    private func change(_ part: ScannedRoom.Surface, kind: ScannedRoom.Surface.Kind? = nil, wall: ScannedRoom.Surface? = nil, distance: Double? = nil, width: Double? = nil) {
        guard let old = draft.room.wall(of: part), let index = draft.room.surfaces.firstIndex(where: { $0.id == part.id }) else { return }
        let target = wall ?? old
        let place = distance ?? (target.id == old.id ? draft.room.distance(of: part, on: old) : target.width / 2)
        var next = ScannedRoom.opening(kind ?? part.kind, on: target, distance: place, width: width ?? part.width, id: part.id)
        // A scan measured these heights.
        if next.kind == part.kind { (next.height, next.elevation) = (part.height, part.elevation) }
        draft.room.surfaces[index] = next
    }

    private func remove() {
        dismiss()
        draft.room.surfaces.removeAll { $0.id == id }
        draft.dropLostWays()
    }
}

extension ScannedRoom {
    /// The wall of a door, or the nearest wall if the scan did not give it.
    func wall(of part: Surface) -> Surface? {
        walls.first { $0.id == part.wall } ?? walls.min { $0.distance(to: part.center) < $1.distance(to: part.center) }
    }

    /// From the start of the wall to the center of the part.
    func distance(of part: Surface, on wall: Surface) -> Double { (part.center - wall.ends.start).rotated(-wall.angle).x }
}

/// Changes the corners of a drawn room. A finger can move a corner, and the buttons do the same without a drag.
private struct OutlineEditor: View {
    @Environment(\.appLocale) private var app
    @Binding var draft: RoomEditor.Draft
    /// Points of the room in the draft. The draft gets them after each change that makes a correct room.
    @State private var corners: [FloorPoint]
    @State private var selected = 0
    @State private var width: String
    @State private var length: String
    @State private var bounds: CGRect
    @State private var dragging = false
    @State private var lost = false
    /// It becomes false also when the system cancels the drag.
    @GestureState private var touching = false

    init(draft: Binding<RoomEditor.Draft>) {
        _draft = draft
        let room = draft.wrappedValue.room
        _corners = State(initialValue: room.outline)
        _bounds = State(initialValue: Self.area(room.outline))
        _width = State(initialValue: "")
        _length = State(initialValue: "")
    }

    private static func area(_ corners: [FloorPoint]) -> CGRect {
        let (x, y) = (corners.map(\.x), corners.map(\.y))
        let (left, top) = (x.min() ?? 0, y.min() ?? 0)
        return CGRect(x: left, y: top, width: (x.max() ?? 4) - left, height: (y.max() ?? 3) - top).insetBy(dx: -1, dy: -1)
    }

    private var valid: Bool { ScannedRoom(drawing: corners) != nil }

    var body: some View {
        Form {
            Section { canvas } footer: {
                if valid { Text(app.text("Drag a corner, or select it below and move it with the buttons.", table: "Home")) } else {
                    Label(app.text("The walls cross or the room is too small or too large. The room keeps its last correct shape.", table: "Home"), systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                }
                if lost {
                    Label(app.text("A door or a window did not fit any more. It was removed with its way out.", table: "Home"), systemImage: "exclamationmark.triangle").foregroundStyle(.orange).accessibilityIdentifier("outline.lost")
                }
            }
            Section(app.text("Rectangle", table: "Home")) {
                EntryField(title: app.text("Width in metres", table: "Home"), prompt: "4", text: $width, keyboard: .decimalPad, fieldID: "outline.width")
                EntryField(title: app.text("Length in metres", table: "Home"), prompt: "3", text: $length, keyboard: .decimalPad, fieldID: "outline.length")
                Button(app.text("Make a rectangle", table: "Home"), systemImage: "rectangle") { makeRectangle() }
                    .disabled(rectangle == nil).accessibilityIdentifier("outline.rectangle")
            }
            Section(app.text("Corners", table: "Home")) {
                Picker(app.text("Corner", table: "Home"), selection: $selected) {
                    ForEach(corners.indices, id: \.self) { Text(verbatim: "\($0 + 1)").tag($0) }
                }.accessibilityIdentifier("outline.corner")
                Text(position).font(.subheadline).foregroundStyle(.secondary)
                MoveButtons { move in
                    corners[selected] = (corners[selected] + move).rounded
                    keep()
                    AccessibilityNotification.Announcement(position).post()
                }
                Button(app.text("Add a corner after this one", table: "Home"), systemImage: "plus") {
                    corners.insert(((corners[selected] + corners[(selected + 1) % corners.count]) * 0.5).rounded, at: selected + 1)
                    selected += 1
                    keep()
                }.disabled(corners.count >= 40).accessibilityIdentifier("outline.add")
                Button(app.text("Remove this corner", table: "Home"), systemImage: "minus") {
                    corners.remove(at: selected)
                    selected = min(selected, corners.count - 1)
                    keep()
                }.disabled(corners.count <= 3)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(app.text("Walls and corners", table: "Home"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    /// The place of the selected corner as text.
    private var position: String {
        let (corner, next) = (corners[selected], corners[(selected + 1) % corners.count])
        let left = corners.map(\.x).min() ?? 0, top = corners.map(\.y).min() ?? 0
        return app.edges(corner - FloorPoint(x: left, y: top)) + " " + app.text("To the next corner: \(app.metres((next - corner).length)).", table: "Home")
    }

    /// Gives a correct shape to the draft. The start of the room can move, so the corners come back from the draft.
    private func keep() {
        if valid, corners != draft.room.outline {
            let count = draft.room.openings.count
            draft.redraw(corners)
            lost = draft.room.openings.count < count
            corners = draft.room.outline
        }
        bounds = Self.area(corners)
    }

    private var rectangle: [FloorPoint]? {
        guard let width = width.number(in: app.locale), let length = length.number(in: app.locale), (0.5 ... 50).contains(width), (0.5 ... 50).contains(length) else { return nil }
        return RoomEditor.Draft.rectangle(width, length)
    }

    private func makeRectangle() {
        guard let rectangle else { return }
        (corners, selected) = (rectangle, 0)
        keep()
    }

    private var canvas: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let scale = HomeDrawing.Scale(bounds, in: rect)
            Canvas { context, _ in
                // One square is half a metre.
                var grid = Path()
                for x in stride(from: (bounds.minX * 2).rounded(.up) / 2, through: bounds.maxX, by: 0.5) {
                    grid.move(to: scale.screen(FloorPoint(x: x, y: bounds.minY)))
                    grid.addLine(to: scale.screen(FloorPoint(x: x, y: bounds.maxY)))
                }
                for y in stride(from: (bounds.minY * 2).rounded(.up) / 2, through: bounds.maxY, by: 0.5) {
                    grid.move(to: scale.screen(FloorPoint(x: bounds.minX, y: y)))
                    grid.addLine(to: scale.screen(FloorPoint(x: bounds.maxX, y: y)))
                }
                context.stroke(grid, with: .color(.secondary.opacity(0.25)), lineWidth: 1)
                var outline = Path()
                outline.addLines(corners.map(scale.screen))
                outline.closeSubpath()
                context.fill(outline, with: .color(.blue.opacity(0.12)))
                context.stroke(outline, with: .color(valid ? .primary : .red), lineWidth: 4)
                for (index, corner) in corners.enumerated() {
                    let point = scale.screen(corner)
                    let circle = Path(ellipseIn: CGRect(x: point.x - 13, y: point.y - 13, width: 26, height: 26))
                    context.fill(circle, with: .color(index == selected ? .blue : Color(uiColor: .systemBackground)))
                    context.stroke(circle, with: .color(.primary), lineWidth: 1)
                    context.draw(Text(verbatim: "\(index + 1)").font(.system(size: 14, weight: .bold)).foregroundStyle(index == selected ? Color.white : .primary), at: point)
                }
            }
            .contentShape(.rect)
            .highPriorityGesture(DragGesture(minimumDistance: 0).updating($touching) { _, state, _ in state = true }.onChanged { value in
                if !dragging {
                    let distances = corners.map { corner in
                        let point = scale.screen(corner)
                        return hypot(point.x - value.startLocation.x, point.y - value.startLocation.y)
                    }
                    guard let near = distances.indices.min(by: { distances[$0] < distances[$1] }), distances[near] < 40 else { return }
                    selected = near
                    dragging = true
                }
                guard hypot(value.translation.width, value.translation.height) > 4 else { return }
                let point = scale.plan(CGPoint(x: min(max(value.location.x, 0), geo.size.width), y: min(max(value.location.y, 0), geo.size.height)))
                corners[selected] = FloorPoint(x: (point.x * 10).rounded() / 10, y: (point.y * 10).rounded() / 10)
            })
            .onChange(of: touching) { _, touching in
                guard !touching else { return }
                // The area changes only without a finger, so the drawing does not move below it.
                if dragging { keep() }
                dragging = false
            }
        }
        .frame(height: 280)
        .accessibilityHidden(true)
    }
}

/// Moves something by 10 cm.
struct MoveButtons: View {
    @Environment(\.appLocale) private var app
    let move: (FloorPoint) -> Void

    var body: some View {
        HStack {
            button(app.text("Move left", table: "Home"), "arrow.left", -0.1, 0)
            button(app.text("Move right", table: "Home"), "arrow.right", 0.1, 0)
            button(app.text("Move up", table: "Home"), "arrow.up", 0, -0.1)
            button(app.text("Move down", table: "Home"), "arrow.down", 0, 0.1)
        }
        // A list row with one plain button would run all of them.
        .buttonStyle(.bordered)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func button(_ title: String, _ symbol: String, _ x: Double, _ y: Double) -> some View {
        Button(title, systemImage: symbol) { move(FloorPoint(x: x, y: y)) }
            .labelStyle(.iconOnly).frame(maxWidth: .infinity, minHeight: 44).buttonRepeatBehavior(.enabled)
            .accessibilityHint(app.text("Moves by 10 cm", table: "Home"))
    }
}
