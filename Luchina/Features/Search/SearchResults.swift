import SwiftUI

/// The screen of a result. The content is a part of the value, because the row can disappear while the screen is open.
enum SearchTarget: Hashable, Identifiable {
    case guide(Guide)
    case record(PlanRecord.Target)
    case place(InstalledPackage, Place)
    case page(InstalledPackage, BookHit)
    case step(Guide, Int)
    case passage(InstalledPackage, BookHit, String)
    case question(String)

    var id: String {
        switch self {
        case let .guide(guide): "guide \(guide.id) \(guide.version) \(guide.title)"
        case let .record(target): "record \(target)"
        case let .place(package, place): "place \(package.folder.path) \(place.id)"
        case let .page(package, hit): "page \(package.folder.path) \(hit.id)"
        case let .step(guide, step): "step \(guide.id) \(guide.version) \(guide.title) \(step)"
        case let .passage(package, hit, text): "passage \(package.folder.path) \(hit.id) \(text)"
        case let .question(text): "question \(text)"
        }
    }

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct SearchTargetView: View {
    let target: SearchTarget
    var body: some View {
        switch target {
        case let .guide(guide): GuideView(guide: guide)
        case let .record(record): PlanRecordView(target: record)
        case let .place(package, place): FoundPlace(package: current(package), place: place)
        case let .page(package, hit): BookView(package: current(package), page: hit.path)
        case let .step(guide, step):
            // Later steps can depend on an earlier warning about retaliation.
            GuideView(place: OpenGuide(guide: guide, step: guide.digitalSection == nil ? step : 0))
        case let .passage(package, hit, text): BookView(package: current(package), page: hit.path, passage: text)
        case let .question(text): AnswersView(question: text)
        }
    }

    /// An update deletes the files of the earlier edition.
    private func current(_ package: InstalledPackage) -> InstalledPackage { PackageStore.shared.installed[package.id] ?? package }
}

/// Records and the map can show private data on more screens than the first one. A separate stack puts one cover above all of them.
struct SearchCover: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let target: SearchTarget

    var body: some View {
        NavigationStack {
            SearchTargetView(target: target)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(app.text("Close"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("search.close")
                    }
                }
        }
        // The Family tab is below this cover.
        .environment(\.openFunction, nil)
        .overlay { if session.hidden || phase != .active { PrivacyCover() } }
        // A screen above the record, such as a PDF, keeps its data after a lock.
        .onChange(of: session.household == nil) { _, locked in if locked, case .record = target { dismiss() } }
    }
}

