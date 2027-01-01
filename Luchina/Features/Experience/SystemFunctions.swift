import AppIntents
import SwiftUI

/// Siri, Spotlight, the Shortcuts app and the Action button list these actions without a setup.
struct LuchinaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenFunctionIntent(), phrases: ["Open \(\.$target) in \(.applicationName)", "\(.applicationName) \(\.$target)"],
                    shortTitle: LocalizedStringResource("Open a function", table: "System"), systemImageName: "cross.case.fill")
        AppShortcut(intent: OpenGuideIntent(), phrases: ["Open the guide \(\.$target) in \(.applicationName)", "\(.applicationName) guide \(\.$target)"],
                    shortTitle: LocalizedStringResource("Open a guide", table: "System"), systemImageName: "book.fill")
    }
}

/// A tool that the user opened from a widget, a control, Siri or Shortcuts.
struct SystemToolView: View {
    @Environment(\.appLocale) private var app
    let shortcut: Shortcut
    let close: () -> Void

    var body: some View {
        NavigationStack {
            Group {
                if let tool = shortcut.tool, tool.isAvailable() {
                    tool.screen()
                } else {
                    ContentUnavailableView(shortcut.place == nil ? app.text("This iPhone does not support this function", table: "Experience") : app.text("No saved map", table: "Maps"),
                                           systemImage: shortcut.symbol)
                        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(app.text("Close"), systemImage: "xmark", action: close).accessibilityIdentifier("function.close")
                }
            }
        }
    }
}

/// Shows the function or the guide that the system asked for. The first setup also uses it, because public functions need no plan.
struct SystemRequests: ViewModifier {
    /// Closes the other screens, because the function must be visible. Returns the place of the reader, if the same guide was open before a call.
    var prepare: (SystemRequest) -> OpenGuide? = { _ in nil }
    /// The urgent guides or the guide of a request closed.
    var guidesClosed: () -> Void = {}
    /// Before the setup there is no map.
    var openPlace: ((PlaceKind) -> Void)?
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    // Setup has no session, but the tools lock the plan. This session has no plan and stays locked.
    @Environment(Session.self) private var session: Session?
    @State private var locked = Session()
    @State private var tool: Shortcut?
    @State private var urgent = false
    @State private var card: OpenGuide?
    @State private var question: UIWindow?
    @State private var opening: Task<Void, Never>?
    /// The app started or came back, and the user had no time to type or to start a rhythm.
    @State private var isFresh = true

