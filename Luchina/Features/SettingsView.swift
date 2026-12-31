import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLocale) private var saved
    @State var draft: AppLocale
    @State private var network = NetworkCheck()
    let firstRun: Bool
    let save: (AppLocale) -> Void

    private func countryLink(_ title: String, selection: Binding<String>) -> some View {
        NavigationLink {
            RegionPicker(app: draft, title: title, selection: selection, favorites: $draft.travelRegions)
        } label: {
            LabeledContent(title, value: draft.regionName(selection.wrappedValue))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if firstRun {
                    Section {
                        VStack(spacing: 10) {
                            Image(systemName: "globe").font(.largeTitle).foregroundStyle(.tint)
                            Text(draft.text("Set up Luchina")).font(.title2.bold())
                            Text(draft.text("Choose your language and countries. You can change them later in Settings."))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity).multilineTextAlignment(.center).padding(.vertical, 12)
                    }
                }
                Section {
                    Picker(draft.text("Language"), selection: $draft.language) {
                        ForEach(AppLanguage.allCases, id: \.self) { language in
                            Text(verbatim: language.nativeName).tag(language)
                        }
                    }
                    countryLink(draft.text("Current country"), selection: $draft.region)
                    countryLink(draft.text("Home country"), selection: $draft.homeRegion)
                } footer: {
                    Text(draft.text("The current country sets emergency contacts and the suggested currency. Change it when you travel. Luchina does not track your location."))
                }
                Section {
                    let contacts = draft.resources.contacts
                    if contacts.isEmpty {
                        Text(draft.text("No verified emergency number for this region. Only general guides are available."))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(contacts) { contact in
                        LabeledContent(contact.service.title(draft), value: contact.number)
                    }
                    if firstRun { LabeledContent(draft.text("Guide language"), value: draft.guides.language.nativeName) }
                    LabeledContent(draft.text("Currency for new entries"), value: draft.currency ?? draft.text("Unspecified"))
                } header: {
                    Text(draft.text("Regional resources"))
                } footer: {
                    if !firstRun {
                        Text(draft.text("Existing cash keeps its original currency. No conversion is performed."))
                    }
                }
                if !firstRun {
                    Section {
                        Picker(draft.text("Guide language"), selection: $draft.guideLanguage) {
                            Text(draft.text("Same as interface")).tag(nil as AppLanguage?)
                            ForEach(AppLanguage.allCases, id: \.self) { language in
                                Text(verbatim: language.nativeName).tag(Optional(language))
                            }
                        }
                        NavigationLink {
                            RegionPicker(app: draft, title: draft.text("Number and date formats"), selection: Binding(
                                get: { draft.formatRegion ?? AppLocale.worldwide },
                                set: { draft.formatRegion = $0 == AppLocale.worldwide ? nil : $0 },
                            ), automatic: true)
                        } label: {
                            LabeledContent(draft.text("Number and date formats"), value: draft.formatRegion.map(draft.regionName) ?? draft.text("Automatic"))
                        }
                        NavigationLink {
                            ZonePicker(app: draft, selection: $draft.homeTimeZone)
                        } label: {
                            LabeledContent(draft.text("Home time zone"), value: draft.homeTimeZone ?? draft.text("Not set"))
                        }
                        if let time = draft.homeTimestamp(.now) {
                            LabeledContent(draft.text("Time at home"), value: time)
                        }
                    }
                }
                if !firstRun {
                    Section {
                        NavigationLink(draft.text("Offline packages", table: "Packages")) { PackagesView() }
                            .accessibilityIdentifier("settings.packages")
                        NavigationLink(draft.text("Medical card", table: "MedicalCard")) { MedicalCardEditor() }
                            .accessibilityIdentifier("settings.card")
                    }
                }
                if firstRun {
                    Section {
                        Button { save(draft) } label: {
                            Text(draft.text("Continue")).frame(maxWidth: .infinity)
                        }
                        .accessibilityIdentifier("setup.continue").buttonStyle(.borderedProminent).controlSize(.large).listRowBackground(Color.clear)
                        NavigationLink(draft.text("Check network")) { NetworkView() }
                    }
                } else {
                    Section {
                        NavigationLink(draft.text("Tour", table: "Experience")) { SettingsTour() }.accessibilityIdentifier("settings.tour")
                        NavigationLink(draft.text("Licenses of libraries")) { LicensesView().navigationTitle(draft.text("Licenses of libraries")) }
                    }
                }
            }
            .navigationTitle(firstRun ? draft.text("Welcome") : draft.text("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if firstRun {
                    ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                } else {
                    ToolbarItem(placement: .cancellationAction) { CancelButton(changed: draft != saved) }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(draft.text("Save"), systemImage: "checkmark") {
                            save(draft)
                            dismiss()
                        }
                    }
                }
            }
        }
        .interactiveDismissDisabled(draft != saved)
        .environment(network)
        .onChange(of: draft) { network = NetworkCheck() }
        .environment(\.locale, draft.currentLocale)
        .environment(\.appLocale, draft)
    }
}

