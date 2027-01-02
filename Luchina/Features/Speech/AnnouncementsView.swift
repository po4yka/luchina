import AVFoundation
import SwiftUI
@preconcurrency import Translation
import UniformTypeIdentifiers

extension Tool {
    static let announcements = Tool(
        id: "announcements",
        symbol: "waveform.badge.mic",
        title: { $0.text("Spoken announcements", table: "Speech") },
        detail: { $0.text("Record or import audio and see the text in real time.", table: "Speech") },
        terms: { $0.text("Transcribe", table: "Speech") + " TinyASR" },
        screen: { AnyView(AnnouncementsView()) }
    )
}

struct AnnouncementsView: View {
    var incoming: URL?
    @State private var imported = false
    @State private var importingShared = false
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var plan: Session?
    @State private var session = AnnouncementSession()
    @State private var choosing = false
    @AppStorage("announcementTranslate") private var translate = true
    @AppStorage("announcementLanguage") private var preferred = ""
    private let packages = PackageStore.shared

    private var language: String {
        if preferred == "auto", packages.installed["language-id.tinylid"] != nil { return preferred }
        return [preferred, app.language.rawValue].first(where: SpeechModels.languages.contains) ?? "en"
    }

    private var package: InstalledPackage? {
        language == "auto" ? packages.installed["language-id.tinylid"] : SpeechModels.package(for: language, in: packages.installed.values)
    }

    var body: some View {
        List {
            if session.phase == .idle {
                Section {
                    AnnouncementLanguage(language: Binding(get: { language }, set: { preferred = $0 }))
                    if translate && language != "auto" && language != app.language.rawValue {
                        TranslatorLink(source: language, target: app.language.rawValue)
                    }
                    Toggle(app.text("Live translation", table: "Travel") + " · " + app.language.nativeName, isOn: $translate)
                        .accessibilityIdentifier("announcement.translate")
                    if translate {
                        Label(app.translationWarning, systemImage: "exclamationmark.triangle").font(.footnote)
                    }
                    if let incoming, !imported {
                        Button(app.text("Import audio", table: "Speech"), systemImage: "square.and.arrow.down") {
                            session.target = translate ? app.language.rawValue : nil
                            importingShared = true
                            session.read(incoming, language: language, package: package)
                        }.buttonStyle(.borderedProminent)
                    } else {
                        Button {
                            session.target = translate ? app.language.rawValue : nil
                            session.record(language: language, package: package)
                        } label: {
                            LargeActionLabel(title: app.text("Record", table: "Speech"), symbol: "mic.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets())
                        .accessibilityIdentifier("announcement.record")
                        Button(app.text("Import audio", table: "Speech"), systemImage: "square.and.arrow.down") { choosing = true }
                            .accessibilityIdentifier("announcement.import")
                    }
                } footer: {
                    Text(app.text("Up to 10 minutes. Audio and text stay on this iPhone outside the locked plan.", table: "Speech"))
                }
                NavigationLink { TravelView() } label: {
                    Label(app.text("Prepare for a trip", table: "Travel") + " · TinyLID", systemImage: "suitcase")
                }
                AnnouncementIssue(session: session)
                if package == nil {
                    Section {
                        Text(app.text("Without a speech package, only the audio is saved.", table: "Speech"))
                        if packages.trust.canDownload { SpeechOffer(store: packages, language: language, forAudio: true).id(language) }
                    }
                }
                if !session.saved.isEmpty && (incoming == nil || imported) {
                    Section(app.text("Recordings", table: "Speech")) {
                        ForEach(session.saved) { entry in
                            Button {
                                session.issue = nil
                                session.selected = entry.id
                            } label: {
                                DetailLabel(title: app.timestamp(entry.date), detail: recordingSummary(entry, app), symbol: "waveform")
                            }
                            .accessibilityIdentifier("announcement.saved")
                        }
                    }
                }
            } else {
                AnnouncementProgress(session: session, language: language)
            }
        }
        .navigationTitle(app.text("Spoken announcements", table: "Speech"))
        .navigationBarTitleDisplayMode(.inline)
        .announcementLifecycle(session)
        .onAppear { session.refresh() }
        .onChange(of: session.selected) { _, id in
            if let incoming, id != nil, importingShared, !imported {
                imported = true
                try? FileManager.default.removeItem(at: incoming)
            }
        }
        .onChange(of: plan?.urgent) { if $1 == true { session.leave() } }
        .navigationDestination(item: $session.selected) { id in
            if let entry = session.saved.first(where: { $0.id == id }) {
                RecordingView(session: session, entry: entry)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.audio]) { result in
            switch result {
            case let .success(url):
                session.target = translate ? app.language.rawValue : nil
                session.read(url, language: language, package: package)
            case .failure: session.issue = .audio(.invalid)
            }
        }
    }
}

private func recordingSummary(_ entry: Announcement, _ app: AppLocale) -> String {
    let name = entry.language == "auto" ? app.text("Not known", table: "Notice") : app.currentLocale.localizedString(forLanguageCode: entry.language) ?? entry.language
    return name + " · " + Duration.seconds(entry.duration).formatted(.time(pattern: .minuteSecond))
}

private struct AnnouncementLanguage: View {
    @Environment(\.appLocale) private var app
    @Binding var language: String
    var automatic = true

    var body: some View {
        Picker(app.text("Language", table: "Localizable"), selection: $language) {
            if automatic, PackageStore.shared.installed["language-id.tinylid"] != nil {
                Text(app.text("Detect language", table: "Travel") + " · TinyLID").tag("auto")
            }
            ForEach(SpeechModels.languages.sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }, id: \.self) { code in
                Text(name(code)).tag(code)
            }
        }
        .pickerStyle(.navigationLink)
        .accessibilityIdentifier("announcement.language")
    }

    private func name(_ language: String) -> String { app.currentLocale.localizedString(forLanguageCode: language) ?? language }
}

private struct AnnouncementProgress: View {
    @Environment(\.appLocale) private var app
    let session: AnnouncementSession
    let language: String

