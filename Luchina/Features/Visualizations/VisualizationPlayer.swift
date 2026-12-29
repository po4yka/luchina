import RealityKit
import SwiftUI
import UIKit

struct VisualizationPlayer: View {
    let scene: VisualScene
    let guideLanguage: Bool
    let gallery: Bool
    @Environment(\.appLocale) private var app
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.scenePhase) private var phase
    @State private var playback: ScenePlayback
    @State private var viewpoint: SceneViewpoint?
    @State private var highlight = false
    @State private var visible = false
    @State private var unavailable = false
    @State private var alternate = false
    @State private var showsJoints = false
    private var camera: SceneViewpoint { viewpoint ?? .overview(scene) }
    private var language: AppLocale { guideLanguage ? app.guides : app }
    private var canvasHeight: CGFloat { gallery ? 334 : 268 }

    init(scene: VisualScene, guideLanguage: Bool = false, gallery: Bool = false) {
        self.scene = scene
        self.guideLanguage = guideLanguage
        self.gallery = gallery
        _playback = State(initialValue: ScenePlayback(scene.keyPoses()))
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                // Reserve both captions so the model stays in place when the view changes.
                if scene.hasJointView {
                    Text(scene.description(language, showsJoints: !showsJoints))
                        .hidden().accessibilityHidden(true)
                }
                Text(scene.description(language, alternate: alternate, showsJoints: showsJoints))
                    .accessibilityIdentifier("scene.description")
            }
            .font(.body).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if unavailable {
                ContentUnavailableView(app.text("Model unavailable", table: "Visualizations"), systemImage: "cube")
            } else if visible && phase == .active {
                SceneSurface(scene: scene, progress: playback.position, alternate: alternate, showsJoints: showsJoints,
                             viewpoint: Binding { camera } set: { viewpoint = $0 }, highlight: highlight,
                             unavailable: $unavailable)
                    .frame(height: canvasHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(scene.title(language))
                    .accessibilityHint(app.text("Rotate the model or choose a viewpoint.", table: "Visualizations"))
                    .accessibilityAction(named: Text(app.text("Highlight moving parts", table: "Visualizations"))) { highlight.toggle() }
                    .accessibilityAddTraits(highlight ? .isSelected : [])
                    .accessibilityIdentifier("scene.surface")
            } else {
                Color.clear.frame(height: canvasHeight)
            }
            if !unavailable {
                if !reducedMotion, let poses = scene.keyPoses(alternate: alternate) { stepCaption(poses) }
                if scene.hasJointView {
                    Toggle(app.text("Show joint motion", table: "Visualizations"), isOn: $showsJoints)
                        .onChange(of: showsJoints) { playback.stop() }
                        .accessibilityIdentifier("scene.joints")
                }
                if let comparison = scene.comparison {
                    Toggle(app.text(comparison, table: "Visualizations"), isOn: $alternate)
                        .onChange(of: alternate) {
                            if scene == .awaitReply { playback.seek(1) }
                            else { playback.stop() }
                        }
                        .accessibilityIdentifier(scene == .awaitReply ? "scene.reply" : "scene.alternate")
                }
                if reducedMotion {
                    cameraButtons
                    Divider()
                    stillPositions
                } else {
                    // Keep the play button near the model. The bar at the bottom can cover the last row on a small iPhone.
                    playbackControls
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    cameraButtons
                }
            }
        }
        .buttonStyle(.borderless)
        .onAppear { visible = true }
        .onDisappear { visible = false; playback.stop() }
        .onScrollVisibilityChange(threshold: 0.01) { if !$0 { playback.stop() } }
        .onChange(of: phase) { if phase != .active { playback.stop() } }
        .onChange(of: unavailable) { if unavailable { playback.stop() } }
        .onChange(of: reducedMotion) { playback.stop(reducedMotion: reducedMotion) }
        .task(id: playback.playing) {
            let clock = ContinuousClock()
            var previous = clock.now
            while playback.playing && !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(ProcessInfo.processInfo.isLowPowerModeEnabled ? 33 : 16)) }
                catch { return }
                let now = clock.now
                playback.advance(by: previous.duration(to: now))
                previous = now
            }
        }
    }

    private var playbackControls: some View {
        HStack(spacing: 12) {
            Button {
                playback.toggle()
            } label: {
                Image(systemName: playback.playing ? "pause.fill" : playback.progress == 1 ? "arrow.counterclockwise" : "play.fill")
                    .frame(minWidth: 32, minHeight: 34)
            }
            .buttonStyle(.glassProminent)
            .accessibilityLabel(playback.playing ? app.text("Pause", table: "Visualizations") :
                playback.progress == 1 ? app.text("Replay", table: "Visualizations") : app.text("Play", table: "Visualizations"))
            .accessibilityIdentifier("scene.play")
            Slider(value: Binding { playback.progress } set: { playback.seek($0) }, in: 0 ... 1) {
                Text(app.text("Animation progress", table: "Visualizations"))
            }
            .accessibilityIdentifier("scene.progress")
            Toggle(isOn: $playback.slow) {
                Label(app.text("Slower playback", table: "Visualizations"), systemImage: "tortoise")
                    .labelStyle(.iconOnly).frame(minWidth: 32, minHeight: 34)
            }
            .toggleStyle(.button)
            .buttonStyle(.glass)
            .accessibilityIdentifier("scene.slow")
        }
    }

    private func stepCaption(_ poses: [SceneKeyPose]) -> some View {
        ZStack(alignment: .topLeading) {
            // Reserve the longest caption so the controls stay in place during playback.
            ForEach(poses.indices, id: \.self) { step in
                let caption = Text(language.text(poses[step].caption, table: "Visualizations"))
                if step == playback.step {
                    caption.accessibilityIdentifier("scene.step")
                } else {
                    caption.hidden().accessibilityHidden(true)
                }
            }
        }
        .font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The comparison switch can change the caption without a change of the step.
        .onChange(of: poses[playback.step].caption) {
            AccessibilityNotification.Announcement(language.text(poses[playback.step].caption, table: "Visualizations")).post()
        }
    }

    private var stillPositions: some View {
        let poses = scene.keyPoses(alternate: alternate) ?? SceneKeyPose.uniform
        return VStack(alignment: .leading) {
            ForEach(poses.indices, id: \.self) { step in
                Button {
                    playback.seek(step: step)
                } label: {
                    Label(language.text(poses[step].caption, table: "Visualizations"),
                          systemImage: playback.step == step ? "checkmark.circle.fill" : "circle")
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                }
                .accessibilityAddTraits(playback.step == step ? .isSelected : [])
                .accessibilityIdentifier("scene.position.\(step)")
            }
        }
    }

    private var cameraButtons: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Menu {
                    Button(app.text("Overview", table: "Visualizations")) { viewpoint = .overview(scene) }
                    Button(app.text("Front", table: "Visualizations")) { viewpoint = .init(yaw: 0, elevation: 0) }
                    Button(app.text("Side", table: "Visualizations")) { viewpoint = .init(yaw: .pi / 2, elevation: 0) }
                    Button(app.text("Above", table: "Visualizations")) { viewpoint = .init(yaw: 0, elevation: .pi / 2 - 0.001) }
                } label: {
                    Label(app.text("Viewpoint", table: "Visualizations"), systemImage: "cube")
                }
                .accessibilityIdentifier("scene.viewpoint")
                Button(app.text("Highlight moving parts", table: "Visualizations"),
                       systemImage: highlight ? "checkmark.circle.fill" : "scope") {
                    highlight.toggle()
                }
                .accessibilityAddTraits(highlight ? .isSelected : [])
                .accessibilityIdentifier("scene.highlight")
                Button(app.text("Zoom out", table: "Visualizations"), systemImage: "minus.magnifyingglass") {
                    viewpoint = camera.magnified(by: 0.8)
                }
                .disabled(camera.zoom <= 0.75)
                .accessibilityIdentifier("scene.out")
                Button(app.text("Zoom in", table: "Visualizations"), systemImage: "plus.magnifyingglass") {
                    viewpoint = camera.magnified(by: 1.25)
                }
                .disabled(camera.zoom >= 3)
                .accessibilityIdentifier("scene.in")
                Button(app.text("Reset view", table: "Visualizations"), systemImage: "arrow.uturn.backward") {
                    viewpoint = nil
                    highlight = false
                }
                .accessibilityIdentifier("scene.reset")
            }
            .labelStyle(.iconOnly)
            .controlSize(.large)
            .buttonBorderShape(.circle)
            .buttonStyle(.glass)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
    }
}

