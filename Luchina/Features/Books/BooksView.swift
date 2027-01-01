import SwiftUI

extension Tool {
    static let books = Tool(
        id: "books",
        symbol: "books.vertical",
        title: { $0.text("Books", table: "Books") },
        detail: { $0.text("Reference books to read and search without internet", table: "Books") },
        screen: { AnyView(BooksView()) }
    )
}

private extension PackageManifest {
    var isBook: Bool { type == .book }
    var isManual: Bool { isBook && BookSet.isManual(id) }
}

/// The offline library. It has no private data and works with a locked plan. It is not a part of Urgent.
struct BooksView: View {
    @Environment(\.appLocale) private var app
    var store = PackageStore.shared
    @State private var removal: PackageManifest?

    var body: some View {
        let installed = store.installed.values.filter(\.manifest.isBook)
            .sorted { $0.manifest.title(app).localizedStandardCompare($1.manifest.title(app)) == .orderedAscending }
        List {
            Section { ReferenceNotice() }
            section(app.text("On this iPhone", table: "Books"), installed.filter { !$0.manifest.isManual }, symbol: "book.closed")
            section(app.text("Software manuals", table: "Books"), installed.filter(\.manifest.isManual), symbol: "terminal")
            Section {
                if store.trust.canDownload {
                    NavigationLink(app.text("Choose books", table: "Books")) { BookSetView(store: store) }.accessibilityIdentifier("books.choose")
                } else {
                    DetailLabel(title: app.text("Downloads are not open yet", table: "Packages"),
                                detail: app.text("This version of the app has no trusted signing key and refuses every package. The built-in guides and tools work without packages.", table: "Packages"),
                                symbol: "lock.slash", color: .orange)
                        .accessibilityIdentifier("books.closed")
                }
                NavigationLink { PackagesView(store: store) } label: {
                    LabeledContent(app.text("Downloads and removal", table: "Books"), value: store.transfers.values.count(where: \.manifest.isBook), format: .number.locale(app.locale))
                }.accessibilityIdentifier("books.packages")
                NavigationLink(app.text("Share nearby", table: "Sharing")) { SharingView() }.accessibilityIdentifier("books.sharing")
            }
        }
        .confirmationDialog(removal.map { app.text("Remove \($0.title(app))?", table: "Packages") } ?? "", isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
                            titleVisibility: .visible, presenting: removal) { book in
            Button(app.text("Remove"), role: .destructive) { store.remove(book.id) }.accessibilityIdentifier("books.remove.confirm")
        } message: { _ in
            Text(app.text("The files are deleted. You need a connection to download them again.", table: "Packages"))
        }
        .navigationTitle(app.text("Books", table: "Books"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    @ViewBuilder private func section(_ title: String, _ books: [InstalledPackage], symbol: String) -> some View {
        if !books.isEmpty {
            Section(title) {
                ForEach(books) { package in
                    NavigationLink { BookView(package: package) } label: {
                        DetailLabel(title: package.manifest.title(app),
                                    detail: (package.manifest.languages ?? []).map(app.bookLanguage).joined(separator: ", ") + " · " + package.manifest.published,
                                    symbol: symbol)
                    }
                    .accessibilityIdentifier("book.\(package.id)")
                    // Not the destructive role: the list would hide the row before the user confirms.
                    .swipeActions { Button(app.text("Remove"), systemImage: "trash") { removal = package.manifest }.tint(.red) }
                }
            }
        }
    }
}

private struct ReferenceNotice: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        DetailLabel(title: app.text("Reference material", table: "Books"),
                    detail: app.text("Luchina has not reviewed these books. They can contain errors. Never use them to calculate a dose. In an emergency, tap Urgent.", table: "Books"),
                    symbol: "info.circle", color: .orange)
            .accessibilityIdentifier("books.notice")
    }
}

/// Suggests books for a language and a storage limit. The user changes the set before the download.
struct BookSetView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let store: PackageStore
    @State private var language: String?
    @State private var limit: Int64 = 5
    @State private var manuals = false
    /// The change of the user applies only to the language that was visible.
    @State private var changed: (language: String, books: Set<String>)?

    private static let limits: [Int64] = [1, 2, 5, 10, 20, 50, 100]