    var body: some View {
        Section {
            switch session.phase {
            case .recording:
                Button(role: .destructive, action: session.stop) {
                    Label(app.text("Stop recording", table: "Navigation"), systemImage: "stop.circle.fill")
                        .font(.title2.bold()).frame(minHeight: 52)
                }
                .accessibilityIdentifier("announcement.stop")
            case .reading, .permission:
                Button(app.text("Cancel"), systemImage: "xmark.circle", action: session.leave)
            case .finishing, .idle: EmptyView()
            }
            let elapsed = Duration.seconds(session.elapsed).formatted(.time(pattern: .minuteSecond))
            if session.phase == .recording {
                ProgressView(value: session.elapsed, total: AnnouncementAudio.limit) {
                    Label(elapsed, systemImage: "waveform").monospacedDigit()
                }
            } else {
                ProgressView { Text(elapsed).monospacedDigit() }.frame(maxWidth: .infinity)
            }
            if let live = session.live {
                if !live.candidates.isEmpty { LanguageCandidates(codes: live.candidates) }
                if let caption = live.captions.last {
                    CaptionText(caption: caption, language: live.language, target: live.target, pending: live.translating, live: true)
                    if live.translating, let previous = live.captions.last(where: { $0.translation != nil }) {
                        CaptionText(caption: previous, language: live.language, target: live.target, live: true)
                    }
                } else if !live.candidates.isEmpty, SpeechModels.package(for: live.language, in: PackageStore.shared.installed.values) == nil {
                    Text(app.text("Without a speech package, only the audio is saved.", table: "Speech"))
                }
            }
            if !session.draft.isEmpty {
                Text(app.text("Draft", table: "Travel")).font(.caption).foregroundStyle(.secondary)
                Text(TranslatedText.spoken(String(session.draft.suffix(360)), language: session.live?.language ?? language))
                    .font(.title2).lineLimit(8).truncationMode(.head)
                    .accessibilityIdentifier("announcement.draft")
            }
        } footer: {
            Text(app.text("Words may be missing. Check the text against the audio, especially numbers.", table: "Speech"))
        }
    }
}

private struct RecordingView: View {
    @Environment(\.appLocale) private var app
    let session: AnnouncementSession
    let entry: Announcement
    @State private var language: String
    @State private var deleting = false
    @State private var slow = false
    @AppStorage("announcementTranslate") private var translate = true
    private let packages = PackageStore.shared