    func body(content: Content) -> some View {
        content
            .sheet(item: $tool) { item in SystemToolView(shortcut: item) { tool = nil }.environment(current) }
            .urgentGuides(isPresented: $urgent)
            .sheet(item: $card) { place in
                NavigationStack {
                    GuideView(place: place)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(app.text("Close"), systemImage: "xmark") { card = nil }.accessibilityIdentifier("public.close")
                            }
                        }
                }
                .environment(current)
                // Neither setup nor a guide resumed from Urgent can lead to a private screen.
                .environment(\.inUrgentGuides, session == nil || place.fromUrgentGuides)
            }
            .onReceive(NotificationCenter.default.publisher(for: .quickClose)) { _ in
                closeQuestion()
                cancelOpening()
                FunctionRequests.shared.next = nil
                (tool, card) = (nil, nil)
            }
            .onChange(of: urgent) { _, isOpen in if !isOpen, opening == nil { guidesClosed() } }
            .onChange(of: card == nil) { _, isClosed in if isClosed, opening == nil { guidesClosed() } }
            .onOpenURL { link in if let target = PublicFunction(url: link) { FunctionRequests.shared.next = .function(target) } }
            // Keep the request until the scene can present a sheet. A background sheet can be lost on return.
            .onChange(of: FunctionRequests.shared.next, initial: true) { _, _ in openPendingRequest() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in openPendingRequest() }
            // The system can send the request before or after the app becomes active.
            .task(id: phase) {
                guard phase == .active else { return }
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled { isFresh = false }
            }
            .onChange(of: phase) { _, next in
                if next == .active {
                    openPendingRequest()
                } else if next == .background {
                    closeQuestion()
                    cancelOpening()
                    locked.lock()
                    isFresh = true
                    (tool, urgent, card) = (nil, false, nil)
                }
            }
    }

    private var current: Session { session ?? locked }

    /// The user can have typed text, a rhythm for CPR or an exchange on the screen. The background closes all of them, so then there is no question.
    private var isBusy: Bool {
        current.household != nil || current.guide != nil || current.urgent || (tool == nil && isCovered)
    }

    private var isCovered: Bool {
        UIApplication.shared.connectedScenes.contains { scene in
            (scene as? UIWindowScene)?.windows.contains { !$0.isHidden && $0.rootViewController?.presentedViewController != nil } ?? false
        }
    }

    private func openPendingRequest() {
        // UIKit can enter the background before SwiftUI reports the new scene phase.
        let active = phase == .active && UIApplication.shared.applicationState == .active
        guard let target = FunctionRequests.shared.takeIfActive(active) else { return }
        closeQuestion()
        // The guides are already open and a rhythm can run.
        if target == .function(.urgent), urgent || current.urgent { return }
        // The same guide is on the screen and a rhythm can run.
        if case let .guide(id) = target, current.guide?.guide.id == id, current.household == nil, !isFresh || isCovered { return }
        // The background already closed the plan and each running rhythm. In an emergency, a question costs time.
        // The user can start a rhythm again at once. It hides the session.
        let isGuide = if case .guide = target { true } else { target == .function(.urgent) }
        let needsNoQuestion = isGuide && isFresh && current.household == nil && !current.hidden
        if isBusy, !needsNoQuestion { ask(target) } else { show(target) }
    }

    /// Without the guide, for example after a withdrawal, the app only opens.
    private func guide(_ id: String) -> Guide? { Guide.catalog(app).first { $0.id == id && !$0.discreet } }

    private func cancelOpening() {
        opening?.cancel()
        opening = nil
    }

    private func show(_ target: SystemRequest) {
        cancelOpening()
        (tool, urgent, card) = (nil, false, nil)
        let place = prepare(target)
        // While this task exists, the end of the old guide does not open the replaced guide.
        opening = Task {
            // SwiftUI drops a new sheet while the old screens close.
            for _ in 0 ..< 60 where isCovered { try? await Task.sleep(for: .milliseconds(50)) }
            if Task.isCancelled { return }
            opening = nil
            let function: PublicFunction
            switch target {
            case let .guide(id):
                card = place ?? guide(id).map { OpenGuide(guide: $0) }
                if card == nil { guidesClosed() }
                return
            case let .function(item): function = item
            }
            guard let shortcut = Shortcut(rawValue: function.rawValue) else { return urgent = true }
            if let kind = shortcut.place, let openPlace { openPlace(kind) } else { tool = shortcut }
        }
    }

    /// A sheet can be open, and SwiftUI shows no dialog above it. This window is above all screens and closes nothing.
    private func ask(_ target: SystemRequest) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let name = switch target {
        case let .guide(id): guide(id)?.title ?? app.text("Guides")
        case let .function(item): Shortcut(rawValue: item.rawValue)?.title(app) ?? app.text("Urgent")
        }
        let alert = UIAlertController(title: name,
                                      message: app.text("The app closes the open screens and locks the plan. Unsaved text is lost, and a running rhythm stops.", table: "Experience"), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: app.text("Cancel"), style: .cancel) { _ in closeQuestion() })
        alert.addAction(UIAlertAction(title: app.text("Close and open", table: "Experience"), style: .default) { _ in
            closeQuestion()
            show(target)
        })
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.rootViewController = UIViewController()
        window.isHidden = false
        window.rootViewController?.present(alert, animated: false)
        question = window
    }

    private func closeQuestion() {
        question?.isHidden = true
        question = nil
    }
}
