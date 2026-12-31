import SwiftUI

/// Routes contain only identifiers. A package can replace or withdraw a guide on either screen.
struct GuideBrowser: View {
    enum Page: Hashable {
        case index
        case collection(GuideGroup)
        case incidents
        case outdoors(OutdoorTopic)
    }

    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var expanded: Set<SafetySection> = [.now]
    @State private var grouping = GuideGrouping.topic
    @Environment(Session.self) private var session: Session?
    let page: Page

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        let catalog = Guide.catalog(app)
        let index = GuideTopics(catalog)
        List {
            switch page {
            case .index:
                collections(index, firstAidCount: catalog.count { FirstAidSection.identifiers.contains($0.id) },
                            outdoorCount: catalog.count { OutdoorTopic.allIDs.contains($0.id) },
                            hasWeather: catalog.contains { WeatherGuides.ids.contains($0.id) })
            case .incidents:
                if index.incidents.isEmpty { empty }
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                }
                ForEach(index.incidents) { section in
                    Section(app.text(String.LocalizationValue(stringLiteral: section.id), table: "GuideBrowser")) {
                        ForEach(section.guides) { GuideLink(guide: $0) }
                    }
                }
            case .collection(.outdoors):
                outdoorIndex(catalog)
            case let .outdoors(topic):
                // The same guide can also open from search or urgent access. Only this route uses a sheet.
                let outdoors = topic.guides(in: catalog).map { original in
                    var guide = original
                    guide.openedFromOutdoors = true
                    return guide
                }
                guides(outdoors, index: index, label: topic.label(app))
            case let .collection(group):
                if session?.urgent != false { EmergencyCall() }
                guides(group == .health ? catalog : index.collection(group), index: index, label: group.label(app))
                if [.violence, .safety, .digital].contains(group), index.collection(group).contains(where: \.discreet) {
                    Section {} footer: {
                        Text(app.text("The search of the iPhone and Siri do not show guides that have the “Quick close” button.", table: "GuideBrowser"))
                            .accessibilityIdentifier("browse.systemSearch")
                    }
                }
            }
        }
        .discreetExit(page == .collection(.violence) || page == .collection(.safety), identifier: "browse.quickClose")
        .discreetExit(page == .collection(.digital) && index.collection(.digital).contains(where: \.discreet), identifier: "search.quickClose")
        .navigationTitle(page == .collection(.health) ? app.text("First aid", table: "GuideBrowser")
                         : textSize.isAccessibilitySize ? app.text("Guides") : app.text("Browse guides", table: "GuideBrowser"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if session?.urgent == false {
                ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
            }
        }
    }

    @ViewBuilder private func collections(_ index: GuideTopics, firstAidCount: Int, outdoorCount: Int, hasWeather: Bool) -> some View {
        let available = GuideGrouping.allCases.filter { !index.groups(in: $0).isEmpty }
        if available.isEmpty {
            empty
        } else {
            let selected = available.contains(grouping) ? grouping : .topic
            Section {
                Menu {
                    ForEach(available) { choice in
                        Button {
                            grouping = choice
                        } label: {
                            if choice == selected {
                                Label(choice.title(app), systemImage: "checkmark")
                            } else {
                                Text(choice.title(app))
                            }
                        }
                        .accessibilityIdentifier("browse.by.\(choice.rawValue)")
                    }
                } label: {
                    HStack {
                        rowTitle(selected.title(app), symbol: "line.3.horizontal.decrease.circle")
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                    }
                    .frame(minHeight: 44)
                    .menuRow()
                }
                .accessibilityIdentifier("browse.grouping")
            }
            if selected == .topic, !index.incidents.isEmpty {
                Section {
                    NavigationLink(value: Page.incidents) {
                        rowTitle(app.text("Industrial and transport emergencies", table: "GuideBrowser"), symbol: "car.side")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("browse.incidents")
                }
            }
            Section {
                if selected == .topic, hasWeather { WeatherLink() }
                ForEach(selected.groups.filter { $0 == .outdoors ? outdoorCount > 0 : $0 == .health ? firstAidCount > 0 : index.count(in: $0) > 0 }) { group in
                    let label = group.label(app)
                    let count = group == .outdoors ? outdoorCount : group == .health ? firstAidCount : index.count(in: group)
                    NavigationLink(value: Page.collection(group)) {
                        LabeledContent {
                            Text(count, format: .number).monospacedDigit()
                        } label: {
                            rowTitle(label.title, symbol: label.symbol)
                        }
                        .frame(minHeight: 44)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(label.title)
                        .accessibilityValue(app.text("Guides — \(count)", table: "GuideBrowser"))
                    }
                    .accessibilityIdentifier("browse.group.\(group.rawValue)")
                }
            }
        }
    }

    @ViewBuilder private func outdoorIndex(_ catalog: [Guide]) -> some View {
        let topics = OutdoorTopic.allCases.filter { !$0.guides(in: catalog).isEmpty }
        if topics.isEmpty {
            empty
        } else {
            Section(GuideGroup.outdoors.label(app).title) {
                ForEach(topics) { topic in
                    let label = topic.label(app)
                    let count = topic.guides(in: catalog).count
                    NavigationLink(value: Page.outdoors(topic)) {
                        LabeledContent {
                            Text(count, format: .number).monospacedDigit()
                        } label: {
                            rowTitle(label.title, symbol: label.symbol)
                                .foregroundStyle(topic == .urgent ? Color.red : .primary)
                        }
                        .frame(minHeight: 44)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(label.title)
                        .accessibilityValue(app.text("Guides — \(count)", table: "GuideBrowser"))
                    }
                    .accessibilityIdentifier("outdoors.\(topic.rawValue)")
                }
            }
        }
    }

    @ViewBuilder private func guides(_ cards: [Guide], index: GuideTopics, label: (title: String, symbol: String)) -> some View {
        if page != .collection(.health) || app.guides.language != app.language {
            Section {
                if page != .collection(.health) {
                    rowTitle(label.title, symbol: label.symbol)
                        .font(textSize.isAccessibilitySize ? .headline : .title2.bold())
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .accessibilityAddTraits(.isHeader)
                }
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                        .font(page == .collection(.health) ? .footnote : .body)
                }
            }
        }
        if page == .collection(.safety) {
            if CoercionGuides.hasGuides(in: cards) {
                Section { CoercionLink() }
            }
            ForEach(SafetySection.allCases) { section in
                let guides = index.safetyGuides(in: section)
                if !guides.isEmpty {
                    Section {
                        DisclosureGroup(isExpanded: Binding {
                            expanded.contains(section)
                        } set: { value in
                            if value { expanded.insert(section) } else { expanded.remove(section) }
                        }) {
                            ForEach(guides) { GuideLink(guide: $0) }
                        } label: {
                            Text(section.title(app)).font(.headline)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(minHeight: 44)
                                .accessibilityIdentifier("safety.\(section.id.rawValue)")
                        }
                    }
                }
            }
            if index.count(in: .safety) == 0 { empty }
        } else if page == .collection(.health), FirstAidSection.hasGuides(in: cards) {
            ForEach(FirstAidSection.sections(in: cards)) { section in
                Section(app.text(section.title, table: "GuideBrowser")) {
                    ForEach(section.cards) { guide in
                        GuideLink(guide: guide)
                    }
                }
            }
        } else if cards.isEmpty {
            empty
        } else if page == .collection(.digital) {
            let urgent = cards.filter { $0.urgency == .immediate }
            if !urgent.isEmpty {
                Section(heading(.immediate)) {
                    ForEach(urgent) { GuideLink(guide: $0) }
                }
            }
            ForEach(DigitalSection.allCases, id: \.self) { section in
                let matches = cards.filter { $0.urgency != .immediate && ($0.digitalSection ?? .communication) == section }
                if !matches.isEmpty {
                    Section(section.title(app)) {
                        ForEach(matches) { GuideLink(guide: $0) }
                    }
                }
            }
        } else if page == .collection(.waterSafety) {
            let visible = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
            ForEach(WaterSafetySection.allCases) { section in
                let matches = section.ids.compactMap { visible[$0] }
                if !matches.isEmpty {
                    Section(section.title(app)) {
                        ForEach(matches) { GuideLink(guide: $0) }
                    }
                }
            }
        } else if page == .collection(.wash) {
            ForEach(WaterSection.allCases) { section in
                let matches = section.guides(in: cards)
                if !matches.isEmpty {
                    Section(section.title(app)) {
                        ForEach(matches) { guide in
                            if section == .situations {
                                NavigationLink(value: SearchTarget.guide(guide)) {
                                    rowTitle(guide.title, symbol: guide.icon)
                                }
                                .accessibilityIdentifier("water.quick.\(guide.id)")
                            } else {
                                GuideLink(guide: guide)
                            }
                        }
                    }
                }
            }
        } else if page == .collection(.noPower) {
            Section { PowerPlannerLink() }
            ForEach(OutageGroup.allCases, id: \.self) { section in
                let matches = section.visible(in: cards)
                if !matches.isEmpty {
                    Section(section.title(app)) {
                        ForEach(matches) { GuideLink(guide: $0) }
                    }
                }
            }
            let other = cards.filter { !Mode.blackout.guides.contains($0.id) }
            if !other.isEmpty {
                Section(GuideGroup.other.label(app).title) {
                    ForEach(other) { GuideLink(guide: $0) }
                }
            }
        } else {
            if page == .collection(.supplies) {
                ForEach(FoodGuideSection.allCases, id: \.self) { section in
                    let matches = cards.filter { section.ids.contains($0.id) }
                    if !matches.isEmpty {
                        Section(section.title(app)) {
                            ForEach(matches) { GuideLink(guide: $0) }
                        }
                    }
                }
            }
            let remaining = page == .collection(.supplies) ? cards.filter { !FoodGuideSection.allIDs.contains($0.id) } : cards
            ForEach(GuideDocument.Urgency.allCases, id: \.self) { urgency in
                let matches = remaining.filter { $0.urgency == urgency }
                if !matches.isEmpty {
                    Section(heading(urgency)) {
                        ForEach(matches) { GuideLink(guide: $0) }
                    }
                }
            }
        }
    }

    /// A list label reserves space for its symbol even when the title needs the entire line.
    @ViewBuilder private func rowTitle(_ title: String, symbol: String) -> some View {
        if textSize.isAccessibilitySize {
            Text(title).fixedSize(horizontal: false, vertical: true)
        } else {
            Label(title, systemImage: symbol).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func heading(_ urgency: GuideDocument.Urgency) -> String {
        switch urgency {
        case .immediate: app.text("Immediate action", table: "GuideBrowser")
        case .soon: app.text("Urgent help", table: "GuideBrowser")
        case .plan: app.text("Preparation", table: "GuideBrowser")
        }
    }

    private var empty: some View {
        Text(app.text("No guides available", table: "GuideBrowser")).foregroundStyle(.secondary)
    }
}

struct GuideLink: View {
    @Environment(\.appLocale) private var app
    let guide: Guide

    var body: some View {
        NavigationLink(value: SearchTarget.guide(guide)) {
            DetailLabel(title: guide.title, detail: guide.stepSummary(app), symbol: guide.icon,
                        color: guide.urgency == .immediate ? .red : .blue)
        }
        .accessibilityIdentifier("guide.\(guide.id)")
    }
}

struct FirstAidSection: Identifiable {
    let id: String
    let title: String.LocalizationValue
    let cards: [Guide]

    private static let groups: [(String, String.LocalizationValue, [String])] = [
        ("first", "What do you see?", ["cpr-adult", "cpr-child", "unresponsive", "difficulty-breathing", "severe-bleeding",
                                     "choking", "choking-infant",
                                     "heart-attack", "stroke", "seizure", "allergic-reaction", "poisoning"]),
        ("breathing", "Breathing and CPR", ["recovery-position", "person-in-water", "asthma-attack", "after-strangulation"]),
        ("blood", "Bleeding and wounds", ["internal-bleeding", "tourniquet", "open-chest", "abdominal-injury", "amputation",
                                        "embedded-object", "nosebleed", "minor-wound", "puncture-wound", "splinter", "wound-infection"]),
        ("illness", "Illness and medicines", ["sudden-confusion", "sepsis", "meningitis", "low-blood-sugar", "ketoacidosis", "abdominal-pain",
                                     "suicide-risk", "fainting", "dehydration", "medical-devices-without-power", "insulin-outage", "cold-medicines"]),
        ("injury", "Injuries and fractures", ["head-injury", "spine-injury", "crush-injury", "broken-bone", "older-fall", "fall-alone",
                                              "eye-injury", "sprain", "dislocation", "rib-injury", "face-injury", "finger-injury", "tooth-injury"]),
        ("burns", "Burns and electricity", ["burns", "chemical-burn", "electric-shock", "sunburn"]),
        ("toxins", "Poisoning and smoke", ["opioid-overdose", "carbon-monoxide", "smoke-inhalation"]),
        ("children", "Children and infants", ["child-danger", "newborn-ill", "febrile-seizure", "swallowed-battery-magnet",
                                               "child-fever", "child-dehydration", "hot-car"]),
        ("pregnancy", "Pregnancy and after birth", ["maternal-emergency"]),
        ("bites", "Bites and stings", ["snake-bite", "animal-bite", "insect-sting", "tick-bite", "marine-sting", "spider-scorpion"]),
        ("temperature", "Heat and cold", ["heatstroke", "heat-exhaustion", "hypothermia", "frostbite"]),
    ]

    static let identifiers = Set(groups.flatMap(\.2))

    static func hasGuides(in catalog: [Guide]) -> Bool {
        let ids = Set(catalog.map(\.id))
        return groups.contains { !ids.isDisjoint(with: $0.2) }
    }

    static func sections(in catalog: [Guide]) -> [Self] {
        let visible = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        return groups.compactMap { id, title, keys in
            let cards = keys.compactMap { visible[$0] }
            return cards.isEmpty ? nil : Self(id: id, title: title, cards: cards)
        }
    }
}
