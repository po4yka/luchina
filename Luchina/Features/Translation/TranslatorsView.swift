import SwiftUI
@preconcurrency import Translation

struct TranslatorLink: View {
    @Environment(\.appLocale) private var app
    let source: String
    let target: String

    var body: some View {
        NavigationLink {
            TranslatorsView(source: source, target: target)
        } label: {
            Label(app.text("Translators", table: "Travel"), systemImage: "slider.horizontal.3")
        }
        .accessibilityIdentifier("translation.engines")
    }
}

struct TranslatorsView: View {
    @Environment(\.appLocale) private var app
    let source: String
    let target: String
    var store = PackageStore.shared
    private let choices = TranslationChoices.shared
    @State private var apple = Translator.Pair.checking
    @State private var download: TranslationSession.Configuration?
    @State private var failed = false
    @Environment(\.scenePhase) private var phase

    private var routes: [TranslationRoute] { TranslationRoute.allCases.filter { $0.supports(source, target) } }
    private var primary: TranslationRoute { choices.primary(source, target) }
    private var pair: String { source.uppercased() + " → " + target.uppercased() }

    var body: some View {
        List {
            Section {
                picker(second: false)
                picker(second: true)
                if let preference = choices.preference(source, target), preference != primary {
                    Label(preference.name + " · " + app.text("Missing", table: "Travel"), systemImage: "exclamationmark.triangle")
                }
            } header: { Text(pair) } footer: {
                let delayed = routes.contains(where: { !$0.models.isEmpty })
                let delay = app.text("Large models can delay live translations. The original text appears first.", table: "Travel")
                Text(app.translationWarning + (delayed ? "\n" + delay : ""))
            }
            Section {
                ForEach(routes, id: \.self) { route in
                    let ready = route.ready(source, target, apple: apple)
                    VStack(alignment: .leading, spacing: 5) {
                        Label(route.name, systemImage: ready ? "checkmark.circle.fill" : "circle.dashed")
                            .foregroundStyle(ready ? Color.green : Color.primary)
                        Text(route.models.count == 2 ? "KA → EN → RU" : pair).font(.caption)
                        if route == .apple {
                            switch apple {
                            case .checking: ProgressView()
                            case .needsDownload:
                                Button(app.text("Download the languages", table: "Translation")) {
                                    failed = false
                                    download = .init(source: .init(identifier: source), target: .init(identifier: target))
                                }.disabled(download != nil)
                                if failed { Text(app.text("The download did not work.", table: "Notice")) }
                            case .unsupported: Text(app.text("No translation for this pair", table: "Translation"))
                            case .ready: Text(app.text("Installed. Works offline.", table: "Packages"))
                            }
                        } else {
                            Text(ready ? app.text("Installed. Works offline.", table: "Packages") : app.text("Missing", table: "Travel"))
                        }
                    }
                }
            } header: { Text(app.text("Offline check", table: "Travel")) }
            if routes.contains(where: { $0 != .apple }) {
                Section(app.text("Offline packages", table: "Packages")) {
                    if routes.contains(.opus) { TranslatorPackage(id: "opus.ka-" + target, store: store) }
                    ForEach(TravelModel.allCases.filter { model in routes.contains { $0.models.contains(model) } }, id: \.self) { model in
                        TranslatorPackage(id: model.id, store: store)
                    }
                    if store.trust.canDownload {
                        Button(app.text("Check for packages", table: "Packages")) { Task { await store.checkForPackages() } }
                            .disabled(store.check == .running)
                        if store.check == .running { ProgressView() }
                        if case let .failed(error) = store.check { Text(PackagesView.message(error, app)) }
                        if store.check == .done && !store.available.contains(where: { $0.type == .translation }) {
                            Text(app.text("There are no new packages.", table: "Packages"))
                        }
                    }
                    NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView(store: store) }
                }
            }
        }
        .navigationTitle(app.text("Translators", table: "Travel"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task(id: phase) { apple = await Translator.status(source, target) }
        .translationTask(download) { session in
            do { try await session.prepareTranslation() } catch { failed = !(error is CancellationError) }
            apple = await Translator.status(source, target)
            download = nil
        }
    }

    private func picker(second: Bool) -> some View {
        let title = second ? app.text("Second translator", table: "Travel") : app.text("Primary translator", table: "Travel")
        let options = routes.filter { $0.ready(source, target, apple: apple) && (!second || $0 != primary) }
        let selection = Binding<TranslationRoute?>(get: {
            choices.preference(source, target, second: second).flatMap { options.contains($0) ? $0 : nil }
        }, set: { choices.select($0, source, target, second: second) })
        return Picker(title, selection: selection) {
            Text(app.text("Automatic")).tag(TranslationRoute?.none)
            ForEach(options, id: \.self) { Text($0.name).tag(Optional($0)) }
        }
        .pickerStyle(.navigationLink)
        .accessibilityIdentifier(second ? "translator.second" : "translator.primary")
    }
}

struct TranslatorPackage: View {
    @Environment(\.appLocale) private var app
    let id: String
    let store: PackageStore

    var hideTitle = false

    static func size(_ id: String) -> Int64 {
        switch id {
        case "opus.ka-ru": 227643306
        case "opus.ka-en": 227200456
        default: TravelModel.allCases.first { $0.id == id }?.size ?? 0
        }
    }

