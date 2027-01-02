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
        screen: { AnyView(NoticeView()) }
    )
}

/// Holds one photo and its text in memory. The app removes both with the screen. `docs/NOTICES.md` describes the limits.
@Observable @MainActor
final class NoticeReader {
    enum State: Equatable { case idle, reading, done(NoticeResult), badPhoto }
    enum Failure: Error { case unreadable }

    private(set) var state = State.idle
    private(set) var photo: CGImage?
    /// Changes with each photo.
    private(set) var number = 0
    @ObservationIgnored private let recognize: @Sendable (CGImage) async throws -> NoticeResult

    init(recognize: @escaping @Sendable (CGImage) async throws -> NoticeResult = NoticeRecognition.read) { self.recognize = recognize }

    /// Vision can need a minute. The photo must not stay in memory after the user left.
    func cancel() {
        guard state == .reading else { return }
        number += 1
        (state, photo) = (.idle, nil)
    }

    func fail() {
        number += 1
        (state, photo) = (.badPhoto, nil)
    }

    /// A slow result for an earlier photo does not replace the result for this one.
    func read(_ load: () async throws -> Data) async {
        number += 1
        let number = number
        (state, photo) = (.reading, nil)
        do {
            let image = try await NoticeRecognition.prepare(await load())
            guard number == self.number, !Task.isCancelled else { return }
            photo = image
            let result = try await recognize(image)
            guard number == self.number, !Task.isCancelled else { return }
            state = .done(result)
        } catch {
            if number == self.number, !Task.isCancelled { state = .badPhoto }
        }
    }
}

/// The language, the voice and the translation of one notice. The list keeps it, because a row loses its state when it scrolls away.
@Observable @MainActor
final class NoticeDetails {
    let text: NoticeText
    var language: String
    private(set) var voice: AVSpeechSynthesisVoice?
    private(set) var isVoiceKnown = false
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

    /// The list appears again after the choice of a language, so the same language changes nothing.
    func prepare(for app: AppLocale, speaker: PhraseSpeaker) async {
        guard prepared != language else { return }
        speaker.stop()
        stopTranslation()
        translations = []
        let language = language
        async let voices: Void = findVoice()
        if !language.isEmpty, language != app.language.rawValue { await translator.check(language, app.language.rawValue) }
        await voices
        if !Task.isCancelled { prepared = language }
    }

    func findVoice() async {
        let language = language
        // The voice service can take minutes to answer. The screen must work during this time.
        let found = await Task.detached { PhraseSpeaker.voice(for: language) }.value
        guard language == self.language, !Task.isCancelled else { return }
        (voice, isVoiceKnown) = (found, true)
    }

    func stopTranslation() {
        work?.cancel()
        translator.stop()
        // An incomplete translation must not look complete.
        if isTranslating { (translations, isTranslating) = ([], false) }
    }

    func startTranslation(app: AppLocale, finished: @escaping () -> Void) {
        stopTranslation()
        (translations, isTranslating) = ([], true)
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
        for part in Self.parts(text) {
            await translator.translate(part, from: language, to: app.language.rawValue, app: app, isAnnouncement: self.text.isAnnouncement)
            guard !Task.isCancelled, case let .done(result) = translator.output else { return translator.output }
            results.append(result)
        }
        let result = results.joined(separator: " ")
        if self.text.isAnnouncement { return .done(result) }
        // The app does not know the words for a danger in each language, but it knows them in the language of the translation.
        let isUrgent = await Task.detached(priority: .userInitiated) { SubjectCheck(app).namesDanger(result) }.value
        return isUrgent ? .urgent : .done(result)
    }

    /// The translator takes a short text. The parts end at the end of a sentence, if possible.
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

