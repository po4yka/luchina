import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

struct NoticeInboxLink: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var items = [URL]()
    @State private var failed = false

    var body: some View {
        Section {
            if !items.isEmpty || failed {
                NavigationLink {
                    List {
                        ForEach(items, id: \.self) { url in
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
                                    do { try FileManager.default.removeItem(at: url); refresh() } catch { failed = true }
                                }
                            }
                        }
                        if failed { Text(app.text("Cannot import the file. Check the format, size and inbox.", table: "NoticeImport")) }
                        if items.isEmpty { Text(app.text("No received files", table: "Sharing")) }
                        Text(app.text("The temporary copy is outside the locked plan. Open it in Luchina within 24 hours.", table: "NoticeImport"))
                    }
                    .navigationTitle(app.text("Received files", table: "Sharing"))
                    .onAppear(perform: refresh)
                } label: {
                    Label(app.text("Received files", table: "Sharing") + " · \(items.count)", systemImage: "tray.and.arrow.down")
                }.accessibilityIdentifier("notice.inbox")
            }
        }
        .onChange(of: phase, initial: true) { _, next in if next == .active { refresh() } }
        .onAppear(perform: refresh)
        .onChange(of: app.language, initial: true) { _, language in
            if let url = NoticeInbox.shared?.languageFile {
                try? Data(language.rawValue.utf8).write(to: url, options: [.atomic, .completeFileProtection])
            }
        }
    }

    private func refresh() {
        do { items = try NoticeInbox.shared?.pending() ?? []; failed = false }
        catch { failed = true }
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

struct NoticeSources: View {
    private struct Draft: Identifiable {
        let id = UUID()
        let pdf: DocumentPDF
    }
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session: Session?
    let script: String
    @State private var importing = false
    @State private var scanning = false
    @State private var photos: [PhotosPickerItem] = []
    @State private var loading: Task<Void, Never>?
    @State private var draft: Draft?
    @State private var error: String?

    var body: some View {
        Section {
            Button(app.text("Import file", table: "NoticeImport") + " · PDF, JPG, PNG, HEIC", systemImage: "doc.badge.plus") {
                importing = true
            }.accessibilityIdentifier("notice.file")
            if VNDocumentCameraViewController.isSupported {
                Button(app.text("Scan with the camera", table: "Documents"), systemImage: "doc.viewfinder") { scanning = true }
            }
            let choose = app.text("Choose photos", table: "Documents")
            PhotosPicker(selection: $photos, maxSelectionCount: NoticeReading.limit, selectionBehavior: .ordered, matching: .images) {
                Label(choose, systemImage: "photo.stack")
            }.accessibilityIdentifier("notice.pages")
            NavigationLink { AnnouncementsView() } label: {
                Label(app.text("Import audio", table: "Speech"), systemImage: "waveform")
            }
            if let session {
                if session.household == nil { UnlockTravel(title: app.text("Documents", table: "Documents")) }
                else { NavigationLink(app.text("Documents", table: "Documents")) { DocumentsView() } }
            }
        } header: { Text(app.text("Documents", table: "Documents")) }
          footer: { Text(app.text("Up to 20 pages", table: "NoticeImport") + " · PDF ≤ 20 MB") }
        .disabled(loading != nil)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf, .image]) { result in
            load { try await DocumentPDF.incoming(result.get()) }
        }
        .onChange(of: photos) { _, items in
            guard !items.isEmpty else { return }
            photos = []
            load {
                try await .images(items.count) { index in
                    guard let data = try await items[index].loadTransferable(type: Data.self) else { throw DocumentPDF.Problem.unreadable }
                    return data
                }
            }
        }
        .fullScreenCover(isPresented: $scanning) {
            DocumentCamera(maximum: NoticeReading.limit) { images in
                scanning = false
                guard let images else { return }
                guard !images.isEmpty, images.count <= NoticeReading.limit else {
                    error = app.text("Up to 20 pages", table: "NoticeImport")
                    return
                }
                load { try await .images(images) }
            }.ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
        }
        .sheet(item: $draft) { item in
            NavigationStack {
                NoticeDocumentView(pdf: item.pdf, script: script)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button(app.text("Close"), systemImage: "xmark") { draft = nil } }
                    }
            }
            .overlay { if phase != .active { PrivacyCover() } }
        }
        .onDisappear { loading?.cancel(); loading = nil }
        if loading != nil { ProgressView() }
        if let error { Label(error, systemImage: "exclamationmark.triangle") }
    }

    private func load(_ action: @escaping @MainActor () async throws -> DocumentPDF) {
        error = nil
        loading = Task {
            defer { if !Task.isCancelled { loading = nil } }
            do {
                let pdf = try await action()
                if !Task.isCancelled { draft = Draft(pdf: pdf) }
            } catch DocumentPDF.Problem.protected {
                error = app.text("This PDF has a password. Save a copy without a password first.", table: "Documents")
            } catch DocumentPDF.Problem.tooLarge {
                error = app.text("This document is larger than 20 MB.", table: "Documents")
            } catch { self.error = app.text("Cannot read this document.", table: "Documents") }
        }
    }
}
