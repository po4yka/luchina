import SwiftUI

/// The present state of the guidance, of the way back and of the recording. The map shows it above its buttons.
struct GuidancePanel: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let navigator: Navigator
    var openSteps: () -> Void = {}
    var openTracks: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let isOpen = session.household != nil && !session.hidden
            if !isOpen, navigator.back != nil || navigator.drive?.destination.isPrivate == true {
                HStack(spacing: 8) {
                    Label(app.text("The guidance continues. Unlock the plan to see the way.", table: "Navigation"), systemImage: "lock.fill")
                        .font(.headline).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("guidance.locked")
                    EndButton(id: "guidance.end") { navigator.stopBack(); navigator.stopDrive() }
                }
            } else if let drive = navigator.drive { DrivePanel(navigator: navigator, drive: drive, open: openSteps) }
            if isOpen, let back = navigator.back { BackPanel(navigator: navigator, guide: back) }
            if let recording = navigator.recording { RecordingRow(navigator: navigator, recording: recording, open: openTracks) }
            if let text = problem { warning(text, "location.slash.fill").accessibilityIdentifier("guidance.problem") }
            if navigator.notSaved {
                warning(app.text("The track cannot be saved. Free some storage, and start again.", table: "Navigation"), "externaldrive.badge.exclamationmark").accessibilityIdentifier("track.notSaved")
            }
        }
        // The map needs space above the panel. The list of the steps has the full text size.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func warning(_ text: String, _ symbol: String) -> some View {
        Label(text, systemImage: symbol).font(.subheadline).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
    }

    private var problem: String? { navigator.problem.map { $0.text(app) } }
}

extension Navigator.Problem {
    @MainActor func text(_ app: AppLocale) -> String {
        switch self {
        case .denied: app.text("The app has no permission to read your position. Allow it in the settings of the iPhone.", table: "Navigation")
        case .imprecise: app.text("Precise Location is off for this app, so the position is too inaccurate. Turn it on in the settings of the iPhone.", table: "Navigation")
        case .lost: app.text("There is no position now. Look at the map and the signs.", table: "Navigation")
        }
    }
}

private struct VoiceButton: View {
    @Environment(\.appLocale) private var app
    @Bindable var navigator: Navigator

    var body: some View {
        if navigator.hasVoice != false {
            Toggle(app.text("Spoken directions", table: "Navigation"), systemImage: navigator.speaks ? "speaker.wave.2.fill" : "speaker.slash.fill", isOn: $navigator.speaks)
                .toggleStyle(.button).labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44)
                .accessibilityIdentifier("guidance.voice")
        }
    }
}

private struct EndButton: View {
    @Environment(\.appLocale) private var app
    let id: String
    let end: () -> Void

    var body: some View {
        Button(app.text("End the guidance", table: "Navigation"), systemImage: "xmark", action: end)
            .labelStyle(.iconOnly).buttonStyle(.bordered).frame(minWidth: 44, minHeight: 44).accessibilityIdentifier(id)
    }
}

private struct NoVoice: View {
    @Environment(\.appLocale) private var app
    let navigator: Navigator

