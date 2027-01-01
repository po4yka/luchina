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
    @Environment(\.dynamicTypeSize) private var typeSize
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
            // The model comes first. The description follows the controls.
            canvas
            if !unavailable {
                if reducedMotion {
                    stillPositions
                } else {
                    let poses = scene.keyPoses(alternate: alternate)
                    // The caption stays next to the model. At accessibility sizes the controls come first, so that they stay with the model.
                    if !typeSize.isAccessibilitySize, let poses { stepCaption(poses) }
                    playbackControls
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    if typeSize.isAccessibilitySize, let poses { stepCaption(poses) }
                }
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
            }
            ZStack(alignment: .topLeading) {
                // Reserve both captions so the text below stays in place when the view changes.
                if scene.hasJointView {
                    Text(scene.description(language, showsJoints: !showsJoints))
                        .hidden().accessibilityHidden(true)
                }
                Text(scene.description(language, alternate: alternate, showsJoints: showsJoints))
                    .accessibilityIdentifier("scene.description")
            }
            .font(.body).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.borderless)
        .onAppear { visible = true }
        .onDisappear { visible = false; playback.stop() }
        .onScrollVisibilityChange(threshold: 0.01) { if !$0 { playback.stop() } }
        .onChange(of: language.language, initial: true) { playback = ScenePlayback(scene.keyPoses(readIn: language)) }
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

    @ViewBuilder private var canvas: some View {
        if unavailable {
            ContentUnavailableView(app.text("Model unavailable", table: "Visualizations"), systemImage: "cube")
        } else {
            // The surface stays when the row goes off screen. A second surface in the same row can stay empty until the row moves.
            SceneSurface(scene: scene, progress: playback.position, alternate: alternate, showsJoints: showsJoints,
                         viewpoint: Binding { camera } set: { viewpoint = $0 }, highlight: highlight,
                         visible: visible && phase != .background, unavailable: $unavailable)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(scene.title(language))
                .accessibilityHint(app.text("Rotate the model or choose a viewpoint.", table: "Visualizations"))
                .accessibilityAction(named: Text(app.text("Highlight moving parts", table: "Visualizations"))) { highlight.toggle() }
                .accessibilityAddTraits(highlight ? .isSelected : [])
                .accessibilitySortPriority(1)
                .accessibilityIdentifier("scene.surface")
                .frame(height: canvasHeight)
            // A control that floats over the content is the place for Liquid Glass.
            .overlay(alignment: .topTrailing) { viewMenu.padding(8) }
            .accessibilityElement(children: .contain)
        }
    }

    /// Each camera action, also the ones that a gesture does, for one tap, VoiceOver and Switch Control.
    private var viewMenu: some View {
        Menu {
            Button(app.text("Overview", table: "Visualizations")) { viewpoint = .overview(scene) }
            Button(app.text("Front", table: "Visualizations")) { viewpoint = .init(yaw: 0, elevation: 0) }
            Button(app.text("Side", table: "Visualizations")) { viewpoint = .init(yaw: .pi / 2, elevation: 0) }
            Button(app.text("Above", table: "Visualizations")) { viewpoint = .init(yaw: 0, elevation: .pi / 2 - 0.001) }
            Divider()
            // The menu stays open, so that the reader can zoom in steps.
            Group {
                Button(app.text("Zoom in", table: "Visualizations"), systemImage: "plus.magnifyingglass") {
                    viewpoint = camera.magnified(by: 1.25)
                }
                .disabled(camera.zoom >= 3)
                .accessibilityIdentifier("scene.in")
                Button(app.text("Zoom out", table: "Visualizations"), systemImage: "minus.magnifyingglass") {
                    viewpoint = camera.magnified(by: 0.8)
                }
                .disabled(camera.zoom <= 0.75)
                .accessibilityIdentifier("scene.out")
            }
            .menuActionDismissBehavior(.disabled)
            Divider()
            Toggle(app.text("Highlight moving parts", table: "Visualizations"), systemImage: "scope", isOn: $highlight)
                .accessibilityIdentifier("scene.highlight")
            Button(app.text("Reset view", table: "Visualizations"), systemImage: "arrow.uturn.backward") {
                viewpoint = nil
                highlight = false
            }
            .accessibilityIdentifier("scene.reset")
        } label: {
            Label(app.text("Viewpoint", table: "Visualizations"), systemImage: "cube")
                .labelStyle(.iconOnly).frame(minWidth: 28, minHeight: 28)
        }
        .menuOrder(.fixed)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityShowsLargeContentViewer { Label(app.text("Viewpoint", table: "Visualizations"), systemImage: "cube") }
        .accessibilityIdentifier("scene.viewpoint")
    }

    private var playbackControls: some View {
        let marks = playback.marks((scene.keyPoses() ?? SceneKeyPose.uniform).count)
        let previous = marks.last { $0 < playback.progress - 0.001 }
        let next = marks.first { $0 > playback.progress + 0.001 }
        return VStack(spacing: 4) {
            Slider(value: Binding { playback.progress } set: { value in
                // Settle on a still pose nearby.
                playback.seek(marks.first { abs($0 - value) < 0.01 } ?? value)
            }, in: 0 ... 1) {
                Text(app.text("Animation progress", table: "Visualizations"))
            }
            .background { SliderMarks(marks: marks) }
            .accessibilityValue(Text(playback.progress, format: .percent.precision(.fractionLength(0))))
            // VoiceOver goes from step to step.
            .accessibilityAdjustableAction { direction in
                if let mark = direction == .increment ? next : previous { playback.seek(mark) }
            }
            .accessibilityIdentifier("scene.progress")
            HStack(spacing: 16) {
                stepButton("Previous step", "backward.end.fill", previous)
                    .accessibilityIdentifier("scene.previous")
                Button {
                    playback.toggle()
                } label: {
                    Image(systemName: playback.playing ? "pause.fill" : playback.progress == 1 ? "arrow.counterclockwise" : "play.fill")
                        .frame(minWidth: 32, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel(playLabel)
                .accessibilityShowsLargeContentViewer { Text(playLabel) }
                .accessibilityIdentifier("scene.play")
                stepButton("Next step", "forward.end.fill", next)
                    .accessibilityIdentifier("scene.next")
                Spacer(minLength: 0)
                Toggle(isOn: $playback.slow) {
                    Label(app.text("Slower playback", table: "Visualizations"), systemImage: "tortoise")
                        .labelStyle(.iconOnly).frame(minWidth: 24, minHeight: 24)
                }
                .toggleStyle(.button)
                .buttonStyle(.bordered)
                .accessibilityShowsLargeContentViewer { Label(app.text("Slower playback", table: "Visualizations"), systemImage: "tortoise") }
                .accessibilityIdentifier("scene.slow")
            }
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
    }

    private var playLabel: String {
        playback.playing ? app.text("Pause", table: "Visualizations") :
            playback.progress == 1 ? app.text("Replay", table: "Visualizations") : app.text("Play", table: "Visualizations")
    }

    private func stepButton(_ title: String.LocalizationValue, _ symbol: String, _ mark: Float?) -> some View {
        Button {
            if let mark { playback.seek(mark) }
        } label: {
            Label(app.text(title, table: "Visualizations"), systemImage: symbol)
                .labelStyle(.iconOnly).frame(minWidth: 24, minHeight: 24)
        }
        .buttonStyle(.bordered)
        .disabled(mark == nil)
        .accessibilityShowsLargeContentViewer { Label(app.text(title, table: "Visualizations"), systemImage: symbol) }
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

}

/// A dot for each still pose. A system `SliderTick` makes the slider stop only at the ticks, and the reader must also see the motion between them.
private struct SliderMarks: View {
    let marks: [Float]

    var body: some View {
        GeometryReader { proxy in
            // The center of the thumb stops this far from each end of the track.
            let inset = 18.0
            ForEach(marks, id: \.self) { mark in
                Circle().fill(.secondary).frame(width: 4, height: 4)
                    .position(x: inset + CGFloat(mark) * (proxy.size.width - 2 * inset), y: proxy.size.height / 2 + 9)
            }
        }
        .accessibilityHidden(true)
    }
}

extension ScenePlayback {
    /// The progress at which each of the first `count` still poses is on screen.
    func marks(_ count: Int) -> [Float] {
        var copy = self
        return (0 ..< count).map { copy.seek(step: $0); return copy.progress }
    }
}

private struct SceneSurface: View {
    let scene: VisualScene
    let progress: Float
    let alternate: Bool
    let showsJoints: Bool
    @Binding var viewpoint: SceneViewpoint
    let highlight: Bool
    let visible: Bool
    @Binding var unavailable: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @GestureState private var zoom: Float = 1
    @State private var renderer: SceneRenderer?

    var body: some View {
        GeometryReader { proxy in
            let aspect = Float(proxy.size.width / max(1, proxy.size.height))
            let view = viewpoint.magnified(by: zoom)
            Group {
                if let renderer {
                    RealityView { content in
                        renderer.install(in: &content)
                        draw(renderer, view: view, aspect: aspect)
                    } update: { _ in
                        draw(renderer, view: view, aspect: aspect)
                    }
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
        // A row that goes off screen stops the load. The load starts again when the row returns.
        .task {
            guard renderer == nil else { return }
            do { renderer = try await SceneRenderer(scene) }
            catch { unavailable = !Task.isCancelled }
        }
    }

    private func draw(_ session: SceneRenderer, view: SceneViewpoint, aspect: Float) {
        session.visible = visible
        session.render(at: progress, view: view, aspect: aspect, dark: scheme == .dark, contrast: contrast == .increased, highlight: highlight,
                       alternate: alternate, showsJoints: showsJoints)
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
