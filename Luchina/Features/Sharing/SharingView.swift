import SwiftUI
import UniformTypeIdentifiers

extension Tool {
    static let sharing = Tool(
        id: "sharing",
        symbol: "dot.radiowaves.left.and.right",
        title: { $0.text("Share nearby", table: "Sharing") },
        detail: { BookSharing.shared.isOn ? $0.text("Sharing is on", table: "Sharing") : $0.text("Give books and bulletins to other iPhones without internet", table: "Sharing") },
        screen: { AnyView(SharingView()) }
    )
}

/// Public data only. It works with a locked plan and never reads it.
struct SharingView: View {
    @Environment(\.appLocale) private var app
    @State private var sharing = BookSharing.shared
    private var packages: PackageStore { .shared }
    private var news: BulletinStore { .shared }

    var body: some View {
        List {
            if let reason = sharing.interruption { Section { SharingStopped(reason: reason) } }
            if sharing.isOn { active } else { inactive }
            UnfinishedBooks(store: packages)
            Section {
                NavigationLink(app.text("Get from an iPhone nearby", table: "Sharing")) { ReceiveBooksView() }.accessibilityIdentifier("sharing.get")
                NavigationLink(app.text("Files and drives", table: "Sharing")) { BookFilesView() }.accessibilityIdentifier("sharing.files")
                NavigationLink { BulletinsView() } label: {
                    LabeledContent(app.text("Bulletins", table: "Sharing"), value: news.items.count, format: .number.locale(app.locale))
                }.accessibilityIdentifier("sharing.bulletins")
            }
        }
        .navigationTitle(app.text("Share nearby", table: "Sharing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onAppear { news.refresh() }
    }

    private var rules: String {
        app.text("Every iPhone with Luchina on the same Wi-Fi network can see this list and copy these items. Luchina sends no name and nothing from your plan. The network can show the name of this iPhone. Sharing stops when you leave the app or change the network.", table: "Sharing")
    }

    @ViewBuilder private var active: some View {
        Section {
            DetailLabel(title: sharing.state == .on ? app.text("Sharing is on", table: "Sharing") : app.text("Starting…", table: "Exchange"),
                        detail: app.text("For all iPhones on this Wi-Fi network", table: "Sharing"), symbol: "dot.radiowaves.left.and.right", color: .green)
                .accessibilityIdentifier(sharing.state == .on ? "sharing.on" : "sharing.starting")
            LabeledContent(app.text("Name of this offer", table: "Sharing"), value: sharing.name).accessibilityIdentifier("sharing.name")
            LabeledContent(app.text("Connected now", table: "Sharing"), value: sharing.connections, format: .number.locale(app.locale))
            Button(app.text("Stop sharing", table: "Sharing"), systemImage: "stop.circle") { sharing.stop() }.accessibilityIdentifier("sharing.stop")
        } footer: { Text(rules) }
        Section(app.text("Offered now", table: "Sharing")) {
            ForEach(sharing.list.books, id: \.id) { entry in
                if let book = packages.installed[entry.id] { BookRow(book: book.manifest) }
            }
            if !sharing.list.bulletins.isEmpty {
                LabeledContent(app.text("Bulletins", table: "Sharing"), value: sharing.list.bulletins.count, format: .number.locale(app.locale))
            }
        }
    }

    @ViewBuilder private var inactive: some View {
        let books = packages.shareable.sorted { $0.id < $1.id }
        let current = news.items.count { !$0.bulletin.isExpired() }
        Section {
            ForEach(books) { BookRow(book: $0.manifest) }
            if current > 0 { LabeledContent(app.text("Bulletins", table: "Sharing"), value: current, format: .number.locale(app.locale)) }
            if books.isEmpty, current == 0 {
                Text(app.text("Nothing to share. Install a book whose signed description permits copies, or add a bulletin.", table: "Sharing"))
                    .foregroundStyle(.secondary).accessibilityIdentifier("sharing.empty")
            }
            Button(app.text("Start sharing", table: "Sharing"), systemImage: "play.circle") { sharing.start() }
                .disabled(books.isEmpty && current == 0).accessibilityIdentifier("sharing.start")
            if case let .failed(refused) = sharing.state { NetworkProblem(refused: refused) }
        } header: { Text(app.text("You can share", table: "Sharing")) } footer: { Text(rules) }
    }
}

private struct BookRow: View {
    @Environment(\.appLocale) private var app
    let book: PackageManifest

    var body: some View {
        DetailLabel(title: book.title(app), detail: app.bytes(book.size) + " · " + book.license + " · " + book.attribution, symbol: "book.closed")
    }
}

extension BookSharing.Interruption {
    func text(_ app: AppLocale) -> String {
        switch self {
        case .background: app.text("You left the app or the iPhone locked itself. Start sharing again if it is still necessary.", table: "Sharing")
        case .network: app.text("The Wi-Fi network changed. Start sharing again only if you want to share in this network.", table: "Sharing")
        case .content: app.text("An offered item changed or is not on this iPhone now. Check the list and start sharing again.", table: "Sharing")
        }
    }
}

/// An incomplete book uses space, so the user can remove it. Another start with the same iPhone continues it.
private struct UnfinishedBooks: View {
    @Environment(\.appLocale) private var app
    let store: PackageStore

    var body: some View {
        if !store.unfinished.isEmpty {
            Section(app.text("Incomplete books", table: "Sharing")) {
                ForEach(store.unfinished) { item in
                    DetailLabel(title: item.manifest.title(app), detail: app.bytes(item.received) + " / " + app.bytes(item.manifest.size), symbol: "book.closed")
                        .swipeRemoval { store.cancel(item.id) }
                    Button(app.text("Remove"), systemImage: "trash", role: .destructive) { store.cancel(item.id) }.accessibilityIdentifier("sharing.unfinished.remove")
                }
            }
        }
    }
}

struct SharingStopped: View {
    @Environment(\.appLocale) private var app
    let reason: BookSharing.Interruption

    var body: some View {
        DetailLabel(title: app.text("Sharing stopped", table: "Sharing"),
                    detail: reason.text(app),
                    symbol: "stop.circle", color: .orange).accessibilityIdentifier("sharing.stopped")
    }
}

/// The user can be on another screen when the sharing ends, and the first screen after a return is Now.
struct SharingNotice: ViewModifier {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    private var sharing: BookSharing { .shared }

    func body(content: Content) -> some View {
        content
            .onChange(of: PackageStore.shared.installed) { _, new in sharing.check(books: Array(new.values), bulletins: BulletinStore.shared.items) }
            .onChange(of: BulletinStore.shared.items) { _, new in sharing.check(books: PackageStore.shared.shareable, bulletins: new) }
            .alert(app.text("Sharing stopped", table: "Sharing"), isPresented: Binding(get: { sharing.interruption != nil && phase == .active }, set: { _ in })) {
                Button(app.text("OK")) { sharing.interruption = nil }.accessibilityIdentifier("sharing.notice.ok")
            } message: {
                Text(sharing.interruption?.text(app) ?? "")
            }
    }
}

struct NetworkProblem: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    let refused: Bool

    var body: some View {
        Label(refused ? app.text("Luchina has no permission for the local network.", table: "Sharing") : app.text("The local network is not available.", table: "Sharing"),
              systemImage: "wifi.exclamationmark").accessibilityIdentifier("sharing.problem")
        if refused {
            Button(app.text("Open iPhone settings", table: "Exchange"), systemImage: "gear") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        }
    }
}

private struct ReceiveBooksView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var receiver = BookReceiver()

