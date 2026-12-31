import ARKit
import AVFoundation
import RoomPlan
import SwiftUI

extension RoomParts {
    init(_ room: CapturedRoom) {
        func part(_ id: UUID, _ kind: Part.Kind, _ transform: simd_float4x4, _ size: simd_float3, _ parent: UUID?) -> Part {
            let (across, center) = (transform.columns.0, transform.columns.3)
            return Part(id: id, kind: kind, x: Double(center.x), y: Double(center.y), z: Double(center.z), width: Double(size.x), height: Double(size.y),
                        depth: Double(size.z), angle: Double(atan2(across.z, across.x)), parent: parent)
        }
        func part(_ kind: ScannedRoom.Surface.Kind) -> (CapturedRoom.Surface) -> Part {
            { part($0.identifier, .surface(kind), $0.transform, $0.dimensions, $0.parentIdentifier) }
        }
        use = room.sections.first.flatMap { ScannedRoom.Use($0.label) }
        let floors = room.floors.max { $0.dimensions.x * $0.dimensions.y < $1.dimensions.x * $1.dimensions.y }
        floor = floors.map { surface in
            surface.polygonCorners.map { corner in
                let point = surface.transform * simd_float4(corner, 1)
                return FloorPoint(x: Double(point.x), y: Double(point.z))
            }
        } ?? []
        parts = room.walls.map(part(.wall)) + room.doors.map(part(.door)) + room.windows.map(part(.window)) + room.openings.map(part(.opening))
        parts += floors.map { [part($0.identifier, .floor, $0.transform, $0.dimensions, nil)] } ?? []
        parts += room.objects.map { part($0.identifier, .item(ScannedRoom.Item.Kind($0.category)), $0.transform, $0.dimensions, nil) }
    }
}

extension ScannedRoom.Use {
    fileprivate init?(_ label: CapturedRoom.Section.Label) {
        switch label {
        case .livingRoom: self = .livingRoom
        case .bedroom: self = .bedroom
        case .bathroom: self = .bathroom
        case .kitchen: self = .kitchen
        case .diningRoom: self = .diningRoom
        case .unidentified: return nil
        @unknown default: return nil
        }
    }
}

extension ScannedRoom.Item.Kind {
    fileprivate init(_ category: CapturedRoom.Object.Category) {
        switch category {
        case .storage: self = .storage
        case .refrigerator: self = .refrigerator
        case .stove: self = .stove
        case .bed: self = .bed
        case .sink: self = .sink
        case .washerDryer: self = .washerDryer
        case .toilet: self = .toilet
        case .bathtub: self = .bathtub
        case .oven: self = .oven
        case .dishwasher: self = .dishwasher
        case .table: self = .table
        case .sofa: self = .sofa
        case .chair: self = .chair
        case .fireplace: self = .fireplace
        case .television: self = .television
        case .stairs: self = .stairs
        // A box without a better name.
        @unknown default: self = .storage
        }
    }
}

/// The state of a walk through one or more rooms. It has no camera, so tests can run it.
@Observable @MainActor
final class RoomScan {
    enum Problem: Equatable, Sendable {
        case tooLarge, tooHot, lost, empty, other

        init(_ error: any Error) {
            self = switch error as? RoomCaptureSession.CaptureError {
            case .exceedSceneSizeLimit: .tooLarge
            case .deviceTooHot: .tooHot
            case .worldTrackingFailure: .lost
            default: .other
            }
        }
    }

    enum Stage: Equatable {
        case waiting, unsupported, denied, scanning, processing, found, failed(Problem)
    }

    private(set) var stage = Stage.waiting
    /// A new camera session starts for each value. Its rooms have no known position to the earlier rooms.
    private(set) var session = 0
    /// One list of rooms for each camera session.
    private var walks: [[RoomParts]] = [[]]
    private var current: RoomParts?

    var use: ScannedRoom.Use? {
        get { current?.use }
        set { current?.use = newValue }
    }

    /// The finished rooms and the room on the screen.
    var rooms: [ScannedRoom] {
        var walks = walks
        if let current { walks[walks.count - 1].append(current) }
        return walks.flatMap { ScannedRoom.rooms(from: $0) }
    }

