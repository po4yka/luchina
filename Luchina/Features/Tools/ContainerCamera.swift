import ARKit
import AVFoundation
import RealityKit
import SwiftUI

/// Measures the distance between two points that the user puts on the container. It keeps no image and no map of the room.
@MainActor @Observable
final class PointMeasurer: NSObject, @MainActor ARSessionDelegate {
    enum Status: CaseIterable {
        case starting, ready, tooFast, unclear, interrupted, denied, unsupported, failed
        /// The camera cannot be used now. The screen then shows the reason and not the camera.
        var isBlocked: Bool { [.denied, .unsupported, .failed].contains(self) }
    }

    private(set) var status = Status.starting
    private(set) var first: SIMD3<Float>?
    private(set) var second: SIMD3<Float>?
    /// The surface point in the middle of the screen.
    var aim: SIMD3<Float>?
    private(set) var view: ARView?
    @ObservationIgnored private var isWanted = false
    @ObservationIgnored private var lastAim = TimeInterval.zero
    @ObservationIgnored private let marks = AnchorEntity(world: .zero)

    /// Uses only the vertical part of the distance. A straight line along a curved or slanted wall is longer than the height.
    var isVertical = false

    /// The distance to the second point, or to the middle of the screen before the user puts that point.
    var centimetres: Double? {
        guard let first, let end = second ?? aim else { return nil }
        // The y axis of ARKit follows gravity.
        if isVertical { return Double(abs(first.y - end.y)) * 100 }
        return Double(simd_distance(first, end)) * 100
    }

    var canPlace: Bool { status == .ready && aim != nil && second == nil }

    static func status(for state: ARCamera.TrackingState) -> Status {
        switch state {
        case .normal: .ready
        case .limited(.excessiveMotion): .tooFast
        case .limited(.insufficientFeatures): .unclear
        case .limited, .notAvailable: .starting
        }
    }

    func start() {
        isWanted = true
        reset()
        status = .starting
        if let mode = SensorSimulation.mode {
            status = mode == "denied" ? .denied : .ready
            aim = .zero
            return
        }
        guard ARWorldTrackingConfiguration.isSupported else { status = .unsupported; return }
        Task {
            let allowed = await AVCaptureDevice.requestAccess(for: .video)
            // The user can leave the screen before the answer.
            guard isWanted else { return }
            guard allowed else { status = .denied; return }
            let view = view ?? ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
            view.session.delegate = self
            marks.removeFromParent()
            view.scene.addAnchor(marks)
            self.view = view
            run()
        }
    }

    func stop() {
        isWanted = false
        view?.session.pause()
        view = nil
        reset()
    }

    func place() {
        guard canPlace, let aim else { return }
        if first == nil { first = aim } else { second = aim }
        if SensorSimulation.mode != nil { self.aim = [0, 0.3, 0] }
        draw()
    }

    func reset() {
        (first, second) = (nil, nil)
        if SensorSimulation.mode != nil { aim = .zero }
        draw()
    }

    func update(_ next: Status) {
        // After an interruption the iPhone can be in a different place, so an old point is wrong.
        if next == .interrupted || next == .failed { aim = nil; reset() }
        status = next
    }

    private func run() {
        let configuration = ARWorldTrackingConfiguration()
        configuration.worldAlignment = .gravity
        configuration.planeDetection = [.horizontal, .vertical]
        // LiDAR adds real depth to surfaces without details. The measurement also works without it.
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) { configuration.sceneReconstruction = .mesh }
        aim = nil
        reset()
        status = .starting
        view?.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }

    private func draw() {
        marks.children.removeAll()
        let material = UnlitMaterial(color: .systemYellow)
        for point in [first, second].compactMap(\.self) {
            let mark = ModelEntity(mesh: .generateSphere(radius: 0.004), materials: [material])
            mark.position = point
            marks.addChild(mark)
        }
        guard let first, let second, first != second else { return }
        let length = simd_distance(first, second)
        let line = ModelEntity(mesh: .generateBox(size: [0.002, 0.002, length]), materials: [material])
        line.look(at: second, from: (first + second) / 2, relativeTo: nil)
        marks.addChild(line)
    }

    func session(_: ARSession, didUpdate frame: ARFrame) {
        guard status == .ready, second == nil, let view, frame.timestamp - lastAim >= 0.1 else { return }
        lastAim = frame.timestamp
        let middle = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        let hit = view.raycast(from: middle, allowing: .estimatedPlane, alignment: .any).first
        aim = hit.map { SIMD3($0.worldTransform.columns.3.x, $0.worldTransform.columns.3.y, $0.worldTransform.columns.3.z) }
    }

    func session(_: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        guard isWanted, status != .interrupted, !status.isBlocked else { return }
        update(Self.status(for: camera.trackingState))
    }

    func sessionWasInterrupted(_: ARSession) { update(.interrupted) }
    func sessionInterruptionEnded(_: ARSession) { if isWanted { run() } }

    func session(_: ARSession, didFailWithError error: any Error) {
        update((error as? ARError)?.code == .cameraUnauthorized ? .denied : .failed)
    }
}

private struct CameraPicture: UIViewRepresentable {
    let view: ARView
    func makeUIView(context _: Context) -> ARView { view }
    func updateUIView(_: ARView, context _: Context) {}
}