private struct SceneSurface: View {
    let scene: VisualScene
    let progress: Float
    let alternate: Bool
    let showsJoints: Bool
    @Binding var viewpoint: SceneViewpoint
    let highlight: Bool
    @Binding var unavailable: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @GestureState private var zoom: Float = 1
    @State private var renderer: SceneRenderer?

    var body: some View {
        GeometryReader { proxy in
            let aspect = Float(proxy.size.width / max(1, proxy.size.height))
            let view = viewpoint.magnified(by: zoom)
            RealityView { content in
                guard let session = try? await SceneRenderer(scene) else {
                    // A view that went away stops the load. The model itself is not at fault.
                    unavailable = !Task.isCancelled
                    return
                }
                session.install(in: &content)
                session.render(at: progress, view: view, aspect: aspect, dark: scheme == .dark, contrast: contrast == .increased, highlight: highlight,
                                 alternate: alternate, showsJoints: showsJoints)
                renderer = session
            } update: { _ in
                renderer?.render(at: progress, view: view, aspect: aspect, dark: scheme == .dark, contrast: contrast == .increased, highlight: highlight,
                                 alternate: alternate, showsJoints: showsJoints)
            } placeholder: {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .contentShape(.rect)
            .gesture(SceneRotation(viewpoint: $viewpoint))
            .simultaneousGesture(MagnifyGesture()
                .updating($zoom) { value, state, _ in state = Float(value.magnification) }
                .onEnded { value in viewpoint = viewpoint.magnified(by: Float(value.magnification)) })
        }
        .background {
            RadialGradient(colors: [Color(uiColor: contrast == .increased ? .secondarySystemGroupedBackground : .systemGray5), Color(uiColor: .secondarySystemGroupedBackground)],
                           center: .init(x: 0.45, y: 0.41), startRadius: 8, endRadius: 224)
        }
        .clipShape(.rect(cornerRadius: 22))
    }
}

/// Decline vertical drags before recognition. A list must still scroll when a swipe starts on the model.
private struct SceneRotation: UIGestureRecognizerRepresentable {
    @Binding var viewpoint: SceneViewpoint

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let speed = pan.velocity(in: pan.view)
            return abs(speed.x) > abs(speed.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        guard pan.state == .began || pan.state == .changed || pan.state == .ended else { return }
        viewpoint.yaw -= Float(pan.translation(in: pan.view).x) * 0.011
        pan.setTranslation(.zero, in: pan.view)
    }
}
