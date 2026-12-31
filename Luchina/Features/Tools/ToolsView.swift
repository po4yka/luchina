import SwiftUI

/// Describes a public tool. A tool must not read the private plan.
@MainActor struct Tool: Identifiable {
    let id: String
    let symbol: String
    let title: (AppLocale) -> String
    let detail: (AppLocale) -> String
    var isAvailable: () -> Bool = { true }
    /// The guides that link to this tool in their first step.
    var guides: Set<String> = []
    let screen: () -> AnyView

    /// Add one line here for each tool. Define the tool next to its screen.
    static let all: [Tool] = [
        .light,
        .whistle,
        .morse,
        .compass,
        .sky,
        .departure,
        .pressure,
        .measure,
        .container,
        .storm,
        .fridge,
        .waterCollection,
        .units,
        .water,
        .phrasebook,
        .translation,
        .notice,
        .shelter,
        .books,
        .sharing,
        .visualizations,
    ]
}

struct ToolsView: View {
    @Environment(\.appLocale) private var app
    var tools = Tool.all

    var body: some View {
        let available = tools.filter { $0.isAvailable() }
        List(available) { tool in
            NavigationLink { tool.screen() } label: {
                DetailLabel(title: tool.title(app), detail: tool.detail(app), symbol: tool.symbol)
            }.accessibilityIdentifier("tool.\(tool.id)")
        }
        .overlay {
            if available.isEmpty {
                ContentUnavailableView(app.text("This iPhone does not support any of the tools", table: "Tools"),
                                       systemImage: "wrench.and.screwdriver")
            }
        }
        .navigationTitle(app.text("Tools", table: "Tools"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