    var body: some View {
        let model = TravelModel.allCases.first { $0.id == id }
        let installed = store.installed[id]?.manifest
        let available = store.available.first { $0.id == id }
        let title = model?.title ?? ("OPUS-MT · KA → " + id.suffix(2).uppercased())
        VStack(alignment: .leading, spacing: 6) {
            if !hideTitle { Text(title).font(.headline) }
            Text(app.bytes(available?.size ?? installed?.size ?? Self.size(id)) + " · " +
                 (model == nil ? "KA → " + id.suffix(2).uppercased() : model == .tbilisi ? "KA → EN" : "KA ↔ EN · KA ↔ RU · EN ↔ RU"))
                .font(.subheadline).foregroundStyle(.secondary)
            if let model {
                Text(app.text("Supported devices: an iPhone with at least \(model.memory) GB of memory.", table: "Answers")).font(.footnote)
                if !model.supported {
                    Label(app.text("This iPhone does not have enough memory for the language model.", table: "Answers"), systemImage: "exclamationmark.triangle")
                }
            }
            if installed == nil && available == nil && store.transfers[id] == nil { Text(app.text("Missing", table: "Travel")).font(.footnote) }
        }
        if let installed {
            NavigationLink(title + " · " + app.text("Installed", table: "Packages")) { PackageDetail(store: store, manifest: installed) }
        }
        if let transfer = store.transfers[id] { TransferRows(store: store, transfer: transfer) }
        if let available {
            NavigationLink(title + " · " + (installed == nil ? app.text("Available", table: "Packages") : app.text("Update available", table: "Packages"))) {
                PackageDetail(store: store, manifest: available)
            }
        }
    }
}

extension TravelModel {
    var supported: Bool { (Double(ProcessInfo.processInfo.physicalMemory) / Double(1 << 30)).rounded(.up) >= Double(memory) }
}

enum GeorgiaKit: String, CaseIterable {
    case compact, extended, maximum

    var ids: [String] {
        var ids = ["opus.ka-ru", "opus.ka-en"]
        if self != .compact { ids.append(TravelModel.translategemma.id) }
        if self == .maximum { ids += [TravelModel.tbilisi.id, TravelModel.madlad.id] }
        return ids
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .compact: app.text("Compact", table: "Travel")
        case .extended: app.text("Extended", table: "Experience")
        case .maximum: app.text("Maximum", table: "Travel")
        }
    }
}

struct GeorgiaTranslators: View {
    @Environment(\.appLocale) private var app
    let store: PackageStore
    @AppStorage("trip.GE.translators") private var kit = GeorgiaKit.compact
    @AppStorage("trip.GE.custom") private var custom = ""
    private var selected: Set<String> { custom.isEmpty ? Set(kit.ids) : Set(custom.split(separator: ",").map(String.init)) }
    private var downloads: [PackageManifest] { store.available.filter { selected.contains($0.id) && AnswerModels.canDownload($0) } }

    var body: some View {
        List {
            Section {
                ForEach(GeorgiaKit.allCases, id: \.self) { set in
                    Button {
                        kit = set
                        custom = ""
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(set.title(app)).font(.headline).foregroundStyle(.primary)
                            Label(app.bytes(set.ids.reduce(0) { $0 + size($1) }),
                                  systemImage: kit == set && custom.isEmpty ? "checkmark.circle.fill" : "circle")
                                .font(.subheadline).monospacedDigit()
                        }
                    }
                    .accessibilityAddTraits(kit == set && custom.isEmpty ? .isSelected : [])
                    .accessibilityIdentifier("translation.kit." + set.rawValue)
                }
            } header: {
                Text(app.regionName("GE"))
            } footer: { Text(app.translationWarning) }
            ForEach(GeorgiaKit.maximum.ids, id: \.self) { id in
                Section {
                    Toggle(isOn: Binding(get: { selected.contains(id) }, set: { enabled in
                        var ids = selected
                        if enabled { ids.insert(id) } else { ids.remove(id) }
                        custom = "," + ids.sorted().joined(separator: ",")
                    })) {
                        Text(TravelModel.allCases.first { $0.id == id }?.title ?? "OPUS-MT · KA → " + id.suffix(2).uppercased())
                    }
                    .accessibilityIdentifier("kit." + id)
                    TranslatorPackage(id: id, store: store, hideTitle: true)
                }
            }
            Section {
                let amount = downloads.reduce(Int64(0)) { $0 + $1.size }
                LabeledContent(app.text("Size", table: "Packages"), value: app.bytes(selected.reduce(0) { $0 + size($1) }))
                LabeledContent(app.text("Free space", table: "Packages"), value: app.bytes(store.freeSpace))
                if store.trust.canDownload {
                    Button(app.text("Check for packages", table: "Packages")) { Task { await store.checkForPackages() } }
                        .disabled(store.check == .running)
                    if store.check == .running { ProgressView() }
                    if case let .failed(error) = store.check { Text(PackagesView.message(error, app)) }
                }
                if !downloads.isEmpty {
                    let enough = amount + PackageStore.reserve <= store.freeSpace
                    Toggle(app.text("Use mobile data", table: "Packages"), isOn: Binding(get: { store.cellular }, set: { store.setCellular($0) }))
                    if !enough { Text(app.text("There is not enough free space.", table: "Packages")) }
                    ForEach(downloads.sorted { $0.id < $1.id }) { item in Text(item.title(app)).font(.footnote) }
                    Button((store.cellular ? app.text("Download with Wi-Fi or mobile data", table: "Packages") : app.text("Download with Wi-Fi", table: "Packages")) + " · " + app.bytes(amount)) {
                        for item in downloads { store.start(item.id) }
                    }.disabled(!enough)
                }
                NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView(store: store) }
            } footer: {
                Text(app.text("When this is off, downloads use only Wi-Fi. They continue after you leave the app. The server can see your IP address and the selected package.", table: "Packages"))
            }
        }
        .navigationTitle(app.text("Translators", table: "Travel"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private func size(_ id: String) -> Int64 {
        store.offers[id]?.size ?? store.installed[id]?.manifest.size ?? TranslatorPackage.size(id)
    }
}
