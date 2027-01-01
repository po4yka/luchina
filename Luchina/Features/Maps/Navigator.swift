import AVFoundation
import CoreLocation
import CryptoKit
import SwiftUI
import UIKit

@Observable @MainActor
final class Navigator {
    static let shared = Navigator()

    struct Recording {
        let id: UUID
        let started: Date
        fileprivate var writer: TrackWriter
        fileprivate var filter = TrackFilter()
        fileprivate var buffer: [TrackPoint] = []
        fileprivate var saved = Date.now
        fileprivate var earlier = 0.0
        var meters: Double { earlier + filter.meters }
    }

    struct Drive {
        enum Search: Equatable { case none, running, failed(RouteError) }

        var guide: RouteGuide
        let destination: Destination
        let tiles: RouteTiles
        let area: TileHeader
        var search = Search.none
        fileprivate var searched = Date.distantPast
        fileprivate(set) var startsHere: Bool
    }

    enum Problem { case denied, imprecise, lost }

    private(set) var recording: Recording?
    private(set) var recorded: [TrackPoint]?
    private(set) var back: TrackGuide?
    @ObservationIgnored private var backID: UUID?
    var shown: Track?
    private(set) var drive: Drive?
    private(set) var fix: Fix?
    private(set) var heading: Double?
    private(set) var problem: Problem?
    private(set) var notSaved = false
    private(set) var tracks: [Track]?
    private(set) var unreadable: [UUID] = []
    private(set) var savesPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    private(set) var interrupted: UUID?
    private(set) var hasVoice: Bool?
    var speaks: Bool { didSet { settings.set(!speaks, forKey: Self.silentKey); if !speaks { stopVoice() } } }

    private static let recordingKey = "trackRecording"
    private static let silentKey = "guidanceSilent"
    private static let maxAge: TimeInterval = 15
    @ObservationIgnored let store: TrackStore
    @ObservationIgnored private let settings: UserDefaults
    @ObservationIgnored private let speaker = RouteVoice()
    @ObservationIgnored private var voice: (language: String, voice: AVSpeechSynthesisVoice?)?
    @ObservationIgnored private var app = AppLocale.suggested
    @ObservationIgnored private var feed: PositionFeed?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var lastGood: Date?
    @ObservationIgnored private var isInBackground = false
    @ObservationIgnored private var locks = 0
    @ObservationIgnored var onSay: ((String) -> Void)?
    @ObservationIgnored private let usesFeed: Bool

