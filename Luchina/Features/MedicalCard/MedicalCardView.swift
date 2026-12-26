import LocalAuthentication
import SwiftUI

extension MedicalCard.Field {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .name: app.text("Name", table: "MedicalCard")
        case .birth: app.text("Date of birth", table: "MedicalCard")
        case .blood: app.text("Blood type", table: "MedicalCard")
        case .allergies: app.text("Allergies", table: "MedicalCard")
        case .conditions: app.text("Medical conditions", table: "MedicalCard")
        case .medicines: app.text("Medicines", table: "MedicalCard")
        case .contact: app.text("Emergency contact", table: "MedicalCard")
        case .other: app.text("Other information", table: "MedicalCard")
        }
    }
}

/// The public view. It shows only the text of the user.
struct MedicalCardView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    let card: MedicalCard

    var body: some View {
        List {
            Section {
                ForEach(card.filled) { field in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(field.title(app)).font(.subheadline).foregroundStyle(.secondary)
                        Text(card[field]).font(.title3).textSelection(.enabled)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("card.\(field.rawValue)")
                }
            } footer: {
                Text(app.text("The owner of this iPhone entered this text. Nobody checked it.", table: "MedicalCard"))
            }
        }
        .navigationTitle(app.text("Medical card", table: "MedicalCard"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .overlay { if phase != .active { PrivacyCover() } }
    }
}

/// Entry on Now. It exists only while the card is on.
struct MedicalCardLink: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        if let card = MedicalCardStore.shared.card {
            Section {
                NavigationLink { MedicalCardView(card: card) } label: {
                    DetailLabel(title: app.text("Medical card", table: "MedicalCard"),
                                detail: app.text("Opens without authentication", table: "MedicalCard"), symbol: "staroflife.fill", color: .red)
                }.accessibilityIdentifier("now.card")
            }
        }
    }
}

struct MedicalCardEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var store = MedicalCardStore.shared
    @State private var draft = MedicalCard()
    @State private var loaded = false
    @State private var confirming = false
    @State private var removing = false
    @State private var failed = false

    var body: some View {
        Form {
            Section {
                DetailLabel(title: store.card == nil ? app.text("The card is off", table: "MedicalCard") : app.text("The card is on", table: "MedicalCard"),
                            detail: exposure, symbol: "eye", color: store.card == nil ? .gray : .red)
                    .accessibilityIdentifier("card.state")
                Text(app.text("Also fill in Medical ID in the Health app. Helpers can open it from the lock screen. This card cannot do that.", table: "MedicalCard"))
            } footer: {
                Text(app.text("Type only what a helper must know. The app copies nothing from your plan or medicine cabinet and gives no advice.", table: "MedicalCard"))
            }
            if store.damaged {
                Section { Text(app.text("The saved card is damaged. Delete it and enter the text again.", table: "MedicalCard")) }
            }
            Section {
                ForEach(MedicalCard.Field.allCases) { field in
                    EntryField(title: field.title(app), prompt: app.text("Optional"), text: $draft[field], fieldID: "card.entry.\(field.rawValue)")
                }
            }
            Section {
                NavigationLink { MedicalCardView(card: draft) } label: {
                    Label(app.text("Preview the public view", table: "MedicalCard"), systemImage: "eye")
                }.disabled(draft.filled.isEmpty).accessibilityIdentifier("card.preview")
                Button(store.card == nil ? app.text("Turn on the card", table: "MedicalCard") : app.text("Save changes", table: "MedicalCard")) { confirming = true }
                    .disabled(draft.filled.isEmpty || draft == store.card).accessibilityIdentifier("card.on")
                    .confirmationDialog(app.text("Show this text without authentication?", table: "MedicalCard"), isPresented: $confirming, titleVisibility: .visible) {
                        Button(app.text("Show without authentication", table: "MedicalCard")) {
                            let card = draft
                            change { try store.save(card) }
                        }
                            .accessibilityIdentifier("card.on.confirm")
                    } message: { Text(exposure) }
                if store.card != nil || store.damaged {
                    Button(app.text("Turn off and delete", table: "MedicalCard"), role: .destructive) { removing = true }
                        .accessibilityIdentifier("card.off")
                        .confirmationDialog(app.text("Turn off and delete", table: "MedicalCard"), isPresented: $removing, titleVisibility: .visible) {
                            Button(app.text("Turn off and delete", table: "MedicalCard"), role: .destructive) {
                                change {
                                    try store.delete()
                                    draft = MedicalCard()
                                }
                            }.accessibilityIdentifier("card.off.confirm")
                        } message: { Text(app.text("All text of the card is deleted. The app keeps no copy.", table: "MedicalCard")) }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(app.text("Medical card", table: "MedicalCard"))
        .navigationBarTitleDisplayMode(.inline)
        .overlay { if phase != .active { PrivacyCover() } }
        .onChange(of: phase) { _, next in
            // Text that is not on the card is private. The settings stay open after a lock.
            if next == .background { draft = store.card ?? MedicalCard() }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            store.load()
            draft = store.card ?? MedicalCard()
        }
        .alert(app.text("Changes were not saved. Check available storage and try again."), isPresented: $failed) { Button(app.text("OK")) {} }
    }

    private var exposure: String {
        app.text("Anyone who holds this unlocked iPhone can read the card in Luchina without Face ID or the passcode. It is not encrypted with your plan.", table: "MedicalCard")
    }

    private func isOwner() async -> Bool {
        #if DEBUG && targetEnvironment(simulator)
        if Vault.usesTestStore { return true }
        #endif
        do {
            return try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: app.text("Change the medical card", table: "MedicalCard"))
        } catch {
            // Without a passcode, the iPhone cannot tell who the owner is.
            return (error as? LAError)?.code == .passcodeNotSet
        }
    }

    private func change(_ edit: @escaping () throws -> Void) {
        Task {
            // Anyone can read the card. Only the owner can change it.
            guard await isOwner() else { return }
            do { try edit() } catch { failed = true }
        }
    }
}
