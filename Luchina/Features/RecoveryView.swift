import SwiftUI
import UniformTypeIdentifiers

private struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.data]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents, bytes.count <= PlanBackup.limit else { throw VaultError.corrupted }
        data = bytes
    }

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct RecoveryView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    @State private var backup: PlanBackup?
    @State private var code = ""
    @State private var candidate: Household?
    @State private var exporting = false
    @State private var importing = false
    @State private var savedCode = false
    @State private var confirming = false
    @State private var failed = false
    @State private var checking = false

    var body: some View {
        Form {
            Section {
                if let backup {
                    Text(backup.recoveryCode).font(.body.monospaced()).textSelection(.enabled).privacySensitive()
                        .accessibilityLabel(app.text("Recovery key"))
                    Toggle(app.text("I saved the key separately"), isOn: $savedCode)
                    Button(app.text("Save encrypted file")) { exporting = true }.disabled(!savedCode)
                    Button(app.text("Cancel")) { clearExport() }
                } else {
                    Button(app.text("Create backup"), systemImage: "lock.doc") {
                        guard let plan = session.household else { return }
                        do { backup = try PlanBackup(plan) } catch { failed = true }
                    }
                }
            } footer: {
                Text(app.text("The file includes the entire private plan. Keep its unique key separately. Anyone with both can read it. A lost key cannot be recovered."))
            }
            Section {
                SecureField(app.text("Recovery key"), text: $code)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                Button(app.text("Choose and verify file")) { importing = true }
                    .disabled(code.trimmed.isEmpty || checking)
                if checking { ProgressView() }
            } header: {
                Text(app.text("Restore"))
            } footer: {
                Text(app.text("Verification does not change this phone. Confirm only if you want to replace the entire plan."))
            }
            if let candidate {
                Section {
                    Text(app.text("People — \(candidate.people) · Pets — \(candidate.pets.count)"))
                    LabeledContent(app.text("Medicine cabinet"), value: String(candidate.medicines.count))
                    LabeledContent(app.text("Inventory"), value: String(candidate.inventory.batches.count))
                    Button(app.text("Replace plan"), role: .destructive) { confirming = true }
                    Button(app.text("Cancel")) { self.candidate = nil }
                }
            }
        }
        .navigationTitle(app.text("Backup and restore"))
        .fileExporter(isPresented: $exporting, document: backup.map { BackupDocument(data: $0.file) },
                      contentType: .data, defaultFilename: "Luchina.luchina")
        { result in
            switch result {
            case .success: clearExport()
            case .failure: failed = true
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            candidate = nil
            checking = true
            Task {
                defer { checking = false; code = "" }
                do {
                    let verified = try await PlanBackup.read(result.get(), code: code)
                    guard session.household != nil, phase == .active else { return }
                    candidate = verified
                } catch { failed = true }
            }
        }
        .confirmationDialog(app.text("Replace plan"), isPresented: $confirming, titleVisibility: .visible) {
            Button(app.text("Replace plan"), role: .destructive) {
                guard let candidate else { return }
                if session.update({ $0 = candidate.restored(over: $0) }) {
                    self.candidate = nil
                    clearExport()
                } else { failed = true }
            }
        }
        .alert(app.text("Backup or restore failed. The plan is unchanged."), isPresented: $failed) {
            Button(app.text("OK")) {}
        }
        .onDisappear { clearExport(); candidate = nil; code = "" }
    }

    private func clearExport() {
        backup = nil
        savedCode = false
    }
}