    var preview: ScannedRoom? { current.flatMap { ScannedRoom.rooms(from: [$0]).first } }

    /// Without LiDAR there is no question about the camera.
    func open(supported: Bool, access: () async -> Bool) async {
        guard stage == .waiting else { return }
        guard supported else { return stage = .unsupported }
        stage = await access() ? .scanning : .denied
    }

    func finishRoom() { if stage == .scanning { stage = .processing } }

    func receive(_ parts: RoomParts) {
        guard stage == .processing || stage == .scanning else { return }
        guard !ScannedRoom.rooms(from: [parts]).isEmpty else { return stage = .failed(.empty) }
        current = parts
        stage = .found
    }

    func fail(_ problem: Problem) {
        guard stage == .processing || stage == .scanning else { return }
        stage = .failed(problem)
    }

    /// The urgent guides cover the scanner, so the camera stops. The finished rooms stay.
    func interrupt() {
        guard [.scanning, .processing, .found].contains(stage) else { return }
        if let current { walks[walks.count - 1].append(current) }
        current = nil
        stage = .failed(.other)
    }

    /// Keeps the room and continues in the same space.
    func nextRoom() {
        guard stage == .found, let current else { return }
        walks[walks.count - 1].append(current)
        self.current = nil
        stage = .scanning
    }

    /// Drops the room on the screen. After a failure the camera session starts again.
    func again() {
        current = nil
        if case .failed = stage {
            session += 1
            walks.append([])
        }
        stage = .scanning
    }
}

