import SwiftUI
import UIKit
import UniformTypeIdentifiers

extension UIPasteboard {
    func setPrivate(_ text: String, at date: Date = .now) {
        setItems([[UTType.utf8PlainText.identifier: text]], options: [.localOnly: true, .expirationDate: date.addingTimeInterval(600)])
    }
}

struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.data]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents, bytes.count <= PlanBackup.fileLimit else { throw VaultError.corrupted }
        data = bytes
    }

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct RecoveryView: View {
    private enum Purpose { case check, restore }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    @State private var backup: PlanBackup?
    @State private var backupRevision: UUID?
    @State private var code = ""
    @State private var candidate: PlanBackup.Content?
    @State private var exporting = false
    @State private var importing = false
    @State private var savedCode = false
    @State private var copiedCode = false
    @State private var savedFile = false
    @State private var failed = false
    @State private var purpose: Purpose?
    @State private var reading: Task<Void, Never>?
    @State private var checked: CheckedBackup?
    @State private var checkFailed = false
    @State private var creating = false
    @FocusState private var isEntering: Bool

    var body: some View {
        Form {
            Section {
                if let backup {
                    VStack(alignment: .leading) {
                        Text(app.text("Recovery key")).font(.subheadline).foregroundStyle(.secondary)
                        RecoveryCodeText(text: backup.recoveryCode).accessibilityIdentifier("backup.key")
                    }
                    Button(app.text("Copy the key", table: "Recovery"), systemImage: "doc.on.doc") {
                        UIPasteboard.general.setPrivate(backup.recoveryCode)
                        copiedCode = true
                        AccessibilityNotification.Announcement(copyNote).post()
                    }.accessibilityIdentifier("backup.copy")
                    if copiedCode { Text(copyNote).font(.footnote).accessibilityIdentifier("backup.copied") }
                    if savedFile {
                        Button(app.text("Done")) { clearExport() }.accessibilityIdentifier("backup.done")
                    } else {
                        Toggle(app.text("I wrote down or copied the key", table: "Recovery"), isOn: $savedCode).accessibilityIdentifier("backup.saved")
                        Button(app.text("Save encrypted file")) { exporting = true }.disabled(!savedCode)
                        Button(app.text("Cancel")) { clearExport() }
                    }
                } else {
                    Button(app.text("Create backup"), systemImage: "lock.doc") {
                        createBackup()
                    }.disabled(creating)
                    if creating { ProgressView() }
                }
            } footer: {
                Text(app.text("The file includes your private plan. Keep its unique key separately. Anyone with both can read it. A lost key cannot be recovered."))
                if session.household?.privateBook != nil {
                    Text(app.text("Communication tools", table: "Communication")).bold()
                    Text(app.text("Only on this iPhone. These tools are excluded from backups and family copies. Restoring a plan clears their data.", table: "Communication"))
                }
            }
            Section {
                SecureField(app.text("Recovery key"), text: $code)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($isEntering).accessibilityIdentifier("recovery.key")
            }
            Section {
                Button(app.text("Choose a file to check", table: "Recovery")) { choose(.check) }
                    .disabled(code.trimmed.isEmpty || reading != nil).accessibilityIdentifier("recovery.check")
                if purpose == .check { progress }
            } header: {
                Text(app.text("Check a backup", table: "Recovery"))
            } footer: {
                Text(app.text("Compare a file with your plan. Nothing is changed.", table: "Recovery"))
            }
            if let checked, let plan = session.household {
                BackupCheckSection(plan: plan, checked: checked, isNewest: BackupCheck.isNewest(checked.identity)) { self.checked = nil }
            }
            Section {
                Button(app.text("Choose and verify file")) { choose(.restore) }
                    .disabled(code.trimmed.isEmpty || reading != nil)
                if purpose == .restore { progress }
            } header: {
                Text(app.text("Restore"))
            } footer: {
                Text(app.text("Verification does not change this phone. Confirm only if you want to replace the entire plan."))
            }
            if let candidate {
                RestoreSection(content: candidate) { done in
                    self.candidate = nil
                    if done { clearExport() }
                }
            }
            Section {
                NavigationLink { FamilyRecoveryView() } label: {
                    Label(app.text("Recovery with a family iPhone", table: "Recovery"), systemImage: "person.badge.key")
                }
            }
        }
        .navigationTitle(app.text("Backup and restore"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .fileExporter(isPresented: $exporting, document: backup.map { BackupDocument(data: $0.file) },
                      contentType: .data, defaultFilename: "Luchina.luchina")
        { result in
            switch result {
            case .success:
                let date = Date.now
                let isRecorded = backupRevision.map { session.recordBackup($0, at: date) } ?? false
                BackupCheck.saved(isRecorded ? backup?.identity : nil, at: date)
                savedFile = true
            case .failure: failed = true
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            read(result)
        }
        .alert(app.text("The check failed. The file is damaged or unavailable, or the key is wrong. Your plan was not changed.", table: "Recovery"), isPresented: $checkFailed) {
            Button(app.text("OK")) {}
        }
        .alert(app.text("Backup or restore failed. The plan is unchanged."), isPresented: $failed) {
            Button(app.text("OK")) {}
        }
        .onDisappear { stopReading(); clearExport(); candidate = nil; checked = nil; code = "" }
    }

    private var copyNote: String {
        app.text("The key stays on the clipboard of this iPhone for 10 minutes. First save the file, then paste the key into a safe place. If you leave the app before you save the file, this key opens nothing.", table: "Recovery")
    }

    @ViewBuilder private var progress: some View {
        if reading != nil {
            ProgressView().accessibilityLabel(app.text("Checking…"))
            Button(app.text("Cancel")) { stopReading() }.accessibilityIdentifier("recovery.stop")
        }
    }

    private func choose(_ next: Purpose) {
        purpose = next
        candidate = nil
        checked = nil
        isEntering = false
        importing = true
    }

    private func stopReading() {
        reading?.cancel()
        reading = nil
    }

    private func read(_ result: Result<URL, any Error>) {
        let key = code
        let isCheck = purpose == .check
        code = ""
        reading = Task {
            do {
                if isCheck {
                    let value = try await session.check(result.get(), code: key)
                    guard !Task.isCancelled else { return }
                    checked = value
                    if value != nil {
                        AccessibilityNotification.Announcement(app.text("The file and key are correct. Your plan was not changed.", table: "Recovery")).post()
                    }
                } else {
                    let value = try await PlanBackup.read(result.get(), code: key)
                    guard !Task.isCancelled else { return }
                    if session.household != nil, phase == .active { candidate = value }
                }
            } catch {
                guard !Task.isCancelled else { return }
                if isCheck { checkFailed = true } else { failed = true }
            }
            reading = nil
        }
    }

    private func createBackup() {
        guard let plan = session.household else { return }
        let revision = session.backupRevision
        creating = true
        Task {
            defer { creating = false }
            do {
                let result = try await PlanBackup.make(plan, files: await session.files(of: plan))
                guard session.household != nil else { return }
                backupRevision = revision
                backup = result
            } catch { failed = true }
        }
    }

    private func clearExport() {
        backup = nil
        backupRevision = nil
        savedCode = false
        copiedCode = false
        savedFile = false
    }
}
