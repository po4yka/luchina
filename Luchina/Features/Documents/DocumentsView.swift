import PhotosUI
import SwiftUI
import VisionKit

extension FamilyDocument.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .identity: app.text("Identity", table: "Documents")
        case .insurance: app.text("Insurance", table: "Documents")
        case .prescription: app.text("Prescription", table: "Documents")
        case .authorization: app.text("Authorization", table: "Documents")
        case .child: app.text("Child document", table: "Documents")
        case .pet: app.text("Pet document", table: "Documents")
        case .other: app.text("Other", table: "Documents")
        }
    }

    var symbol: String {
        switch self {
        case .identity: "person.text.rectangle"
        case .insurance: "umbrella"
        case .prescription: "pills"
        case .authorization: "signature"
        case .child: "figure.and.child.holdinghands"
        case .pet: "pawprint"
        case .other: "doc"
        }
    }
}

struct DocumentLabel: View {
    @Environment(\.appLocale) private var app
    let document: FamilyDocument
    let plan: Household
    var date = Date.now

    var body: some View {
        DetailLabel(title: document.name, detail: details, symbol: document.kind.symbol,
                    color: document.needsRenewal(at: date) ? .orange : .blue)
    }

    private var details: String {
        var parts = [document.kind.title(app)]
        if let person = document.person { parts.append(plan.name(of: person, app)) }
        if let day = document.renewal?.date() {
            parts.append(app.text("Renew by \(day.formatted(.dateTime.day().month().year().locale(app.locale)))", table: "Documents"))
        }
        return parts.joined(separator: " · ")
    }
}

struct ProtectedDocumentsLink: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session: Session?

    var body: some View {
        if let session {
            if session.household == nil { UnlockTravel(title: app.text("Documents", table: "Documents")) }
            else { NavigationLink(app.text("Documents", table: "Documents")) { DocumentsView() } }
        }
    }
}

struct ProtectNotice: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let pdf: DocumentPDF
    let existing: FamilyDocument?
    let value: NoticeReading
    let translating: Bool
    @State private var editing = false
    @State private var updated = false

    var body: some View {
        Section {
            if session.household == nil {
                UnlockTravel(title: app.text("Documents", table: "Documents"))
            } else if !value.valid(for: pdf.pages) {
                Text(app.text("The plan exceeds the backup limit. Remove a photo or shorten the text."))
            } else {
                Button(app.text("Save") + " · " + app.text("Documents", table: "Documents"), systemImage: "lock.doc") {
                    if let existing {
                        updated = session.update { plan in
                            guard let index = plan.documents?.firstIndex(where: { $0.id == existing.id }) else { throw VaultError.corrupted }
                            plan.documents?[index].reading = value
                        }
                    } else { editing = true }
                }.disabled(translating).accessibilityIdentifier("document.protect")
                .sheet(isPresented: $editing) {
                    if session.household != nil {
                        DocumentEditor(pdf: pdf, name: "", reading: value)
                    }
                }
                if updated { Label(app.text("Documents", table: "Documents"), systemImage: "checkmark.circle") }
                if let error = session.error { Text(app.text(error)) }
            }
        } footer: {
            Text(app.text("Documents are encrypted on this iPhone. They are not in iPhone backups. A backup file from this app includes them.", table: "Documents"))
        }
        .onChange(of: value) { updated = false }
    }
}

struct DocumentsView: View {
    private struct Draft: Identifiable {
        let id = UUID()
        let pdf: DocumentPDF
        let name: String
    }

    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    @State private var query = ""
    @State private var scanning = false
    @State private var choosingPhotos = false
    @State private var photos: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var loading = false
    @State private var draft: Draft?
    @State private var sharing = false
    @State private var problem: String?

