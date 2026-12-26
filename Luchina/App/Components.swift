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

struct EntryField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var fieldID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            TextField(title, text: $text, prompt: Text(prompt), axis: .vertical)
                .keyboardType(keyboard)
                .accessibilityLabel(title)
                .accessibilityIdentifier(fieldID ?? title)
        }.padding(.vertical, 3)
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
            .sheet(isPresented: $urgent) {
                NavigationStack {
                    KnowledgeView()
                        .navigationTitle(app.text("Urgent"))
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(app.text("Close"), systemImage: "xmark") { urgent = false }.accessibilityIdentifier("public.close")
                            }
                        }
                }
            }
    }
}

struct Editor<Content: View>: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    let title: String
    var valid = true
    let save: () -> Bool
    @ViewBuilder let content: () -> Content
    @State private var failed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form { content() }
                    .scrollDismissesKeyboard(.interactively)
                UrgentButton()
                    .buttonStyle(.glass)
                    .frame(minHeight: 44)
                    .padding(.vertical, 4)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(app.text("Cancel"), systemImage: "xmark") { dismiss() }
                        .accessibilityIdentifier("editor.cancel")
                }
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
        .overlay { if phase != .active || session.hidden || session.household == nil { PrivacyCover() } }
        // A tool can lock the plan below its own screen. The Now tab does not reset, so the draft must close here.
        .onChange(of: session.household == nil) { _, locked in
            if locked { dismiss() }
        }
        .onDisappear { session.error = nil }
    }
}
