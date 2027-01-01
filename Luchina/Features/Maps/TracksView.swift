import CryptoKit
import SwiftUI

/// Records a track and shows the saved ones. A track tells where a person was, so it opens only with the plan.
struct TracksView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let navigator: Navigator
    /// Shows a line on the map. There is none without a saved map.
    var show: ((Track) -> Void)?
    /// Closes the screen after the way back starts, so that the map and the panel are visible.
    var close: () -> Void = {}

    private var key: Curve25519.KeyAgreement.PrivateKey? { session.hidden ? nil : session.trackKey }

    var body: some View {
        List {
            if let key {
                if navigator.back != nil || navigator.problem != nil || navigator.notSaved { Section { GuidancePanel(navigator: navigator) } }
                record(key)
                saved(key)
            } else {
                if navigator.recording != nil {
                    Section {
                        Label(app.text("A track is recorded", table: "Navigation"), systemImage: "record.circle")
                        Button(app.text("Stop recording", table: "Navigation"), systemImage: "stop.fill") { Task { await navigator.stopRecording(key: nil) } }
                            .accessibilityIdentifier("track.stop")
                    }
                }
                Section {
                    UnlockView(tab: .map).listRowInsets(.horizontal, 0)
                } footer: { Text(app.text("A track shows where you were. The app protects it like the plan.", table: "Navigation")) }
            }
        }
        .navigationTitle(app.text("Tracks", table: "Navigation"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task(id: key == nil) { if let key { await navigator.load(key) } }
    }

    private func record(_ key: Curve25519.KeyAgreement.PrivateKey) -> some View {
        Section {
            if let recording = navigator.recording {
                RecordingRow(navigator: navigator, recording: recording) {}
                if let points = navigator.recorded, points.count > 1, let show {
                    Button(app.text("Show on the map", table: "Maps"), systemImage: "map") { show(Track(id: recording.id, points: points)) }
                }
                Button(app.text("Go back to the start", table: "Navigation"), systemImage: "arrow.uturn.backward") {
                    Task {
                        // The plan can lock before this task starts.
                        if let key = self.key, await navigator.goBack(key: key, app) { close() }
                    }
                }
                .disabled((navigator.recorded?.count ?? 0) < 2).accessibilityIdentifier("track.back")
                Button(app.text("Stop recording", table: "Navigation"), systemImage: "stop.fill") { Task { await navigator.stopRecording(key: self.key) } }
                    .accessibilityIdentifier("track.stop")
            } else {
                if let id = navigator.interrupted, let track = navigator.tracks?.first(where: { $0.id == id }), let end = track.end {
                    DetailLabel(title: app.text("The last recording stopped when the app closed", table: "Navigation"),
                                detail: app.text("The track is saved until \(app.timestamp(end)).", table: "Navigation"),
                                symbol: "exclamationmark.triangle.fill", color: .orange).accessibilityIdentifier("track.interrupted")
                    Button(app.text("Continue this track", table: "Navigation"), systemImage: "record.circle") { navigator.record(track, key: key) }
                        .accessibilityIdentifier("track.continue")
                }
                Button(app.text("Record a new track", table: "Navigation"), systemImage: "record.circle") { navigator.record(key: key) }
                    .accessibilityIdentifier("track.record")
            }
        } footer: {
            Text(app.text("The recording continues while the iPhone is locked or another app is open, until you stop it. This uses much battery power. If you close the app completely, the track has a gap.", table: "Navigation"))
        }
    }

    @ViewBuilder private func saved(_ key: Curve25519.KeyAgreement.PrivateKey) -> some View {
        Section {
            if let tracks = navigator.tracks {
                if tracks.isEmpty, navigator.unreadable.isEmpty { Text(app.text("No saved tracks", table: "Navigation")).foregroundStyle(.secondary).accessibilityIdentifier("track.none") }
                ForEach(tracks) { track in
                    NavigationLink { TrackView(navigator: navigator, track: track, show: show, close: close) } label: {
                        DetailLabel(title: track.start.map(app.timestamp) ?? app.text("Track", table: "Navigation"), detail: app.distance(track.meters), symbol: "point.bottomleft.forward.to.point.topright.scurvepath")
                    }
                    .accessibilityIdentifier("track.saved")
                }
                ForEach(navigator.unreadable, id: \.self) { id in
                    DetailLabel(title: app.text("This track cannot be opened", table: "Navigation"),
                                detail: app.text("Its file is damaged, or it belongs to an earlier plan.", table: "Navigation"), symbol: "exclamationmark.triangle.fill", color: .orange)
                    DeleteTrack(navigator: navigator, id: id)
                }
            } else { ProgressView() }
        } header: {
            Text(app.text("Saved tracks", table: "Navigation"))
        } footer: {
            Text(app.text("The tracks stay on this iPhone. They are not in a backup of the plan, and the app does not send them.", table: "Navigation"))
        }
    }
}

private struct DeleteTrack: View {
    @Environment(\.appLocale) private var app
    let navigator: Navigator
    let id: UUID
    var done: () -> Void = {}
    @State private var asking = false
    @State private var failed = false

    var body: some View {
        Button(app.text("Delete the track", table: "Navigation"), systemImage: "trash", role: .destructive) { asking = true }
            .accessibilityIdentifier("track.delete")
            .confirmationDialog(app.text("Delete this track? You cannot restore it.", table: "Navigation"), isPresented: $asking, titleVisibility: .visible) {
                Button(app.text("Delete the track", table: "Navigation"), role: .destructive) {
                    do {
                        try navigator.remove(id)
                        done()
                    } catch { failed = true }
                }.accessibilityIdentifier("track.confirmDelete")
            }
        if failed { Text(app.text("The track cannot be deleted. Try again.", table: "Navigation")).foregroundStyle(.red) }
    }
}

struct TrackView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let navigator: Navigator
    let track: Track
    let show: ((Track) -> Void)?
    let close: () -> Void

    var body: some View {
        List {
            Section {
                if let start = track.start { LabeledContent(app.text("Start", table: "Maps"), value: app.timestamp(start)) }
                if let end = track.end { LabeledContent(app.text("End", table: "Navigation"), value: app.timestamp(end)) }
                LabeledContent(app.text("Distance", table: "Maps"), value: app.distance(track.meters)).accessibilityIdentifier("track.distance")
            } footer: {
                if track.parts.count > 1 {
                    Text(app.text("The track has gaps, because the iPhone had no position there. The distance does not contain them.", table: "Navigation")).accessibilityIdentifier("track.gaps")
                }
            }
            Section {
                Button(app.text("Go back to the start", table: "Navigation"), systemImage: "arrow.uturn.backward") {
                    if navigator.goBack(along: track, app) { close() }
                }
                .disabled(track.points.count < 2).accessibilityIdentifier("track.goBack")
                if let show, track.points.count > 1 { Button(app.text("Show on the map", table: "Maps"), systemImage: "map") { show(track) } }
                if navigator.recording == nil, let key = session.trackKey {
                    Button(app.text("Continue this track", table: "Navigation"), systemImage: "record.circle") {
                        navigator.record(track, key: key)
                        dismiss()
                    }
                }
            } footer: {
                Text(app.text("The app shows the way that you came. It does not know if this way is still open or safe.", table: "Navigation") + " "
                    + app.text("The guidance and the voice continue while the iPhone is locked, until you end them. This uses much battery power.", table: "Navigation"))
            }
            Section { DeleteTrack(navigator: navigator, id: track.id) { dismiss() } }
        }
        .navigationTitle(app.text("Track", table: "Navigation"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .overlay { if session.household == nil || session.hidden { PrivacyCover() } }
        .onChange(of: session.household == nil) { _, locked in if locked { dismiss() } }
    }
}