    var body: some View {
        // An update of an installed book is in Offline packages.
        let owned = store.installed.values.map(\.manifest).filter(\.isBook) + store.transfers.values.map(\.manifest).filter { $0.isBook && store.installed[$0.id] == nil }
        let books = store.available.filter { $0.isBook && store.installed[$0.id] == nil && store.transfers[$0.id] == nil }
        let languages = Set(books.flatMap { $0.languages ?? [] }).sorted { app.bookLanguage($0).localizedStandardCompare(app.bookLanguage($1)) == .orderedAscending }
        let current = [language, app.language.rawValue, "en"].compactMap(\.self).first(where: languages.contains) ?? languages.first
        let all = books.filter { current != nil && $0.languages?.contains(current ?? "") == true }
        let offers = all.filter { manuals || !$0.isManual }.sorted { ($0.title(app), $0.size) < ($1.title(app), $1.size) }
        let selected = changed.flatMap { $0.language == current ? $0.books : nil } ?? BookSet.suggestion(offers, owned: owned, manuals: manuals, limit: limit * 1_000_000_000)
        let chosen = offers.filter { selected.contains($0.id) }
        let total = chosen.reduce(0) { $0 + $1.size }
        let used = owned.reduce(0) { $0 + $1.size }
        // Active downloads need their space too.
        let pending = store.transfers.values.filter { $0.state == .downloading }.reduce(0) { $0 + max(0, $1.manifest.size - $1.total) }
        let fits = total + pending + PackageStore.reserve <= store.freeSpace
        List {
            Section { ReferenceNotice() }
            Section {
                Button(app.text("Check for packages", table: "Packages")) { Task { await store.checkForPackages() } }
                    .disabled(store.check == .running)
                    .accessibilityIdentifier("books.check")
                switch store.check {
                case .running: ProgressView(app.text("Checking…"))
                case let .failed(error): DetailLabel(title: app.text("The list is not available", table: "Packages"), detail: PackagesView.message(error, app), symbol: "wifi.exclamationmark", color: .orange)
                case .done where books.isEmpty: Text(app.text("The list has no new books.", table: "Books")).foregroundStyle(.secondary)
                case .none, .done: EmptyView()
                }
                if store.refused > 0 { Text(app.text("Refused because the signature or the content is not correct — \(store.refused)", table: "Packages")).foregroundStyle(.secondary) }
                if store.needNewerApp > 0 { Text(app.text("Need a newer version of the app — \(store.needNewerApp)", table: "Packages")).foregroundStyle(.secondary) }
            }
            if let current {
                Section {
                    Picker(app.text("Language of the books", table: "Books"), selection: Binding(get: { current }, set: { language = $0; changed = nil })) {
                        ForEach(languages, id: \.self) { Text(app.bookLanguage($0)).tag($0) }
                    }.accessibilityIdentifier("books.language")
                    Picker(app.text("Storage for books", table: "Books"), selection: Binding(get: { limit }, set: { limit = $0; changed = nil })) {
                        ForEach(Self.limits, id: \.self) { Text(app.bytes($0 * 1_000_000_000)).tag($0) }
                    }.accessibilityIdentifier("books.limit")
                    if used > 0 { LabeledContent(app.text("On this iPhone", table: "Books"), value: app.bytes(used)) }
                } footer: {
                    Text(app.text("Luchina suggests a set for this storage. It takes medicine and travel first and general knowledge last. You can change the set.", table: "Books"))
                }
                if books.contains(where: \.isManual) {
                    Section {
                        Toggle(app.text("Software manuals", table: "Books"), isOn: Binding(get: { manuals }, set: {
                            manuals = $0
                            // The books that the user selected stay.
                            if $0, let own = changed, own.language == current {
                                changed = (current, BookSet.addManuals(to: own.books, from: all, owned: owned, limit: limit * 1_000_000_000))
                            }
                        })).accessibilityIdentifier("books.manuals")
                    } footer: {
                        if manuals, !offers.contains(where: \.isManual) {
                            Text(app.text("There are no manuals in this language. Most manuals are in English. To see them, change the language of the books.", table: "Books")).accessibilityIdentifier("books.manuals.none")
                        } else {
                            Text(app.text("For programming and computer administration. The set includes them only if you turn this on.", table: "Books"))
                        }
                    }
                }
                ForEach(offers) { book in
                    Section {
                        Toggle(isOn: Binding(get: { selected.contains(book.id) }, set: { changed = (current, $0 ? selected.union([book.id]) : selected.subtracting([book.id])) })) {
                            Text(book.title(app)).font(.headline)
                        }.accessibilityIdentifier("offer.\(book.id)")
                        BookFacts(book: book)
                    }
                }
                Section {
                    LabeledContent(app.text("Total size", table: "Books"), value: app.bytes(total)).accessibilityIdentifier("books.total")
                    LabeledContent(app.text("Free space", table: "Packages"), value: app.bytes(store.freeSpace))
                    if !fits {
                        Label(app.text("There is not enough free space.", table: "Packages"), systemImage: "exclamationmark.triangle").accessibilityIdentifier("books.space")
                    }
                    Button(store.cellular ? app.text("Download with Wi-Fi or mobile data", table: "Packages") : app.text("Download with Wi-Fi", table: "Packages"), systemImage: "arrow.down.circle") {
                        chosen.forEach { store.start($0.id) }
                        dismiss()
                    }
                    .disabled(chosen.isEmpty || !fits)
                    .accessibilityIdentifier("books.download")
                }
            }
        }
        .navigationTitle(app.text("Choose books", table: "Books"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
