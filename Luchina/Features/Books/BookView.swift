import SwiftUI

/// Reads one book. The app saves neither the pages nor the search text.
struct BookView: View {
    private enum Phase {
        case opening, damaged
        case open(BookReader, BookBrowser)
    }

    @Environment(\.appLocale) private var app
    let package: InstalledPackage
    /// The page to show first. Without it, the book opens at its first page.
    var page: String?
    /// The text on this page to show first.
    var passage: String?
    @State private var phase = Phase.opening
    @State private var opened: URL?
    @State private var query = ""
    @State private var hits: BookHits?
    @State private var isSlow = false
    @State private var isSearching = false
    @State private var showInfo = false
    @ScaledMetric(relativeTo: .body) private var textSize = 100.0

    var body: some View {
        Group {
            switch phase {
            case .opening:
                ProgressView()
            case .damaged:
                ContentUnavailableView(app.text("The book cannot be opened", table: "Books"), systemImage: "exclamationmark.triangle",
                                       description: Text(app.text("The file is damaged or has an unknown format. Remove the book in Offline packages and download it again.", table: "Books")))
                    .accessibilityIdentifier("book.damaged")
            case let .open(reader, browser):
                content(reader, browser).id(ObjectIdentifier(browser))
            }
        }
        .navigationTitle(package.manifest.title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        // An update deletes the files of the earlier edition, also while the book is open.
        .task(id: package.folder) {
            let folder = package.folder
            guard opened != folder else { return }
            defer { opened = folder }
            guard let url = package.book, let reader = await BookReader.open(url) else { phase = .damaged; return }
            var (page, passage) = (page, passage)
            if case let .open(_, earlier) = phase, let path = earlier.page { (page, passage) = (await reader.resolve(path), nil) }
            let browser = BookBrowser(isManual: BookSet.isManual(package.id), resolve: reader.resolve, load: reader.page)
            browser.setTextSize(Int(textSize))
            browser.open(page ?? reader.home, passage: passage)
            phase = .open(reader, browser)
        }
    }

    private func content(_ reader: BookReader, _ browser: BookBrowser) -> some View {
        @Bindable var browser = browser
        return BookPageView(browser: browser)
            .accessibilityHidden(isSearching && !words.isEmpty)
            .overlay { if isSearching, !words.isEmpty { results(reader, browser) } }
            .safeAreaInset(edge: .top, spacing: 0) {
                Label(app.text("Not reviewed by Luchina. Never use it to calculate a dose.", table: "Books"), systemImage: "info.circle")
                    .font(.footnote)
                    // The page needs the space more than this line.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal).padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.bar)
                    .accessibilityIdentifier("book.notice")
            }
            .searchable(text: $query, isPresented: $isSearching, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(app.text("Search this book", table: "Books")))
            .autocorrectionDisabled()
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Button(app.text("Previous page", table: "Books"), systemImage: "chevron.backward") { browser.view.goBack() }
                        .disabled(!browser.canGoBack).accessibilityIdentifier("book.back")
                    Button(app.text("Next page", table: "Books"), systemImage: "chevron.forward") { browser.view.goForward() }
                        .disabled(!browser.canGoForward).accessibilityIdentifier("book.forward")
                    Spacer()
                    Button(app.text("First page", table: "Books"), systemImage: "house") { browser.open(reader.home) }.accessibilityIdentifier("book.home")
                    Button(app.text("About this book", table: "Books"), systemImage: "info.circle") { showInfo = true }.accessibilityIdentifier("book.info")
                }
            }
            // The bar of the reader is at the same place.
            .toolbarVisibility(.hidden, for: .tabBar)
            .onChange(of: textSize) { browser.setTextSize(Int(textSize)) }
            .task(id: words) { await search(reader) }
            .alert(app.text("This address is outside the book", table: "Books"), isPresented: Binding(get: { browser.external != nil }, set: { if !$0 { browser.external = nil } }), presenting: browser.external) { url in
                Button(app.text("Copy address", table: "Books")) { UIPasteboard.general.string = url.absoluteString }
                Button(app.text("Close"), role: .cancel) {}
            } message: { url in
                Text(verbatim: (url.absoluteString.count > 300 ? url.absoluteString.prefix(300) + "…" : url.absoluteString[...]) + "\n\n" + app.text("Luchina does not open addresses from books.", table: "Books"))
            }
            .alert(app.text("This page is not available", table: "Books"), isPresented: $browser.pageFailed) {
                Button(app.text("Close"), role: .cancel) {}
            } message: {
                Text(app.text("The page is damaged or is not in this book.", table: "Books"))
            }
            .sheet(isPresented: $showInfo) {
                NavigationStack {
                    Form {
                        BookFacts(book: package.manifest)
                        if !package.bookTexts.isEmpty {
                            Section(app.text("License", table: "Packages")) {
                                ForEach(package.bookTexts, id: \.path) { file in
                                    NavigationLink { BookTextView(name: file.path, url: package.url(file.path)) } label: { Text(verbatim: file.path) }
                                        .accessibilityIdentifier("book.text.\(file.path)")
                                }
                            }
                        }
                    }
                        .navigationTitle(app.text("About this book", table: "Books"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button(app.text("Close"), systemImage: "xmark") { showInfo = false } }
                        }
                }
            }
    }

    private var words: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func results(_ reader: BookReader, _ browser: BookBrowser) -> some View {
        List {
            if let hits {
                if let words = hits.fewer { Text(app.text("No title has all the words. These titles match: \(words)", table: "Books")).accessibilityIdentifier("book.fewer") }
                if !hits.titles.isEmpty { Section(app.text("Titles", table: "Books")) { rows(hits.titles, browser) } }
                if !hits.text.isEmpty { Section(app.text("In the text", table: "Books")) { rows(hits.text, browser) } }
                if hits.failed { damagedSearch } else if hits == BookHits() { ContentUnavailableView(app.text("No results"), systemImage: "magnifyingglass").accessibilityIdentifier("book.nothing") }
                if !reader.searchesText { Text(app.text("This book supports only a search in titles.", table: "Books")).foregroundStyle(.secondary) }
            } else if isSlow {
                damagedSearch
            } else {
                ProgressView()
            }
        }
    }

    private var damagedSearch: some View {
        Text(app.text("The search does not work correctly. The search data of this book can be damaged. You can still read the pages.", table: "Books")).accessibilityIdentifier("book.search.failed")
    }

    private func rows(_ hits: [BookHit], _ browser: BookBrowser) -> some View {
        ForEach(hits) { hit in
            Button(hit.title) {
                isSearching = false
                browser.open(hit.path)
            }
            .foregroundStyle(.primary)
            .frame(minHeight: 44)
            .accessibilityIdentifier("book.hit")
        }
    }

    private func search(_ reader: BookReader) async {
        let words = words
        (hits, isSlow) = (nil, false)
        guard !words.isEmpty, (try? await Task.sleep(for: .milliseconds(250))) != nil else { return }
        // Not a child task: a damaged index can keep the library busy forever, and nothing can stop it.
        Task {
            if let found = await reader.search(words), words == self.words { hits = found }
        }
        if (try? await Task.sleep(for: .seconds(10))) != nil, hits == nil { isSlow = true }
    }
}

