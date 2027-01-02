import SwiftUI
@preconcurrency import Translation

extension Tool {
    static let travel = Tool(id: "travel", symbol: "suitcase",
                             title: { $0.text("Prepare for a trip", table: "Travel") },
                             detail: { [$0.text("Offline packages", table: "Packages"), $0.text("Translation", table: "Translation"), $0.text("Map")].joined(separator: " · ") },
                             terms: { $0.regionName("GE") + " TinyLID TinyASR OPUS-MT TranslateGemma Tbilisi AI Lab MADLAD OCR Tesseract" },
                             screen: { AnyView(TravelView()) })
}

struct TravelView: View {
    @Environment(\.appLocale) private var app
    @AppStorage("appLocale") private var identifier = ""
    @State private var query = ""

    private var saved: [String] { (AppLocale(identifier: identifier) ?? app).travelRegions }

    private var matches: [String] {
        AppLocale.regions.filter { code in
            !saved.contains(code) && (query.isEmpty || app.regionName(code).localizedStandardContains(query) || code.lowercased() == query.lowercased())
        }.sorted { first, second in
            if first == "GE" || second == "GE" { return first == "GE" && second != "GE" }
            return app.regionName(first).localizedStandardCompare(app.regionName(second)) == .orderedAscending
        }
    }