    var body: some View {
        if let plan = session.household {
            let items = (plan.documents ?? []).filter {
                query.isEmpty || $0.name.localizedStandardContains(query) || $0.reading?.searchText.localizedStandardContains(query) == true
            }
            List {
                Section {
                    ForEach(items.sorted { ($0.renewal?.date() ?? .distantFuture, $0.name) < ($1.renewal?.date() ?? .distantFuture, $1.name) }) { item in
                        NavigationLink { DocumentView(id: item.id) } label: { DocumentLabel(document: item, plan: plan) }
                            .accessibilityIdentifier("documents.item")
                    }
                    if items.isEmpty { Text(query.isEmpty ? app.text("No documents", table: "Documents") : app.text("No results")).foregroundStyle(.secondary) }
                    if loading { ProgressView() }
                } footer: {
                    Text(app.text("Documents are encrypted on this iPhone. They are not in iPhone backups. A backup file from this app includes them.", table: "Documents"))
                }
                Section {
                    if VNDocumentCameraViewController.isSupported {
                        Button(app.text("Scan with the camera", table: "Documents"), systemImage: "doc.viewfinder") { scanning = true }
                    }
                    Button(app.text("Choose photos", table: "Documents"), systemImage: "photo") { choosingPhotos = true }
                        .accessibilityIdentifier("documents.photos")
                    Button(app.text("Choose a PDF file", table: "Documents"), systemImage: "doc.badge.plus") { importing = true }
                        .accessibilityIdentifier("documents.pdf")
                    #if DEBUG && targetEnvironment(simulator)
                    if Vault.usesTestStore {
                        Button("Synthetic page") { load("Synthetic") { try await .images([Self.synthetic]) } }.accessibilityIdentifier("documents.synthetic")
                    }
                    #endif
                } header: {
                    Text(app.text("Add a document", table: "Documents"))
                } footer: {
                    Text(app.text("The original stays in Photos or Files. Delete it there if you do not want it. One document can have 20 MB, and all together 100 MB.", table: "Documents"))
                }.disabled(loading)
                if !items.isEmpty && query.isEmpty {
                    Section {
                        Button(app.text("Share documents", table: "Documents"), systemImage: "square.and.arrow.up") { sharing = true }
                            .accessibilityIdentifier("documents.share")
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle(app.text("Documents", table: "Documents"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .photosPicker(isPresented: $choosingPhotos, selection: $photos, maxSelectionCount: 20, matching: .images)
            .onChange(of: photos) { _, selected in
                guard !selected.isEmpty else { return }
                photos = []
                load("") {
                    try await .images(selected.count) { index in
                        guard let data = try await selected[index].loadTransferable(type: Data.self) else { throw DocumentPDF.Problem.unreadable }
                        return data
                    }
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf]) { result in
                guard case let .success(url) = result else { return }
                load(String(url.deletingPathExtension().lastPathComponent.prefix(FamilyDocument.nameLimit))) { try await .file(url) }
            }
            .fullScreenCover(isPresented: $scanning) {
                DocumentCamera { images in
                    scanning = false
                    if let images, !images.isEmpty { load("") { try await .images(images) } }
                }.ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
            }
            .sheet(item: $draft) { DocumentEditor(pdf: $0.pdf, name: $0.name) }
            .sheet(isPresented: $sharing) { ShareDocumentsView() }
            .alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button(app.text("OK")) {} }
        }
    }

    private func load(_ name: String, _ read: @escaping () async throws -> DocumentPDF) {
        loading = true
        Task {
            defer { loading = false }
            do {
                let pdf = try await read()
                guard let items = session.household?.documents ?? (session.household == nil ? nil : []) else { return }
                guard items.count < FamilyDocument.countLimit, items.reduce(pdf.data.count, { $0 + $1.size }) <= FamilyDocument.totalLimit else {
                    problem = app.text("There is no space for this document. The app keeps at most 200 documents and 100 MB.", table: "Documents")
                    return
                }
                draft = Draft(pdf: pdf, name: name)
            } catch DocumentPDF.Problem.protected {
                problem = app.text("This PDF has a password. Save a copy without a password first.", table: "Documents")
            } catch DocumentPDF.Problem.tooLarge {
                problem = app.text("This document is larger than 20 MB.", table: "Documents")
            } catch {
                problem = app.text("Cannot read this document.", table: "Documents")
            }
        }
    }

    #if DEBUG && targetEnvironment(simulator)
    private static var synthetic: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 600, height: 800)).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 600, height: 800))
            ("SYNTHETIC" as NSString).draw(at: CGPoint(x: 60, y: 80), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 60)])
        }
    }
    #endif
}

