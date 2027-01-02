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

private struct AnnouncementsView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var plan: Session?
    @State private var session = AnnouncementSession()
    @State private var choosing = false
    @AppStorage("announcementLanguage") private var preferred = ""
    private let packages = PackageStore.shared

    private var language: String {
        [preferred, app.language.rawValue].first(where: SpeechModels.languages.contains) ?? "en"
    }

    private var package: InstalledPackage? { SpeechModels.package(for: language, in: packages.installed.values) }

    var body: some View {
        List {
            if session.phase == .idle {
                Section {
                    AnnouncementLanguage(language: Binding(get: { language }, set: { preferred = $0 }))
                    Button { session.record(language: language, package: package) } label: {
                        LargeActionLabel(title: app.text("Record", table: "Speech"), symbol: "mic.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier("announcement.record")
                    Button(app.text("Import audio", table: "Speech"), systemImage: "square.and.arrow.down") { choosing = true }
                        .accessibilityIdentifier("announcement.import")
                } footer: {
                    Text(app.text("Up to 10 minutes. Audio and text stay on this iPhone outside the locked plan.", table: "Speech"))
                }
                AnnouncementIssue(session: session)
                if package == nil {
                    Section {
                        Text(app.text("Without a speech package, only the audio is saved.", table: "Speech"))
                        if packages.trust.canDownload { SpeechOffer(store: packages, language: language, forAudio: true).id(language) }
                    }
                }
                if !session.saved.isEmpty {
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
        .onChange(of: plan?.urgent) { if $1 == true { session.leave() } }
        .navigationDestination(item: $session.selected) { id in
            if let entry = session.saved.first(where: { $0.id == id }) {
                RecordingView(session: session, entry: entry)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.audio]) { result in
            switch result {
            case let .success(url): session.read(url, language: language, package: package)
            case .failure: session.issue = .audio(.invalid)
            }
        }
    }
}

private func recordingSummary(_ entry: Announcement, _ app: AppLocale) -> String {
    let name = app.currentLocale.localizedString(forLanguageCode: entry.language) ?? entry.language
    return name + " · " + Duration.seconds(entry.duration).formatted(.time(pattern: .minuteSecond))
}

private struct AnnouncementLanguage: View {
    @Environment(\.appLocale) private var app
    @Binding var language: String

    var body: some View {
        Picker(app.text("Language", table: "Localizable"), selection: $language) {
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
            if !session.draft.isEmpty {
                Text(TranslatedText.spoken(String(session.draft.suffix(360)), language: language))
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
    private let packages = PackageStore.shared

    init(session: AnnouncementSession, entry: Announcement) {
        self.session = session
        self.entry = entry
        _language = State(initialValue: entry.language)
    }

    var body: some View {
        List {
            if session.phase != .idle {
                AnnouncementProgress(session: session, language: language)
            } else {
                Section {
                    Text(recordingSummary(entry, app))
                    if session.playing {
                        Slider(value: Binding(get: { session.position }, set: session.seek), in: 0 ... entry.duration) {
                            Text(app.text("Play", table: "Visualizations"))
                        }
                        .accessibilityValue(Duration.seconds(session.position).formatted(.time(pattern: .minuteSecond)))
                        Button(app.text("Stop", table: "Phrasebook"), systemImage: "stop.fill", action: session.stopPlaying)
                    } else {
                        Button(app.text("Play", table: "Visualizations"), systemImage: "play.fill") { session.play(entry) }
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
                    if entry.language != app.language.rawValue {
                        AnnouncementTranslation(entry: entry).id(entry)
                    }
                }
                Section {
                    AnnouncementLanguage(language: $language)
                    if let package = SpeechModels.package(for: language, in: packages.installed.values) {
                        Button(app.text("Transcribe", table: "Speech"), systemImage: "text.bubble") {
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