/// The origin of a book. Shown before the download and in the reader.
struct BookFacts: View {
    @Environment(\.appLocale) private var app
    let book: PackageManifest

    var body: some View {
        LabeledContent(app.text("Size", table: "Packages"), value: app.bytes(book.size))
        LabeledContent(app.text("Published", table: "Packages"), value: book.published)
        LabeledContent(app.text("Language"), value: (book.languages ?? []).map(app.bookLanguage).joined(separator: ", "))
        LabeledContent(app.text("License", table: "Packages"), value: book.license)
        // Plain text: the app opens no address of a book.
        LabeledContent(app.text("Source", table: "Packages")) { Text(verbatim: book.attribution + "\n" + book.source.absoluteString).textSelection(.enabled) }
    }
}

/// A text that the license requires beside the book. It stays in its original language.
private struct BookTextView: View {
    @Environment(\.appLocale) private var app
    let name: String
    let url: URL?
    @State private var text: String?
    @State private var failed = false

    var body: some View {
        ScrollView {
            if let text {
                Text(verbatim: text).font(.footnote).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding()
                    .accessibilityIdentifier("book.text")
            } else if failed {
                ContentUnavailableView(app.text("This page is not available", table: "Books"), systemImage: "exclamationmark.triangle")
            } else {
                ProgressView().padding()
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let url = url
            text = await Task.detached { url.flatMap { try? Data(contentsOf: $0) }.map { String(decoding: $0, as: UTF8.self) } }.value
            failed = text == nil
        }
    }
}

extension AppLocale {
    func bookLanguage(_ code: String) -> String { currentLocale.localizedString(forLanguageCode: code) ?? code }
}
