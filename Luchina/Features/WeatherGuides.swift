import SwiftUI

/// Only IDs belong here. A row or a link must come from the current, visible catalog.
enum WeatherGuides {
    struct Group: Identifiable {
        let id: String
        let title: String.LocalizationValue
        let ids: [String]
    }

    static let groups = [
        Group(id: "storm", title: "Thunderstorms, wind and hail", ids: ["lightning", "lightning-strike", "strong-wind", "tornado", "hail"]),
        Group(id: "heat", title: "Heat", ids: ["hot-weather", "heat-exhaustion", "heatstroke", "heat-and-smoke"]),
        Group(id: "cold", title: "Cold and snow", ids: ["extreme-cold", "hypothermia", "frostbite", "blizzard", "car-in-snow", "snow-squall"]),
        Group(id: "water", title: "Heavy rain and floods", ids: ["flood-warning", "flash-flood", "flood-at-home", "car-in-flood", "swept-away", "storm-surge"]),
        Group(id: "visibility", title: "Poor visibility and ice", ids: ["dense-fog", "dust-storm", "ice-storm", "black-ice"]),
        Group(id: "planning", title: "Preparation and recovery", ids: ["weather-prepare", "after-storm"]),
    ]
    static let ids = Set(groups.flatMap(\.ids))

    enum Situation: String, CaseIterable {
        case home, outside, car, outdoors, injured

        var title: String.LocalizationValue {
            switch self {
            case .home: "At home"
            case .outside: "On the street"
            case .car: "In a car"
            case .outdoors: "In nature"
            case .injured: "Someone needs help"
            }
        }

        var ids: Set<String> {
            switch self {
            case .home: ["lightning", "strong-wind", "tornado", "hail", "hot-weather", "heat-and-smoke", "extreme-cold", "ice-storm",
                         "dust-storm", "flood-warning", "flood-at-home", "storm-surge", "weather-prepare", "after-storm"]
            case .outside: ["lightning", "strong-wind", "tornado", "hail", "hot-weather", "extreme-cold", "blizzard", "flash-flood",
                            "storm-surge", "dust-storm", "ice-storm", "black-ice", "after-storm"]
            case .car: ["lightning", "strong-wind", "tornado", "hail", "hot-weather", "car-in-snow", "snow-squall", "car-in-flood",
                        "flash-flood", "dense-fog", "dust-storm", "ice-storm", "black-ice", "weather-prepare"]
            case .outdoors: ["lightning", "strong-wind", "tornado", "hail", "hot-weather", "heat-exhaustion", "extreme-cold", "blizzard",
                             "flash-flood", "swept-away", "storm-surge", "dust-storm", "black-ice", "weather-prepare"]
            case .injured: ["lightning-strike", "heatstroke", "heat-exhaustion", "hypothermia", "frostbite", "swept-away"]
            }
        }
    }