/// The tour from Settings. It returns to Settings.
private struct SettingsTour: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View { TourView(close: { _ in dismiss() }, offersSetup: false) }
}

private struct RegionPicker: View {
    let app: AppLocale
    let title: String
    @Binding var selection: String
    var favorites: Binding<[String]>?
    var automatic = false
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var matches: [String] {
        let names = AppLocale.regions.map { (code: $0, name: app.regionName($0)) }
        return names.filter {
            query.isEmpty || $0.code.caseInsensitiveCompare(query) == .orderedSame ||
                $0.name.localizedStandardContains(query)
        }.sorted {
            $0.name.compare($1.name, options: .caseInsensitive, locale: app.currentLocale) == .orderedAscending
        }.map(\.code)
    }

    var body: some View {
        let results = matches
        List {
            if query.isEmpty {
                Section { row(AppLocale.worldwide) }
                if let favorites, !favorites.wrappedValue.isEmpty {
                    Section(app.text("Saved countries")) {
                        ForEach(favorites.wrappedValue, id: \.self) { row($0) }
                    }
                }
            }
            Section {
                ForEach(results.filter { !query.isEmpty || favorites?.wrappedValue.contains($0) != true }, id: \.self) { code in
                    row(code)
                }
            }
        }
        .overlay {
            if results.isEmpty { ContentUnavailableView.search(text: query) }
        }
        .navigationTitle(title)
        .safeAreaInset(edge: .bottom) {
            if favorites != nil, query.isEmpty {
                Text(app.text("Swipe a country to save or remove it from your travel list."))
                    .font(.footnote).foregroundStyle(.secondary).padding().frame(maxWidth: .infinity).background(.bar)
            }
        }
        .searchable(text: $query, prompt: Text(app.text("Country or region")))
    }

    private func row(_ code: String) -> some View {
        Button {
            selection = code
            dismiss()
        } label: {
            HStack {
                Text(automatic && code == AppLocale.worldwide ? app.text("Automatic") : app.regionName(code)).foregroundStyle(.primary)
                Spacer()
                if selection == code { Image(systemName: "checkmark") }
            }
        }.accessibilityAddTraits(selection == code ? .isSelected : [])
            .swipeActions {
                if let favorites, code != AppLocale.worldwide {
                    let saved = favorites.wrappedValue.contains(code)
                    Button(saved ? app.text("Remove") : app.text("Save"), systemImage: saved ? "star.slash" : "star") {
                        if saved { favorites.wrappedValue.removeAll { $0 == code } }
                        else { favorites.wrappedValue.append(code) }
                    }.tint(.orange)
                }
            }
    }
}

struct ZonePicker: View {
    let app: AppLocale
    var title: String?
    @Binding var selection: String?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        List {
            Button(app.text("Not set")) { selection = nil; dismiss() }
            ForEach(TimeZone.knownTimeZoneIdentifiers.filter {
                query.isEmpty || $0.localizedStandardContains(query)
            }, id: \.self) { zone in
                Button {
                    selection = zone
                    dismiss()
                } label: {
                    HStack {
                        Text(zone)
                        Spacer()
                        if selection == zone { Image(systemName: "checkmark") }
                    }
                }
            }
        }.navigationTitle(title ?? app.text("Home time zone")).searchable(text: $query)
    }
}

/// The file comes from `scripts/collect-licenses.py`.
private struct LicensesView: View {
    @State private var blocks: [String] = []

    var body: some View {
        List {
            // The license of the app is the first block. It gives each user the right to the source code.
            if let source = URL(string: "https://github.com/po4yka/luchina") { Link(destination: source) { Text(verbatim: "github.com/po4yka/luchina") }.frame(minHeight: 44) }
            ForEach(blocks.indices, id: \.self) { Text(verbatim: blocks[$0]).font(.footnote).textSelection(.enabled) }
        }
            .navigationBarTitleDisplayMode(.inline)
            .task {
                // `collect-licenses.py` writes the first file. A Swift library has its own file.
                blocks = ["Licenses", "MapLibre-LICENSE", "Valhalla-LICENSE"].flatMap { name in
                    let text = Bundle.main.url(forResource: name, withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
                    return text?.components(separatedBy: "\n\n" + String(repeating: "=", count: 40) + "\n\n") ?? []
                }
            }
    }
}