    var body: some View {
        List {
            Section {
                ForEach(receiver.hosts) { host in
                    Button { receiver.open(host) } label: {
                        LabeledContent(host.name) { if receiver.host == host { Image(systemName: "checkmark").accessibilityLabel(app.text("Selected", table: "Sharing")) } }
                    }.accessibilityIdentifier("receive.host.\(host.name)")
                }
                if receiver.hosts.isEmpty {
                    Label(app.text("Searching…", table: "Exchange"), systemImage: "magnifyingglass").foregroundStyle(.secondary)
                }
                if let problem = receiver.problem {
                    switch problem {
                    case .refusedAccess, .noNetwork: NetworkProblem(refused: problem == .refusedAccess)
                    case .notReachable:
                        Label(app.text("The iPhone did not answer. Select it again.", table: "Sharing"), systemImage: "exclamationmark.triangle").accessibilityIdentifier("receive.unreachable")
                    }
                }
            } header: { Text(app.text("Offers on this network", table: "Sharing")) } footer: {
                Text(app.text("Select the name that you see on the screen of the other iPhone. Both iPhones must be on the same Wi-Fi network. Luchina checks the signature of each item.", table: "Sharing"))
            }
            if receiver.host != nil {
                Section {
                    if receiver.loading { ProgressView() }
                    ForEach(receiver.offers) { OfferRow(offer: $0, receiver: receiver) }
                    if !receiver.bulletins.isEmpty {
                        Button(app.text("Save bulletins — \(receiver.bulletins.count)", table: "Sharing"), systemImage: "square.and.arrow.down") { receiver.saveBulletins() }
                            .accessibilityIdentifier("receive.bulletins")
                    }
                    if !receiver.loading, receiver.problem == nil, receiver.offers.isEmpty, receiver.bulletins.isEmpty {
                        Text(app.text("There is nothing new for this iPhone.", table: "Sharing")).foregroundStyle(.secondary).accessibilityIdentifier("receive.none")
                    }
                } footer: {
                    if receiver.refused > 0 { Text(app.text("Refused items — \(receiver.refused). They have no trusted signature, no permission for a copy, or need a newer app.", table: "Sharing")) }
                }
            }
        }
        .navigationTitle(app.text("Get from an iPhone nearby", table: "Sharing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onAppear { receiver.start() }
        .onDisappear { receiver.stop() }
        .onChange(of: phase) { _, next in
            if next == .background { receiver.stop() } else if next == .active { receiver.start() }
        }
    }
}

private struct OfferRow: View {
    @Environment(\.appLocale) private var app
    let offer: BookReceiver.Offer
    let receiver: BookReceiver

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            BookRow(book: offer.manifest)
            switch offer.state {
            case .ready: button(app.text("Get this book", table: "Sharing"))
            case .waiting: Text(app.text("Waiting", table: "Sharing")).foregroundStyle(.secondary)
            case let .receiving(bytes):
                ProgressView(value: Double(min(bytes, offer.manifest.size)), total: Double(offer.manifest.size)) {
                    Text(app.bytes(bytes) + " / " + app.bytes(offer.manifest.size))
                }
            case .installed:
                Label(app.text("On this iPhone", table: "Books"), systemImage: "checkmark.circle.fill").foregroundStyle(.green).accessibilityIdentifier("receive.installed")
            case let .failed(reason):
                Label(reason, systemImage: "exclamationmark.triangle").accessibilityIdentifier("receive.failed")
                button(app.text("Try again", table: "Sharing"))
            }
        }
    }

