import SwiftUI

extension TravelFact.Kind {
    func label(_ app: AppLocale) -> String {
        switch self {
        case .date, .time: app.text("Dates and times", table: "Notice")
        case .address: app.text("Address", table: "Maps")
        case .phone: app.text("Phone")
        case .place: app.text("Places", table: "Maps")
        case .name: app.text("Name", table: "Documents")
        case .amount: app.text("Amount", table: "NoticeImport")
        case .deadline: app.text("Deadline", table: "NoticeImport")
        case .restriction: app.text("Negation or restriction", table: "NoticeImport")
        case .transport: app.text("Transport", table: "NoticeImport")
        }
    }
}

struct NoticeHighlights: View {
    @Environment(\.appLocale) private var app
    @Environment(\.savedDocument) private var document
    let blocks: [NoticeBlock]
    var page: Int?
    var pointTo: ((Int) -> Void)?
    var captions: [Announcement.Caption] = []
    var play: ((Announcement.Caption?) -> Void)?
    @State private var facts: [TravelFact] = []
    private struct Request: Equatable {
        let blocks: [NoticeBlock]
        let map: InstalledPackage?
    }

    var body: some View {
        let map = PackageStore.shared.savedMaps.first { $0.manifest.regions?.contains("GE") == true }
        Section {
            ForEach(facts.indices, id: \.self) { index in
                let fact = facts[index]
                VStack(alignment: .leading, spacing: 6) {
                    Text(fact.kind.label(app)).font(.caption).foregroundStyle(.secondary)
                    Text(fact.value).font(.headline).textSelection(.enabled).accessibilityIdentifier("notice.value.\(index)")
                    if fact.source != fact.value { Text(fact.source).textSelection(.enabled) }
                    if fact.uncertain { Text(app.text("The iPhone is not sure of this text", table: "Notice")).font(.footnote) }
                    if let pointTo, let page {
                        Button(app.text("Page \(page)", table: "Belongings") + " · ¶ \(fact.block + 1)", systemImage: "doc.text.magnifyingglass") {
                            pointTo(fact.block)
                        }.frame(minHeight: 44).accessibilityIdentifier("notice.source.\(fact.block)")
                    }
                    if let play {
                        let span = captions.indices.contains(fact.block) ? captions[fact.block] : nil
                        Button(span.map { stamp($0.start) + " – " + stamp($0.end) } ?? app.text("Play", table: "Visualizations"),
                               systemImage: "play.circle") { play(span) }
                            .monospacedDigit().frame(minHeight: 44).accessibilityIdentifier("notice.replay.\(fact.block)")
                    }
                    if let query = fact.query {
                        NavigationLink { SearchNoticeMap(query: query).closes(withDocument: document) } label: {
                            Label(app.text("Show on the map", table: "Maps"), systemImage: "map").frame(minHeight: 44)
                        }.buttonStyle(.borderless).accessibilityIdentifier("notice.place")
                    }
                }.buttonStyle(.borderless)
            }
            NavigationLink {
                SearchNoticeMap(query: "").closes(withDocument: document)
            } label: {
                Label(app.text("Address, name or type", table: "Navigation"), systemImage: "map")
            }.accessibilityIdentifier("notice.map")
        } header: {
            Text(app.text("Compare with the original", table: "Travel"))
        } footer: {
            Text(app.text("The app can miss some of them. Read the whole text.", table: "Notice"))
        }
        .task(id: Request(blocks: blocks, map: map)) {
            let blocks = blocks
            let task = Task.detached(priority: .userInitiated) {
                let names = map?.url(SavedArea.addressesPath).flatMap { try? AddressIndex($0).settlementNames() }
                return TravelFact.extract(blocks, settlements: names ?? [])
            }
            let found = await withTaskCancellationHandler { await task.value } onCancel: { task.cancel() }
            if !Task.isCancelled {
                facts = page == nil && play == nil ? found.filter { ![.date, .time, .phone].contains($0.kind) } : found
            }
        }
    }

    private func stamp(_ time: Float) -> String {
        Duration.seconds(Double(time)).formatted(.time(pattern: .minuteSecond))
    }
}

struct AnnouncementHighlights: View {
    let entry: Announcement
    let play: (Announcement.Caption?) -> Void

    var body: some View {
        let captions = entry.captions ?? []
        let blocks = captions.isEmpty ? [NoticeBlock(lines: [entry.text])] : captions.map { NoticeBlock(lines: [$0.text]) }
        NoticeHighlights(blocks: blocks, captions: captions, play: play)
    }
}
