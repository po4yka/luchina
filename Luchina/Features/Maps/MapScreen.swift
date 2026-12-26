import SwiftUI

/// The map and the places are public data, so they work with a locked plan. Only the meeting points need an unlocked plan.
struct MapScreen: View {
    private enum Panel: Identifiable {
        case places, place(Place)
        var id: String { if case let .place(place) = self { place.id } else { "" } }
    }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let model: MapModel
    var store = PackageStore.shared
    @State private var panel: Panel?

    private var packages: [InstalledPackage] {
        store.installed.values.filter { $0.manifest.type == .map }.sorted { $0.manifest.title(app).localizedStandardCompare($1.manifest.title(app)) == .orderedAscending }
    }

    var body: some View {
        Group {
            if packages.isEmpty {
                empty(title: app.text("No saved map", table: "Maps"),
                      detail: app.text("Download a map of your area before you need it. It then works without internet.", table: "Maps"), symbol: "map")
            } else {
                switch model.state {
                case .loading:
                    ProgressView(app.text("Opening the map…", table: "Maps")).frame(maxWidth: .infinity, maxHeight: .infinity)
                case .failed:
                    empty(title: app.text("The map cannot be opened", table: "Maps"),
                          detail: app.text("The file is damaged. Select another map, or remove this one and download it again.", table: "Maps"),
                          symbol: "exclamationmark.triangle.fill")
                case let .ready(area, glyphs):
                    map(area, glyphs)
                }
            }
        }
        .task(id: packages.map(\.manifest.id) + packages.map { String($0.manifest.version) }) { await model.open(packages) }
    }

    private func empty(title: String, detail: String, symbol: String) -> some View {
        List {
            Section {
                DetailLabel(title: title, detail: detail, symbol: symbol, color: symbol == "map" ? .blue : .orange).accessibilityIdentifier("map.empty")
                NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView() }.accessibilityIdentifier("map.packages")
                if packages.count > 1 {
                    NavigationLink(app.text("Saved maps", table: "Maps")) { MapOptions(model: model, packages: packages) }
                }
            }
            if let plan = session.household {
                PointSections(plan: plan)
            } else {
                Section(app.text("Meeting points")) { UnlockView(tab: .map) }
            }
        }
    }

    private func map(_ area: SavedArea, _ glyphs: String?) -> some View {
        MapCanvas(area: area, glyphs: glyphs, model: model, pins: MapPin.visible(in: session)) { panel = .place($0) }
            // A new version of the package has another file.
            .id(area.id)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(app.text("Map of the saved area. Use the list of places to find a hospital, a pharmacy or water.", table: "Maps"))
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier(model.isDrawn ? "map.drawn" : "map.loading")
            .overlay(alignment: .trailing) { zoomButtons }
            .overlay(alignment: .top) { notice(area, glyphs) }
            .onChange(of: noticeText(area, glyphs)) { _, text in
                if let text { AccessibilityNotification.Announcement(text).post() }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { bar(area) }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $panel) { item in
                NavigationStack {
                    Group {
                        switch item {
                        case .places: PlacesView(model: model, area: area) { panel = nil }
                        case let .place(place): PlaceView(model: model, area: area, place: place) { panel = nil }
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(app.text("Close"), systemImage: "xmark") { panel = nil }.accessibilityIdentifier("places.close")
                        }
                    }
                }
                .presentationDetents(item.id.isEmpty ? [.large] : [.medium, .large])
            }
    }

    private var zoomButtons: some View {
        VStack(spacing: 12) {
            Button(app.text("Zoom in", table: "Maps"), systemImage: "plus") { model.zoom(by: 1) }.accessibilityIdentifier("map.zoomIn")
            Button(app.text("Zoom out", table: "Maps"), systemImage: "minus") { model.zoom(by: -1) }.accessibilityIdentifier("map.zoomOut")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(MapButton())
        .padding(.trailing, 12)
    }

    private func noticeText(_ area: SavedArea, _ glyphs: String?) -> String? {
        if model.drawingFailed {
            area.placesFailed ? app.text("A part of the map could not be drawn.", table: "Maps")
                : app.text("A part of the map could not be drawn. The list of places still works.", table: "Maps")
        } else if model.locationFailed {
            app.text("Your position is not available. Touch and hold the map to select a point.", table: "Maps")
        } else if model.isOutside {
            app.text("Your position is outside this map.", table: "Maps")
        } else if glyphs == nil {
            app.text("The map has no names, because the app cannot save its letters. Free some storage, and open the app again.", table: "Maps")
        } else { nil }
    }

    @ViewBuilder private func notice(_ area: SavedArea, _ glyphs: String?) -> some View {
        if let text = noticeText(area, glyphs) {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .padding(12)
                .background(.regularMaterial, in: .rect(cornerRadius: 12))
                .padding(.horizontal, 60)
                .padding(.top, 8)
                .accessibilityIdentifier("map.notice")
        }
    }

    private func bar(_ area: SavedArea) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button { panel = .places } label: {
                    Label(app.text("Places", table: "Maps"), systemImage: "magnifyingglass").frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("map.places")
                Button(app.text("My position", table: "Maps"), systemImage: "location.fill") { Task { await model.locate() } }
                    .labelStyle(.iconOnly).buttonStyle(MapButton()).disabled(model.isLocating)
                    .overlay { if model.isLocating { ProgressView() } }
                    .accessibilityIdentifier("map.locate")
                NavigationLink { MapOptions(model: model, packages: packages) } label: {
                    Label(app.text("Map and meeting points", table: "Maps"), systemImage: "square.3.layers.3d")
                }
                .labelStyle(.iconOnly).buttonStyle(MapButton())
                .accessibilityIdentifier("map.options")
            }
            // The circle of a large area is not visible, because it covers the complete map.
            if case .device = model.origin { Text(model.origin.text(app)).font(.caption).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("map.position") }
            Text(area.manifest.attribution + " · " + app.text("Data of \(app.day(area.manifest.published))", table: "Maps"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("map.attribution")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct MapButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(isEnabled ? Color.accentColor : .clear)
            .frame(width: 48, height: 48)
            .background(.regularMaterial, in: .circle)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.circle)
    }
}

