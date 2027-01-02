import PhotosUI
import SwiftUI

extension Tool {
    static let cameraTranslation = Tool(
        id: "cameraTranslation",
        symbol: "text.viewfinder",
        title: { $0.text("Camera translation", table: "Travel") },
        detail: { $0.text("Signs, menus, labels and timetables", table: "Travel") },
        terms: { $0.text("Live translation", table: "Travel") + " OCR" },
        screen: { AnyView(CameraTranslationView()) }
    )
}

struct CameraTranslationLink: View {
    @Environment(\.appLocale) private var app
    var source: String?
    var target: String?

    var body: some View {
        let tool = Tool.cameraTranslation
        NavigationLink {
            CameraTranslationView(source: source, target: target)
        } label: {
            DetailLabel(title: tool.title(app), detail: tool.detail(app), symbol: tool.symbol)
        }
        .accessibilityIdentifier("cameraTranslation.open")
    }
}

struct CameraTranslationView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @State private var from: String?
    @State private var to: String?
    @State private var systemLanguages: [String] = []
    @State private var status = Translator.Pair.checking
    @State private var checked = ""
    @State private var selection: PhotosPickerItem?
    @State private var presentation: Presentation?

    private struct Presentation: Identifiable {
        let id = UUID()
        let reader: CameraReader
        var photo: PhotosPickerItem?
    }

    init(source: String? = nil, target: String? = nil) {
        _from = State(initialValue: source)
        _to = State(initialValue: target)
    }

    private var source: String { from ?? TravelPlan.suggestion(app.region) }
    private var target: String {
        to ?? (from == nil && source == app.language.rawValue ? (source == "en" ? "es" : "en") : app.language.rawValue)
    }
    private var revision: String { TranslationChoices.shared.revision(source, target) }
    private var dictionary: Bool { Translator.hasPackage(source, target) }
    private var ready: Bool { checked == revision && status == .ready }

    var body: some View {
        List {
            Section {
                let sources = CameraOCR.languages.compactMap { $0.languageCode?.identifier } + Array(PackageManifest.scripts.keys)
                languages(app.text("From", table: "Translation"), codes: sources, choice: Binding(get: { source }, set: { to = target; from = $0 }))
                languages(app.text("To", table: "Translation"), codes: systemLanguages + AppLanguage.allCases.map(\.rawValue),
                          choice: Binding(get: { target }, set: { to = $0 }))
            }
            Section {
                if source == target {
                    Text(app.text("Select two different languages.", table: "Translation"))
                } else if let engine = CameraOCR.engine(source) {
                    if ready || dictionary {
                        actions(CameraPlan(source: source, target: target, engine: engine,
                                           route: ready ? TranslationChoices.shared.primary(source, target) : nil))
                    }
                    availability
                } else {
                    Label(app.text("The app cannot read this text", table: "Notice") + " · " + name(source), systemImage: "text.viewfinder")
                }
            }
            Section {
                if source != target { TranslatorLink(source: source, target: target) }
                NavigationLink { PackagesView() } label: {
                    Label(app.text("Offline packages", table: "Packages") + " · OCR", systemImage: "arrow.down.circle")
                }
            }
            Section {
                Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                Text(app.text("The iPhone makes mistakes when it reads, also in numbers.", table: "Notice"))
                Text(app.text("The app does not save the photo or the text. It removes them when you leave this screen or the app.", table: "Notice"))
            }.font(.callout)
        }
        .navigationTitle(Tool.cameraTranslation.title(app))
        .toolbar { UrgentButton() }
        .task { systemLanguages = await Translator.systemLanguages() }
        .task(id: revision) { await check() }
        .onChange(of: phase) { _, next in
            if next == .background {
                presentation?.reader.close()
                presentation = nil
                selection = nil
            } else if next == .active && presentation == nil {
                Task { await check() }
            }
        }
        .fullScreenCover(item: $presentation) { item in
            CameraReaderView(reader: item.reader, photo: item.photo)
        }
    }

    private func check() async {
        let current = revision
        let result = await Translator.System().status(source, target)
        guard !Task.isCancelled, current == revision else { return }
        checked = current
        status = result
    }

    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    private func languages(_ title: String, codes: [String], choice: Binding<String>) -> some View {
        let options = Set(codes + [choice.wrappedValue]).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
        return Picker(title, selection: choice) {
            ForEach(options, id: \.self) { code in Text(name(code)).tag(code) }
        }.pickerStyle(.navigationLink)
    }

    @ViewBuilder private func actions(_ plan: CameraPlan) -> some View {
        Button {
            presentation = Presentation(reader: .init(plan: plan, mode: .live))
        } label: {
            LargeActionLabel(title: app.text("Live translation", table: "Travel"), symbol: "camera.viewfinder")
        }
        .accessibilityIdentifier("cameraTranslation.start")
        let choose = app.text("Choose photo")
        PhotosPicker(selection: $selection, matching: .images) {
            Label(choose, systemImage: "photo")
        }
        .onChange(of: selection) { _, photo in
            guard let photo else { return }
            presentation = Presentation(reader: .init(plan: plan, mode: .photo), photo: photo)
            selection = nil
        }
        if source == "ka" {
            Button(app.text("Try a Georgian sign", table: "Travel"), systemImage: "signpost.right") {
                presentation = Presentation(reader: .init(plan: plan, mode: .photo))
            }
            .accessibilityIdentifier("cameraTranslation.example")
        }
    }

    @ViewBuilder private var availability: some View {
        if checked != revision {
            ProgressView()
        } else if ready {
            Label(Translator.engine(source, target), systemImage: "checkmark.circle")
        } else {
            if dictionary {
                Label(app.text("Only known signs can be translated.", table: "Travel"), systemImage: "character.book.closed")
                    .accessibilityIdentifier("cameraTranslation.limited")
            } else if status == .unsupported {
                Text(app.text("No translation for this pair", table: "Translation"))
            }
            if status == .needsDownload {
                NavigationLink {
                    TranslatorsView(source: source, target: target)
                } label: {
                    Label(app.text("Download the languages", table: "Translation"), systemImage: "arrow.down.circle")
                }
            }
        }
    }
}
