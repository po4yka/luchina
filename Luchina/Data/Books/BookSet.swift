import Foundation

/// Selects books for a storage limit. The ID of a book is `book.<topic>.<language>` with an optional edition, for example `book.wikipedia.ru.top-mini`. The topic of a software manual starts with `manual-`, for example `book.manual-git.en`.
enum BookSet {
    /// The order of the suggestion. Other topics come after these, and general knowledge is last.
    private static let first = ["wikimed", "wikivoyage", "medlineplus", "ifixit"]

    private static func rank(_ topic: String) -> Int { topic == "wikipedia" ? .max : first.firstIndex(of: topic) ?? first.count }

    static func topic(_ id: String) -> String {
        let parts = id.split(separator: ".")
        return parts.count > 1 ? String(parts[1]) : id
    }

    static func isManual(_ id: String) -> Bool { topic(id).hasPrefix("manual-") }

    /// A language model never gets the text of these books.
    static func isMedical(_ id: String) -> Bool { ["wikimed", "medlineplus"].contains(topic(id)) }

    /// First takes the smallest edition of each topic, so that a large book does not displace the others. Then uses the rest for larger editions.
    /// The limit includes the books that the user already has. A topic that the user has in the same language is not suggested again.
    /// Software manuals do not help in an emergency. They are a part of the set only on request.
    static func suggestion(_ books: [PackageManifest], owned: [PackageManifest] = [], manuals: Bool = false, limit: Int64) -> Set<String> {
        let reference = select(books.filter { !isManual($0.id) }, owned: owned, limit: limit)
        return manuals ? addManuals(to: reference, from: books, owned: owned, limit: limit) : reference
    }

    /// Manuals get only the space that the selected books leave, so they never replace a book.
    static func addManuals(to selected: Set<String>, from books: [PackageManifest], owned: [PackageManifest] = [], limit: Int64) -> Set<String> {
        selected.union(select(books.filter { isManual($0.id) }, owned: owned + books.filter { selected.contains($0.id) }, limit: limit))
    }

    private static func select(_ books: [PackageManifest], owned: [PackageManifest], limit: Int64) -> Set<String> {
        let new = books.filter { book in
            !owned.contains { topic($0.id) == topic(book.id) && !Set($0.languages ?? []).isDisjoint(with: book.languages ?? []) }
        }
        let editions = Dictionary(grouping: new) { topic($0.id) }.mapValues { $0.sorted { ($0.size, $0.id) < ($1.size, $1.id) } }
        let order = editions.keys.sorted { (rank($0), $0) < (rank($1), $1) }
        var left = limit - owned.reduce(0) { $0 + $1.size }
        var chosen: [String: PackageManifest] = [:]
        for topic in order {
            guard let book = editions[topic]?.first, book.size <= left else { continue }
            chosen[topic] = book
            left -= book.size
        }
        for topic in order {
            guard let book = chosen[topic], let larger = editions[topic]?.last(where: { $0.size - book.size <= left }) else { continue }
            chosen[topic] = larger
            left -= larger.size - book.size
        }
        return Set(chosen.values.map(\.id))
    }
}

extension InstalledPackage {
    /// The file of the book, or nil if the package has none.
    var book: URL? { manifest.files.first { $0.path.hasSuffix(".zim") }.flatMap { url($0.path) } }

    /// The license and the notice that the license of a book requires beside its copy. The limit keeps a wrong package from filling the memory.
    var bookTexts: [PackageManifest.File] { manifest.files.filter { $0.path.hasSuffix(".txt") && $0.size <= 1_000_000 } }
}
