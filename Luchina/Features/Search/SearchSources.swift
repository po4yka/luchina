import Foundation

@Observable @MainActor
final class SearchSources {
    struct Places: Identifiable, Equatable {
        let package: InstalledPackage
        let date: String?
        let hits: [Place]
        var isCut = false
        var isDamaged = false
        var id: String { package.id }
    }

    struct Books: Identifiable, Equatable {
        enum State: Equatable { case searching, found, damaged }
        let package: InstalledPackage
        var hits: [BookHit] = []
        var fewer: String?
        var state = State.searching
        var id: String { package.id }
    }

    struct Query: Equatable {
        let words: String
        let packages: [InstalledPackage]
        let app: AppLocale
    }

    nonisolated static let limit = 10
    private static let pause = Duration.milliseconds(150)

    private(set) var places: [Places] = []
    private(set) var books: [Books] = []
    private(set) var searched = ""
    private(set) var isReadingPlaces = false
    private let timeout: Duration
    @ObservationIgnored private var indexes: [URL: Task<PlaceIndex?, Never>] = [:]
    @ObservationIgnored private var readers: [URL: BookReader] = [:]
    @ObservationIgnored private var number = 0
    @ObservationIgnored private var last: Query?

    init(timeout: Duration = .seconds(10)) { self.timeout = timeout }

    private var hasDamage: Bool { places.contains(where: \.isDamaged) || books.contains { $0.state == .damaged } }

    var isSearching: Bool { books.contains { $0.state == .searching } }

    func search(_ query: Query) async {
        guard query != last || searched != query.words || isSearching || hasDamage else { return }
        last = query
        number += 1
        let number = number
        (places, books, searched, isReadingPlaces) = ([], [], "", false)
        guard !query.words.isEmpty else {
            (indexes, readers) = ([:], [:])
            return
        }
        guard (try? await Task.sleep(for: Self.pause)) != nil, number == self.number else { return }
        guard query.words.count > 1 else { return searched = query.words }
        let folders = Set(query.packages.map(\.folder))
        indexes = indexes.filter { folders.contains($0.key) }
        readers = readers.filter { folders.contains($0.key) }
        let packages = query.packages.sorted { $0.manifest.title(query.app).localizedStandardCompare($1.manifest.title(query.app)) == .orderedAscending }
        books = packages.filter { $0.manifest.type == .book }.map { Books(package: $0) }
        for book in books {
            Task { await search(book.package, query.words, number) }
        }
        if !books.isEmpty { Task { await stopWaiting(number) } }
        isReadingPlaces = packages.contains { $0.manifest.type == .map }
        for package in packages where package.manifest.type == .map && package.url(SavedArea.placesPath) != nil {
            guard let found = await search(package, query, number) else { return }
            places.append(found)
        }
        (searched, isReadingPlaces) = (query.words, false)
    }

    private func stopWaiting(_ number: Int) async {
        try? await Task.sleep(for: timeout)
        guard number == self.number else { return }
        for index in books.indices where books[index].state == .searching { books[index].state = .damaged }
    }

    private func search(_ package: InstalledPackage, _ words: String, _ number: Int) async {
        func finish(_ hits: BookHits?) {
            guard number == self.number, let index = books.firstIndex(where: { $0.id == package.id }) else { return }
            books[index].hits = Array(((hits?.titles ?? []) + (hits?.text ?? [])).prefix(Self.limit))
            books[index].fewer = hits?.fewer
            books[index].state = hits?.failed == false ? .found : .damaged
        }
        var reader = readers[package.folder]
        if reader == nil, let url = package.book { reader = await BookReader.open(url) }
        guard number == self.number else { return }
        guard let reader else { return finish(nil) }
        readers[package.folder] = reader
        if let hits = await reader.search(words) { finish(hits) }
    }

    private func search(_ package: InstalledPackage, _ query: Query, _ number: Int) async -> Places? {
        let (words, app) = (query.words, query.app)
        let reading = indexes[package.folder] ?? Task.detached(priority: .userInitiated) { Self.index(package) }
        indexes[package.folder] = reading
        let index = await reading.value
        if index == nil { indexes[package.folder] = nil }
        guard number == self.number, !Task.isCancelled else { return nil }
        let found = await Task.detached(priority: .userInitiated) { index.map { Self.find(words, in: $0, app) } }.value
        guard number == self.number, !Task.isCancelled else { return nil }
        guard let index, let found else { return Places(package: package, date: nil, hits: [], isDamaged: true) }
        return Places(package: package, date: index.date, hits: Array(found.prefix(Self.limit)), isCut: found.count > Self.limit)
    }

    nonisolated static func index(_ package: InstalledPackage) -> PlaceIndex? {
        guard let file = package.manifest.files.first(where: { $0.path == SavedArea.placesPath }), file.size <= PlaceIndex.sizeLimit,
              let url = package.url(SavedArea.placesPath) else { return nil }
        return try? PlaceIndex(Data(contentsOf: url))
    }

    nonisolated static func find(_ words: String, in index: PlaceIndex, _ app: AppLocale) -> [Place] {
        let titles = Dictionary(uniqueKeysWithValues: PlaceKind.allCases.map { ($0, $0.title(app) + " " + $0.single(app)) })
        let text = words.foldedForSearch
        func water(_ place: Place) -> Int { place.notForDrinking == true ? 1 : 0 }
        func rank(_ place: Place) -> (Int, String) {
            let name = place.name(app.language)?.foldedForSearch ?? ""
            let level = name == text ? 0 : name.hasPrefix(text) ? 1 : name.contains(" " + text) ? 2 : name.isEmpty ? 4 : 3
            return (level, name)
        }
        let named = index.find(nil, words, titles: titles, from: .init(), limit: .max).map { ($0.place, rank($0.place)) }
            .sorted { (water($0.0), $0.1.0, $0.1.1, $0.0.id) < (water($1.0), $1.1.0, $1.1.1, $1.0.id) }.map(\.0)
        let known = Set(named.map(\.id))
        func order(_ place: Place) -> (Int, Int, String) {
            (water(place), place.name(app.language) == nil ? 1 : 0, place.id)
        }
        let ofKind = PlaceKindSearch(app).find(words).flatMap { kind -> [Place] in
            let places = index.find(kind, "", from: .init(), limit: .max).map(\.place)
            return places.filter { !known.contains($0.id) }.sorted { order($0) < order($1) }
        }
        let all = named + ofKind
        return all.filter { water($0) == 0 } + all.filter { water($0) == 1 }
    }
}
