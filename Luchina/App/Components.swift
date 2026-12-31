import SwiftUI

/// A system list label with a persistent secondary line.
struct DetailLabel: View {
    let title: String
    let detail: String
    let symbol: String
    var color: Color = .blue

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).foregroundStyle(.primary)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
    }
}

extension View {
    /// The label of a menu in a list row. A menu accepts a tap only on its label, so the label must fill the row.
    /// A menu centers its text. At large text sizes the list puts the icon in the first line, and centered text then loses letters.
    func menuRow() -> some View {
        multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
    }
}

struct EntryField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var fieldID: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            TextField(title, text: $text, prompt: Text(prompt), axis: .vertical)
                .keyboardType(keyboard)
                .focused($focused)
                .accessibilityLabel(title)
                .accessibilityIdentifier(fieldID ?? title)
        }.padding(.vertical, 3)
            .contentShape(.rect)
            .onTapGesture { focused = true }
    }
}

/// Runs all audio work in order on one background queue, because the audio session can block its thread for many seconds.
/// A stop always runs after the start before it.
@globalActor actor SoundActor {
    static let shared = SoundActor()
    private let queue = DispatchSerialQueue(label: "sound", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }
}

/// Turns off Auto-Lock while one or more tools need the screen.
@MainActor enum KeepAwake {
    private static var owners: Set<ObjectIdentifier> = []

    static func set(_ on: Bool, for owner: AnyObject) {
        if on { owners.insert(ObjectIdentifier(owner)) } else { owners.remove(ObjectIdentifier(owner)) }
        UIApplication.shared.isIdleTimerDisabled = !owners.isEmpty
    }
}

struct UrgentButton: View {
    @Environment(\.appLocale) private var app
    var onOpen: () -> Void = {}
    @State private var urgent = false

    var body: some View {
        Button(app.text("Urgent")) {
            onOpen()
            urgent = true
        }
            .accessibilityIdentifier("public.urgent")
            .tint(.red)
            .accessibilityHint(app.text("Opens the guides and available emergency contacts"))
            .urgentGuides(isPresented: $urgent)
    }
}

extension EnvironmentValues {
    /// The screen is in the sheet of the urgent guides. A lock clears `Session.urgent`, but this sheet can stay open above Settings.
    @Entry var inUrgentGuides = false
}

private struct UrgentGuides: ViewModifier {
    @Environment(\.appLocale) private var app
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            NavigationStack {
                KnowledgeView()
                    .navigationTitle(app.text("Urgent"))
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(app.text("Close"), systemImage: "xmark") { isPresented = false }.accessibilityIdentifier("public.close")
                        }
                    }
            }
            .environment(\.inUrgentGuides, true)
            .environment(\.openFunction, nil)
            .onAppear { session?.urgent = true }
            .onDisappear { session?.urgent = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .quickClose)) { _ in isPresented = false }
        .onReceive(NotificationCenter.default.publisher(for: .closeUrgentGuides)) { _ in isPresented = false }
    }
}

extension View {
    /// Shows the guides and the emergency numbers above all screens.
    func urgentGuides(isPresented: Binding<Bool>) -> some View { modifier(UrgentGuides(isPresented: isPresented)) }
}

/// Asks before a removal, because the plan has no undo. The question has no names, because the privacy cover is below it.
private struct RemovalQuestion: ViewModifier {
    @Environment(\.appLocale) private var app
    @Binding var asking: Bool
    let remove: () -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(app.text("Remove from the plan?"), isPresented: $asking, titleVisibility: .visible) {
            Button(app.text("Remove"), role: .destructive, action: remove).accessibilityIdentifier("item.confirmRemove")
        }
    }
}

struct RemoveButton: View {
    @Environment(\.appLocale) private var app
    let remove: () -> Void
    @State private var asking = false

    var body: some View {
        Button(app.text("Remove"), role: .destructive) { asking = true }
            .accessibilityIdentifier("item.remove")
            .modifier(RemovalQuestion(asking: $asking, remove: remove))
    }
}

private struct SwipeRemoval: ViewModifier {
    @Environment(\.appLocale) private var app
    let remove: (() -> Void)?
    @State private var asking = false

    func body(content: Content) -> some View {
        content
            .swipeActions {
                // The destructive role hides the row before the user confirms.
                if remove != nil { Button(app.text("Remove"), systemImage: "trash") { asking = true }.tint(.red) }
            }
            .modifier(RemovalQuestion(asking: $asking) { remove?() })
    }
}

/// Closes a form. Asks first if the draft changed.
struct CancelButton: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let changed: Bool
    @State private var asking = false

    var body: some View {
        Button(app.text("Cancel"), systemImage: "xmark") { if changed { asking = true } else { dismiss() } }
            .accessibilityIdentifier("editor.cancel")
            .confirmationDialog(app.text("Close without saving?"), isPresented: $asking, titleVisibility: .visible) {
                Button(app.text("Do not save"), role: .destructive) { dismiss() }.accessibilityIdentifier("editor.discard")
            }
    }
}

extension View {
    /// A swipe is a shortcut. The form of the item must also have the action.
    func swipeRemoval(_ remove: (() -> Void)?) -> some View { modifier(SwipeRemoval(remove: remove)) }
}

struct Editor<Draft: Equatable, Content: View>: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    let title: String
    /// All values that the user can change. Use nil until the form loads them.
    let draft: Draft?
    var valid = true
    /// Only a saved item has a removal.
    var remove: (() -> Bool)?
    let save: () -> Bool
    @ViewBuilder let content: () -> Content
    @State private var original: Draft?
    @State private var failed = false

    private var changed: Bool { original != nil && draft != original }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    content()
                    if let remove {
                        Section { RemoveButton { if remove() { dismiss() } else { failed = true } } }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                UrgentButton()
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .padding(.vertical, 4)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CancelButton(changed: changed) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(app.text("Save"), systemImage: "checkmark") {
                        if save() { dismiss() } else { failed = true }
                    }.disabled(!valid).accessibilityIdentifier("editor.save")
                }
            }
            .alert(app.text("Could not save"), isPresented: $failed) {
                Button(app.text("OK")) { session.error = nil }
            } message: {
                Text(session.error.map(app.text) ?? app.text("Unlock your family plan and try again."))
            }
        }
        // A swipe must not lose the draft. `dismissalConfirmationDialog` does not stop it on iOS 27.3.
        .interactiveDismissDisabled(changed)
        .onChange(of: draft, initial: true) { _, new in
            if original == nil { original = new }
        }
        .overlay { if phase != .active || session.hidden || session.household == nil { PrivacyCover() } }
        // A tool can lock the plan below its own screen. The Now tab does not reset, so the draft must close here.
        .onChange(of: session.household == nil) { _, locked in
            if locked { dismiss() }
        }
        .onDisappear { session.error = nil }
    }
}