/// Scans one or more rooms with LiDAR. Show it as a full-screen cover over an unlocked plan.
/// `finish` saves the rooms and returns false if it could not. `draw` offers a manual way if the iPhone or the user does not allow a scan.
struct RoomScanner: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    var draw: (() -> Void)?
    /// The number of rooms that the plan can still keep.
    var limit = ScannedRoom.countLimit
    let finish: ([ScannedRoom]) -> Bool
    @State private var scan = RoomScan()
    @State private var notSaved = false

    /// RoomPlan needs LiDAR.
    static var isSupported: Bool { RoomCaptureSession.isSupported }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(app.text("Room scan", table: "Rooms"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { CancelButton(changed: !scan.rooms.isEmpty) }
                    ToolbarItem(placement: .topBarTrailing) { UrgentButton { scan.interrupt() } }
                }
        }
        .interactiveDismissDisabled()
        .task {
            await scan.open(supported: Self.isSupported) { await AVCaptureDevice.requestAccess(for: .video) }
        }
        .alert(app.text("Could not save"), isPresented: $notSaved) {
            Button(app.text("OK")) { session.error = nil }
        } message: {
            Text(session.error.map(app.text) ?? app.text("Unlock your family plan and try again."))
        }
        .overlay { if phase != .active || session.hidden || session.household == nil { PrivacyCover() } }
        .onChange(of: session.household == nil) { _, locked in if locked { dismiss() } }
    }

    @ViewBuilder private var content: some View {
        switch scan.stage {
        case .waiting:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .unsupported:
            message(app.text("This iPhone cannot scan rooms", table: "Rooms"), "sensor",
                    app.text("A room scan needs an iPhone with a LiDAR sensor, which only some Pro models have.", table: "Rooms")) { drawButton }
        case .denied:
            message(app.text("The camera is off for Luchina", table: "Rooms"), "camera.fill",
                    app.text("Allow the camera in the iPhone settings to scan a room.", table: "Rooms")) {
                Button(app.text("Open iPhone settings", table: "Exchange")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }.buttonStyle(.borderedProminent)
                drawButton
            }
        case let .failed(problem):
            message(app.text("The scan did not finish", table: "Rooms"), "exclamationmark.triangle.fill", text(problem)) {
                if scan.rooms.count < limit { Button(app.text("Scan again", table: "Rooms")) { scan.again() }.buttonStyle(.borderedProminent) }
                // The drawing closes the scanner, so it must not take the place of finished rooms.
                if scan.rooms.isEmpty { drawButton } else { saveButton }
            }
        case .scanning, .processing, .found:
            RoomCamera(scan: scan, stage: scan.stage).id(scan.session)
                .ignoresSafeArea(edges: .horizontal)
                .accessibilityLabel(app.text("Camera with the room outline", table: "Rooms"))
                .safeAreaInset(edge: .bottom) {
                    // With the largest text, the buttons can need more than one screen.
                    ViewThatFits(in: .vertical) {
                        controls
                        ScrollView { controls }
                    }.background(.regularMaterial)
                }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            switch scan.stage {
            case .scanning:
                Text(app.text("Walk slowly along the walls. Do not walk backward, and look out for stairs and objects on the floor.", table: "Rooms")).font(.subheadline)
                Button { scan.finishRoom() } label: { Text(app.text("Finish the room", table: "Rooms")).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
            case .found:
                if let room = scan.preview {
                    Text(room.summary(app)).font(.subheadline)
                }
                Picker(app.text("Room type", table: "Rooms"), selection: $scan.use) {
                    Text(app.text("Not set")).tag(ScannedRoom.Use?.none)
                    ForEach(ScannedRoom.Use.allCases, id: \.self) { Text($0.title(app)).tag(ScannedRoom.Use?.some($0)) }
                }
                saveButton
                ViewThatFits(in: .horizontal) {
                    HStack { moreButtons }
                    VStack { moreButtons }
                }
            default:
                ProgressView(app.text("The iPhone builds the room", table: "Rooms"))
            }
        }
        .multilineTextAlignment(.center)
        .controlSize(.large)
        .frame(maxWidth: .infinity)
        .padding()
    }

    @ViewBuilder private var moreButtons: some View {
        if scan.rooms.count < limit { Button(app.text("Scan the next room", table: "Rooms")) { scan.nextRoom() } }
        Button(app.text("Scan again", table: "Rooms")) { scan.again() }
    }

    private var saveButton: some View {
        Button {
            if finish(scan.rooms) { dismiss() } else { notSaved = true }
        } label: { Text(app.text("Save rooms: \(scan.rooms.count)", table: "Rooms")).frame(maxWidth: .infinity) }
            .buttonStyle(.borderedProminent).accessibilityIdentifier("scan.save")
    }

    @ViewBuilder private var drawButton: some View {
        if let draw {
            Button(app.text("Draw the room by hand", table: "Rooms")) {
                dismiss()
                draw()
            }.accessibilityIdentifier("scan.draw")
        }
    }

    private func message(_ title: String, _ symbol: String, _ text: String, @ViewBuilder _ actions: () -> some View) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            Text(text)
        } actions: {
            actions()
        }.accessibilityIdentifier("scan.message")
    }

    private func text(_ problem: RoomScan.Problem) -> String {
        switch problem {
        case .tooLarge: app.text("The scanned area is too large. Save the finished rooms and scan the rest separately.", table: "Rooms")
        case .tooHot: app.text("The iPhone is too hot. Let it cool down, then scan again.", table: "Rooms")
        case .lost: app.text("The iPhone lost its position. Turn on the light, move slowly and scan again.", table: "Rooms")
        case .empty: app.text("The scan found no complete room. Show all walls and the floor to the camera.", table: "Rooms")
        case .other: app.text("Something interrupted the scan. The finished rooms are still here.", table: "Rooms")
        }
    }
}

extension ScannedRoom {
    func title(_ app: AppLocale) -> String {
        name.trimmed.isEmpty ? use?.title(app) ?? app.text("Room", table: "Rooms") : name
    }

    /// The size and the number of doors and windows.
    func summary(_ app: AppLocale) -> String {
        let area = area.formatted(.number.precision(.fractionLength(0 ... 1)).locale(app.locale))
        return [app.text("Area: \(area) m²", table: "Rooms"), app.text("Doors: \(surfaces.count { $0.kind == .door })", table: "Rooms"),
                app.text("Windows: \(surfaces.count { $0.kind == .window })", table: "Rooms")].joined(separator: " · ")
    }
}

extension ScannedRoom.Use {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .livingRoom: app.text("Living room", table: "Rooms")
        case .bedroom: app.text("Bedroom", table: "Rooms")
        case .kitchen: app.text("Kitchen", table: "Rooms")
        case .bathroom: app.text("Bathroom", table: "Rooms")
        case .diningRoom: app.text("Dining room", table: "Rooms")
        case .hall: app.text("Hall", table: "Rooms")
        case .other: app.text("Other room", table: "Rooms")
        }
    }
}

