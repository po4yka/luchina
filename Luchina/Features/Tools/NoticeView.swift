import AVFoundation
import PhotosUI
import SwiftUI
@preconcurrency import Translation

extension Tool {
    static let notice = Tool(
        id: "notice",
        symbol: "text.viewfinder",
        title: { $0.text("Read a notice", table: "Notice") },
        detail: { $0.text("Photograph a notice, a sign or a letter. See its text large, listen to it, and find dates and phone numbers.", table: "Notice") },
        terms: { $0.text("Documents", table: "Documents") + " PDF OCR " + $0.text("Import file", table: "NoticeImport") },
        screen: { AnyView(NoticeView()) }
    )
}

@Observable @MainActor
final class NoticeReader {
    enum State: Equatable { case idle, reading, done(NoticeResult), badPhoto }
    enum Failure: Error { case unreadable }

    private(set) var state = State.idle
    private(set) var photo: CGImage?
    private(set) var number = 0
    @ObservationIgnored private let recognize: @Sendable (CGImage) async throws -> NoticeResult

    init(recognize: @escaping @Sendable (CGImage) async throws -> NoticeResult = NoticeRecognition.read) { self.recognize = recognize }

    func cancel() {
        guard state == .reading else { return }
        number += 1
        (state, photo) = (.idle, nil)
    }

    func fail() {
        number += 1
        (state, photo) = (.badPhoto, nil)
    }

    func read(_ load: () async throws -> Data, package: InstalledPackage? = nil) async {
        number += 1
        let number = number
        (state, photo) = (.reading, nil)
        do {
            let image = try await NoticeRecognition.prepare(await load())
            guard number == self.number, !Task.isCancelled else { return }
            photo = image
            await scan(image, package: package)
        } catch {
            if number == self.number, !Task.isCancelled { state = .badPhoto }
        }
    }

    func scan(_ image: CGImage, package: InstalledPackage?) async {
        number += 1
        let number = number
        state = .reading
        do {
            let result: NoticeResult
            if let package { result = try await ScriptRecognition.read(image, package: package) }
            else { result = try await recognize(image) }
            guard number == self.number, !Task.isCancelled else { return }
            state = .done(result)
        } catch {
            if number == self.number, !Task.isCancelled { state = .badPhoto }
        }
    }
}

@Observable @MainActor
final class NoticeDetails {
    let text: NoticeText
    var language: String
    private(set) var voice: AVSpeechSynthesisVoice?
    private(set) var isVoiceKnown = false
    private(set) var traces: [TranslationTrace?] = []
    private(set) var translations: [Translator.Output] = []
    private(set) var isTranslating = false
    let translator: Translator
    @ObservationIgnored private var prepared: String?
    @ObservationIgnored private var work: Task<Void, Never>?

    init(_ text: NoticeText, translator: Translator? = nil) {
        self.text = text
        self.translator = translator ?? Translator()
        language = text.language ?? ""
    }

    func restore(_ outputs: [String?], language: String, traces: [TranslationTrace?]? = nil) {
        self.traces = traces ?? []
        guard outputs.count == text.blocks.count else { return }
        self.language = language
        translations = outputs.map { $0.map(Translator.Output.done) ?? .failed }
    }

    func prepare(for app: AppLocale, speaker: PhraseSpeaker) async {
        guard prepared != language else { return }
        speaker.stop()
        stopTranslation()
        translations = []
        traces = []
        let language = language
        async let voices: Void = findVoice()
        if !language.isEmpty, language != app.language.rawValue { await translator.check(language, app.language.rawValue) }
        await voices
        if !Task.isCancelled { prepared = language }
    }

    func findVoice() async {
        let language = language
        let found = await PhraseSpeaker.voice(for: language)
        guard language == self.language, !Task.isCancelled else { return }
        (voice, isVoiceKnown) = (found, true)
    }

    func stopTranslation() {
        work?.cancel()
        translator.stop()
        if isTranslating { (translations, isTranslating) = ([], false) }
    }