struct DocumentEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var document: FamilyDocument
    @State private var renewal: Date
    private let pdf: DocumentPDF?

    init(pdf: DocumentPDF, name: String, reading: NoticeReading? = nil) {
        self.pdf = pdf
        var document = FamilyDocument(pdf)
        document.name = name
        document.reading = reading
        if reading != nil { document.kind = .other }
        _document = State(initialValue: document)
        _renewal = State(initialValue: .now)
    }

    init(_ document: FamilyDocument) {
        pdf = nil
        _document = State(initialValue: document)
        _renewal = State(initialValue: document.renewal?.date() ?? .now)
    }

    var body: some View {
        Editor(title: app.text("Document", table: "Documents"), draft: document, valid: document.valid, save: save) {
            Section {
                EntryField(title: app.text("Name", table: "Documents"), prompt: document.kind.title(app), text: $document.name, fieldID: "document.name")
                Picker(app.text("Type", table: "Documents"), selection: $document.kind) {
                    ForEach(FamilyDocument.Kind.allCases) { Text($0.title(app)).tag($0) }
                }.accessibilityIdentifier("document.kind")
                if let plan = session.household {
                    Picker(app.text("Belongs to", table: "Documents"), selection: $document.person) {
                        Text(app.text("Not set")).tag(UUID?.none)
                        let known = plan.members.map(\.id) + plan.pets.map(\.id)
                        ForEach(known + [document.person].compactMap(\.self).filter { !known.contains($0) }, id: \.self) { Text(plan.name(of: $0, app)).tag(Optional($0)) }
                    }
                }
            }
            Section {
                Toggle(app.text("Has a renewal date", table: "Documents"), isOn: Binding(
                    get: { document.renewal != nil }, set: { document.renewal = $0 ? ExpirationDay(renewal) : nil }
                )).accessibilityIdentifier("document.dated")
                if document.renewal != nil {
                    DatePicker(app.text("Renewal date", table: "Documents"), selection: $renewal, displayedComponents: .date)
                        .onChange(of: renewal) { _, date in document.renewal = ExpirationDay(date) }
                }
            } footer: {
                Text(app.text("The app shows a reminder in the review list 60 days before this date.", table: "Documents"))
            }
        }
        .interactiveDismissDisabled(pdf != nil)
    }

    private func save() -> Bool {
        let document = document
        do {
            return try session.update(files: pdf.map { try [document.id: document.seal($0.data)] } ?? [:]) { plan in
                var items = plan.documents ?? []
                if let index = items.firstIndex(where: { $0.id == document.id }) { items[index] = document } else { items.append(document) }
                plan.documents = items
                guard plan.documentsValid else { throw VaultError.tooLarge }
            }
        } catch { return false }
    }
}

struct DocumentView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let id: UUID
    @State private var data: Data?
    @State private var failed = false
    @State private var editing = false
    @State private var sharing = false
    @State private var removing = false

    var body: some View {
        if let plan = session.household, let document = plan.documents?.first(where: { $0.id == id }) {
            VStack(spacing: 0) {
                DocumentLabel(document: document, plan: plan).padding()
                if let data {
                    NavigationLink {
                        if let pdf = try? DocumentPDF(data) {
                            NoticeDocumentView(pdf: pdf, existing: document).closes(withDocument: id)
                        }
                    } label: {
                        Label(app.text("Read a notice", table: "Notice"), systemImage: "text.viewfinder").frame(minHeight: 44)
                    }.accessibilityIdentifier("document.read")
                    PDFPage(data: data).accessibilityLabel(app.text("Document", table: "Documents"))
                } else if failed {
                    ContentUnavailableView(app.text("Cannot read this document.", table: "Documents"), systemImage: "exclamationmark.triangle")
                } else {
                    ProgressView().frame(maxHeight: .infinity)
                }
            }
            .navigationTitle(document.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button(app.text("Edit", table: "Documents"), systemImage: "pencil") { editing = true }.accessibilityIdentifier("document.edit")
                    Spacer()
                    Button(app.text("Share documents", table: "Documents"), systemImage: "square.and.arrow.up") { sharing = true }
                        .accessibilityIdentifier("document.share")
                    Spacer()
                    Button(app.text("Delete document", table: "Documents"), systemImage: "trash", role: .destructive) { removing = true }
                        .accessibilityIdentifier("document.delete")
                        .confirmationDialog(app.text("Delete document", table: "Documents"), isPresented: $removing, titleVisibility: .visible) {
                            Button(app.text("Delete document", table: "Documents"), role: .destructive) {
                                if session.update({ $0.documents?.removeAll { $0.id == id } }) { dismiss() }
                            }.accessibilityIdentifier("document.delete.confirm")
                        } message: {
                            Text(app.text("The app cannot restore it. Copies in backup files stay.", table: "Documents"))
                        }
                }
            }
            .toolbarVisibility(.hidden, for: .tabBar)
            .sheet(isPresented: $editing) { DocumentEditor(document) }
            .sheet(isPresented: $sharing) { ShareDocumentsView(selected: [id]) }
            .task { do { data = try document.open(session.file(id)) } catch { failed = true } }
            .onDisappear { data = nil }
        } else {
            PlanGate { _ in EmptyView() }
        }
    }
}