    static func sections(_ catalog: [Guide], situation: Situation?) -> [(group: Group, guides: [Guide])] {
        let visible = Dictionary(catalog.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let filter = situation?.ids ?? ids
        return groups.compactMap { group in
            let guides = group.ids.filter(filter.contains).compactMap { visible[$0] }
            return guides.isEmpty ? nil : (group, guides)
        }
    }

    static let related = [
        "lightning": ["lightning-strike", "hail", "strong-wind"],
        "lightning-strike": ["cpr-adult", "cpr-child", "recovery-position"],
        "strong-wind": ["tornado", "storm-surge", "power-line-down", "dust-storm"],
        "tornado": ["flood-at-home", "after-storm"],
        "hail": ["lightning", "strong-wind"],
        "hot-weather": ["heatstroke", "heat-exhaustion", "heat-and-smoke"],
        "heat-exhaustion": ["heatstroke"],
        "heatstroke": ["cpr-adult", "cpr-child", "recovery-position"],
        "heat-and-smoke": ["heatstroke", "wildfire-smoke", "wildfire-near-home"],
        "extreme-cold": ["hypothermia", "frostbite", "light-and-heat-without-power"],
        "hypothermia": ["cpr-adult", "cpr-child", "recovery-position", "cold-water"],
        "frostbite": ["hypothermia"],
        "blizzard": ["hypothermia", "frostbite", "lost-outdoors", "avalanche"],
        "car-in-snow": ["carbon-monoxide", "hypothermia"],
        "snow-squall": ["car-in-snow", "black-ice"],
        "flood-warning": ["flash-flood", "flood-at-home", "evacuation", "landslide"],
        "flash-flood": ["swept-away", "car-in-flood", "flood-at-home", "landslide"],
        "flood-at-home": ["power-line-down", "after-flood", "food-after-flood"],
        "car-in-flood": ["swept-away", "cold-water"],
        "swept-away": ["person-in-water", "cold-water", "hypothermia"],
        "storm-surge": ["evacuation", "flood-at-home", "tsunami"],
        "dense-fog": ["snow-squall", "dust-storm", "road-crash"],
        "dust-storm": ["asthma-attack", "road-crash"],
        "ice-storm": ["power-line-down", "power-cut", "black-ice"],
        "black-ice": ["road-crash", "head-injury", "fell-through-ice"],
        "weather-prepare": ["evacuation-plan", "flood-warning", "strong-wind"],
        "after-storm": ["power-line-down", "gas-smell", "generator-safety", "after-flood"],
    ]

    static func links(from guide: Guide, step: Int, in catalog: [Guide]) -> [Guide] {
        guard !guide.discreet, guide.steps.indices.contains(step) else { return [] }
        let text = guide.steps[step].text
        let visible = catalog.filter { !$0.discreet && $0.id != guide.id }
        let named = visible.filter { text.contains("“\($0.title)”") || text.contains("«\($0.title)»") }
        let context = (related[guide.id] ?? []).compactMap { id in visible.first { $0.id == id } }
        var seen = Set<String>()
        return (named + context).filter { seen.insert($0.id).inserted }
    }
}

struct WeatherLink: View {
    enum Route: Hashable { case list }
    @Environment(\.appLocale) private var app

    var body: some View {
        NavigationLink(value: Route.list) {
            Label(app.text("Extreme weather", table: "Weather"), systemImage: "cloud.bolt.rain.fill")
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("weather.open")
    }
}

struct WeatherGuideList: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var situation: WeatherGuides.Situation?

    var body: some View {
        let revision = PackageStore.shared.guideRevision
        let catalog = Guide.catalog(app)
        let visible = Set(catalog.map(\.id))
        let filters = WeatherGuides.Situation.allCases.filter { !$0.ids.isDisjoint(with: visible) }
        let selected = situation.flatMap { filters.contains($0) ? $0 : nil }
        List {
            EmergencyCall()
            if filters.isEmpty {
                Text(app.text("No results"))
            } else {
                Menu {
                    Picker(app.text("Situation", table: "Weather"), selection: $situation) {
                        Text(app.text("All situations", table: "Weather")).tag(WeatherGuides.Situation?.none)
                        ForEach(filters, id: \.self) { filter in
                            Text(app.text(filter.title, table: "Weather")).tag(Optional(filter))
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.text("Situation", table: "Weather")).font(.subheadline).foregroundStyle(.secondary)
                            Text(selected.map { app.text($0.title, table: "Weather") } ?? app.text("All situations", table: "Weather"))
                        }
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                    }
                    .frame(minHeight: 44)
                    .menuRow()
                }
                .accessibilityIdentifier("weather.filter")
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                }
                ForEach(WeatherGuides.sections(catalog, situation: selected), id: \.group.id) { section in
                    Section {
                        ForEach(section.guides) { GuideLink(guide: $0) }
                    } header: {
                        Text(app.text(section.group.title, table: "Weather"))
                    }
                }
            }
        }
        .onChange(of: revision) { situation = selected }
        .navigationTitle(textSize.isAccessibilitySize ? app.text("Weather", table: "Weather") : app.text("Extreme weather", table: "Weather"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
