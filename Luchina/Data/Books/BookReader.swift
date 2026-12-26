import Foundation
import Synchronization

struct BookPage: Equatable, Sendable {
    let path: String
    let type: String
    let data: Data
}

struct BookHit: Identifiable, Equatable, Sendable {
    let path: String
    let title: String
    var id: String { path }
}

struct BookHits: Equatable, Sendable {
    var titles: [BookHit] = []
    var text: [BookHit] = []
    /// The words that the titles match, if no title has all words of the search.
    var fewer: String?
    /// The search data is damaged. The hits can be incomplete.
    var failed = false
}

/// The interface to a book. No other file knows the library. `docs/BOOKS.md` describes the limits.
struct BookReader: Sendable {
    static let queryLimit = 200

    let home: String
    let searchesText: Bool
    private let pages: BookFile
    /// The library cannot search and read at the same time. A damaged search index can also stop a search forever, so pages must not wait for it.
    private let index: BookFile

    /// `nil` if the file is damaged or has an unknown format.
    static func open(_ url: URL) async -> BookReader? {
        let pages = BookFile(url, forSearch: false)
        guard let home = await pages.home else { return nil }
        return BookReader(home: home, searchesText: await pages.searchesText, pages: pages, index: .search(url))
    }

    /// Follows redirects and returns the path of the page that has the content.
    func resolve(_ path: String) async -> String? { await pages.resolve(path) }

    func page(_ path: String) async -> BookPage? { await pages.page(path) }

    /// `nil` if a newer search replaced this one.
    func search(_ query: String) async -> BookHits? {
        // The library reads some symbols as commands.
        let plain = String(query.prefix(Self.queryLimit).map { $0.isLetter || $0.isNumber || "-'’".contains($0) ? $0 : " " })
        let words = plain.split(separator: " ").joined(separator: " ")
        return words.isEmpty ? BookHits() : await index.search(words, index.nextSearch())
    }
}

/// Runs the library on its own queue. Its functions block, so they must not use the threads of Swift concurrency.
private actor BookFile {
    private struct Weak { weak var file: BookFile? }

    /// A search that never ends keeps its file, so a book that opens again uses the same blocked queue and not one more thread.
    private static let searches = Mutex<[URL: Weak]>([:])

    private let queue = DispatchSerialQueue(label: "BookFile", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let url: URL
    private let forSearch: Bool
    private lazy var archive = ZimArchive(path: url.path(percentEncoded: false), forSearch: forSearch)
    private nonisolated let last = Mutex(0)

    init(_ url: URL, forSearch: Bool) {
        self.url = url
        self.forSearch = forSearch
    }

    static func search(_ url: URL) -> BookFile {
        searches.withLock { known in
            if let file = known[url]?.file { return file }
            let file = BookFile(url, forSearch: true)
            known = known.filter { $0.value.file != nil }
            known[url] = Weak(file: file)
            return file
        }
    }

    var home: String? { archive?.mainPage()?.path }
    var searchesText: Bool { archive?.searchesText ?? false }

    func resolve(_ path: String) -> String? { archive?.page(atPath: path, withData: false)?.path }

    func page(_ path: String) -> BookPage? {
        guard let page = archive?.page(atPath: path, withData: true), let data = page.data else { return nil }
        return BookPage(path: page.path, type: page.type, data: data)
    }

    nonisolated func nextSearch() -> Int { last.withLock { $0 += 1; return $0 } }

    func search(_ words: String, _ number: Int) -> BookHits? {
        guard number == last.withLock({ $0 }) else { return nil }
        guard let archive else { return BookHits(failed: true) }
        func unique(_ pages: [ZimPage], without known: [BookHit] = []) -> [BookHit] {
            var paths = Set(known.map(\.path))
            return pages.filter { paths.insert($0.path).inserted }.map { BookHit(path: $0.path, title: $0.title) }
        }
        var failed = ObjCBool(false)
        var titles = unique(archive.titles(matching: words, limit: 15, failed: &failed))
        // A title must have all words. Without a text index, `git rebase --onto` would not find the page `git-rebase`.
        var rest = words.split(separator: " ")
        var fewer: String?
        while titles.isEmpty, !archive.searchesText, !failed.boolValue, rest.count > 1 {
            // A long search does not delay the next one.
            guard number == last.withLock({ $0 }) else { return nil }
            rest.removeLast()
            let words = rest.joined(separator: " ")
            titles = unique(archive.titles(matching: words, limit: 15, failed: &failed))
            if !titles.isEmpty { fewer = words }
        }
        let text = unique(archive.text(matching: words, limit: 30, failed: &failed), without: titles)
        return BookHits(titles: titles, text: text, fewer: fewer, failed: failed.boolValue)
    }
}
