import SwiftUI

@MainActor struct Tool: Identifiable {
    let id: String
    let symbol: String
    let title: (AppLocale) -> String
    let detail: (AppLocale) -> String
    var isAvailable: () -> Bool = { true }
    var guides: Set<String> = []
    var terms: (AppLocale) -> String = { _ in "" }
    let screen: () -> AnyView

    static let all: [Tool] = [
        .alerts,
        .light,
        .whistle,
        .morse,
        .compass,
        .sky,
        .departure,
        .pack,
        .carFuel,
        .pressure,
        .measure,
        .container,
        .storm,
        .feltTemperature,
        .fridge,
        .cookingFuel,
        .heating,
        .solar,
        .waterCollection,
        .hygieneWater,
        .units,
        .water,
        .travel,
        .phrasebook,
        .announcements,
        .translation,
        .cameraTranslation,
        .notice,
        .shelter,
        .books,
        .sharing,
        .backupCheck,
        .visualizations,
    ]
}

extension Tool {
    func matches(_ query: String, app: AppLocale) -> Bool {
        func words(_ text: String) -> [String] {
            text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: app.locale)
                .split { !$0.isLetter && !$0.isNumber }.map(String.init)
        }
        let known = words([title(app), detail(app), terms(app)].joined(separator: " "))
        return words(query).allSatisfy { word in known.contains { $0.hasPrefix(word) } }
    }
}

struct ToolsView: View {
    @Environment(\.appLocale) private var app
    @State private var query = ""
    var tools = Tool.all

    var body: some View {
        let available = tools.filter { $0.isAvailable() }
        let found = available.filter { $0.matches(query, app: app) }
        List(found) { tool in
            NavigationLink { tool.screen() } label: {
                DetailLabel(title: tool.title(app), detail: tool.detail(app), symbol: tool.symbol)
            }.accessibilityIdentifier("tool.\(tool.id)")
        }
        .overlay {
            if available.isEmpty {
                ContentUnavailableView(app.text("This iPhone does not support any of the tools", table: "Tools"),
                                       systemImage: "wrench.and.screwdriver")
            } else if found.isEmpty {
                ContentUnavailableView(app.text("No tool found", table: "Calculators"), systemImage: "magnifyingglass",
                                       description: Text(app.text("Use another word or clear the search.", table: "Calculators")))
            }
        }
        .searchable(text: $query, prompt: app.text("Search tools", table: "Calculators"))
        .navigationTitle(app.text("Tools", table: "Tools"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