/// The results below the guides. Each section names its source. Books are last, because nobody reviewed them.
struct SearchResults: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    let words: String
    let sources: SearchSources
    let open: (SearchTarget) -> Void

    var body: some View {
        if let session, words.count > 1 {
            plan(session)
            ForEach(sources.places) { places($0) }
            if sources.isReadingPlaces { ProgressView(app.text("Map places", table: "Search")).frame(maxWidth: .infinity) }
        }
        if !sources.books.isEmpty { books }
    }

    @ViewBuilder private func plan(_ session: Session) -> some View {
        if let plan = session.searchable {
            // The app switcher keeps an image of an inactive screen.
            let records = phase == .active ? PlanRecord.find(words, in: plan, app) : []
            if !records.isEmpty {
                Section(app.text("Your plan", table: "Search")) {
                    ForEach(records) { record in
                        Button { open(.record(record.target)) } label: {
                            DetailLabel(title: record.title, detail: record.group, symbol: record.symbol)
                        }
                        .tint(.primary).accessibilityIdentifier("search.plan")
                    }
                }
            }
        } else {
            Section(app.text("Your plan", table: "Search")) {
                Label(app.text("The plan is locked. The search does not include it.", table: "Search"), systemImage: "lock.fill")
                    .foregroundStyle(.secondary).accessibilityIdentifier("search.locked")
            }
        }
    }

    private func places(_ result: SearchSources.Places) -> some View {
        let manifest = result.package.manifest
        return Section {
            if result.isDamaged {
                DetailLabel(title: app.text("The list of places cannot be opened", table: "Maps"),
                            detail: app.text("Remove this map and download it again.", table: "Maps"), symbol: "exclamationmark.triangle.fill", color: .orange)
                    .accessibilityIdentifier("search.places.damaged")
            } else if result.hits.isEmpty {
                Text(app.text("Nothing found in the data of this map.", table: "Maps")).foregroundStyle(.secondary)
            }
            if result.hits.contains(where: { $0.kind == .water }) {
                DetailLabel(title: app.text("The map does not know if water is safe", table: "Maps"),
                            detail: app.text("A tap, a well or a spring can be dry or polluted. Treat the water before you drink it, unless officials confirm that it is safe.", table: "Maps"),
                            symbol: "exclamationmark.triangle.fill", color: .orange)
            }
            ForEach(result.hits) { place in
                Button { open(.place(result.package, place)) } label: {
                    DetailLabel(title: place.title(app), detail: detail(place), symbol: place.kind.symbol, color: Color(uiColor: place.kind.color))
                }
                .tint(.primary).accessibilityIdentifier("search.place.\(place.id)")
            }
        } header: {
            Text(app.text("Map places · \(manifest.title(app))", table: "Search"))
        } footer: {
            if !result.hits.isEmpty {
                Text((result.isCut ? app.text("The list shows only a part of the places. Write more words, or open the map.", table: "Search") + " " : "")
                    + (result.date.map { app.text("Data of \(app.day($0))", table: "Maps") + ". " } ?? "")
                    + app.text("The data does not show if a place is open or still exists.", table: "Maps") + " " + manifest.attribution)
                    .accessibilityIdentifier("search.places.note")
            }
        }
    }

    private func detail(_ place: Place) -> String {
        [place.kind.single(app), place.notForDrinking == true ? app.text("Not for drinking", table: "Maps") : nil, place.address]
            .compactMap(\.self).joined(separator: " · ")
    }

    private var books: some View {
        Section {
            Label(app.text("Luchina did not review the books. Do not use them as instructions in an emergency.", table: "Search"), systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline).accessibilityIdentifier("search.books.note")
            ForEach(sources.books) { book in
                let source = app.text("Book · \(book.package.manifest.title(app)) · \(app.day(book.package.manifest.published))", table: "Search")
                if let words = book.fewer {
                    Text(app.text("No title has all the words. These titles match: \(words)", table: "Books")).font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(book.hits) { hit in
                    NavigationLink(value: SearchTarget.page(book.package, hit)) {
                        DetailLabel(title: hit.title, detail: source, symbol: "book.closed", color: .secondary)
                    }
                    .accessibilityIdentifier("search.page")
                }
                switch book.state {
                case .searching:
                    HStack { ProgressView(); Text(source).foregroundStyle(.secondary) }
                case .damaged:
                    DetailLabel(title: app.text("The search in this book does not work", table: "Search"), detail: source, symbol: "exclamationmark.triangle.fill", color: .orange)
                        .accessibilityIdentifier("search.book.damaged")
                case .found:
                    if book.hits.isEmpty { DetailLabel(title: app.text("No results"), detail: source, symbol: "book.closed", color: .secondary) }
                }
            }
        } header: {
            Text(app.text("Reference material", table: "Books"))
        }
    }
}

/// The map of the place with its details above, as in the map tab. The map screen also finds the routes.
private struct FoundPlace: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    let package: InstalledPackage
    let place: Place
    @State private var model: MapModel
    @State private var isReady = false
    @State private var showsPlace = false

    init(package: InstalledPackage, place: Place) {
        (self.package, self.place) = (package, place)
        // The map tab keeps its area and its route. Two of these screens can be open, so each map has its own saved selection.
        _model = State(initialValue: MapModel(settings: UserDefaults(suiteName: "search-" + package.id) ?? .standard))
    }

    var body: some View {
        Group {
            if isReady { MapScreen(model: model) } else { ProgressView(app.text("Opening the map…", table: "Maps")) }
        }
        .navigationTitle((model.area?.manifest ?? package.manifest).title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task {
            guard !isReady else { return }
            await model.open([package], select: package.id)
            guard !Task.isCancelled else { return }
            isReady = true
            guard model.area != nil else { return }
            model.show(place)
            showsPlace = true
        }
        .sheet(isPresented: $showsPlace) {
            if let area = model.area {
                NavigationStack {
                    PlaceView(model: model, area: area, place: place) { showsPlace = false }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(app.text("Close"), systemImage: "xmark") { showsPlace = false }.accessibilityIdentifier("places.close")
                            }
                        }
                }
                .overlay { if phase != .active { PrivacyCover() } }
                .presentationDetents([.medium, .large])
            }
        }
    }
}