/// Asks for two points for each size and gives the confirmed values to the form.
struct ContainerCamera: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let sizes: [ContainerForm.Size]
    let use: (ContainerForm.Size, Double) -> Void
    @State private var measurer = PointMeasurer()
    @State private var index = 0

    var body: some View {
        Group {
            if measurer.status.isBlocked { problem } else { camera }
        }
        .navigationTitle(app.text("Measure with the camera", table: "Container"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible(start: measurer.start, stop: measurer.stop)
        .onChange(of: index, initial: true) { measurer.isVertical = sizes[index].isVertical }
        .onChange(of: measurer.status) { _, status in AccessibilityNotification.Announcement(status.text(app)).post() }
    }

    private var problem: some View {
        Form {
            Section {
                Label(measurer.status.text(app), systemImage: "camera.fill")
                    .accessibilityIdentifier("container.camera.problem")
                if measurer.status == .denied {
                    Button(app.text("Open iPhone settings", table: "Container"), systemImage: "gear") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                if measurer.status == .failed {
                    Button(app.text("Try again"), systemImage: "arrow.clockwise", action: measurer.start)
                }
                Button(app.text("Enter the sizes by hand", table: "Container"), systemImage: "ruler") { dismiss() }
                    .accessibilityIdentifier("container.camera.manual")
            }
        }
    }

    private var camera: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width > proxy.size.height
            let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                picture.frame(minHeight: wide ? nil : proxy.size.height * 0.35)
                // The text scrolls only if it does not fit, so the picture is as large as possible.
                panel.frame(maxWidth: wide ? proxy.size.width / 2 : .infinity).layoutPriority(1)
            }
        }
    }

    private var picture: some View {
        ZStack {
            Color.black
            if let view = measurer.view { CameraPicture(view: view).id(ObjectIdentifier(view)) }
            Image(systemName: "plus.viewfinder")
                .font(.system(size: 44))
                .foregroundStyle(measurer.canPlace ? .yellow : .white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(app.text("Camera", table: "Container"))
    }

    private var panel: some View {
        VStack(spacing: 12) {
            ViewThatFits(in: .vertical) {
                guidance
                ScrollView { guidance }
            }
            if measurer.second == nil {
                button(measurer.first == nil ? app.text("Put the first point", table: "Container") : app.text("Put the second point", table: "Container"),
                       id: "container.camera.place", action: measurer.place)
                    .disabled(!measurer.canPlace)
            } else {
                button(app.text("Use this size", table: "Container"), id: "container.camera.use", action: confirm)
            }
            ViewThatFits(in: .horizontal) {
                HStack { secondary }
                VStack { secondary }
            }
        }
        .padding()
        .sensoryFeedback(.impact, trigger: measurer.first)
        .sensoryFeedback(.impact, trigger: measurer.second)
    }

    private var guidance: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(sizes[index].title(app) + " · \(index + 1)/\(sizes.count)").font(.headline)
                .accessibilityIdentifier("container.camera.size")
            if let value = measurer.centimetres {
                Text(app.text("\(app.decimal(value, fraction: 0 ... 1)) cm", table: "Container"))
                    .font(.title.bold().monospacedDigit())
                    .accessibilityIdentifier("container.camera.distance")
            }
            Text(hint).accessibilityIdentifier("container.camera.hint")
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var secondary: some View {
        Button(app.text("Repeat", table: "Container"), action: measurer.reset).disabled(measurer.first == nil).frame(minHeight: 44)
        Spacer(minLength: 0)
        Button(app.text("Skip this size", table: "Container"), action: next).frame(minHeight: 44)
    }

    private var hint: String {
        guard measurer.status == .ready else { return measurer.status.text(app) }
        if measurer.second != nil { return app.text("Compare the number with the container. If it looks wrong, repeat.", table: "Container") }
        if measurer.aim == nil { return app.text("No surface found in the middle of the screen. Move closer or change the angle.", table: "Container") }
        if sizes[index] == .water {
            return app.text("Put one point at the bottom of the container and one at the water line on its wall. Aim at the wall and not at the water.", table: "Container")
        }
        return app.text("Put the cross on the container, close to one edge, and place a point. Then do the same at the opposite edge.", table: "Container")
    }

    private func button(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier(id)
    }

    private func confirm() {
        if let value = measurer.centimetres { use(sizes[index], value) }
        next()
    }

    private func next() {
        measurer.reset()
        if index + 1 < sizes.count { index += 1 } else { dismiss() }
    }
}

extension PointMeasurer.Status {
    func text(_ app: AppLocale) -> String {
        switch self {
        case .starting: app.text("Starting. Move the iPhone slowly around the container.", table: "Container")
        case .ready: app.text("Ready", table: "Container")
        case .tooFast: app.text("Too fast. Move the iPhone slowly.", table: "Container")
        case .unclear: app.text("The camera does not see enough details. Turn on more light or put an object with a pattern next to the container.", table: "Container")
        case .interrupted: app.text("The camera was interrupted. The points are removed. The sizes that you confirmed stay.", table: "Container")
        case .denied: app.text("The app has no access to the camera. Allow it in the iPhone settings, or measure with a tape and enter the sizes.", table: "Container")
        case .unsupported: app.text("This iPhone cannot measure with the camera. Measure with a tape and enter the sizes.", table: "Container")
        case .failed: app.text("The camera stopped because of an error. Try again, or enter the sizes by hand.", table: "Container")
        }
    }
}
