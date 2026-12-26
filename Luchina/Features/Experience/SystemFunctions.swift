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
                    ContentUnavailableView(app.text("This iPhone does not support this function", table: "Experience"), systemImage: shortcut.symbol)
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
    var prepare: () -> Void = {}
    /// Before the setup there is no map. Then the request stays until the setup ends.
    var openPlace: ((Shortcut, PlaceKind) -> Void)?
    // Setup has no session, but the tools lock the plan. This session has no plan and stays locked.
    @Environment(Session.self) private var session: Session?
    @State private var locked = Session()
    @State private var tool: Shortcut?
    @State private var urgent = false

    func body(content: Content) -> some View {
        content
            .sheet(item: $tool) { item in SystemToolView(shortcut: item) { tool = nil }.environment(session ?? locked) }
            .urgentGuides(isPresented: $urgent)
            .onOpenURL { link in if let target = PublicFunction(url: link) { FunctionRequests.shared.next = target } }
            .onChange(of: FunctionRequests.shared.next, initial: true) { _, target in if let target { open(target) } }
    }

    private func open(_ target: PublicFunction) {
        let shortcut = Shortcut(rawValue: target.rawValue)
        if shortcut?.place != nil, openPlace == nil { return }
        FunctionRequests.shared.next = nil
        (tool, urgent) = (nil, false)
        prepare()
        if let shortcut, let kind = shortcut.place { openPlace?(shortcut, kind) } else if let shortcut { tool = shortcut } else { urgent = true }
    }
}