    func startTranslation(app: AppLocale, finished: @escaping () -> Void) {
        stopTranslation()
        (translations, isTranslating) = ([], true)
        traces = []
        work = Task {
            for block in text.blocks {
                let output = await translate(block.text, app: app)
                guard !Task.isCancelled else { return }
                translations.append(output)
            }
            isTranslating = false
            translator.clear()
            finished()
        }
    }

    private func translate(_ text: String, app: AppLocale) async -> Translator.Output {
        var results: [String] = []
        var trace: TranslationTrace?
        var english = [String]()
        defer { if !Task.isCancelled { traces.append(trace) } }
        for part in Self.parts(text) {
            await translator.translate(part, from: language, to: app.language.rawValue)
            guard !Task.isCancelled, case let .done(result) = translator.output else { return translator.output }
            results.append(result)
            if let partTrace = translator.trace {
                if trace == nil { trace = partTrace }
                if let intermediate = partTrace.intermediate { english.append(intermediate) }
                if !partTrace.dictionary { trace?.dictionary = false }
            }
        }
        if !english.isEmpty { trace?.intermediate = english.joined(separator: " ") }
        return .done(results.joined(separator: " "))
    }

    static func parts(_ text: String, limit: Int = Translator.limit) -> [String] {
        var sentences: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, _ in
            var rest = Substring(sentence ?? "")
            while rest.count > limit {
                let head = rest.prefix(limit)
                let end = head.lastIndex(of: " ").map(head.index(after:)) ?? head.endIndex
                sentences.append(String(rest[..<end]))
                rest = rest[end...]
            }
            sentences.append(String(rest))
        }
        return sentences.reduce(into: []) { parts, sentence in
            if let last = parts.last, last.count + sentence.count <= limit { parts[parts.count - 1] = last + sentence } else { parts.append(sentence) }
        }
    }
}

struct NoticeView: View {
    private enum Focus { case result }

    static let guides: Set = ["tap-water-notice", "evacuation-abroad", "accessible-alerts"]

    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var reader = NoticeReader()
    @State private var input = NoticeInput()
    @State private var script = ""
    private let packages = PackageStore.shared
    @State private var details: NoticeDetails?
    @State private var speaker = PhraseSpeaker()
    @State private var selection: PhotosPickerItem?
    @State private var showsCamera = false
    @State private var capture: Data?
    @State private var isRefused = false
    @State private var showsPhoto = false
    @State private var work: Task<Void, Never>?
    @AccessibilityFocusState private var focus: Focus?

