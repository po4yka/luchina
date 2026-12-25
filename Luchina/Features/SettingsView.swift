import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State var draft: AppLocale
    @State private var network = NetworkCheck()
    let firstRun: Bool
    let save: (AppLocale) -> Void

    var body: some View {
        NavigationStack {
            Form {
                if firstRun {
                    Section {
                        VStack(spacing: 10) {
                            Image(systemName: "globe").font(.largeTitle).foregroundStyle(.tint)
                            Text(draft.text("Set up Luchina")).font(.title2.bold())
                            Text(draft.text("Choose a language and a region. You can change either later in Settings."))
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
                    NavigationLink {
                        RegionPicker(draft: $draft)
                    } label: {
                        LabeledContent(draft.text("Region"), value: draft.regionName(draft.region))
                    }
                } footer: {
                    Text(draft.text("The region sets number and date formats, the default currency and local resources. The app does not use your location."))
                }
                Section {
                    if let number = draft.resources.emergencyNumber {
                        LabeledContent(draft.text("Emergency number"), value: number)
                    } else {
                        Text(draft.text("No verified emergency number for this region. Only general guides are available."))
                            .foregroundStyle(.secondary)
                    }
                    LabeledContent(draft.text("Currency for new entries"), value: draft.currency ?? draft.text("Unspecified"))
                } header: {
                    Text(draft.text("Regional resources"))
                } footer: {
                    if !firstRun {
                        Text(draft.text("Existing cash keeps its original currency. No conversion is performed."))
                    }
                }
                if firstRun {
                    Section {
                        Button { save(draft) } label: {
                            Text(draft.text("Continue")).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent).controlSize(.large).listRowBackground(Color.clear)
                        NavigationLink(draft.text("Check network")) { NetworkView() }
                    }
                }
            }
            .navigationTitle(firstRun ? draft.text("Welcome") : draft.text("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if firstRun {
                    ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                } else {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(draft.text("Cancel"), systemImage: "xmark") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(draft.text("Save"), systemImage: "checkmark") {
                            save(draft)
                            dismiss()
                        }
                    }
                }
            }
        }
        .environment(network)
        .onChange(of: draft) { network = NetworkCheck() }
        .environment(\.locale, draft.locale)
        .environment(\.appLocale, draft)
    }
}

private struct RegionPicker: View {
    @Binding var draft: AppLocale
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var matches: [String] {
        let names = AppLocale.regions.map { (code: $0, name: draft.regionName($0)) }
        return names.filter {
            query.isEmpty || $0.code.caseInsensitiveCompare(query) == .orderedSame ||
                $0.name.localizedStandardContains(query)
        }.sorted {
            $0.name.compare($1.name, options: .caseInsensitive, locale: draft.locale) == .orderedAscending
        }.map(\.code)
    }

    var body: some View {
        let results = matches
        List {
            if query.isEmpty { Section { row(AppLocale.worldwide) } }
            Section {
                ForEach(results, id: \.self) { row($0) }
            }
        }
        .overlay {
            if results.isEmpty { ContentUnavailableView.search(text: query) }
        }
        .navigationTitle(draft.text("Region"))
        .searchable(text: $query, prompt: Text(draft.text("Country or region")))
    }

    private func row(_ code: String) -> some View {
        Button {
            draft.region = code
            dismiss()
        } label: {
            HStack {
                Text(draft.regionName(code)).foregroundStyle(.primary)
                Spacer()
                if draft.region == code { Image(systemName: "checkmark") }
            }
        }.accessibilityAddTraits(draft.region == code ? .isSelected : [])
    }
}
