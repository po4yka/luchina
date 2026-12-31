import Network
import SwiftUI

/// Public packages. This screen shows no private data and works with a locked plan.
struct PackagesView: View {
    @Environment(\.appLocale) private var app
    var store = PackageStore.shared
    @State private var removal: Removal?
    @State private var query = ""

    private struct Removal: Identifiable {
        let id: String
        let name: String
        var unreadable = false
    }

    var body: some View {
        List {
            if !store.trust.canDownload {
                Section {
                    DetailLabel(title: app.text("Downloads are not open yet", table: "Packages"),
                                detail: app.text("This version of the app has no trusted signing key and refuses every package. The built-in guides and tools work without packages.", table: "Packages"),
                                symbol: "lock.slash", color: .orange)
                        .accessibilityIdentifier("packages.closed")
                }
            }
            // A row and not an overlay, because large text would cover the actions.
            if store.trust.canDownload, store.check == .none, store.installed.isEmpty, store.transfers.isEmpty, store.unreadable.isEmpty {
                Section {
                    ContentUnavailableView(app.text("No packages", table: "Packages"), systemImage: "shippingbox",
                                           description: Text(app.text("Check for packages when you have a connection.", table: "Packages")))
                }
            }
            if !store.transfers.isEmpty {
                Section(app.text("Downloads", table: "Packages")) {
                    ForEach(sorted(store.transfers.values.map(\.manifest))) { manifest in
                        if let transfer = store.transfers[manifest.id] { TransferRows(store: store, transfer: transfer) }
                    }
                }
            }
            let installed = store.installed.values.map(\.manifest).filter { $0.matches(query, app) }
            if !installed.isEmpty || !store.unreadable.isEmpty {
                Section(app.text("Installed", table: "Packages")) {
                    ForEach(sorted(installed)) { manifest in
                        link(manifest, detail: app.text("Installed. Works offline.", table: "Packages"), symbol: "checkmark.circle.fill", color: .green)
                            .swipeActions { removeButton(manifest.id, manifest.title(app)) }
                    }
                    ForEach(store.unreadable.sorted(), id: \.self) { id in
                        DetailLabel(title: id, detail: app.text("The app cannot use this package. Remove it and download it again.", table: "Packages"),
                                    symbol: "exclamationmark.triangle.fill", color: .orange)
                        Button(app.text("Remove"), systemImage: "trash", role: .destructive) { removal = Removal(id: id, name: id, unreadable: true) }
                    }
                }
            }
            if store.trust.canDownload { catalog }
        }
        .navigationTitle(app.text("Offline packages", table: "Packages"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .searchable(text: $query, prompt: app.text("Country or package", table: "Packages"))
        .confirmationDialog(removal.map { app.text("Remove \($0.name)?", table: "Packages") } ?? "", isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
                            titleVisibility: .visible, presenting: removal) { item in
            Button(app.text("Remove"), role: .destructive) {
                if item.unreadable { store.removeUnreadable(item.id) } else { store.remove(item.id) }
            }
        } message: { _ in
            Text(app.text("The files are deleted. You need a connection to download them again.", table: "Packages"))
        }
    }

    @ViewBuilder private var catalog: some View {
        Section {
            Button(app.text("Check for packages", table: "Packages")) { Task { await store.checkForPackages() } }
                .disabled(store.check == .running)
                .accessibilityIdentifier("packages.check")
            switch store.check {
            case .running:
                ProgressView(app.text("Checking…"))
            case let .failed(error):
                DetailLabel(title: app.text("The list is not available", table: "Packages"), detail: Self.message(error, app), symbol: "wifi.exclamationmark", color: .orange)
                    .accessibilityIdentifier("packages.check.failed")
            case .none, .done:
                EmptyView()
            }
            if store.check == .done, available.isEmpty {
                Text(app.text("There are no new packages.", table: "Packages")).foregroundStyle(.secondary)
            } else if !query.isEmpty, groups.isEmpty {
                Text(app.text("No results")).foregroundStyle(.secondary)
            }
            if store.refused > 0 {
                Text(app.text("Refused because the signature or the content is not correct — \(store.refused)", table: "Packages")).foregroundStyle(.secondary)
            }
            if store.needNewerApp > 0 {
                Text(app.text("Need a newer version of the app — \(store.needNewerApp)", table: "Packages")).foregroundStyle(.secondary)
            }
        }
        ForEach(groups) { group in
            Section(group.title(app)) {
                ForEach(sorted(group.manifests)) { manifest in
                    link(manifest, detail: store.installed[manifest.id] == nil ? app.text("Available", table: "Packages") : app.text("Update available", table: "Packages"), symbol: "arrow.down.circle", color: .blue)
                }
            }
        }
        Section {
            Toggle(app.text("Use mobile data", table: "Packages"), isOn: Binding(get: { store.cellular }, set: { store.setCellular($0) }))
                .accessibilityIdentifier("packages.cellular")
            LabeledContent(app.text("Free space", table: "Packages"), value: app.bytes(store.freeSpace))
        } footer: {
            Text(app.text("When this is off, downloads use only Wi-Fi. They continue after you leave the app. The server can see your IP address and the selected package.", table: "Packages"))
        }
    }

    private var available: [PackageManifest] { store.available }
    private var groups: [PackageGroup] { PackageGroup.all(available.filter { $0.matches(query, app) }, app) }

    private func sorted(_ manifests: [PackageManifest]) -> [PackageManifest] {
        manifests.sorted { $0.title(app).localizedStandardCompare($1.title(app)) == .orderedAscending }
    }

    private func link(_ manifest: PackageManifest, detail: String, symbol: String, color: Color) -> some View {
        NavigationLink {
            PackageDetail(store: store, manifest: manifest)
        } label: {
            DetailLabel(title: manifest.title(app), detail: detail + " " + app.bytes(manifest.size), symbol: symbol, color: color)
        }
        .accessibilityIdentifier("package.\(manifest.id)")
    }

    private func removeButton(_ id: String, _ name: String) -> some View {
        Button(app.text("Remove"), systemImage: "trash", role: .destructive) { removal = Removal(id: id, name: name) }
    }

    static func message(_ error: PackageError, _ app: AppLocale) -> String {
        switch error {
        case .untrusted: app.text("The signature is not from a trusted key. Nothing was installed.", table: "Packages")
        case .invalid, .otherPackage: app.text("The package description is not correct. Nothing was installed.", table: "Packages")
        case .needsNewerApp: app.text("This package needs a newer version of the app.", table: "Packages")
        case .notNewer: app.text("The installed version is the same or newer.", table: "Packages")
        case .damaged: app.text("A file is damaged or was changed on the server. Nothing was installed.", table: "Packages")
        case .noSpace: app.text("There is not enough free space.", table: "Packages")
        case .offline: app.text("There is no connection. Check Wi-Fi or allow mobile data.", table: "Packages")
        case .server: app.text("The server does not respond correctly. Try again later.", table: "Packages")
        case .storage: app.text("The files could not be saved on this iPhone.", table: "Packages")
        }
    }
}

/// The progress and the actions of one download.
struct TransferRows: View {
    @Environment(\.appLocale) private var app
    let store: PackageStore
    let transfer: PackageStore.Transfer
    @State private var path: NWPath?

    private var reachable: Bool {
        path.map { $0.status == .satisfied && (store.cellular || !($0.isExpensive || $0.isConstrained)) } ?? true
    }

    var body: some View {
        let id = transfer.manifest.id
        VStack(alignment: .leading, spacing: 8) {
            Text(transfer.manifest.title(app)).font(.headline)
            if transfer.state == .checking {
                ProgressView(app.text("Checking and installing…", table: "Packages"))
            } else {
                ProgressView(value: Double(transfer.total), total: Double(transfer.manifest.size)) {
                    Text(status(transfer.state)).font(.subheadline)
                } currentValueLabel: {
                    Text(app.text("\(app.bytes(transfer.total)) of \(app.bytes(transfer.manifest.size))", table: "Packages")).font(.footnote)
                }
            }
            if transfer.state == .paused, EnergyStore.shared.lowPower {
                Text(app.text("Low power mode is on and pauses downloads when it starts. You can resume this download.", table: "Packages")).font(.footnote)
            }
            if store.installed[id] != nil {
                Text(app.text("The installed version still works.", table: "Packages")).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("transfer.\(id)")
        .task {
            // Only observes the state of the connection. It sends nothing.
            for await next in NWPathMonitor() { path = next }
        }
        switch transfer.state {
        case .checking:
            EmptyView()
        case .downloading:
            Button(app.text("Pause", table: "Packages"), systemImage: "pause.fill") { store.pause(id) }.accessibilityIdentifier("transfer.pause")
        case .paused:
            Button(app.text("Resume", table: "Packages"), systemImage: "play.fill") { store.start(id) }.accessibilityIdentifier("transfer.resume")
        case .failed:
            Button(app.text("Try again"), systemImage: "arrow.clockwise") { store.start(id) }.accessibilityIdentifier("transfer.retry")
        }
        if transfer.state != .checking {
            Button(app.text("Cancel download", table: "Packages"), systemImage: "xmark", role: .destructive) { store.cancel(id) }.accessibilityIdentifier("transfer.cancel")
        }
    }

    private func status(_ state: PackageStore.State) -> String {
        switch state {
        case .downloading: reachable ? app.text("Downloading", table: "Packages") : store.cellular ? app.text("Waiting for a connection", table: "Packages") : app.text("Waiting for Wi-Fi", table: "Packages")
        case .paused: app.text("Paused", table: "Packages")
        case .checking: app.text("Checking and installing…", table: "Packages")
        case let .failed(error): PackagesView.message(error, app)
        }
    }
}

private struct PackageDetail: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AnswerModels.selection) private var model = ""
    let store: PackageStore
    let manifest: PackageManifest

    private var kind: String {
        switch manifest.type {
        case .map: app.text("Map")
        case .book: app.text("Book", table: "Packages")
        case .document: app.text("Document", table: "Packages")
        case .guides: app.text("Guides")
        case .model: app.text("Language model", table: "Packages")
        case .images: app.text("Satellite images", table: "Maps")
        case .speech: app.text("Speech recognition", table: "Speech")
        case .search: app.text("Search by meaning", table: "Packages")
        }
    }

    var body: some View {
        let installed = store.installed[manifest.id]?.manifest == manifest
        Form {
            Section {
                LabeledContent(app.text("Type", table: "Packages"), value: kind)
                LabeledContent(app.text("Version", table: "Packages"), value: String(manifest.version))
                LabeledContent(app.text("Published", table: "Packages"), value: manifest.published)
                if let reviewed = manifest.reviewed { LabeledContent(app.text("Reviewed", table: "Packages"), value: reviewed) }
                if let languages = manifest.languages {
                    LabeledContent(app.text("Language"), value: languages.map { app.currentLocale.localizedString(forLanguageCode: $0) ?? $0 }.joined(separator: ", "))
                }
                if let regions = manifest.regions {
                    LabeledContent(app.text("Countries", table: "Packages"), value: regions.map(app.regionName).joined(separator: ", "))
                }
            }
            Section {
                LabeledContent(app.text("License", table: "Packages"), value: manifest.license)
                Text(manifest.attribution)
                Link(app.text("Source", table: "Packages"), destination: manifest.source)
            }
            Section {
                LabeledContent(app.text("Size", table: "Packages"), value: app.bytes(manifest.size))
                LabeledContent(app.text("Free space", table: "Packages"), value: app.bytes(store.freeSpace))
                if let memory = manifest.memory {
                    Text(app.text("Supported devices: an iPhone with at least \(memory) GB of memory.", table: "Answers")).accessibilityIdentifier("package.memory")
                    if !AnswerModels.isSupported(manifest) {
                        Label(app.text("This iPhone does not have enough memory for the language model.", table: "Answers"), systemImage: "exclamationmark.triangle")
                            .accessibilityIdentifier("package.unsupported")
                    }
                    Text(app.text("The search, the guides and the emergency numbers work without a language model.", table: "Answers")).foregroundStyle(.secondary)
                }
                if installed {
                    Label(app.text("Installed. Works offline.", table: "Packages"), systemImage: "checkmark.circle.fill")
                    if manifest.type == .model, AnswerModels.isSupported(manifest) {
                        if AnswerModels.installed(store.installed.values, selected: model)?.id == manifest.id {
                            Label(app.text("The answers use this model.", table: "Answers"), systemImage: "checkmark").accessibilityIdentifier("package.selected")
                        } else {
                            Button(app.text("Use this model for answers", table: "Answers")) { model = manifest.id }.accessibilityIdentifier("package.select")
                        }
                    }
                    Button(app.text("Remove"), systemImage: "trash", role: .destructive) {
                        store.remove(manifest.id)
                        dismiss()
                    }.accessibilityIdentifier("package.remove")
                } else {
                    Button(store.cellular ? app.text("Download with Wi-Fi or mobile data", table: "Packages") : app.text("Download with Wi-Fi", table: "Packages"), systemImage: "arrow.down.circle") {
                        store.start(manifest.id)
                        dismiss()
                    }
                    .disabled(!AnswerModels.canDownload(manifest))
                    .accessibilityIdentifier("package.download")
                }
            }
        }
        .navigationTitle(manifest.title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

extension PackageManifest: Identifiable {
    func title(_ app: AppLocale) -> String { name[app.language.rawValue] ?? name["en"] ?? id }
}

extension PackageManifest {
    func matches(_ query: String, _ app: AppLocale) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty || ([title(app)] + (regions ?? []).map(app.regionName)).contains { $0.localizedStandardContains(query) }
    }
}

/// The packages of the same countries. The map and the images of a country belong together.
struct PackageGroup: Identifiable {
    let regions: [String]
    let manifests: [PackageManifest]

    var id: String { regions.joined(separator: "+") }

    func title(_ app: AppLocale) -> String {
        regions.isEmpty ? app.text("For all countries", table: "Packages") : regions.map(app.regionName).joined(separator: ", ")
    }

    /// The country of the user is first, then the packages for all countries, and then the other countries by name.
    static func all(_ manifests: [PackageManifest], _ app: AppLocale) -> [Self] {
        func rank(_ group: Self) -> Int { group.regions.contains(app.region) ? 0 : group.regions.isEmpty ? 1 : 2 }
        return Dictionary(grouping: manifests) { ($0.regions ?? []).sorted() }.map { Self(regions: $0, manifests: $1) }
            .sorted { rank($0) == rank($1) ? $0.title(app).localizedStandardCompare($1.title(app)) == .orderedAscending : rank($0) < rank($1) }
    }
}

extension AppLocale {
    func bytes(_ count: Int64) -> String { count.formatted(.byteCount(style: .file).locale(currentLocale)) }
}