    var body: some View {
        List {
            switch reader.state {
            case .idle:
                source
                CameraTranslationLink()
                NoticeSources(input: input)
                scripts
                Section { limits }
            case .reading:
                Section { ProgressView(app.text("Reading the text…", table: "Notice")).frame(maxWidth: .infinity, minHeight: 88).accessibilityIdentifier("notice.reading") }
            case let .done(.text(text)):
                photo
                Section {
                    DetailLabel(title: app.text("Compare the text with the photo", table: "Notice"),
                                detail: app.text("The iPhone makes mistakes when it reads, also in numbers.", table: "Notice"), symbol: "eye", color: .orange)
                        .accessibilityFocused($focus, equals: .result)
                        .accessibilityIdentifier("notice.compare")
                    DetailLabel(title: app.text("Check with an official source", table: "Notice"),
                                detail: app.text("The app does not know if this notice is real, current or meant for you. Use an official website or a phone number that you already know.", table: "Notice"),
                                symbol: "building.columns", color: .orange)
                        .accessibilityIdentifier("notice.official")
                    if text.unreadParts > 0 {
                        DetailLabel(title: app.text("The app did not read all of the text", table: "Notice"),
                                    detail: app.text("Take the photo again from a shorter distance, straight and in good light.", table: "Notice"), symbol: "exclamationmark.triangle", color: .orange)
                            .accessibilityIdentifier("notice.partial")
                    }
                }
                scripts
                if let details {
                    NoticeContent(details: details, speaker: speaker)
                    if let image = reader.photo {
                        NavigationLink {
                            NoticeFromPhoto(image: image, details: details)
                        } label: {
                            Label(app.text("Save", table: "Localizable") + " · " + app.text("Documents", table: "Documents"), systemImage: "lock.doc")
                        }.accessibilityIdentifier("notice.save")
                    }
                }
                source
                Section { limits }
            case .done(.empty):
                message(app.text("No text found in this photo", table: "Notice"),
                        app.text("Take the photo again from a shorter distance, straight and in good light.", table: "Notice"), id: "notice.empty")
            case .done(.unknownScript):
                message(app.text("The app cannot read this text", table: "Notice"),
                        app.text("Take the photo again from a shorter distance, straight and in good light.", table: "Notice"), id: "notice.script")
            case .badPhoto:
                message(app.text("The app cannot read this photo. Try another one.", table: "Notice"), nil, id: "notice.badPhoto")
            }
        }
        .modifier(NoticeImportPresentation(input: input, script: script))
        .navigationTitle(app.text("Read a notice", table: "Notice"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton { speaker.stop() } } }
        .runsWhileVisible(stop: speaker.stop)
        .onDisappear {
            if reader.state == .reading { work?.cancel(); reader.cancel() }
        }
        .task(id: "\(reader.number) \(details?.language ?? "")") { await details?.prepare(for: app, speaker: speaker) }
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification).receive(on: DispatchQueue.main)) { _ in
            Task { await details?.findVoice() }
        }
        .translationTask(details?.translator.download) { session in
            await details?.translator.finishDownload { try await session.prepareTranslation() }
        }
        .onChange(of: selection) {
            guard let item = selection else { return }
            selection = nil
            read {
                guard let data = try await item.loadTransferable(type: Data.self) else { throw NoticeReader.Failure.unreadable }
                return data
            }
        }
        .onChange(of: reader.state) { _, state in
            details?.stopTranslation()
            if case let .done(.text(text)) = state { details = NoticeDetails(text) } else { details = nil }
            guard state != .idle, state != .reading else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                focus = .result
            }
        }
        .fullScreenCover(isPresented: $showsCamera, onDismiss: {
            guard let data = capture else { return }
            capture = nil
            read { data }
        }) {
            PackageCamera { result in
                switch result {
                case let .success(data): capture = data
                case .failure: reader.fail()
                }
                showsCamera = false
            }
            .ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
        }
        .sheet(isPresented: $showsPhoto) { if let image = reader.photo { NoticePhoto(image: image) } }
    }

    private func read(_ load: @escaping () async throws -> Data) {
        speaker.stop()
        work?.cancel()
        work = Task { await reader.read(load, package: packages.installed[script]) }
    }

    @ViewBuilder private var source: some View {
        Section {
            if hasCamera {
                Button { Task { await openCamera() } } label: {
                    LargeActionLabel(title: app.text("Take a photo", table: "Notice"), symbol: "camera.fill")
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets())
                .accessibilityIdentifier("notice.camera")
            } else {
                Label(app.text("This device has no camera. Choose a photo.", table: "Notice"), systemImage: "camera.badge.ellipsis").accessibilityIdentifier("notice.noCamera")
            }
            if isRefused {
                Label(app.text("The app has no access to the camera. Allow it in the iPhone settings, or choose a photo.", table: "Notice"), systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("notice.refused")
                Button(app.text("Open iPhone settings", table: "Exchange"), systemImage: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
            let choose = app.text("Choose photo")
            PhotosPicker(selection: $selection, matching: .images) { Label(choose, systemImage: "photo").frame(minHeight: 44) }
                .accessibilityIdentifier("notice.choose")
        }
    }

    private var scripts: some View {
        Section {
            Picker(app.text("Language of the notice", table: "Notice"), selection: $script) {
                Text("Vision").tag("")
                ForEach(packages.installed.values.filter { $0.manifest.type == .ocr }.sorted { $0.id < $1.id }) { package in
                    let code = package.manifest.languages?.first ?? ""
                    Text("Tesseract · " + (app.currentLocale.localizedString(forLanguageCode: code) ?? code)).tag(package.id)
                }
            }
            .accessibilityIdentifier("notice.scriptPicker")
            .onChange(of: script) { _, _ in
                guard let image = reader.photo else { return }
                speaker.stop()
                work?.cancel()
                work = Task { await reader.scan(image, package: packages.installed[script]) }
            }
            .onChange(of: packages.installed) { _, installed in
                if installed[script] == nil { script = "" }
            }
            NavigationLink { PackagesView() } label: {
                Label(app.text("Offline packages", table: "Packages") + " · OCR", systemImage: "text.viewfinder")
            }
        }
    }

    @ViewBuilder private var limits: some View {
        Label("Vision · Tesseract", systemImage: "character.magnify").accessibilityIdentifier("notice.limits")
        Label(app.text("Documents are encrypted on this iPhone. They are not in iPhone backups. A backup file from this app includes them.", table: "Documents"), systemImage: "hand.raised")
            .accessibilityIdentifier("notice.privacy")
    }

    @ViewBuilder private var photo: some View {
        if let image = reader.photo {
            Section {
                Button { showsPhoto = true } label: {
                    Image(decorative: image, scale: 1).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 220)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.text("Photo of the notice", table: "Notice"))
                .accessibilityHint(app.text("Opens the photo in full size", table: "Notice"))
                .accessibilityIdentifier("notice.photo")
            }
        }
    }

    @ViewBuilder private func message(_ title: String, _ detail: String?, id: String) -> some View {
        Section {
            Group {
                if let detail {
                    DetailLabel(title: title, detail: detail, symbol: "text.viewfinder", color: .orange)
                } else {
                    Label(title, systemImage: "text.viewfinder")
                }
            }
            .accessibilityFocused($focus, equals: .result)
            .accessibilityIdentifier(id)
        }
        photo
        scripts
        source
        Section { limits }
    }

    private var hasCamera: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if NoticeStandIn.text != nil { return true }
        #endif
        return CameraAccess.current != .missing
    }

    private func openCamera() async {
        speaker.stop()
        #if DEBUG && targetEnvironment(simulator)
        if let text = NoticeStandIn.text {
            if text == NoticeStandIn.refused { isRefused = true } else { read { NoticeStandIn.photo(text) } }
            return
        }
        #endif
        isRefused = !(await AVCaptureDevice.requestAccess(for: .video))
        showsCamera = !isRefused
    }
}

