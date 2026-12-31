import ActivityKit
import SwiftUI

/// Shows the time of one tool on the lock screen. Only the user starts it.
@Observable @MainActor
final class LiveTimer {
    typealias State = LiveTimerAttributes.ContentState

    enum Problem { case off, failed }

    let kind: LiveTimerAttributes.Kind
    private(set) var shown: State?
    private(set) var problem: Problem?
    /// The changes run one after the other, so an older time never replaces a newer one.
    private var work: Task<Void, Never>?

    init(_ kind: LiveTimerAttributes.Kind) { self.kind = kind }

    // `Activity` is not `Sendable`. A value from a `nonisolated` property can go to its asynchronous functions.
    private nonisolated var activities: [Activity<LiveTimerAttributes>] {
        Activity<LiveTimerAttributes>.activities.filter { $0.attributes.kind == kind }
    }

    private nonisolated var running: Activity<LiveTimerAttributes>? {
        activities.first { [.active, .stale, .pending].contains($0.activityState) }
    }

    /// The user or iOS can remove the timer at any time.
    func refresh() { shown = running?.content.state }

    func show(_ state: State) {
        problem = nil
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return problem = .off }
        change { await $0.replace(with: state) }
    }

    /// A new timer has its own eight hours. iOS can also keep an ended timer on the lock screen for hours.
    private func replace(with state: State) async {
        await endAll()
        do {
            _ = try Activity.request(attributes: LiveTimerAttributes(kind: kind, requested: .now), content: Self.content(state))
        } catch {
            problem = .failed
        }
    }

    /// Corrects a timer that is on the lock screen. Without a known time, the timer goes away. It never starts one.
    func correct(_ state: State?) {
        change { timer in
            // An ended timer can still show an old time.
            guard let state, let running = timer.running else { return await timer.endAll() }
            guard !running.content.state.hasSameTimes(as: state) else { return }
            if state.fits(at: running.attributes.requested) {
                await running.update(Self.content(state))
            } else {
                await timer.replace(with: state)
            }
        }
    }

    func remove() {
        problem = nil
        change { await $0.endAll() }
    }

    private func change(_ action: @escaping @MainActor (LiveTimer) async -> Void) {
        work = Task { [last = work] in
            await last?.value
            await action(self)
            refresh()
        }
    }

    private nonisolated func endAll() async {
        for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// At the stale date, iOS draws the timer again and the text tells that the time passed.
    private static func content(_ state: State) -> ActivityContent<State> {
        ActivityContent(state: state, staleDate: state.end.date)
    }
}

/// The controls of the timer in a tool.
struct LiveTimerSection: View {
    @Environment(\.appLocale) private var app
    let timer: LiveTimer
    /// The time that the tool shows now. Nil if there is no time to count.
    let state: LiveTimer.State?
    var note: String?
    /// The entries are complete. Then a timer without an equal result is wrong.
    var hasResult = false

    private func time(_ shown: LiveTimer.State) -> String {
        var style = Date.FormatStyle.dateTime.day().month().hour().minute().locale(app.locale)
        style.timeZone = shown.timeZone
        return shown.end.date.formatted(style)
    }

    var body: some View {
        if state != nil || timer.shown != nil {
            Section {
                if let shown = timer.shown {
                    Label {
                        VStack(alignment: .leading) {
                            Text(app.text("Shown on the lock screen", table: "LiveTimer"))
                            Text(verbatim: "\(shown.end.label): \(time(shown))").font(.subheadline).foregroundStyle(.secondary)
                        }
                    } icon: { Image(systemName: "lock.iphone") }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("timer.shown")
                    if hasResult, state?.fits() != true {
                        Label(app.text("The timer does not agree with the result above. Remove it.", table: "LiveTimer"), systemImage: "exclamationmark.triangle.fill")
                            .accessibilityIdentifier("timer.conflict")
                    }
                    if let state, state.fits(), !state.hasSameTimes(as: shown) {
                        Button(app.text("Update the time on the lock screen", table: "LiveTimer")) { timer.show(state) }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("timer.update")
                    }
                    Button(app.text("Remove from the lock screen", table: "LiveTimer")) { timer.remove() }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("timer.remove")
                } else if let state, state.fits() {
                    Button(app.text("Show on the lock screen", table: "LiveTimer"), systemImage: "lock.iphone") { timer.show(state) }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("timer.show")
                } else {
                    Text(app.text("iOS shows a timer for up to 8 hours. Come back when less than 8 hours are left.", table: "LiveTimer"))
                        .accessibilityIdentifier("timer.later")
                }
                switch timer.problem {
                case .off:
                    Label(app.text("Live Activities are off. Turn them on for Luchina in the iPhone settings.", table: "LiveTimer"), systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("timer.off")
                case .failed:
                    Label(app.text("iOS could not show the timer. Try again.", table: "LiveTimer"), systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("timer.failed")
                case nil: EmptyView()
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.text("iOS can remove the timer, for example after a restart. If it disappears, the time limit still applies.", table: "LiveTimer"))
                    if let note { Text(note) }
                    Text(app.text("Anyone who sees this iPhone can see the timer. It contains no data of your family plan.", table: "LiveTimer"))
                }
            }
        }
    }
}