    init(session: AnnouncementSession, entry: Announcement) {
        self.session = session
        self.entry = entry
        _language = State(initialValue: SpeechModels.languages.contains(entry.language) ? entry.language : "ka")
    }

    var body: some View {
        List {
            if session.phase != .idle {
                AnnouncementProgress(session: session, language: language)
            } else {
                Section {
                    Text(recordingSummary(entry, app))
                    Toggle("0.75×", isOn: $slow).disabled(session.playing)
                    if let candidates = entry.candidates, !candidates.isEmpty { LanguageCandidates(codes: candidates) }
                    if session.playing {
                        Slider(value: Binding(get: { session.position }, set: session.seek), in: 0 ... entry.duration) {
                            Text(app.text("Play", table: "Visualizations"))
                        }
                        .accessibilityValue(Duration.seconds(session.position).formatted(.time(pattern: .minuteSecond)))
                        Button(app.text("Stop", table: "Phrasebook"), systemImage: "stop.fill", action: session.stopPlaying)
                    } else {
                        Button(app.text("Play", table: "Visualizations"), systemImage: "play.fill") { session.play(entry, slow: slow) }
                            .accessibilityIdentifier("announcement.play")
                    }
                }
                AnnouncementIssue(session: session)
                if !entry.text.isEmpty {
                    Section {
                        Label(app.text("Words may be missing. Check the text against the audio, especially numbers.", table: "Speech"), systemImage: "exclamationmark.triangle")
                        Text(TranslatedText.spoken(entry.text, language: entry.language)).font(.title2).textSelection(.enabled)
                            .accessibilityIdentifier("announcement.text")
                    }
                    AnnouncementHighlights(entry: entry) { caption in
                        session.play(entry, caption: caption, slow: slow)
                    }
                    if let captions = entry.captions, !captions.isEmpty {
                        Section {
                            ForEach(captions.indices, id: \.self) { index in
                                let caption = captions[index]
                                VStack(alignment: .leading, spacing: 8) {
                                    Button(Duration.seconds(Double(caption.start)).formatted(.time(pattern: .minuteSecond)),
                                           systemImage: "play.circle.fill") { session.play(entry, caption: caption, slow: slow) }
                                        .buttonStyle(.borderless).monospacedDigit()
                                        .accessibilityIdentifier("announcement.segment.\(index)")
                                    CaptionText(caption: caption, language: entry.language, target: entry.target)
                                }
                            }
                        }
                    }
                    if entry.language != app.language.rawValue {
                        AnnouncementTranslation(entry: entry).id(entry)
                    }
                }
                Section {
                    AnnouncementLanguage(language: $language, automatic: false)
                    Toggle(app.text("Live translation", table: "Travel") + " · " + app.language.nativeName, isOn: $translate)
                    if let package = SpeechModels.package(for: language, in: packages.installed.values) {
                        Button(app.text("Transcribe", table: "Speech"), systemImage: "text.bubble") {
                            session.target = translate ? app.language.rawValue : nil
                            session.retry(entry, language: language, package: package)
                        }
                        .accessibilityIdentifier("announcement.transcribe")
                    } else if packages.trust.canDownload {
                        SpeechOffer(store: packages, language: language, forAudio: true).id(language)
                    } else {
                        Text(app.text("Without a speech package, only the audio is saved.", table: "Speech"))
                    }
                }
                Section {
                    Button(app.text("Delete recording and text", table: "Speech"), systemImage: "trash", role: .destructive) { deleting = true }
                        .accessibilityIdentifier("announcement.delete")
                        .confirmationDialog(app.text("Delete recording and text", table: "Speech"), isPresented: $deleting) {
                            Button(app.text("Delete recording and text", table: "Speech"), role: .destructive) { session.delete(entry) }
                            Button(app.text("Cancel"), role: .cancel) {}
                        }
                }
            }
        }
        .navigationTitle(app.timestamp(entry.date))
        .navigationBarTitleDisplayMode(.inline)
        .announcementLifecycle(session)
    }
}

private struct LanguageCandidates: View {
    @Environment(\.appLocale) private var app
    let codes: [String]

