import SwiftUI

/// A public function that opens directly from Now, also with a locked plan.
enum Shortcut: String, CaseIterable, Identifiable {
    case light, compass, water, hospital, phrases, fridge, departure
    /// The timers on the lock screen also open the last two. They have no button on Now.
    static let onNow: [Self] = [.light, .compass, .water, .hospital, .phrases]
    var id: Self { self }

    var place: PlaceKind? {
        switch self {
        case .water: .water
        case .hospital: .hospital
        case .light, .compass, .phrases, .fridge, .departure: nil
        }
    }

    @MainActor var tool: Tool? {
        switch self {
        case .light: .light
        case .compass: .compass
        case .phrases: .phrasebook
        case .fridge: .fridge
        case .departure: .departure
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
        case .fridge: "refrigerator.fill"
        case .departure: "figure.walk.departure"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .light: app.text("Light", table: "Experience")
        case .compass: app.text("Compass", table: "Experience")
        case .water: app.text("Water")
        case .hospital: app.text("Hospital", table: "Experience")
        case .phrases: app.text("Phrases", table: "Experience")
        case .fridge: app.text("Fridge without power", table: "Fridge")
        case .departure: app.text("Departure time for a walk", table: "Departure")
        }
    }

    /// - Parameters:
    ///   - package: the map that opens next. The app reads its places only after it opens.
    ///   - area: the open map. It shows if the area has a place of this kind.
    @MainActor func isAvailable(package: InstalledPackage?, area: SavedArea?) -> Bool {
        if let tool { return tool.isAvailable() }
        guard let package else { return false }
        if let area, area.manifest == package.manifest { return !area.placesFailed && area.places.places.contains { $0.kind == place && $0.notForDrinking != true } }
        return package.manifest.files.contains { $0.path == SavedArea.placesPath }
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
        // A map that did not open has no places to show.
        let package = if case .failed = map.state { nil as InstalledPackage? } else { map.selected(in: PackageStore.shared.savedMaps) }
        let available = Shortcut.onNow.filter { $0.isAvailable(package: package, area: map.area) }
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