#if DEBUG && targetEnvironment(simulator)
enum NoticeStandIn {
    static let refused = "refused"
    static var text: String? { UserDefaults.standard.string(forKey: "noticeStandIn") }

    static func photo(_ text: String) -> Data {
        let page = CGRect(x: 0, y: 0, width: 1240, height: 1754)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(bounds: page, format: format).jpegData(withCompressionQuality: 0.85) { context in
            UIColor.white.setFill()
            context.fill(page)
            (text.replacing("|", with: "\n\n") as NSString).draw(in: page.insetBy(dx: 90, dy: 90), withAttributes: [.font: UIFont.systemFont(ofSize: 44), .foregroundColor: UIColor.black])
        }
    }
}
#endif

private struct NoticeContent: View {
    @Environment(\.appLocale) private var app
    @Bindable var details: NoticeDetails
    let speaker: PhraseSpeaker
    @State private var languages: [String] = []

    private var text: NoticeText { details.text }
    private var language: String { details.language }

    var body: some View {
        words
        facts
        NoticeHighlights(blocks: text.blocks)
        if !language.isEmpty, language != app.language.rawValue { NoticeTranslation(details: details) }
    }

    private var words: some View {
        Section {
            Picker(app.text("Language of the notice", table: "Notice"), selection: $details.language) {
                Text(app.text("Not known", table: "Notice")).tag("")
                ForEach(languages, id: \.self) { Text(name($0)).tag($0) }
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("notice.language")
            if language.isEmpty {
                Text(app.text("Select the language to hear the text.", table: "Notice"))
            } else if let voice = details.voice, details.isVoiceKnown {
                Button {
                    if speaker.isSpeaking { speaker.stop() } else { speaker.speak(text.plain.replacing(" · ", with: ", "), voice: voice) }
                } label: {
                    LargeActionLabel(title: speaker.isSpeaking ? app.text("Stop", table: "Phrasebook") : app.text("Read aloud"), symbol: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets())
                .accessibilityIdentifier("notice.speak")
            } else if details.isVoiceKnown {
                Label(app.text("This iPhone has no voice for this language, so the app cannot read the text aloud.", table: "Notice"), systemImage: "speaker.slash")
                    .accessibilityIdentifier("notice.noVoice")
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
            ForEach(text.blocks.indices, id: \.self) { index in
                let block = text.blocks[index]
                VStack(alignment: .leading, spacing: 4) {
                    Text(spoken(block.text, language)).font(.title2).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, PhraseCard.direction(of: language))
                        .accessibilityIdentifier("notice.text.\(index)")
                    if block.isUncertain {
                        Label(app.text("The iPhone is not sure of this text", table: "Notice"), systemImage: "questionmark.circle").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            ShareLink(item: text.plain) { Label(app.text("Share the text", table: "Notice"), systemImage: "square.and.arrow.up") }
                .accessibilityIdentifier("notice.share")
        } header: {
            Text(app.text("Text of the notice", table: "Notice"))
        }
        .task { languages = await Self.languages(with: text.language, app: app) }
    }

    @ViewBuilder private var facts: some View {
        let times = text.facts.filter { [.date, .time, .dateOrTime].contains($0.kind) }
        let phones = text.facts.filter { $0.kind == .phone }
        let addresses = text.facts.filter { $0.kind == .address }
        if text.facts.isEmpty {
            Section {
                Text(app.text("The app found no dates, times, phone numbers or addresses. Look for them in the text and in the photo.", table: "Notice")).accessibilityIdentifier("notice.noFacts")
            }
        }
        if !times.isEmpty {
            Section {
                ForEach(times.indices, id: \.self) { index in
                    row(times[index], symbol: times[index].kind == .time ? "clock" : "calendar", note: times[index].kind == .dateOrTime ? app.text("This can be a date or a time.", table: "Notice") : nil)
                }
            } header: {
                Text(app.text("Dates and times", table: "Notice"))
            } footer: {
                missed
            }
        }
        if !phones.isEmpty {
            Section {
                ForEach(phones.indices, id: \.self) { index in
                    let phone = phones[index]
                    row(phone, symbol: "number", note: phone.call == nil && !phone.isUncertain ? app.text("No call button, because the number is short or not clear.", table: "Notice") : nil)
                    if let url = phone.call {
                        Link(destination: url) { Label(app.text("Call \(phone.text)"), systemImage: "phone").frame(minHeight: 44) }
                            .accessibilityIdentifier("notice.call")
                    }
                }
            } header: {
                Text(app.text("Phone numbers", table: "Notice"))
            } footer: {
                Text(app.text("No one checked these numbers. Before you call, compare the number with the photo and with an official source. iOS asks before it starts the call.", table: "Notice"))
                    .accessibilityIdentifier("notice.unchecked")
            }
        }
        if !addresses.isEmpty {
            Section {
                ForEach(addresses.indices, id: \.self) { row(addresses[$0], symbol: "mappin.and.ellipse", note: nil) }
            } header: {
                Text(app.text("Addresses", table: "Notice"))
            } footer: {
                missed
            }
        }
    }

    private var missed: some View { Text(app.text("The app can miss some of them. Read the whole text.", table: "Notice")) }

    private func row(_ fact: NoticeFact, symbol: String, note: String?) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(spoken(fact.text, language)).font(.title3.bold())
                if fact.line != fact.text { Text(spoken(fact.line, language)).font(.subheadline).foregroundStyle(.secondary) }
                if fact.isUncertain { Text(app.text("The iPhone is not sure of this text", table: "Notice")).font(.subheadline) }
                if let note { Text(note).font(.subheadline) }
            }
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol).foregroundStyle(.blue).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("notice.fact.\(fact.kind)")
    }

    private func spoken(_ value: String, _ language: String) -> AttributedString {
        language.isEmpty ? AttributedString(value) : TranslatedText.spoken(value, language: language)
    }

    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    private static func languages(with found: String?, app: AppLocale) async -> [String] {
        let codes = await Task.detached { RecognizedLanguages.codes }.value
        func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }
        return Set(codes + [found].compactMap(\.self)).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
    }
}

struct NoticeTranslation: View {
    @Environment(\.appLocale) private var app
    let details: NoticeDetails
    var controlsOnly = false

