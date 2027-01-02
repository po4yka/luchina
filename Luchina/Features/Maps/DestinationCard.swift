import AVFoundation
import CoreLocation
import SwiftUI

struct DestinationCard: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let area: SavedArea
    let local: String
    let translated: String
    let coordinate: CLLocationCoordinate2D
    var favoriteID: UUID?
    @State private var showing = false
    @State private var speaker = PhraseSpeaker()
    @State private var voice: AVSpeechSynthesisVoice?
    @State private var checked = false

    private var language: String? {
        if local.contains(where: { ("ა" ... "ჰ").contains($0) }) { return "ka" }
        return NoticeText.language(of: local)
    }

    private var saved: FavoritePlace? {
        session.household?.favoritePlaces?.first {
            $0.areaID == area.manifest.id && $0.local == local && $0.latitude == coordinate.latitude && $0.longitude == coordinate.longitude
        }
    }

    var body: some View {
        Section {
            names(large: false)
            Button(app.text("Show to the driver", table: "NoticeImport"), systemImage: "car") { showing = true }
                .accessibilityIdentifier("destination.driver")
                .fullScreenCover(isPresented: $showing) { driver }
            if let voice {
                Button(speaker.isSpeaking ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"), systemImage: "speaker.wave.2") {
                    if speaker.isSpeaking { speaker.stop() } else { speaker.speak(local, voice: voice) }
                }
            } else if checked {
                Label(app.text("This iPhone has no voice for this language, so the app cannot read the text aloud.", table: "Notice"), systemImage: "speaker.slash")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if favoriteID == nil {
                if session.household == nil {
                    UnlockTravel(title: app.text("Saved places", table: "NoticeImport"))
                } else if let saved {
                    Button(app.text("Remove from saved places", table: "NoticeImport"), systemImage: "star.slash") {
                        session.update { $0.favoritePlaces?.removeAll { $0.id == saved.id } }
                    }
                } else {
                    Button(app.text("Save place", table: "NoticeImport"), systemImage: "star") {
                        let item = FavoritePlace(areaID: area.manifest.id, local: local, translated: translated, latitude: coordinate.latitude, longitude: coordinate.longitude)
                        session.update {
                            if $0.favoritePlaces == nil { $0.favoritePlaces = [] }
                            $0.favoritePlaces?.append(item)
                        }
                    }.accessibilityIdentifier("destination.save")
                }
                if session.household != nil, let error = session.error { Text(app.text(error)) }
            }
        }
        .task(id: local) {
            if let language {
                let found = await PhraseSpeaker.voice(for: language)
                if !Task.isCancelled { voice = found; checked = true }
            }
        }
        .runsWhileVisible(stop: speaker.stop)
    }

    private var driver: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "mappin.and.ellipse").font(.largeTitle)
                    names(large: true)
                    Text(verbatim: String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), coordinate.latitude, coordinate.longitude))
                        .font(.title2.monospacedDigit())
                }.padding().multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(app.text("Close"), systemImage: "xmark") { showing = false }.accessibilityIdentifier("destination.close")
                }
            }
        }
        .overlay { if session.hidden || favoriteID != nil && session.household == nil { PrivacyCover() } }
    }

    @ViewBuilder private func names(large: Bool) -> some View {
        let roman = GeorgianNames.latin(local)
        Text(TranslatedText.spoken(local, language: language ?? "")).font(large ? .largeTitle.bold() : .title2.bold()).textSelection(.enabled)
        if roman != local { Text(roman).font(.title3).textSelection(.enabled) }
        if !local.hasPrefix(translated) && translated != roman { Text(translated).font(.headline).textSelection(.enabled) }
    }
}

struct FavoriteRows: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let model: MapModel
    let area: SavedArea
    let close: () -> Void

    var body: some View {
        Section(app.text("Saved places", table: "NoticeImport")) {
            if session.household == nil {
                UnlockTravel(title: app.text("Saved places", table: "NoticeImport"))
            } else if !session.hidden {
                let items = session.household?.favoritePlaces?.filter { $0.areaID == area.manifest.id } ?? []
                ForEach(items) { item in
                    NavigationLink(item.local) {
                        if !session.hidden, session.household?.favoritePlaces?.contains(item) == true {
                            let destination = Destination(name: item.local, coordinate: item.coordinate, isPrivate: true)
                            List {
                                DestinationCard(area: area, local: item.local, translated: item.translated, coordinate: item.coordinate, favoriteID: item.id)
                                RouteLink(model: model, area: area, destination: destination, title: app.text("Route to this place", table: "Maps"), close: close)
                                Button(app.text("Show on the map", table: "Maps"), systemImage: "map") {
                                    model.mark(destination)
                                    close()
                                }
                            }
                        }
                    }.swipeActions {
                        Button(app.text("Remove from saved places", table: "NoticeImport"), systemImage: "star.slash", role: .destructive) {
                            session.update { $0.favoritePlaces?.removeAll { $0.id == item.id } }
                        }
                    }
                }
            }
        }
    }
}

struct UnlockTravel: View {
    @Environment(Session.self) private var session
    @Environment(\.appLocale) private var app
    let title: String

    var body: some View {
        Button(app.text("Unlock") + " · " + title, systemImage: "lock") {
            Task { await session.unlock(app) }
        }.disabled(session.opening).accessibilityIdentifier("travel.unlock")
        if let error = session.error { Text(app.text(error)) }
    }
}

struct SearchNoticeMap: View {
    @State private var model = MapModel()
    @Environment(\.appLocale) private var app
    let query: String

    var body: some View {
        MapScreen(model: model, initialSearch: query)
            .navigationTitle(app.text("Map"))
            .navigationBarTitleDisplayMode(.inline)
    }
}
