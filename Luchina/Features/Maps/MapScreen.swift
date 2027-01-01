import SwiftUI

/// The map and the places are public data, so they work with a locked plan. Only the meeting points need an unlocked plan.
struct MapScreen: View {
    private enum Panel: Identifiable {
        case places, kind(PlaceKind), place(Place), route(Destination), steps, tracks
        var id: String {
            switch self {
            case .places, .kind: ""
            case let .place(place): place.id
            case .route: "route"
            case .steps: "steps"
            case .tracks: "tracks"
            }
        }
    }

    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(Session.self) private var session
    let model: MapModel
    var store = PackageStore.shared
    var navigator = Navigator.shared
    @State private var panel: Panel?

    private var packages: [InstalledPackage] {
        store.installed.values.filter { $0.manifest.type == .map }.sorted { $0.manifest.title(app).localizedStandardCompare($1.manifest.title(app)) == .orderedAscending }
    }

    private var imagePackages: [InstalledPackage] { store.installed.values.filter { $0.manifest.type == .images } }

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
        .task(id: imagePackages.map { $0.manifest.id + "/\($0.manifest.version)" }.sorted()) { await model.openImages(imagePackages) }
    }

    private func empty(title: String, detail: String, symbol: String) -> some View {
        List {
            if navigator.isActive { Section { GuidancePanel(navigator: navigator) } }
            Section {
                DetailLabel(title: title, detail: detail, symbol: symbol, color: symbol == "map" ? .blue : .orange).accessibilityIdentifier("map.empty")
                NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView() }.accessibilityIdentifier("map.packages")
                if packages.count > 1 {
                    NavigationLink(app.text("Saved maps", table: "Maps")) { MapOptions(model: model, packages: packages) }
                }
                // A track needs no map.
                NavigationLink(app.text("Tracks", table: "Navigation")) { TracksView(navigator: navigator) }.accessibilityIdentifier("map.tracks")
            }
            if let plan = session.household {
                PointSections(plan: plan)
            } else {
                Section(app.text("Meeting points")) {
                    // The view has its own margins. With the row margins, long words break on a small iPhone.
                    UnlockView(tab: .map).listRowInsets(.horizontal, 0)
                }
            }
        }
    }

    private func map(_ area: SavedArea, _ glyphs: String?) -> some View {
        MapCanvas(area: area, glyphs: glyphs, model: model, pins: MapPin.visible(in: session) + (marked.map { [MapPin(name: $0.name ?? "", coordinate: $0.coordinate)] } ?? []),
                  destination: destination, line: line, live: navigator.fix, track: track) { panel = .place($0) }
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
            .task(id: model.routeQuery) { await model.findRoute() }
            .onChange(of: isOpen, initial: true) {
                if !isOpen {
                    model.forgetPrivateRoute()
                }
            }
            .onChange(of: navigator.fix) { _, fix in if let fix { model.follow(fix.coordinate) } }
            .onChange(of: navigator.back != nil) { _, runs in if runs { model.follows = true } }
            .onChange(of: track.isEmpty, initial: true) { _, isEmpty in if !isEmpty { model.showPrivatePins() } }
            .onChange(of: MapPin.visible(in: session).isEmpty, initial: true) { _, isEmpty in
                if !isEmpty { model.showPrivatePins() }
            }
            .onChange(of: model.opening, initial: true) { _, opening in
                switch opening {
                case nil: return
                case let .places(kind): panel = .kind(kind)
                case let .route(destination): if isOpen || !destination.isPrivate { panel = .route(destination) }
                case let .point(destination): if isOpen || !destination.isPrivate { model.mark(destination) }
                }
                model.opening = nil
            }
            .sheet(item: $panel) { item in
                NavigationStack {
                    Group {
                        switch item {
                        case .places: PlacesView(model: model, area: area) { panel = nil }
                        case let .kind(kind):
                            // This screen tells that the list of places cannot be read.
                            if area.placesFailed { PlacesView(model: model, area: area) { panel = nil } }
                            else { PlaceList(model: model, area: area, kind: kind) { panel = nil } }
                        case let .place(place): PlaceView(model: model, area: area, place: place) { panel = nil }
                        case .tracks:
                            TracksView(navigator: navigator, show: { track in
                                model.showPrivate(track.points.map(\.coordinate))
                                (navigator.shown, panel) = (track, nil)
                            }, close: { panel = nil })
                        case .steps: StepsView(navigator: navigator, area: area)
                        case let .route(destination):
                            if area.routes != nil {
                                RouteView(model: model, area: area, destination: destination) { panel = nil }
                            } else {
                                List { RouteLink(model: model, area: area, destination: destination, title: "") { panel = nil } }
                                    .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                            }
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(app.text("Close"), systemImage: "xmark") { panel = nil }.accessibilityIdentifier("places.close")
                        }
                    }
                }
                // The names of the meeting points must not be in the image of the app switcher.
                .overlay { if phase != .active { PrivacyCover() } }
                .presentationDetents(item.id.isEmpty ? [.large] : [.medium, .large])
            }
    }

    private var isOpen: Bool { session.household != nil && !session.hidden }

    /// A route to a meeting point is visible only with an unlocked plan.
    private var destination: Destination? {
        guard let destination = navigator.drive?.destination ?? model.destination, isOpen || !destination.isPrivate else { return nil }
        return destination
    }

    private var marked: Destination? { model.marked.flatMap { isOpen || !$0.isPrivate ? $0 : nil } }

    /// The way back, the line that is recorded, or a saved track. All of them need an unlocked plan.
    private var track: [[CLLocationCoordinate2D]] {
        guard isOpen else { return [] }
        if let back = navigator.back { return back.parts }
        let track = navigator.recorded.map { Track(id: UUID(), points: $0) } ?? navigator.shown
        guard let track else { return [] }
        return track.parts.map { $0.map(\.coordinate) }
    }

    private var line: [CLLocationCoordinate2D] {
        if let drive = navigator.drive { return isOpen || !drive.destination.isPrivate ? drive.guide.route.line : [] }
        if destination != nil, case let .found(route) = model.route { return route.line }
        return []
    }

    private var zoomButtons: some View {
        VStack(spacing: 12) {
            // At accessibility sizes, the map has no space for a third button. The options have the switch.
            if model.areaImages != nil, !textSize.isAccessibilitySize {
                Button(app.text("Satellite images", table: "Maps"), systemImage: model.showsImages ? "photo.fill" : "photo") {
                    model.showsImages.toggle()
                }
                .accessibilityAddTraits(model.showsImages ? .isSelected : [])
                .accessibilityIdentifier("map.images")
            }
            Button(app.text("Zoom in", table: "Maps"), systemImage: "plus") { model.zoom(by: 1) }.accessibilityIdentifier("map.zoomIn")
            Button(app.text("Zoom out", table: "Maps"), systemImage: "minus") { model.zoom(by: -1) }.accessibilityIdentifier("map.zoomOut")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(MapButton())
        .padding(.trailing, 12)
    }

    /// During a guidance or a recording, the live position is there already.
    private func locate() {
        guard let fix = navigator.fix else {
            Task { await model.locate() }
            return
        }
        model.follows = true
        model.follow(fix.coordinate)
    }

    private func noticeText(_ area: SavedArea, _ glyphs: String?) -> String? {
        if model.drawingFailed {
            area.placesFailed ? app.text("A part of the map could not be drawn.", table: "Maps")
                : app.text("A part of the map could not be drawn. The list of places still works.", table: "Maps")
        } else if model.locationFailed {
            app.text("Your position is not available. Touch and hold the map to select a point.", table: "Maps")
        } else if model.isOutside {
            app.text("Your position is outside this map.", table: "Maps")
        } else if marked != nil, model.isMarkOutside {
            app.text("This position is outside the open map. Select another saved map, or use the coordinates.", table: "Location")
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
            if let marked, marked != destination { markBar(marked) }
            if navigator.hasPanel {
                GuidancePanel(navigator: navigator, openSteps: { panel = .steps }, openTracks: { panel = .tracks })
            }
            if let destination, navigator.drive == nil { routeBar(destination) }
            if isOpen, navigator.shown != nil, navigator.back == nil, navigator.recorded == nil {
                Button(app.text("Hide the track", table: "Navigation"), systemImage: "eye.slash") { navigator.shown = nil }.accessibilityIdentifier("track.hide")
            }
            HStack(spacing: 12) {
                Button { panel = .places } label: {
                    // On a small iPhone with large text, the word has space only without the symbol. A long word gets smaller.
                    Group {
                        if textSize.isAccessibilitySize {
                            Text(app.text("Places", table: "Maps"))
                        } else {
                            Label(app.text("Places", table: "Maps"), systemImage: "magnifyingglass")
                        }
                    }
                    .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("map.places")
                Button(app.text("My position", table: "Maps"), systemImage: "location.fill") { locate() }
                    .labelStyle(.iconOnly).buttonStyle(MapButton()).disabled(model.isLocating)
                    .overlay { if model.isLocating { ProgressView() } }
                    .accessibilityIdentifier("map.locate")
                Button(app.text("Tracks", table: "Navigation"), systemImage: "point.bottomleft.forward.to.point.topright.scurvepath") { panel = .tracks }
                    .labelStyle(.iconOnly).buttonStyle(MapButton())
                    .accessibilityIdentifier("map.tracks")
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
                // Two sources below the map need space. The options show both in the full text size.
                .dynamicTypeSize(...(model.images == nil ? .accessibility5 : .accessibility1))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("map.attribution")
            if let images = model.images?.manifest {
                Text(app.text("Satellite images: \(images.attribution) (up to \(app.day(images.published))). They do not show the present situation.", table: "Maps"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("map.images.attribution")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

extension MapScreen {
    /// The name has the time of the position. A tap opens the route.
    fileprivate func markBar(_ destination: Destination) -> some View {
        HStack(spacing: 12) {
            Button {
                Task {
                    // The middle of the map is the position itself, so it is not a start.
                    if model.origin == .center { await model.locate() }
                    panel = .route(destination)
                }
            } label: {
                Label(destination.name ?? "", systemImage: "arrow.triangle.turn.up.right.diamond.fill").frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .disabled(model.isLocating)
            .accessibilityHint(app.text("Route to the selected point", table: "Maps"))
            .accessibilityIdentifier("map.mark")
            Button(app.text("Remove the position from the map", table: "Location"), systemImage: "xmark") { model.removeMark() }
                .labelStyle(.iconOnly).buttonStyle(MapButton())
                .accessibilityIdentifier("map.mark.remove")
        }
    }

    fileprivate func routeBar(_ destination: Destination) -> some View {
        HStack(spacing: 12) {
            Button { panel = .route(destination) } label: {
                Label {
                    if case let .found(route) = model.route {
                        Text(app.distance(route.meters) + " · " + app.duration(route.seconds))
                    } else if case .failed = model.route {
                        Text(app.text("No route", table: "Maps"))
                    } else {
                        Text(app.text("Finding a route…", table: "Maps"))
                    }
                } icon: { Image(systemName: model.mode == .walking ? "figure.walk" : "car.fill") }
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("map.route")
            Button(app.text("Remove the route", table: "Maps"), systemImage: "xmark") { model.removeRoute() }
                .labelStyle(.iconOnly).buttonStyle(MapButton())
                .accessibilityIdentifier("map.route.remove")
        }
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
    @Bindable var model: MapModel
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
            if let images = model.areaImages?.manifest {
                Section {
                    Toggle(app.text("Satellite images", table: "Maps"), isOn: $model.showsImages).accessibilityIdentifier("map.options.images")
                    Text(app.text("Satellite images: \(images.attribution) (up to \(app.day(images.published))). They do not show the present situation.", table: "Maps"))
                    LabeledContent(app.text("License", table: "Packages"), value: images.license)
                    Link(app.text("Source", table: "Packages"), destination: images.source)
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