    private var language: String { details.language }
    private var translator: Translator { details.translator }
    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    var body: some View {
        Section {
            TranslatorLink(source: language, target: app.language.rawValue)
                .task(id: TranslationChoices.shared.revision(language, app.language.rawValue)) {
                    if !details.isTranslating { await translator.check(language, app.language.rawValue) }
                }
            switch translator.pair {
            case .checking: ProgressView().frame(maxWidth: .infinity)
            case .unsupported:
                if Translator.hasPackage(language, app.language.rawValue) { NavigationLink("OPUS-MT") { PackagesView() } }
                Text(app.text("iOS cannot translate from \(name(language)) to \(name(app.language.rawValue)) on this iPhone.", table: "Notice")).accessibilityIdentifier("notice.noTranslation")
            case .needsDownload:
                Text(app.text("These languages are not on this iPhone. Download them while you have internet. Then the translation works offline.", table: "Translation"))
                    .accessibilityIdentifier("notice.missingLanguages")
                if translator.download == nil {
                    Button(app.text("Download the languages", table: "Translation"), systemImage: "arrow.down.circle") { translator.startDownload() }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
                if translator.downloadFailed { Text(app.text("The download did not work.", table: "Notice")) }
            case .ready:
                Text(Translator.engine(language, app.language.rawValue)).font(.caption)
                Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("notice.machine")
                if !details.isTranslating {
                    Button(app.text("Translate", table: "Translation"), systemImage: "translate") {
                        details.startTranslation(app: app) {
                            let message = app.text("The translation is ready.", table: "Notice")
                            AccessibilityNotification.Announcement(message + " " + app.translationWarning).post()
                        }
                    }
                    .accessibilityIdentifier("notice.translate")
                }
                if !controlsOnly {
                    ForEach(details.translations.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 6) {
                            if !details.text.isAnnouncement {
                                Text(TranslatedText.spoken(details.text.blocks[index].text, language: language)).font(.subheadline).foregroundStyle(.secondary)
                                    .environment(\.layoutDirection, PhraseCard.direction(of: language))
                            }
                            translated(details.translations[index])
                            if case let .done(result) = details.translations[index] {
                                TranslationChecks(source: details.text.blocks[index].text, result: result)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("notice.translation.\(index)")
                        if case let .done(result) = details.translations[index] {
                            CompareLink(text: details.text.blocks[index].text, result: result, source: language, target: app.language.rawValue,
                                        trace: details.traces.indices.contains(index) ? details.traces[index] : nil)
                        }
                    }
                }
                if details.isTranslating {
                    ProgressView().frame(maxWidth: .infinity)
                    Button(app.text("Cancel"), role: .cancel) { details.stopTranslation() }
                }
                if !controlsOnly, !details.translations.isEmpty {
                    NavigationLink(app.text("Translation", table: "Translation")) {
                        TranslationView(text: details.text.plain, source: language, target: app.language.rawValue)
                    }
                }
            }
        } header: {
            Text(app.text("Translation", table: "Translation"))
        }
    }

    @ViewBuilder private func translated(_ output: Translator.Output) -> some View {
        switch output {
        case let .done(result): Text(result).font(.title3).textSelection(.enabled)
        case .none, .working, .failed: Text(app.text("The translation of this part did not work.", table: "Notice"))
        }
    }
}

struct NoticePhoto: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    let image: CGImage
    @State private var zoom = 1.0

    var body: some View {
        NavigationStack {
            GeometryReader { bounds in
                ScrollView([.horizontal, .vertical]) {
                    Image(image, scale: 1, label: Text(app.text("Photo of the notice", table: "Notice"))).resizable().scaledToFit().frame(width: bounds.size.width * zoom)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(app.text("Close"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("notice.closePhoto") }
                ToolbarItem(placement: .bottomBar) { Slider(value: $zoom, in: 1 ... 5) { Text(app.text("Zoom")) }.frame(minWidth: 180) }
            }
        }
        .overlay { if phase != .active { PrivacyCover() } }
    }
}