    init(store: TrackStore = .standard, settings: UserDefaults = .standard, usesFeed: Bool = true) {
        (self.store, self.settings, self.usesFeed) = (store, settings, usesFeed)
        speaks = !settings.bool(forKey: Self.silentKey)
        interrupted = settings.string(forKey: Self.recordingKey).flatMap(UUID.init)
        NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.powerChanged(ProcessInfo.processInfo.isLowPowerModeEnabled) }
        }
    }

    var hasPanel: Bool { isActive || problem != nil || notSaved }
    var isGuiding: Bool { back != nil || drive != nil }
    var isActive: Bool { recording != nil || back != nil || drive != nil }

    private func update() {
        KeepAwake.set(isGuiding, for: self)
        if !isGuiding { stopVoice() }
        if isActive, feed == nil {
            (problem, lastGood) = (nil, .now)
            let feed = PositionFeed { [weak self] in self?.receive($0) }
            self.feed = feed
            if usesFeed { feed.start(savesPower: savesPower && drive == nil) }
            watch = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(5))
                    self?.checkAge(.now)
                }
            }
        } else if isActive {
            if usesFeed { feed?.start(savesPower: savesPower && drive == nil) }
        } else {
            feed?.stop()
            watch?.cancel()
            (feed, watch, fix, heading, lastGood) = (nil, nil, nil, nil, nil)
            problem = nil
        }
    }

    func powerChanged(_ savesPower: Bool) {
        self.savesPower = savesPower
        if isActive { update() }
    }

    func receive(_ event: PositionFeed.Event) {
        switch event {
        case let .heading(degrees): heading = degrees
        case .denied: problem = .denied
        case .imprecise: problem = .imprecise
        case let .fix(fix): receive(fix)
        }
    }

    func receive(_ fix: Fix) {
        guard isActive else { return }
        self.fix = fix
        if fix.isGood {
            lastGood = fix.date
            if problem == .lost || problem == .imprecise || problem == .denied { problem = nil }
        }
        record(fix)
        followTrack(fix)
        followRoute(fix)
    }

    func checkAge(_ now: Date) {
        guard isActive, problem == nil, let lastGood, now.timeIntervalSince(lastGood) > Self.maxAge else { return }
        problem = .lost
        if back != nil || drive != nil { say(app.text("There is no position now. Look at the map and the signs.", table: "Navigation")) }
    }

    func record(_ track: Track? = nil, key: Curve25519.KeyAgreement.PrivateKey) {
        guard recording == nil else { return }
        do {
            let id = track?.id ?? UUID()
            recording = Recording(id: id, started: track?.start ?? .now, writer: try store.write(id, key.publicKey), earlier: track?.meters ?? 0)
            recorded = track?.points ?? []
            settings.set(id.uuidString, forKey: Self.recordingKey)
            (interrupted, problem, notSaved) = (nil, nil, false)
            tracks?.removeAll { $0.id == id }
            if shown?.id == id { shown = nil }
        } catch { notSaved = true }
        update()
    }

    private func record(_ fix: Fix) {
        guard var recording else { return }
        recording.filter.spacing = savesPower ? 20 : 5
        if let point = recording.filter.add(fix) {
            recording.buffer.append(point)
            recorded?.append(point)
        }
        self.recording = recording
        if recording.buffer.count >= 10 || fix.date.timeIntervalSince(recording.saved) >= 15 { save() }
    }

    private func save() {
        guard var recording else { return }
        do {
            try recording.writer.append(recording.buffer)
            (recording.buffer, recording.saved) = ([], .now)
            self.recording = recording
        } catch {
            notSaved = true
            endRecording()
        }
    }

    func stopRecording(key: Curve25519.KeyAgreement.PrivateKey?) async {
        save()
        let id = recording?.id
        endRecording()
        if let id, let key, let track = try? store.read(id, key), track.points.count < 2 { try? store.remove(id) }
        if let key { await load(key) }
    }

    private func endRecording() {
        recording?.writer.close()
        (recording, recorded) = (nil, nil)
        settings.removeObject(forKey: Self.recordingKey)
        update()
    }

    func forgetInterrupted() {
        interrupted = nil
        if recording == nil { settings.removeObject(forKey: Self.recordingKey) }
    }

    func load(_ key: Curve25519.KeyAgreement.PrivateKey) async {
        let (store, active, locks) = (store, recording?.id, locks)
        save()
        let result = await Task.detached(priority: .userInitiated) {
            store.ids.map { id in (id, try? store.read(id, key)) }
        }.value
        guard !Task.isCancelled, locks == self.locks else { return }
        if recording != nil, recorded == nil { recorded = result.first { $0.0 == active }?.1?.points }
        tracks = result.compactMap(\.1).filter { $0.id != active }.sorted { ($0.start ?? .distantPast) > ($1.start ?? .distantPast) }
        unreadable = result.filter { $0.1 == nil }.map(\.0)
    }

    func remove(_ id: UUID) throws {
        guard id != recording?.id else { throw TrackError.notSaved }
        try store.remove(id)
        if shown?.id == id { shown = nil }
        if backID == id { stopBack() }
        tracks?.removeAll { $0.id == id }
        unreadable.removeAll { $0 == id }
        if interrupted == id { forgetInterrupted() }
    }

    func lock() {
        locks += 1
        save()
        (tracks, recorded, shown) = (nil, nil, nil)
        unreadable = []
        if !isInBackground { (back, backID) = (nil, nil) }
        if let drive, !drive.startsHere || (drive.destination.isPrivate && !(isInBackground && drive.destination.isMeetingPoint)) { self.drive = nil }
        update()
    }

    func enterBackground() {
        isInBackground = true
        save()
    }

    func enterForeground() {
        isInBackground = false
        if isActive { lastGood = .now }
    }

    @discardableResult
    func goBack(along track: Track, _ app: AppLocale) -> Bool {
        guard let guide = TrackGuide(track.parts.map { $0.map(\.coordinate) }) else { return false }
        self.app = app
        (drive, back, backID) = (nil, guide, track.id)
        prepareVoice()
        update()
        return true
    }

    func goBack(key: Curve25519.KeyAgreement.PrivateKey, _ app: AppLocale) async -> Bool {
        guard let id = recording?.id else { return false }
        let locks = locks
        await stopRecording(key: key)
        guard locks == self.locks, let track = tracks?.first(where: { $0.id == id }) else { return false }
        return goBack(along: track, app)
    }

    func stopBack() {
        (back, backID) = (nil, nil)
        update()
    }

    private func followTrack(_ fix: Fix) {
        guard var guide = back else { return }
        let events = guide.update(fix)
        back = guide
        for event in events {
            switch event {
            case .left:
                let way = guide.bearing.map { app.direction(Int(($0 / 45).rounded()) % 8) } ?? ""
                let away = app.distance(guide.deviation ?? 0)
                say(app.text("You left the track. It is \(away) away. Direction: \(way).", table: "Navigation"))
            case .returned: say(app.text("You are on the track again.", table: "Navigation"))
            case .gap: say(app.text("The iPhone did not record the next part. The line is straight there, and the way can be different.", table: "Navigation"))
            case .arrived: say(app.text("You are at the start of the track.", table: "Navigation"))
            }
        }
    }

    func follow(_ route: Route, from origin: MapModel.Origin, to destination: Destination, by mode: RouteMode, in area: SavedArea, _ app: AppLocale) {
        guard let tiles = area.routes, route.line.count > 1 else { return }
        self.app = app
        let startsHere = if case .device = origin { true } else { false }
        (back, backID) = (nil, nil)
        drive = Drive(guide: RouteGuide(route: route, mode: mode), destination: destination, tiles: tiles, area: area.header, startsHere: startsHere)
        prepareVoice()
        update()
    }

    func stopDrive() {
        drive = nil
        update()
    }

    private func followRoute(_ fix: Fix) {
        guard var drive else { return }
        let events = drive.guide.update(fix)
        if !drive.guide.follower.isOff, drive.startsHere { drive.search = .none }
        self.drive = drive
        for event in events {
            switch event {
            case let .turn(step, meters, isNow): say(app.announcement(drive.guide.route, step, meters, isNow: isNow))
            case .left: say(app.text("You left the route.", table: "Navigation"))
            case .returned: say(app.text("You are on the route again.", table: "Navigation"))
            case .arrived: say(app.text("The route ends here.", table: "Navigation"))
            }
        }
        if fix.isGood, drive.guide.follower.isOff || !drive.startsHere, drive.search != .running, fix.date.timeIntervalSince(drive.searched) >= 15 {
            self.drive?.search = .running
            self.drive?.searched = fix.date
            Task { await findNewRoute(from: fix) }
        }
    }

    private func findNewRoute(from fix: Fix) async {
        guard let drive else { return }
        let (destination, mode) = (drive.destination, drive.guide.mode)
        let result: Result<Route, RouteError>
        if drive.area.contains(fix.coordinate) {
            do throws(RouteError) { result = .success(try await RouteEngine.shared.route(in: drive.tiles, from: fix.coordinate, to: destination.coordinate, by: mode)) }
            catch { result = .failure(error) }
        } else { result = .failure(.outside) }
        guard self.drive?.destination == destination, self.drive?.guide.mode == mode, self.drive.map({ $0.guide.follower.isOff || !$0.startsHere }) == true else { return }
        switch result {
        case let .success(route) where route.line.count > 1:
            self.drive?.guide = RouteGuide(route: route, mode: mode)
            self.drive?.search = .none
            self.drive?.startsHere = true
            say(app.text("New route: \(app.distance(route.meters)).", table: "Navigation"))
        case .success: self.drive?.search = .failed(.failed)
        case let .failure(error): self.drive?.search = .failed(error)
        }
    }

    private func prepareVoice() {
        let language = app.language.rawValue
        guard voice?.language != language else { return }
        hasVoice = nil
        Task {
            let found = await Task.detached { PhraseSpeaker.voice(for: language) }.value
            voice = (language, found)
            hasVoice = found != nil
        }
    }

    private func stopVoice() { Task { @SoundActor [speaker] in speaker.stop() } }

    private func say(_ text: String) {
        onSay?(text)
        if UIAccessibility.isVoiceOverRunning {
            var message = AttributedString(text)
            message.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(message).post()
        } else if speaks, let voice = voice?.voice {
            Task { @SoundActor [speaker] in speaker.speak(text, voice: voice) }
        }
    }
}

