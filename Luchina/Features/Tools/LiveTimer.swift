import ActivityKit
import SwiftUI

@Observable @MainActor
final class LiveTimer {
    typealias State = LiveTimerAttributes.ContentState

    enum Problem { case off, failed }

    let kind: LiveTimerAttributes.Kind
    private(set) var shown: State?
    private(set) var problem: Problem?
    private var work: Task<Void, Never>?

    init(_ kind: LiveTimerAttributes.Kind) { self.kind = kind }

    private nonisolated var activities: [Activity<LiveTimerAttributes>] {
        Activity<LiveTimerAttributes>.activities.filter { $0.attributes.kind == kind }
    }

    private nonisolated var running: Activity<LiveTimerAttributes>? {
        activities.first { [.active, .stale, .pending].contains($0.activityState) }
    }

    func refresh() { shown = running?.content.state }

    func show(_ state: State) {
        problem = nil
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return problem = .off }
        change { await $0.replace(with: state) }
    }

    private func replace(with state: State) async {
        await endAll()
        do {
            _ = try Activity.request(attributes: LiveTimerAttributes(kind: kind, requested: .now), content: Self.content(state))
        } catch {
            problem = .failed
        }
    }

    func correct(_ state: State?) {
        change { timer in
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

    private static func content(_ state: State) -> ActivityContent<State> {
        ActivityContent(state: state, staleDate: state.end.date)
    }
}

struct LiveTimerSection: View {
    @Environment(\.appLocale) private var app
    let timer: LiveTimer
    let state: LiveTimer.State?
    var note: String?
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
