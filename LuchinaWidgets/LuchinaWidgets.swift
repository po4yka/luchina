import AppIntents
import SwiftUI
import WidgetKit

@main
struct LuchinaWidgets: WidgetBundle {
    var body: some Widget {
        FunctionWidget()
        FunctionControl()
        LiveTimerWidget()
    }
}

struct FunctionWidgetConfiguration: WidgetConfigurationIntent {
    static let title = LocalizedStringResource("Function", table: "System")
    @Parameter(title: LocalizedStringResource("Function", table: "System"), default: .urgent) var target: PublicFunction
}

struct FunctionEntry: TimelineEntry {
    let date: Date
    let target: PublicFunction
}

/// The widget has no data of the user. It shows only the selected function, so it never needs a new timeline.
struct FunctionProvider: AppIntentTimelineProvider {
    func placeholder(in _: Context) -> FunctionEntry { FunctionEntry(date: .now, target: .urgent) }
    func snapshot(for configuration: FunctionWidgetConfiguration, in _: Context) async -> FunctionEntry { FunctionEntry(date: .now, target: configuration.target) }
    func timeline(for configuration: FunctionWidgetConfiguration, in _: Context) async -> Timeline<FunctionEntry> {
        Timeline(entries: [FunctionEntry(date: .now, target: configuration.target)], policy: .never)
    }
}

struct FunctionWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "function", intent: FunctionWidgetConfiguration.self, provider: FunctionProvider()) { entry in
            FunctionWidgetView(target: entry.target)
                .containerBackground(.background, for: .widget)
                .widgetURL(entry.target.url)
        }
        .configurationDisplayName(Text("Open a function", tableName: "System"))
        .description(Text("Opens a public function of Luchina. It does not read the family plan.", tableName: "System"))
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

struct FunctionWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let target: PublicFunction
    private var title: LocalizedStringResource { PublicFunction.caseDisplayRepresentations[target]?.title ?? LocalizedStringResource("Function", table: "System") }

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: target.symbol).font(.title2)
            }.accessibilityElement(children: .ignore).accessibilityLabel(Text(title))
        case .accessoryRectangular:
            Label { Text(title).font(.headline).minimumScaleFactor(0.6) } icon: { Image(systemName: target.symbol).widgetAccentable() }.frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading) {
                Image(systemName: target.symbol).font(.largeTitle).foregroundStyle(target == .urgent ? .red : .blue).widgetAccentable().accessibilityHidden(true)
                Spacer()
                Text(title).font(.headline).minimumScaleFactor(0.6)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

struct FunctionControlConfiguration: ControlConfigurationIntent {
    static let title = LocalizedStringResource("Function", table: "System")
    @Parameter(title: LocalizedStringResource("Function", table: "System"), default: .urgent) var target: PublicFunction
}

/// A control for Control Center, the lock screen and the Action button.
struct FunctionControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(kind: "function.control", intent: FunctionControlConfiguration.self) { configuration in
            ControlWidgetButton(action: OpenFunctionIntent(configuration.target)) {
                Label {
                    Text(PublicFunction.caseDisplayRepresentations[configuration.target]?.title ?? LocalizedStringResource("Function", table: "System"))
                } icon: { Image(systemName: configuration.target.symbol) }
            }
        }
        .displayName(LocalizedStringResource("Open a function", table: "System"))
        .description(LocalizedStringResource("Opens a public function of Luchina. It does not read the family plan.", table: "System"))
    }
}