extension ScannedRoom.Surface.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .wall: app.text("Wall", table: "Rooms")
        case .door: app.text("Door", table: "Rooms")
        case .window: app.text("Window", table: "Rooms")
        case .opening: app.text("Opening without a door", table: "Rooms")
        }
    }
}

extension ScannedRoom.Item.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .bathtub: app.text("Bathtub", table: "Rooms")
        case .bed: app.text("Bed", table: "Rooms")
        case .chair: app.text("Chair", table: "Rooms")
        case .dishwasher: app.text("Dishwasher", table: "Rooms")
        case .fireplace: app.text("Fireplace", table: "Rooms")
        case .oven: app.text("Oven", table: "Rooms")
        case .refrigerator: app.text("Refrigerator", table: "Rooms")
        case .sink: app.text("Sink", table: "Rooms")
        case .sofa: app.text("Sofa", table: "Rooms")
        case .stairs: app.text("Stairs", table: "Rooms")
        case .storage: app.text("Cabinet or shelf", table: "Rooms")
        case .stove: app.text("Stove", table: "Rooms")
        case .table: app.text("Table", table: "Rooms")
        case .television: app.text("Television", table: "Rooms")
        case .toilet: app.text("Toilet", table: "Rooms")
        case .washerDryer: app.text("Washing machine or dryer", table: "Rooms")
        }
    }
}

/// The camera view of RoomPlan. No image leaves it: the app gets only the measured parts.
private struct RoomCamera: UIViewRepresentable {
    let scan: RoomScan
    /// The view updates when it changes.
    let stage: RoomScan.Stage

    func makeCoordinator() -> Coordinator { Coordinator(scan) }

    func makeUIView(context: Context) -> RoomCaptureView {
        let view = RoomCaptureView(frame: .zero, arSession: ARSession())
        view.delegate = context.coordinator.receiver
        KeepAwake.set(true, for: context.coordinator)
        return view
    }

    func updateUIView(_ view: RoomCaptureView, context: Context) {
        let running = stage == .scanning
        guard running != context.coordinator.running else { return }
        context.coordinator.running = running
        // The camera session continues between rooms, so all rooms of one walk have the same origin.
        if running { view.captureSession.run(configuration: RoomCaptureSession.Configuration()) } else { view.captureSession.stop(pauseARSession: false) }
    }

    static func dismantleUIView(_ view: RoomCaptureView, coordinator: Coordinator) {
        view.delegate = nil
        view.captureSession.stop(pauseARSession: true)
        view.captureSession.arSession.pause()
        KeepAwake.set(false, for: coordinator)
    }

    @MainActor final class Coordinator {
        var running = false
        let receiver: Receiver

        init(_ scan: RoomScan) {
            receiver = Receiver { result in
                Task { @MainActor in
                    switch result {
                    case let .success(parts): scan.receive(parts)
                    case let .failure(failure): scan.fail(failure.problem)
                    }
                }
            }
        }
    }

    struct Failure: Error { let problem: RoomScan.Problem }

    /// RoomPlan does not promise a thread for these calls. The delegate protocol needs `NSCoding`, but nothing encodes this object.
    @objc(LuchinaRoomReceiver) final class Receiver: NSObject, RoomCaptureViewDelegate, Sendable {
        private let report: @Sendable (Result<RoomParts, Failure>) -> Void

        init(report: @escaping @Sendable (Result<RoomParts, Failure>) -> Void) { self.report = report }

        required init?(coder _: NSCoder) { nil }

        func encode(with _: NSCoder) {}

        func captureView(shouldPresent _: CapturedRoomData, error: (any Error)?) -> Bool {
            if let error { report(.failure(Failure(problem: RoomScan.Problem(error)))) }
            return error == nil
        }

        func captureView(didPresent room: CapturedRoom, error: (any Error)?) {
            if let error { report(.failure(Failure(problem: RoomScan.Problem(error)))) } else { report(.success(RoomParts(room))) }
        }
    }
}
