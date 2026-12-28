import RealityKit
import SwiftUI
import UIKit

struct ScenePlayback {
    private(set) var progress: Float = 0
    private(set) var playing = false
    var slow = false

    mutating func toggle() {
        if progress == 1 { progress = 0 }
        playing.toggle()
    }

    mutating func seek(_ value: Float) {
        playing = false
        progress = value.isFinite ? min(1, max(0, value)) : 0
    }

    mutating func advance(by elapsed: Duration) {
        guard playing, elapsed > .zero else { return }
        let delta = elapsed.components
        let seconds = Float(delta.seconds) + Float(delta.attoseconds) / 1e18
        progress = min(1, progress + seconds / (slow ? 8 : 4))
        if progress == 1 { playing = false }
    }

    mutating func stop(reducedMotion: Bool = false) {
        playing = false
        if reducedMotion { progress = (progress * 2).rounded() / 2 }
    }
}

struct VisualizationPlayer: View {
    let scene: VisualScene
    var guideLanguage = false
    var gallery = false
    @Environment(\.appLocale) private var app
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.scenePhase) private var phase
    @State private var playback = ScenePlayback()
    @State private var viewpoint: SceneViewpoint?
    @State private var highlight = false
    @State private var visible = false
    @State private var unavailable = false
    @State private var alternate = false
    @State private var showsJoints = false
    private var camera: SceneViewpoint { viewpoint ?? .overview(scene) }
    private var canvasHeight: CGFloat { gallery ? 334 : 268 }

    var body: some View {
        VStack(spacing: 12) {
            let language = guideLanguage ? app.guides : app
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
                SceneSurface(scene: scene, progress: playback.progress, alternate: alternate, showsJoints: showsJoints,
                             viewpoint: Binding { camera } set: { viewpoint = $0 }, highlight: $highlight,
                             unavailable: $unavailable)
                    .frame(height: canvasHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(scene.title(guideLanguage ? app.guides : app))
                    .accessibilityHint(app.text("Rotate the model or choose a viewpoint.", table: "Visualizations"))
                    .accessibilityAction(named: Text(app.text("Highlight moving parts", table: "Visualizations"))) { highlight.toggle() }
                    .accessibilityAddTraits(highlight ? .isSelected : [])
                    .accessibilityIdentifier("scene.surface")
            } else {
                Color.clear.frame(height: canvasHeight)
            }
            if !unavailable {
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
                cameraButtons
                Divider()
                if reducedMotion {
                    stillPositions
                } else {
                    playbackControls
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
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

    private var stillPositions: some View {
        VStack(alignment: .leading) {
            positionButton(0, app.text("Start position", table: "Visualizations"))
            positionButton(0.5, app.text("Middle position", table: "Visualizations"))
            positionButton(1, app.text("End position", table: "Visualizations"))
        }
    }

    private func positionButton(_ value: Float, _ title: String) -> some View {
        Button {
            playback.seek(value)
        } label: {
            Label(title, systemImage: playback.progress == value ? "checkmark.circle.fill" : "circle")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .accessibilityAddTraits(playback.progress == value ? .isSelected : [])
        .accessibilityIdentifier("scene.position.\(Int(value * 2))")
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
    @Binding var highlight: Bool
    @Binding var unavailable: Bool
    @Environment(\.colorScheme) private var scheme
    @GestureState private var zoom: Float = 1
    @State private var renderer: SceneRenderer?

    var body: some View {
        GeometryReader { proxy in
            let aspect = Float(proxy.size.width / max(1, proxy.size.height))
            let view = viewpoint.magnified(by: zoom)
            RealityView { content in
                guard let session = try? SceneRenderer(scene) else {
                    unavailable = true
                    return
                }
                session.install(in: &content)
                session.render(at: progress, view: view, aspect: aspect, dark: scheme == .dark, highlight: highlight,
                                 alternate: alternate, showsJoints: showsJoints)
                renderer = session
            } update: { _ in
                renderer?.render(at: progress, view: view, aspect: aspect, dark: scheme == .dark, highlight: highlight,
                                 alternate: alternate, showsJoints: showsJoints)
            } placeholder: {
                ProgressView()
            }
            .contentShape(.rect)
            .onTapGesture { highlight.toggle() }
            .gesture(SceneRotation(viewpoint: $viewpoint))
            .simultaneousGesture(MagnifyGesture()
                .updating($zoom) { value, state, _ in state = Float(value.magnification) }
                .onEnded { value in viewpoint = viewpoint.magnified(by: Float(value.magnification)) })
        }
        .background {
            RadialGradient(colors: [Color(uiColor: .systemGray5), Color(uiColor: .secondarySystemGroupedBackground)],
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
