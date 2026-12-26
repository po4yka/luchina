import SwiftUI

/// A public function that opens directly from Now, also with a locked plan.
enum Shortcut: String, CaseIterable, Identifiable {
    case light, compass, water, hospital, phrases
    var id: Self { self }

    var place: PlaceKind? {
        switch self {
        case .water: .water
        case .hospital: .hospital
        case .light, .compass, .phrases: nil
        }
    }

    @MainActor var tool: Tool? {
        switch self {
        case .light: .light
        case .compass: .compass
        case .phrases: .phrasebook
        case .water, .hospital: nil
        }
    }

    var symbol: String {
        switch self {
        case .light: "flashlight.on.fill"
        case .compass: "safari"
        case .water: "drop.fill"
        case .hospital: "cross.fill"
        case .phrases: "character.bubble"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .light: app.text("Light", table: "Experience")
        case .compass: app.text("Compass", table: "Experience")
        case .water: app.text("Water")
        case .hospital: app.text("Hospital", table: "Experience")
        case .phrases: app.text("Phrases", table: "Experience")
        }
    }

    /// - Parameters:
    ///   - maps: the installed maps. The app reads the places only after a map opens.
    ///   - area: the open map. It shows if the area has a place of this kind.
    @MainActor func isAvailable(maps: [InstalledPackage], area: SavedArea?) -> Bool {
        if let tool { return tool.isAvailable() }
        if let area, maps.contains(where: { $0.manifest == area.manifest }) { return !area.placesFailed && area.places.places.contains { $0.kind == place } }
        return maps.contains { map in map.manifest.files.contains { $0.path == SavedArea.placesPath } }
    }
}

extension PackageStore {
    var savedMaps: [InstalledPackage] { installed.values.filter { $0.manifest.type == .map }.sorted { $0.id < $1.id } }
}

struct ShortcutSection: View {
    @Environment(\.appLocale) private var app
    @ScaledMetric(relativeTo: .subheadline) private var width = 96.0
    let map: MapModel
    let open: (Shortcut) -> Void

    var body: some View {
        let maps = PackageStore.shared.savedMaps
        let available = Shortcut.allCases.filter { $0.isAvailable(maps: maps, area: map.area) }
        Section(app.text("Quick access", table: "Experience")) {
            if !available.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: width), spacing: 10)], spacing: 10) {
                    ForEach(available) { item in
                        Button { open(item) } label: {
                            VStack(spacing: 6) {
                                Image(systemName: item.symbol).font(.title2).accessibilityHidden(true)
                                Text(item.title(app)).font(.subheadline).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                            }.frame(maxWidth: .infinity, minHeight: 56)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("shortcut.\(item.rawValue)")
                    }
                }.padding(.vertical, 4)
            }
            NavigationLink { ToolsView() } label: {
                DetailLabel(title: app.text("Tools", table: "Tools"), detail: app.text("Work offline and without the family plan", table: "Tools"),
                            symbol: "wrench.and.screwdriver.fill", color: .teal)
            }.accessibilityIdentifier("now.tools")
        }
    }
}

struct ShortcutScreen: View {
    let shortcut: Shortcut
    let map: MapModel
    let showMap: () -> Void

    var body: some View {
        if let tool = shortcut.tool {
            tool.screen()
        } else if let kind = shortcut.place {
            SavedMapGate(model: map) { area in PlaceList(model: map, area: area, kind: kind, close: showMap) }
        }
    }
}

/// Opens the selected map before a screen that needs it.
struct SavedMapGate<Content: View>: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    @ViewBuilder let content: (SavedArea) -> Content

    var body: some View {
        let maps = PackageStore.shared.savedMaps
        Group {
            if maps.isEmpty {
                unavailable(app.text("No saved map", table: "Maps"))
            } else {
                switch model.state {
                case .loading: ProgressView(app.text("Opening the map…", table: "Maps")).toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                case .failed: unavailable(app.text("The map cannot be opened", table: "Maps"))
                case let .ready(area, _): content(area)
                }
            }
        }
        .task { await model.open(maps) }
    }

    private func unavailable(_ title: String) -> some View {
        ContentUnavailableView(title, systemImage: "map").toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