    var body: some View {
        Label(codes.map { app.currentLocale.localizedString(forLanguageCode: $0) ?? $0 }.joined(separator: " · "), systemImage: "questionmark.bubble")
            .accessibilityIdentifier("announcement.candidates")
    }
}

private struct CaptionText: View {
    @Environment(\.appLocale) private var app
    let caption: Announcement.Caption
    let language: String
    let target: String?
    var pending = false
    var live = false

    var body: some View {
        Text(TranslatedText.spoken(caption.text, language: language)).font(.title3).textSelection(.enabled)
        if let target, target != language {
            if let result = caption.translation {
                Label(app.translationWarning, systemImage: "exclamationmark.triangle").font(.footnote)
                Text(TranslatedText.spoken(result, language: target)).font(.title2.bold()).textSelection(.enabled)
                TranslationChecks(source: caption.text, result: result)
                CompareLink(text: caption.text, result: result, source: language, target: target, trace: caption.trace, canOpen: !live)
            } else if pending {
                ProgressView(app.text("Translation", table: "Translation"))
            } else {
                Text(app.text("The translation of this part did not work.", table: "Notice")).font(.callout)
            }
        }
    }
}

private struct AnnouncementTranslation: View {
    @Environment(\.appLocale) private var app
    @State private var details: NoticeDetails

    init(entry: Announcement) { _details = State(initialValue: NoticeDetails(NoticeText(announcement: entry))) }

    var body: some View {
        NoticeTranslation(details: details)
            .task { await details.translator.check(details.language, app.language.rawValue) }
            .translationTask(details.translator.download) { session in
                await details.translator.finishDownload { try await session.prepareTranslation() }
            }
            .runsWhileVisible(stop: details.stopTranslation)
    }
}

private struct AnnouncementIssue: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    let session: AnnouncementSession

    var body: some View {
        if let issue = session.issue {
            let message = message(issue)
            Label(message, systemImage: "exclamationmark.triangle")
                .onAppear { AccessibilityNotification.Announcement(message).post() }
            if issue == .denied, let url = URL(string: UIApplication.openSettingsURLString) {
                Button(app.text("Open Settings", table: "Speech"), systemImage: "gear") { openURL(url) }
            }
        }
    }

    private func message(_ issue: AnnouncementSession.Issue) -> String {
        switch issue {
        case .denied: SpeechInput.Problem.denied.message(app)
        case .microphone: SpeechInput.Problem.failed.message(app)
        case .interrupted: app.text("Another app or a call interrupted the sound. Start it again.", table: "Whistle")
        case .playback: app.text("Could not play the sound. Try again.", table: "Whistle")
        case .audio(.invalid): app.text("Cannot read this audio. Select another file.", table: "Speech")
        case .audio(.tooLong): app.text("Up to 10 minutes. Audio and text stay on this iPhone outside the locked plan.", table: "Speech")
        case .audio(.storage): app.text("The files could not be saved on this iPhone.", table: "Packages")
        case .audio(.silent): app.text("No speech detected.", table: "Speech")
        case .audio(.recognition): app.text("Could not transcribe the audio.", table: "Speech")
        }
    }
}

private extension View {
    func announcementLifecycle(_ session: AnnouncementSession) -> some View {
        let center = NotificationCenter.default
        return toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton { session.leave() } } }
            .keepsAwake(while: session.phase == .recording || session.phase == .reading)
            .runsWhileVisible(stop: session.leave)
            .onReceive(center.publisher(for: AVAudioSession.didBecomeInactiveNotification).receive(on: DispatchQueue.main)) { note in
                let context = note.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                if context?.source != .app { session.interrupt() }
            }
            .onReceive(center.publisher(for: .AVAudioEngineConfigurationChange).receive(on: DispatchQueue.main)) { note in
                if (note.object as? AVAudioEngine)?.isRunning == false { session.interrupt() }
            }
            .onReceive(center.publisher(for: AVAudioSession.mediaServicesWereResetNotification).receive(on: DispatchQueue.main)) { _ in session.interrupt() }
    }
}
