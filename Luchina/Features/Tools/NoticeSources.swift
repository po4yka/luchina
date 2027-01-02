import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

@MainActor @Observable
final class NoticeInboxContents {
    private(set) var items = [URL]()
    private(set) var failed = false

    func refresh() {
        do { items = try NoticeInbox.shared?.pending() ?? []; failed = false }
        catch { failed = true }
    }

    func setLanguage(_ language: AppLanguage) {
        if let url = NoticeInbox.shared?.languageFile {
            try? Data(language.rawValue.utf8).write(to: url, options: [.atomic, .completeFileProtection])
        }
    }

    func remove(_ url: URL) {
        do { try FileManager.default.removeItem(at: url); refresh() } catch { failed = true }
    }
}

struct NoticeInboxLink: View {
    @Environment(\.appLocale) private var app
    let inbox: NoticeInboxContents

    var body: some View {
        Section {
            if !inbox.items.isEmpty || inbox.failed {
                NavigationLink {
                    List {
                        ForEach(inbox.items, id: \.self) { url in
                            let audio = UTType(filenameExtension: url.pathExtension)?.conforms(to: .audio) == true
                            NavigationLink {
                                if audio { AnnouncementsView(incoming: url) }
                                else { IncomingDocument(url: url) }
                            } label: {
                                let type = url.pathExtension.uppercased()
                                let date = try? url.resourceValues(forKeys: [.creationDateKey]).creationDate
                                Label([type, date.map(app.timestamp)].compactMap(\.self).joined(separator: " · "), systemImage: audio ? "waveform" : "doc")
                            }
                            .swipeActions {
                                Button(app.text("Remove"), systemImage: "trash", role: .destructive) {
                                    inbox.remove(url)
                                }
                            }
                        }
                        if inbox.failed { Text(app.text("Cannot import the file. Check the format, size and inbox.", table: "NoticeImport")) }
                        if inbox.items.isEmpty { Text(app.text("No received files", table: "Sharing")) }
                        Text(app.text("The temporary copy is outside the locked plan. Open it in Luchina within 24 hours.", table: "NoticeImport"))
                    }
                    .navigationTitle(app.text("Received files", table: "Sharing"))
                    .onAppear(perform: inbox.refresh)
                } label: {
                    Label(app.text("Received files", table: "Sharing") + " · \(inbox.items.count)", systemImage: "tray.and.arrow.down")
                }.accessibilityIdentifier("notice.inbox")
            }
        }
    }
}

private struct IncomingDocument: View {
    @Environment(\.appLocale) private var app
    let url: URL
    @State private var pdf: DocumentPDF?
    @State private var failed = false

    var body: some View {
        Group {
            if let pdf { NoticeDocumentView(pdf: pdf) }
            else if failed { Text(app.text("Cannot read this document.", table: "Documents")) }
            else { ProgressView() }
        }.task {
            guard pdf == nil else { return }
            do {
                let value = try await DocumentPDF.incoming(url)
                try Task.checkCancellation()
                pdf = value
                try FileManager.default.removeItem(at: url)
            } catch { failed = true }
        }
    }
}

@MainActor @Observable
final class NoticeInput {
    struct Draft: Identifiable {
        let id = UUID()
        let pdf: DocumentPDF
    }

    var importing = false
    var scanning = false
    var photos: [PhotosPickerItem] = []
    var loading: Task<Void, Never>?
    var draft: Draft?
    var error: String?
}

struct NoticeSources: View {
    @Environment(\.appLocale) private var app
    @Bindable var input: NoticeInput

    var body: some View {
        Section {
            Button(app.text("Import file", table: "NoticeImport") + " · PDF, JPG, PNG, HEIC", systemImage: "doc.badge.plus") {
                input.importing = true
            }.accessibilityIdentifier("notice.file")
            if VNDocumentCameraViewController.isSupported {
                Button(app.text("Scan with the camera", table: "Documents"), systemImage: "doc.viewfinder") { input.scanning = true }
            }
            let choose = app.text("Choose photos", table: "Documents")
            PhotosPicker(selection: $input.photos, maxSelectionCount: NoticeReading.limit, selectionBehavior: .ordered, matching: .images) {
                Label(choose + " · 1–20", systemImage: "photo.stack")
            }.accessibilityIdentifier("notice.pages")
            NavigationLink { AnnouncementsView() } label: {
                Label(app.text("Import audio", table: "Speech"), systemImage: "waveform")
            }
            ProtectedDocumentsLink()
        } header: { Text(app.text("Documents", table: "Documents")) }
          footer: { Text(app.text("Up to 20 pages", table: "NoticeImport") + " · PDF ≤ 20 MB") }
        .disabled(input.loading != nil)
        if input.loading != nil { ProgressView() }
        if let error = input.error { Label(error, systemImage: "exclamationmark.triangle") }
    }
}

struct NoticeImportPresentation: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Bindable var input: NoticeInput
    let script: String

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $input.importing, allowedContentTypes: [.pdf, .image]) { result in
                load { try await DocumentPDF.incoming(result.get()) }
            }
            .onChange(of: input.photos) { _, items in
                guard !items.isEmpty else { return }
                input.photos = []
                load {
                    try await .images(items.count) { index in
                        guard let data = try await items[index].loadTransferable(type: Data.self) else { throw DocumentPDF.Problem.unreadable }
                        return data
                    }
                }
            }
            .fullScreenCover(isPresented: $input.scanning) {
                DocumentCamera(maximum: NoticeReading.limit) { images in
                    input.scanning = false
                    guard let images else { return }
                    guard !images.isEmpty, images.count <= NoticeReading.limit else {
                        input.error = app.text("Up to 20 pages", table: "NoticeImport")
                        return
                    }
                    load { try await .images(images) }
                }.ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
            }
            .sheet(item: $input.draft) { item in
                NavigationStack {
                    NoticeDocumentView(pdf: item.pdf, script: script)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button(app.text("Close"), systemImage: "xmark") { input.draft = nil } }
                        }
                }
                .overlay { if phase != .active { PrivacyCover() } }
            }
            .onDisappear { input.loading?.cancel(); input.loading = nil }
    }

    private func load(_ action: @escaping @MainActor () async throws -> DocumentPDF) {
        input.error = nil
        input.loading = Task {
            defer { if !Task.isCancelled { input.loading = nil } }
            do {
                let pdf = try await action()
                if !Task.isCancelled { input.draft = NoticeInput.Draft(pdf: pdf) }
            } catch DocumentPDF.Problem.protected {
                input.error = app.text("This PDF has a password. Save a copy without a password first.", table: "Documents")
            } catch DocumentPDF.Problem.tooLarge {
                input.error = app.text("This document is larger than 20 MB.", table: "Documents")
            } catch { input.error = app.text("Cannot read this document.", table: "Documents") }
        }
    }
}
