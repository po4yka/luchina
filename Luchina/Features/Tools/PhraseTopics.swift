import SwiftUI

struct PhraseTopics: View {
    let pair: TravelPhrases.Pair
    @State private var search = ""
    @Environment(\.appLocale) private var app

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func matches(_ topic: TravelPhrases.Topic) -> Bool {
        query.isEmpty || pair.label(topic.id).localizedStandardContains(query) || pair.local(topic.id).localizedStandardContains(query)
    }

    var body: some View {
        let topics = pair.index.topics.filter { topic in
            matches(topic) || pair.index.entries(for: topic).contains { pair.matches($0, query: query) }
        }
        List {
            if pair.isTranslation { UncheckedNote() }
            if topics.isEmpty { Text(app.text("No results")) }
            ForEach(topics) { topic in
                let entries = pair.index.entries(for: topic)
                if matches(topic) {
                    NavigationLink {
                        PhraseTopic(pair: pair, topic: topic, entries: entries)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(pair.label(topic.id)).font(.headline)
                                if pair.label(topic.id) != pair.local(topic.id) {
                                    Text(pair.local(topic.id)).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }.frame(minHeight: 44)
                        } icon: { Image(systemName: topic.symbol) }
                    }.accessibilityIdentifier("phrases.topic." + topic.id)
                } else {
                    let results = entries.filter { pair.matches($0, query: query) }
                    if !results.isEmpty {
                        Section(pair.label(topic.id)) {
                            ForEach(results) { entry in
                                PhraseEntryLink(pair: pair, entry: entry, full: true)
                            }
                        }
                    }
                }
            }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle(pair.label("topics"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct PhraseTopic: View {
    let pair: TravelPhrases.Pair
    let topic: TravelPhrases.Topic
    let entries: [TravelPhrases.Entry]
    @State private var choice: String?

    private var subject: String { choice ?? topic.places.first ?? "" }

    var body: some View {
        List {
            Section {
                Picker(pair.label(topic.id), selection: Binding(get: { subject }, set: { choice = $0 })) {
                    ForEach(topic.places + topic.services, id: \.self) { key in
                        Text(pair.label(key)).tag(key)
                    }
                }
                .pickerStyle(.navigationLink)
                .accessibilityIdentifier("phrases.subject")
                Text(pair.local(subject)).font(.title2.bold())
                    .typesettingLanguage(.init(identifier: pair.language))
                if pair.isTranslation { UncheckedNote() }
            }
            Section(pair.label(subject)) {
                ForEach(entries.filter { $0.subject == subject }) { entry in
                    PhraseEntryLink(pair: pair, entry: entry, full: false)
                }
            }
            if topic.places.contains(subject) {
                Section {
                    NavigationLink {
                        SearchNoticeMap(query: pair.local(subject))
                    } label: {
                        Label(pair.label("map"), systemImage: "map")
                    }.accessibilityIdentifier("phrases.placeMap")
                }
            }
        }
        .navigationTitle(pair.label(topic.id))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct PhraseEntryLink: View {
    let pair: TravelPhrases.Pair
    let entry: TravelPhrases.Entry
    let full: Bool

    var body: some View {
        NavigationLink {
            PhraseCard(text: pair.render(entry, translated: true), meaning: pair.render(entry, translated: false),
                       language: pair.language, isTranslation: pair.isTranslation)
        } label: {
            Text(full ? pair.render(entry, translated: false) : pair.label(entry.question)).frame(minHeight: 44)
        }.accessibilityIdentifier("phrases.entry." + entry.id)
    }
}