extension EnvironmentValues {
    @Entry var savedDocument: UUID?
}

private struct SavedDocumentGate: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session: Session?
    let id: UUID

    func body(content: Content) -> some View {
        if session?.household?.documents?.contains(where: { $0.id == id }) == true {
            content.environment(\.savedDocument, id).overlay { if session?.hidden == true { PrivacyCover() } }
        } else {
            PrivacyCover().onAppear { dismiss() }
        }
    }
}

extension View {
    @ViewBuilder func closes(withDocument id: UUID?) -> some View {
        if let id { modifier(SavedDocumentGate(id: id)) } else { self }
    }
}

struct ShareDocumentsView: View {
    private struct Files: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    @State var selected: Set<UUID> = []
    @State private var confirming = false
    @State private var files: Files?
    @State private var failed = false

    var body: some View {
        PrivateSheet(title: app.text("Share documents", table: "Documents")) {
            if let plan = session.household {
                let items = plan.documents ?? []
                let chosen = items.filter { selected.contains($0.id) }
                Section {
                    ForEach(items) { item in
                        Toggle(isOn: Binding(
                            get: { selected.contains(item.id) },
                            set: { if $0 { selected.insert(item.id) } else { selected.remove(item.id) } }
                        )) { DocumentLabel(document: item, plan: plan) }.accessibilityIdentifier("share.item")
                    }
                } footer: {
                    Text(app.text("The shared copy is not encrypted. The recipient can keep it and send it to others.", table: "Documents"))
                }
                Section {
                    Button(app.text("Share selected — \(chosen.count)", table: "Documents"), systemImage: "square.and.arrow.up") { confirming = true }
                        .disabled(chosen.isEmpty).accessibilityIdentifier("share.selected")
                        .confirmationDialog(app.text("Share these documents?", table: "Documents"), isPresented: $confirming, titleVisibility: .visible) {
                            Button(app.text("Share", table: "Family")) { share(chosen) }.accessibilityIdentifier("share.confirm")
                        } message: {
                            Text(chosen.map(\.name).joined(separator: "\n"))
                        }
                }
            }
        }
        .sheet(item: $files, onDismiss: { removeSharedFiles() }) { item in
            ShareSheet(urls: item.urls).overlay { if phase != .active { PrivacyCover() } }
        }
        .alert(app.text("Cannot read this document.", table: "Documents"), isPresented: $failed) { Button(app.text("OK")) {} }
    }

    private func share(_ items: [FamilyDocument]) {
        do {
            files = try Files(urls: writeSharedFiles(items) { try session.file($0) })
        } catch {
            removeSharedFiles()
            failed = true
        }
    }
}

func writeSharedFiles(_ items: [FamilyDocument], in folder: URL = FileManager.default.temporaryDirectory, read: (UUID) throws -> Data) throws -> [URL] {
    var names: Set<String> = []
    return try items.map { item in
        let base = String(item.name.trimmed.map { "/\\:".contains($0) || $0.isNewline ? "-" : $0 }.prefix(60)).trimmingCharacters(in: ["."])
        var name = base.isEmpty ? "Document" : base
        while name.utf8.count > 200 { name.removeLast() }
        while !names.insert(name.lowercased()).inserted { name += "-2" }
        let url = folder.appending(path: name + ".pdf", directoryHint: .notDirectory)
        try item.open(read(item.id)).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let urls: [URL]
    func makeUIViewController(context _: Context) -> UIActivityViewController { UIActivityViewController(activityItems: urls, applicationActivities: nil) }
    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}

struct DocumentCamera: UIViewControllerRepresentable {
    var maximum: Int?
    let finish: ([Data]?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(maximum: maximum, finish: finish) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_: VNDocumentCameraViewController, context _: Context) {}

    final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
        let finish: ([Data]?) -> Void
        let maximum: Int?
        init(maximum: Int?, finish: @escaping ([Data]?) -> Void) { self.maximum = maximum; self.finish = finish }

        func documentCameraViewController(_: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            if let maximum, scan.pageCount > maximum { return finish([]) }
            let images = (0 ..< scan.pageCount).compactMap { index in autoreleasepool { scan.imageOfPage(at: index).jpegData(compressionQuality: 0.8) } }
            finish(images.count == scan.pageCount ? images : [])
        }

        func documentCameraViewControllerDidCancel(_: VNDocumentCameraViewController) { finish(nil) }
        func documentCameraViewController(_: VNDocumentCameraViewController, didFailWithError _: any Error) { finish(nil) }
    }
}