    /// The guides about a notice or a warning that the user must read. None of them is urgent.
    static let guides: Set = ["tap-water-notice", "evacuation-abroad", "accessible-alerts"]

    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var reader = NoticeReader()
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
                                    detail: app.text("The photo has more text. The app cannot read some alphabets, for example Georgian.", table: "Notice"), symbol: "exclamationmark.triangle", color: .orange)
                            .accessibilityIdentifier("notice.partial")
                    }
                }
                if let details { NoticeContent(details: details, speaker: speaker) }
                source
                Section { limits }
            case .done(.empty):
                message(app.text("No text found in this photo", table: "Notice"),
                        app.text("Take the photo again from a shorter distance, straight and in good light.", table: "Notice"), id: "notice.empty")
            case .done(.unknownScript):
                message(app.text("The app cannot read this text", table: "Notice"),
                        app.text("iOS does not read this alphabet, for example Georgian, or the photo is not clear. Ask a person who reads this language.", table: "Notice"), id: "notice.script")
            case .badPhoto:
                message(app.text("The app cannot read this photo. Try another one.", table: "Notice"), nil, id: "notice.badPhoto")
            }
        }
        .navigationTitle(app.text("Read a notice", table: "Notice"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton { speaker.stop() } } }
        .runsWhileVisible(stop: speaker.stop)
        .onDisappear {
            if reader.state == .reading { work?.cancel(); reader.cancel() }
        }
        // These belong to the list and not to its sections, because a section also disappears when the list scrolls.
        .task(id: "\(reader.number) \(details?.language ?? "")") { await details?.prepare(for: app, speaker: speaker) }
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification).receive(on: DispatchQueue.main)) { _ in
            Task { await details?.findVoice() }
        }
        // iOS shows its own question before the download.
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
            // VoiceOver cannot move to a row before the list shows it.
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
        work = Task { await reader.read(load) }
    }

    /// The camera and the photo library, also for the next notice.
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

    @ViewBuilder private var limits: some View {
        Label(app.text("Works without internet. The app reads printed text in Latin, Cyrillic, Arabic, Chinese, Japanese, Korean, Thai and Hindi letters. It cannot read Georgian, Armenian, Greek or Hebrew.", table: "Notice"),
              systemImage: "character.magnify").accessibilityIdentifier("notice.limits")
        Label(app.text("The app does not save the photo or the text. It removes them when you leave this screen or the app.", table: "Notice"), systemImage: "hand.raised")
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
/// Draws a synthetic notice, because the simulator has no camera. The recognition is real.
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

/// The text, the speech, the found values and the translation of one notice.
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

    private var language: String { details.language }
    private var translator: Translator { details.translator }
    private func name(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    var body: some View {
        Section {
            switch translator.pair {
            case .checking: ProgressView().frame(maxWidth: .infinity)
            case .unsupported:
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
                let warning = app.text("Machine translation. No person checked it. It can contain errors.", table: "Translation")
                Label(warning, systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("notice.machine")
                if !details.text.isAnnouncement {
                    Text(app.text("The app can fail to notice a danger in the text. Do not rely on this translation in an emergency.", table: "Notice")).accessibilityIdentifier("notice.danger")
                }
                if details.translations.isEmpty, !details.isTranslating {
                    Button(app.text("Translate", table: "Translation"), systemImage: "translate") {
                        details.startTranslation(app: app) {
                            let message = app.text("The translation is ready. It is a machine translation.", table: "Notice")
                            AccessibilityNotification.Announcement(details.text.isAnnouncement ? message + " " + warning : message).post()
                        }
                    }
                    .accessibilityIdentifier("notice.translate")
                }
                ForEach(details.translations.indices, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 6) {
                        if !details.text.isAnnouncement {
                            Text(TranslatedText.spoken(details.text.blocks[index].text, language: language)).font(.subheadline).foregroundStyle(.secondary)
                                .environment(\.layoutDirection, PhraseCard.direction(of: language))
                        }
                        translated(details.translations[index])
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("notice.translation.\(index)")
                }
                if details.isTranslating { ProgressView().frame(maxWidth: .infinity) }
            }
        } header: {
            Text(app.text("Translation", table: "Translation"))
        }
    }

    @ViewBuilder private func translated(_ output: Translator.Output) -> some View {
        switch output {
        case let .done(result): Text(result).font(.title3).textSelection(.enabled)
        // An error in an urgent text is dangerous, see `docs/TRANSLATION.md`.
        case .urgent:
            Label(app.text("Not translated, because this part is about a danger and an error could harm you. Show the original to a person who reads this language.", table: "Notice"),
                  systemImage: "exclamationmark.octagon.fill").foregroundStyle(.red)
        case .none, .working, .failed: Text(app.text("The translation of this part did not work.", table: "Notice"))
        }
    }
}

/// The original at full size. Small print needs a zoom.
private struct NoticePhoto: View {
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
