import ActivityKit
import SwiftUI
import WidgetKit

/// The timer of a tool on the lock screen and in the Dynamic Island.
struct LiveTimerWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LiveTimerAttributes.self) { context in
            LiveTimerView(timer: LiveTimerFace(context))
                .padding()
                .widgetURL(context.attributes.kind.function.url)
        } dynamicIsland: { context in
            let timer = LiveTimerFace(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) { LiveTimerView(timer: timer) }
            } compactLeading: {
                timer.icon
            } compactTrailing: {
                timer.countdown.frame(maxWidth: 64)
            } minimal: {
                timer.icon
            }
            .widgetURL(context.attributes.kind.function.url)
        }
    }
}

/// The parts of a timer. After the end, no part shows a running time.
@MainActor
struct LiveTimerFace {
    let state: LiveTimerAttributes.ContentState
    let symbol: String
    let isOver: Bool

    init(_ context: ActivityViewContext<LiveTimerAttributes>) {
        state = context.state
        symbol = context.attributes.kind.function.symbol
        isOver = context.isStale || context.state.isOver()
    }

    var icon: some View {
        Image(systemName: isOver ? "exclamationmark.triangle.fill" : symbol)
            .foregroundStyle(isOver ? .orange : .primary)
            .accessibilityLabel(Text(verbatim: isOver ? "\(state.title). \(state.passed)" : state.title))
    }

    @ViewBuilder var countdown: some View {
        if isOver {
            Text(verbatim: "0:00").accessibilityLabel(Text(verbatim: state.passed))
        } else {
            Text(timerInterval: state.start ... state.end.date, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .environment(\.locale, Locale(identifier: state.locale))
        }
    }
}

struct LiveTimerView: View {
    let timer: LiveTimerFace
    private var state: LiveTimerAttributes.ContentState { timer.state }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Label { Text(verbatim: state.title) } icon: { timer.icon.accessibilityHidden(true) }.font(.headline)
                Spacer(minLength: 8)
                if !timer.isOver { timer.countdown.font(.title.bold()).layoutPriority(1) }
            }
            if timer.isOver { Text(verbatim: state.passed).font(.title3.bold()) }
            row(state.end)
            if let later = state.later { row(later) }
            if let note = state.note { Text(verbatim: note).font(.footnote).foregroundStyle(.secondary) }
        }
        .minimumScaleFactor(0.6)
        // iOS cuts a view that is higher than 160 points.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .environment(\.locale, Locale(identifier: state.locale))
        .environment(\.timeZone, state.timeZone)
        .accessibilityElement(children: .combine)
    }

    private func row(_ moment: LiveTimerAttributes.Moment) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: moment.label)
            Spacer(minLength: 8)
            Text(moment.date, style: .time).bold().layoutPriority(1)
        }
        .font(.subheadline)
    }
}