    private func button(_ title: String) -> some View {
        Button(title, systemImage: "arrow.down.circle") { receiver.get(offer.id, app: app) }.buttonStyle(.borderless).accessibilityIdentifier("receive.get")
    }
}

/// The system dialogs reach the files on this iPhone and on a USB-C drive.
private struct BookFilesView: View {
    @Environment(\.appLocale) private var app
    @State private var importing = false
    @State private var exporting: ExportedCopy?
    @State private var working = false
    @State private var result: String?
    private var packages: PackageStore { .shared }

    var body: some View {
        List {
            Section {
                Button(app.text("Add a book from a folder", table: "Sharing"), systemImage: "folder.badge.plus") { importing = true }
                    .disabled(working || packages.trust.keys.isEmpty).accessibilityIdentifier("drive.import")
                    .fileImporter(isPresented: $importing, allowedContentTypes: [.folder]) { if case let .success(url) = $0 { add(url) } }
                if working { ProgressView(app.text("Copying and checking…", table: "Sharing")) }
                if let result { Text(result).accessibilityIdentifier("drive.result") }
            } footer: {
                Text(packages.trust.keys.isEmpty
                    ? app.text("This version of the app has no trusted signing key and refuses every package. The built-in guides and tools work without packages.", table: "Packages")
                    : app.text("Connect a USB-C drive and select the folder of one book. Luchina checks the signature and each file.", table: "Sharing"))
            }
            Section {
                ForEach(packages.shareable.sorted { $0.id < $1.id }) { book in
                    BookRow(book: book.manifest)
                    Button(app.text("Save a copy to a folder or a drive", table: "Sharing"), systemImage: "externaldrive") { export(book) }
                        .disabled(working).accessibilityIdentifier("drive.export.\(book.id)")
                }
                if packages.shareable.isEmpty {
                    Text(app.text("No installed book permits copies.", table: "Sharing")).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(app.text("Files and drives", table: "Sharing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(item: $exporting) { copy in
            FileExporter(url: copy.url) { exporting = nil }.ignoresSafeArea().onDisappear { try? FileManager.default.removeItem(at: copy.url) }
        }
    }

    private func add(_ url: URL) {
        working = true
        result = nil
        Task {
            do {
                try await BookFolder.add(url, to: packages)
                result = app.text("The book is on this iPhone.", table: "Sharing")
            } catch { result = error.shareText(app) }
            working = false
        }
    }

    private func export(_ book: InstalledPackage) {
        do { exporting = try ExportedCopy(url: BookFolder.copy(of: book)) } catch { result = error.shareText(app) }
    }
}

private struct ExportedCopy: Identifiable {
    let url: URL
    var id: URL { url }
}

/// A book as a folder: `package.json` and the folder `Files`, as on this iPhone.
enum BookFolder {
    /// The file system shares the data of the copy, so it needs almost no space.
    static func copy(of book: InstalledPackage) throws -> URL {
        let target = URL.temporaryDirectory.appending(path: "\(book.id)-\(book.manifest.version)", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.copyItem(at: book.folder, to: target)
        return target
    }

    @MainActor static func add(_ url: URL, to packages: PackageStore) async throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let package = try await description(url)
        try await packages.add(package) { file, target in
            let source = url.appending(path: "Files/" + file.path)
            try check(source, size: file.size)
            try? FileManager.default.removeItem(at: target)
            try FileManager.default.copyItem(at: source, to: target)
        }
    }

    /// A link could lead to a file outside the folder.
    private static func check(_ url: URL, size: Int64) throws {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path), attributes[.type] as? FileAttributeType == .typeRegular,
              (attributes[.size] as? NSNumber)?.int64Value == size else { throw ShareError.damaged }
    }

    @concurrent private static func description(_ url: URL) async throws -> SignedPackage {
        let file = url.appending(path: PublicList.description)
        guard let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize, Int64(size) <= PublicList.descriptionLimit,
              let package = try? JSONDecoder().decode(SignedPackage.self, from: Data(contentsOf: file)) else { throw ShareError.damaged }
        return package
    }
}

/// Saves a copy with the system dialog. The original stays.
struct FileExporter: UIViewControllerRepresentable {
    let url: URL
    let done: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_: UIDocumentPickerViewController, context _: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let done: () -> Void
        init(done: @escaping () -> Void) { self.done = done }
        func documentPicker(_: UIDocumentPickerViewController, didPickDocumentsAt _: [URL]) { done() }
        func documentPickerWasCancelled(_: UIDocumentPickerViewController) { done() }
    }
}