    var body: some View {
        if navigator.hasVoice == false {
            Text(app.text("This iPhone has no voice for this language. The directions are only text.", table: "Navigation"))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct DrivePanel: View {
    @Environment(\.appLocale) private var app
    let navigator: Navigator
    let drive: Navigator.Drive
    let open: () -> Void

    var body: some View {
        let guide = drive.guide
        HStack(spacing: 8) {
            Button(action: open) {
                HStack(spacing: 12) {
                    Image(systemName: symbol).font(.title.weight(.semibold)).frame(minWidth: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline)
                        if let detail { Text(detail).font(.subheadline) }
                        Text(app.text("Still \(app.distance(guide.remaining)), about \(app.duration(guide.remainingSeconds))", table: "Navigation"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("guidance.next")
            VoiceButton(navigator: navigator)
            EndButton(id: "guidance.end") { navigator.stopDrive() }
        }
        NoVoice(navigator: navigator)
    }

    private var step: Route.Step? { drive.guide.nextStep.map { drive.guide.route.steps[$0] } }

    private var symbol: String {
        if drive.guide.hasArrived { return "flag.checkered" }
        return drive.guide.follower.isOff ? "arrow.trianglehead.2.clockwise" : step?.turn.symbol(drive.guide.route.side) ?? "arrow.up"
    }

    private var title: String {
        if drive.guide.hasArrived { return app.text("The route ends here.", table: "Navigation") }
        if drive.guide.follower.isOff { return app.text("You left the route.", table: "Navigation") }
        guard let step else { return "" }
        return app.distance(drive.guide.metersToNext) + " · " + app.title(step.turn)
    }

    private var detail: String? {
        if drive.guide.hasArrived {
            // The road ends before the place.
            return drive.guide.route.endGap >= 20 ? app.text("The route ends \(app.distance(drive.guide.route.endGap)) before the place.", table: "Maps") : nil
        }
        if drive.guide.follower.isOff {
            switch drive.search {
            case .none, .running: return app.text("Finding a route…", table: "Maps")
            case .failed: return app.text("There is no new route from here. The old route is on the map.", table: "Navigation")
            }
        }
        return step.flatMap { $0.streets.isEmpty ? nil : $0.streets.joined(separator: ", ") }
    }
}

private struct BackPanel: View {
    @Environment(\.appLocale) private var app
    let navigator: Navigator
    let guide: TrackGuide

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 12) {
                Arrow(bearing: guide.hasArrived ? nil : guide.bearing, heading: navigator.heading, isDone: guide.hasArrived)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    if !guide.hasArrived {
                        if let way { Text(way).font(.subheadline) }
                        // The line has no way in a gap, so the distance to it tells nothing.
                        if let deviation = guide.deviation, !guide.isInGap {
                            Text(app.text("\(app.distance(deviation)) from the track", table: "Navigation")).font(.subheadline)
                                .foregroundStyle(guide.isOff ? .orange : .secondary)
                        }
                        if guide.isInGap { Text(app.text("This part has no recorded way.", table: "Navigation")).font(.subheadline).foregroundStyle(.orange) }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("back.state")
            VoiceButton(navigator: navigator)
            EndButton(id: "back.end") { navigator.stopBack() }
        }
        NoVoice(navigator: navigator)
    }

    private var title: String {
        if guide.hasArrived { return app.text("You are at the start of the track.", table: "Navigation") }
        guard guide.deviation != nil else { return app.text("Waiting for your position…", table: "Navigation") }
        return app.text("\(app.distance(guide.remaining)) to the start", table: "Navigation")
    }

    private var way: String? {
        guide.bearing.map { bearing in
            let side = app.direction(Int((bearing / 45).rounded()) % 8)
            return app.text("Direction: \(side)", table: "Navigation")
        }
    }
}

/// Points to the track if the iPhone has a compass. Without it, north is at the top, as on the map.
private struct Arrow: View {
    let bearing: Double?
    let heading: Double?
    let isDone: Bool

    var body: some View {
        Image(systemName: isDone ? "flag.checkered" : bearing == nil ? "location.magnifyingglass" : "location.north.fill")
            .font(.title.weight(.semibold))
            .rotationEffect(.degrees(isDone ? 0 : bearing.map { $0 - (heading ?? 0) } ?? 0))
            .frame(minWidth: 40)
            .accessibilityHidden(true)
    }
}

struct RecordingRow: View {
    @Environment(\.appLocale) private var app
    let navigator: Navigator
    let recording: Navigator.Recording
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    // The plan can be locked. Then the row tells only that the app reads the position.
                    Text(app.text("A track is recorded", table: "Navigation") + (navigator.recorded == nil ? "" : " · " + app.distance(recording.meters))).font(.subheadline.weight(.semibold))
                    if navigator.savesPower { Text(app.text("Low Power Mode: the track has fewer points.", table: "Navigation")).font(.caption).foregroundStyle(.secondary) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            } icon: { Image(systemName: "record.circle").foregroundStyle(.red) }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("track.recording")
    }
}

/// All steps of the guidance. The next one has a mark.
struct StepsView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let navigator: Navigator
    let area: SavedArea

    var body: some View {
        List {
            if let drive = navigator.drive {
                Section {
                    DetailLabel(title: app.text("Check the way yourself", table: "Maps"),
                                detail: app.text("The app does not know about closed roads, damage or danger. Follow the signs and the officials on site.", table: "Maps"),
                                symbol: "exclamationmark.triangle.fill", color: .orange)
                }
                StepsSection(route: drive.guide.route, area: area, next: drive.guide.nextStep)
            }
        }
        .navigationTitle(app.text("Steps", table: "Maps"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .overlay { if navigator.drive?.destination.isPrivate == true, session.household == nil || session.hidden { PrivacyCover() } }
        .onChange(of: navigator.drive == nil) { _, ended in if ended { dismiss() } }
    }
}