extension AppLocale {
    func title(_ turn: Route.Turn) -> String {
        switch turn {
        case .start: text("Start", table: "Maps")
        case .straight: text("Straight ahead", table: "Maps")
        case .slightRight: text("Keep right", table: "Maps")
        case .right: text("Turn right", table: "Maps")
        case .sharpRight: text("Sharp turn to the right", table: "Maps")
        case .uTurn: text("Turn around", table: "Maps")
        case .sharpLeft: text("Sharp turn to the left", table: "Maps")
        case .left: text("Turn left", table: "Maps")
        case .slightLeft: text("Keep left", table: "Maps")
        case let .roundabout(exit?): text("Roundabout, exit \(exit.formatted(.number.locale(locale)))", table: "Maps")
        case .roundabout(nil): text("Roundabout", table: "Maps")
        case .ferry: text("Ferry", table: "Maps")
        case .stairs: text("Stairs", table: "Maps")
        case .end: text("End of the route", table: "Maps")
        }
    }

    func announcement(_ route: Route, _ step: Int, _ meters: Double, isNow: Bool) -> String {
        let item = route.steps[step]
        let name = ([title(item.turn)] + item.streets.prefix(1)).joined(separator: ", ")
        let way = distance(max(10, (meters / 10).rounded() * 10))
        return isNow ? name : text("In \(way): \(name)", table: "Navigation")
    }
}
