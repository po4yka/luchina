import AppIntents
import SwiftUI

/// Siri, Spotlight, the Shortcuts app and the Action button list these actions without a setup.
struct LuchinaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenFunctionIntent(), phrases: ["Open \(\.$target) in \(.applicationName)", "\(.applicationName) \(\.$target)"],
                    shortTitle: LocalizedStringResource("Open a function", table: "System"), systemImageName: "cross.case.fill")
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

/// Shows the function that the system asked for. The first setup also uses it, because public functions need no plan.
struct SystemRequests: ViewModifier {
    /// Closes the other screens, because the function must be visible.
    var prepare: (PublicFunction) -> Void = { _ in }
    var urgentClosed: () -> Void = {}
    /// Before the setup there is no map.
    var openPlace: ((PlaceKind) -> Void)?
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    // Setup has no session, but the tools lock the plan. This session has no plan and stays locked.
    @Environment(Session.self) private var session: Session?
    @State private var locked = Session()
    @State private var tool: Shortcut?
    @State private var urgent = false
    @State private var question: UIWindow?
    @State private var opening: Task<Void, Never>?
    /// The app started or came back, and the user had no time to type or to start a rhythm.
    @State private var isFresh = true

    func body(content: Content) -> some View {
        content
            .sheet(item: $tool) { item in SystemToolView(shortcut: item) { tool = nil }.environment(current) }
            .urgentGuides(isPresented: $urgent)
            .onReceive(NotificationCenter.default.publisher(for: .quickClose)) { _ in
                closeQuestion()
                opening?.cancel()
                FunctionRequests.shared.next = nil
                tool = nil
            }
            .onChange(of: urgent) { _, isOpen in if !isOpen { urgentClosed() } }
            .onOpenURL { link in if let target = PublicFunction(url: link) { FunctionRequests.shared.next = target } }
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
                    opening?.cancel()
                    isFresh = true
                    (tool, urgent) = (nil, false)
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
        if target == .urgent, urgent || current.urgent { return }
        // The background already closed the plan and each running rhythm. In an emergency, a question costs time.
        let needsNoQuestion = target == .urgent && isFresh && current.household == nil
        if isBusy, !needsNoQuestion { ask(target) } else { show(target) }
    }

    private func show(_ target: PublicFunction) {
        (tool, urgent) = (nil, false)
        prepare(target)
        opening?.cancel()
        opening = Task {
            // SwiftUI drops a new sheet while the old screens close.
            for _ in 0 ..< 60 where isCovered { try? await Task.sleep(for: .milliseconds(50)) }
            if Task.isCancelled { return }
            guard let shortcut = Shortcut(rawValue: target.rawValue) else { return urgent = true }
            if let kind = shortcut.place, let openPlace { openPlace(kind) } else { tool = shortcut }
        }
    }

    /// A sheet can be open, and SwiftUI shows no dialog above it. This window is above all screens and closes nothing.
    private func ask(_ target: PublicFunction) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let alert = UIAlertController(title: Shortcut(rawValue: target.rawValue)?.title(app) ?? app.text("Urgent"),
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