    var body: some View {
        List {
            if !saved.isEmpty, query.isEmpty {
                Section(app.text("Saved countries")) {
                    ForEach(saved, id: \.self) { row($0) }
                }
            }
            Section {
                ForEach(query.isEmpty ? matches : saved.filter { app.regionName($0).localizedStandardContains(query) } + matches, id: \.self) { row($0) }
            } header: {
                Text(app.text("Country or region"))
            } footer: {
                Text(app.text("Swipe a country to save or remove it from your travel list."))
            }
        }
        .searchable(text: $query, prompt: Text(app.text("Country or region")))
        .navigationTitle(app.text("Prepare for a trip", table: "Travel"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private func row(_ code: String) -> some View {
        NavigationLink {
            TravelPreparation(region: code)
        } label: {
            Label(app.regionName(code), systemImage: saved.contains(code) ? "star.fill" : "globe")
        }
        .accessibilityIdentifier("travel." + code)
        .swipeActions {
            let included = saved.contains(code)
            Button(included ? app.text("Remove") : app.text("Save"), systemImage: included ? "star.slash" : "star") {
                var settings = AppLocale(identifier: identifier) ?? app
                settings.travelRegions = included ? saved.filter { $0 != code } : saved + [code]
                identifier = settings.identifier
            }
        }
    }
}

struct TravelPlan {
    enum Level: String, CaseIterable { case basic, travel, residence }

    let region: String
    let source: String
    let target: String
    let level: Level

    static func suggestion(_ region: String) -> String {
        Locale.Language(identifier: Locale.Language(identifier: "und-" + region).maximalIdentifier).languageCode?.identifier ?? "en"
    }

    func includes(_ package: PackageManifest) -> Bool {
        let languages = package.languages ?? []
        switch package.type {
        case .map: return package.regions?.contains(region) == true
        case .speech: return languages.contains(source) || languages.contains(target)
        case .languageID: return true
        case .translation: return package.memory == nil && (languages == [source, target] || languages == [target, source])
        case .ocr: return languages == [source]
        case .images: return package.regions?.contains(region) == true
        default: return false
        }
    }

    func suggested(_ package: PackageManifest) -> Bool {
        guard includes(package) else { return false }
        switch package.type {
        case .map, .languageID: return level != .basic
        case .speech: return level == .residence || package.languages?.contains(source) == true
        case .translation: return level == .residence || package.languages?.first == source
        case .images: return level == .residence
        case .ocr: return true
        default: return false
        }
    }
}

struct TravelPreparation: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var textSize
    let region: String
    var store = PackageStore.shared
    @AppStorage private var local: String
    @AppStorage private var preferred: String
    @AppStorage private var level: TravelPlan.Level
    @State private var overrides: [String: Bool] = [:]
    @State private var voice: Bool?
    @State private var map: SavedArea?
    @State private var translator = Translator.appleOnly()
    @State private var systemLanguages: [String] = []
    @State private var checkedFiles = Set<String>()
    @State private var checking = true
    @State private var checkedLanguages: [String] = []
    @State private var revision = 0

    init(region: String, store: PackageStore = .shared) {
        self.region = region
        self.store = store
        _local = AppStorage(wrappedValue: TravelPlan.suggestion(region), "trip.local." + region)
        _preferred = AppStorage(wrappedValue: "", "trip.target." + region)
        _level = AppStorage(wrappedValue: .travel, "trip.level." + region)
    }

    private var target: String { preferred.isEmpty ? app.language.rawValue : preferred }
    private var plan: TravelPlan { TravelPlan(region: region, source: local, target: target, level: level) }
    private var offers: [PackageManifest] { store.available.filter(plan.includes).sorted { $0.id < $1.id } }
    private var selected: [PackageManifest] { offers.filter { overrides[$0.id] ?? plan.suggested($0) } }
    private var installed: [InstalledPackage] { store.installed.values.filter { plan.includes($0.manifest) }.sorted { $0.id < $1.id } }
    private var languages: [String] {
        SpeechModels.languages.union(systemLanguages + Phrasebook.bundled.available + [local, target]).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
    }

    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    var body: some View {
        List {
            preferences
            Section {
                if region == "GE" {
                    NavigationLink {
                        GeorgiaTranslators(store: store)
                    } label: {
                        DetailLabel(title: app.text("Translators", table: "Travel") + " · " + app.regionName("GE"),
                                    detail: GeorgiaKit.allCases.map { $0.title(app) }.joined(separator: " · "), symbol: "suitcase")
                    }.accessibilityIdentifier("travel.translators")
                }
                CameraTranslationLink(source: local, target: target)
                if local != target { TranslatorLink(source: local, target: target) }
            }
            readiness
            downloads
            Section {
                NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView(store: store) }
                NavigationLink(app.text("Spoken announcements", table: "Speech")) { Tool.announcements.screen() }
                NavigationLink(app.text("Read a notice", table: "Notice")) { NoticeView() }
                NavigationLink(app.text("Translation", table: "Translation")) { TranslationView(source: local, target: target) }
                NavigationLink(app.text("Phrasebook", table: "Phrasebook")) { PhrasebookView(destination: local, region: region) }
                    .accessibilityIdentifier("travel.phrasebook")
            }
        }
        .navigationTitle(app.regionName(region))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task { systemLanguages = await Translator.systemLanguages() }
        .task(id: [local, target, String(revision)] + installed.map { $0.folder.path() }) { await check() }
        .onChange(of: [local, target, level.rawValue]) { overrides = [:] }
        .onChange(of: phase) { if $1 == .active { revision += 1 } }
        .translationTask(translator.download) { session in
            await translator.finishDownload { try await session.prepareTranslation() }
        }
    }

    private var preferences: some View {
        Section {
            Picker(app.text("From", table: "Translation"), selection: $local) { choices }
                .accessibilityIdentifier("travel.source")
            Picker(app.text("To", table: "Translation"), selection: Binding(get: { target }, set: { preferred = $0 })) { choices }
            Picker(app.text("Offline packages", table: "Packages"), selection: $level) {
                Text(app.text("Basic", table: "Travel")).tag(TravelPlan.Level.basic)
                Text(app.text("Travel", table: "Travel")).tag(TravelPlan.Level.travel)
                Text(app.text("Residence", table: "Travel")).tag(TravelPlan.Level.residence)
            }
        }
        .pickerStyle(.navigationLink)
    }

    private var choices: some View {
        ForEach(languages, id: \.self) { Text(name($0)).tag($0) }
    }

    private func ready(_ type: PackageManifest.Kind) -> Bool {
        installed.contains { $0.manifest.type == type && checkedFiles.contains($0.id) && ($0.manifest.languages?.contains(local) ?? true) }
    }

    private func line(_ title: String, _ state: Bool) -> some View {
        let value = state ? app.text("Available") : app.text("Missing", table: "Travel")
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text(title)
            if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
            HStack(spacing: 5) {
                Image(systemName: state ? "checkmark.circle.fill" : "minus.circle").accessibilityHidden(true)
                Text(value)
            }
            .foregroundStyle(state ? Color.green : Color.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var readiness: some View {
        Section {
            if checking && checkedLanguages != [local, target] {
                ProgressView(app.text("Checking…"))
            } else {
                line("TinyLID", ready(.languageID))
                line(app.text("Speech recognition", table: "Speech"), ready(.speech))
                if local != target {
                    let primary = TranslationChoices.shared.primary(local, target)
                    if !primary.models.isEmpty { line(primary.name, primary.ready(local, target, apple: translator.pair)) }
                    if Translator.hasPackage(local, target) {
                        line("OPUS-MT", ready(.translation))
                    }
                    if Translator.package(local, target) == nil && (!Translator.hasPackage(local, target) || translator.pair != .unsupported) {
                        line("Apple Translation", translator.pair == .ready)
                    }
                    if translator.pair == .needsDownload {
                        Button(app.text("Download the languages", table: "Translation")) { translator.startDownload() }
                            .disabled(translator.download != nil)
                    }
                    if translator.downloadFailed { Text(app.text("The download did not work.", table: "Notice")) }
                } else {
                    Text(app.text("Select two different languages.", table: "Translation"))
                }
                line("OCR · " + (ready(.ocr) ? "Tesseract" : "Vision"), ready(.ocr) || RecognizedLanguages.codes.contains(local))
                line(app.text("Read aloud"), voice == true)
                line(app.text("Phrasebook", table: "Phrasebook"), Phrasebook.bundled.available.contains(local))
                line(app.text("Map"), map != nil)
                line(app.text("Addresses", table: "Navigation"), map?.addresses != nil)
                line(app.text("Routes", table: "Travel"), map?.routes != nil)
                if let map { Text(app.day(map.manifest.published)).font(.caption) }
                Button {
                    revision += 1
                } label: {
                    HStack {
                        Text(app.text("Check again"))
                        if checking { ProgressView() }
                    }
                }
                .disabled(checking)
                .accessibilityIdentifier("travel.checkLocal")
            }
        } header: {
            Text(app.text("Offline check", table: "Travel"))
        } footer: {
            Text(app.translationWarning)
        }
    }

    private var downloads: some View {
        let size = selected.reduce(Int64(0)) { $0 + $1.size }
        let enough = store.freeSpace >= size + PackageStore.reserve
        return Section {
            if store.trust.canDownload {
                Button(app.text("Check for packages", table: "Packages")) { Task { await store.checkForPackages() } }
                    .disabled(store.check == .running).accessibilityIdentifier("travel.catalog")
                if store.check == .running { ProgressView(app.text("Checking…")) }
                if case let .failed(error) = store.check { Text(PackagesView.message(error, app)) }
                if store.check == .done && offers.isEmpty { Text(app.text("There are no new packages.", table: "Packages")) }
            } else { Text(app.text("Downloads are not open yet", table: "Packages")) }
            Toggle(app.text("Use mobile data", table: "Packages"), isOn: Binding(get: { store.cellular }, set: { store.setCellular($0) }))
            ForEach(offers) { item in
                Toggle(isOn: Binding(get: { overrides[item.id] ?? plan.suggested(item) }, set: { overrides[item.id] = $0 })) {
                    VStack(alignment: .leading) {
                        Text(item.title(app))
                        Text(app.bytes(item.size) + (plan.suggested(item) ? "" : " · " + app.text("Optional"))).font(.caption)
                    }
                }
            }
            LabeledContent(app.text("Size", table: "Packages"), value: app.bytes(size))
            LabeledContent(app.text("Free space", table: "Packages"), value: app.bytes(store.freeSpace))
            if !selected.isEmpty {
                if !enough { Text(app.text("There is not enough free space.", table: "Packages")) }
                Button(store.cellular ? app.text("Download with Wi-Fi or mobile data", table: "Packages") : app.text("Download with Wi-Fi", table: "Packages")) {
                    for package in selected { store.start(package.id) }
                }.disabled(!enough).accessibilityIdentifier("travel.download")
            }
            ForEach(store.transfers.values.filter { plan.includes($0.manifest) }.sorted { $0.manifest.id < $1.manifest.id }, id: \.manifest.id) {
                TransferRows(store: store, transfer: $0)
            }
            ForEach(installed) { package in
                NavigationLink(package.manifest.title(app)) { PackageDetail(store: store, manifest: package.manifest) }
            }
        } header: {
            Text(app.text("Offline packages", table: "Packages"))
        } footer: {
            Text(app.text("When this is off, downloads use only Wi-Fi. They continue after you leave the app. The server can see your IP address and the selected package.", table: "Packages"))
        }
    }

    private func check() async {
        checking = true
        let packages = installed
        async let files = Self.verify(packages)
        await translator.check(local, target)
        let found = await PhraseSpeaker.voice(for: local)
        let valid = await files
        guard !Task.isCancelled else { return }
        voice = found != nil
        (checkedFiles, map) = valid
        checkedLanguages = [local, target]
        checking = false
    }

    @concurrent private static func verify(_ packages: [InstalledPackage]) async -> (Set<String>, SavedArea?) {
        var checked = Set<String>()
        var map: SavedArea?
        for package in packages {
            if Task.isCancelled { break }
            guard package.manifest.files.allSatisfy({ file in
                guard let url = package.url(file.path), let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return false }
                return Int64(size) == file.size
            }) else { continue }
            if package.manifest.type == .map, map == nil { map = try? SavedArea(package) }
            checked.insert(package.id)
        }
        return (checked, map)
    }
}
