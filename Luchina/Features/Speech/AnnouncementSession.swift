import AVFoundation
import Observation

@MainActor @Observable
final class AnnouncementSession {
    enum Phase { case idle, permission, recording, finishing, reading }
    enum Issue: Equatable { case denied, microphone, interrupted, playback, audio(AnnouncementAudio.Problem) }

    private(set) var phase = Phase.idle
    private(set) var elapsed = 0.0
    private(set) var draft = ""
    private(set) var saved: [Announcement] = []
    private(set) var playing = false
    private(set) var position = 0.0
    var target: String?
    private(set) var live: AnnouncementDecoder.Update?
    var issue: Issue?
    var selected: UUID?
    let store: AnnouncementStore
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var capture: (sound: SpeechSound, stop: @MainActor () -> Void)?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var present = false

    init(store: AnnouncementStore = .shared) { self.store = store }

    func refresh() {
        do { saved = try store.list() }
        catch { issue = .audio(.storage) }
    }

    func record(language: String, package: InstalledPackage?, system: SpeechInput.System = .init(record: {
        try SpeechInput.record(limit: AnnouncementAudio.limit)
    })) {
        guard phase == .idle else { return }
        issue = nil
        phase = .permission
        work = Task {
            let granted = await system.isAllowed()
            guard !Task.isCancelled else { return }
            guard granted else { return end(.denied) }
            do {
                let recording = try system.record()
                capture = recording
                timer = Task {
                    try? await Task.sleep(for: .seconds(AnnouncementAudio.limit))
                    if !Task.isCancelled { stop() }
                }
                start(.microphone(recording.sound), language, package)
            } catch { end(.microphone) }
        }
    }

    func read(_ url: URL, language: String, package: InstalledPackage?) {
        guard phase == .idle else { return }
        start(.file(url), language, package)
    }

    func retry(_ entry: Announcement, language: String, package: InstalledPackage) {
        guard phase == .idle else { return }
        stopPlaying()
        start(.saved(entry), language, package)
    }

    private func start(_ source: AnnouncementAudio.Source, _ language: String, _ package: InstalledPackage?) {
        live = nil
        let packages = Array(PackageStore.shared.installed.values)
        let target = target
        (issue, draft, elapsed, present) = (nil, "", 0, true)
        phase = capture == nil ? .reading : .recording
        work = Task(priority: .medium) { [self] in
            do {
                let result = try await AnnouncementAudio.process(source, language: language, package: package, store: store,
                                                                 packages: packages, target: target, update: { [weak self] update in
                    if !Task.isCancelled { self?.live = update }
                }) { [weak self] elapsed, text in
                    guard let self, !Task.isCancelled else { return }
                    self.elapsed = elapsed
                    self.draft = text
                }
                guard !Task.isCancelled else { return }
                refresh()
                if present { selected = result.entry.id }
                end(issue ?? result.problem.map(Issue.audio))
            } catch {
                if !Task.isCancelled { end(.audio(error as? AnnouncementAudio.Problem ?? .invalid)) }
            }
        }
    }

    private func end(_ issue: Issue?) {
        stop()
        (self.issue, phase, draft, work) = (issue, .idle, "", nil)
    }

    func stop() {
        guard let capture else { return }
        timer?.cancel()
        timer = nil
        capture.stop()
        capture.sound.close()
        self.capture = nil
        phase = .finishing
    }

    func leave() {
        present = false
        stopPlaying()
        stop()
        if phase == .reading || phase == .permission {
            work?.cancel()
            end(nil)
        }
    }

    func interrupt() {
        if phase == .recording || playing { issue = .interrupted }
        stopPlaying()
        stop()
    }

    func play(_ entry: Announcement, caption: Announcement.Caption? = nil, slow: Bool = false) {
        stopPlaying()
        issue = nil
        do {
            let player = try AVAudioPlayer(contentsOf: store.audio(entry.id))
            player.enableRate = true
            player.rate = slow ? 0.75 : 1
            player.currentTime = Double(caption?.start ?? 0)
            let end = caption.map { Double($0.end) } ?? player.duration
            guard player.play() else { throw AnnouncementAudio.Problem.invalid }
            self.player = player
            playing = true
            timer = Task {
                while player.isPlaying && player.currentTime < end && !Task.isCancelled {
                    position = player.currentTime
                    try? await Task.sleep(for: .milliseconds(50))
                }
                if !Task.isCancelled { stopPlaying() }
            }
        } catch { issue = .playback }
    }

    func seek(_ time: Double) {
        player?.currentTime = time
        position = time
    }

    func stopPlaying() {
        guard let player else { return }
        timer?.cancel()
        timer = nil
        player.stop()
        self.player = nil
        playing = false
        position = 0
    }

    func delete(_ entry: Announcement) {
        stopPlaying()
        do {
            try store.item(entry.id).delete()
            saved.removeAll { $0.id == entry.id }
            selected = nil
            issue = nil
        } catch { issue = .audio(.storage) }
    }
}