/// The saved maps, the meeting points, and the origin of the data.
struct MapOptions: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let model: MapModel
    let packages: [InstalledPackage]

    var body: some View {
        List {
            Section(app.text("Saved maps", table: "Maps")) {
                ForEach(packages) { package in
                    let isOpen = model.area?.manifest == package.manifest
                    Button { Task { await model.open(packages, select: package.id) } } label: {
                        DetailLabel(title: package.manifest.title(app),
                                    detail: app.text("Data of \(app.day(package.manifest.published))", table: "Maps") + " · " + app.bytes(package.manifest.size),
                                    symbol: isOpen ? "checkmark.circle.fill" : "circle")
                    }
                    .accessibilityAddTraits(isOpen ? .isSelected : [])
                    .accessibilityIdentifier("map.area.\(package.id)")
                }
                NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView() }
            }
            Section(app.text("Meeting points")) {
                NavigationLink(app.text("Meeting points")) {
                    Group {
                        if let plan = session.household { PointsView(plan: plan) } else { UnlockView(tab: .map) }
                    }
                    .navigationTitle(app.text("Meeting points"))
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                }
                .accessibilityIdentifier("map.points")
            }
            if let area = model.area {
                Section {
                    Text(area.manifest.attribution)
                    LabeledContent(app.text("License", table: "Packages"), value: area.manifest.license)
                    LabeledContent(app.text("Date of the map", table: "Maps"), value: app.day(area.manifest.published))
                    if let date = area.places.date { LabeledContent(app.text("Date of the places", table: "Maps"), value: app.day(date)) }
                    Link(app.text("Source", table: "Packages"), destination: area.manifest.source)
                } header: {
                    Text(app.text("About this map", table: "Maps"))
                } footer: {
                    Text(app.text("Volunteers collect this data. A road, a path or a place can be missing, closed or in a different position. Follow the signs and the officials on site.", table: "Maps"))
                }
            }
        }
        .navigationTitle(app.text("Map"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

extension AppLocale {
    /// A date of a package, for example `2026-12-25`.
    func day(_ text: String) -> String {
        guard let date = try? Date(text, strategy: .iso8601.year().month().day()) else { return text }
        var style = Date.FormatStyle.dateTime.day().month().year().locale(locale)
        style.timeZone = .gmt
        return date.formatted(style)
    }

    func distance(_ meters: Double) -> String {
        Measurement(value: meters, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road).locale(locale))
    }
}
