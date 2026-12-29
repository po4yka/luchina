import Foundation

/// The order of each list is independent of the selected language.
enum GuideGrouping: String, CaseIterable, Identifiable {
    case topic, place, person, stage, resources
    var id: Self { self }

    var groups: [GuideGroup] {
        switch self {
        case .topic: [.health, .family, .psychology, .utilities, .supplies, .disasters, .outdoors, .safety, .civil, .travel, .digital, .evacuation, .other]
        case .place: [.home, .street, .car, .work, .school, .transit, .wilderness, .water, .abroad, .shelter]
        case .person: [.myself, .adult, .child, .infant, .pregnancy, .older, .disability, .pet]
        case .stage: [.prepare, .danger, .hours, .day, .extended, .recovery]
        case .resources: [.noPower, .noWater, .noSignal, .noHeat, .noTransport, .noCare, .noDocuments]
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .topic: app.text("By topic", table: "GuideBrowser")
        case .place: app.text("By place", table: "GuideBrowser")
        case .person: app.text("By person", table: "GuideBrowser")
        case .stage: app.text("By stage", table: "GuideBrowser")
        case .resources: app.text("What is unavailable?", table: "GuideBrowser")
        }
    }
}

enum GuideGroup: String, CaseIterable, Identifiable {
    case health, family, psychology, utilities, supplies, disasters, outdoors, safety, civil, travel, digital, evacuation, other
    case home, street, car, work, school, transit, wilderness, water, abroad, shelter
    case myself, adult, child, infant, pregnancy, older, disability, pet
    case prepare, danger, hours, day, extended, recovery
    case noPower, noWater, noSignal, noHeat, noTransport, noCare, noDocuments

    var id: Self { self }

    func label(_ app: AppLocale) -> (title: String, symbol: String) {
        switch self {
        case .health: (app.text("Health and first aid", table: "GuideBrowser"), "cross.case")
        case .family: (app.text("Family and children", table: "GuideBrowser"), "figure.2.and.child.holdinghands")
        case .psychology: (app.text("Psychological support", table: "GuideBrowser"), "heart.text.square")
        case .utilities: (app.text("Home and utilities", table: "GuideBrowser"), "house")
        case .supplies: (app.text("Water, food and self-sufficiency", table: "GuideBrowser"), "drop")
        case .disasters: (app.text("Natural disasters", table: "GuideBrowser"), "cloud.bolt.rain")
        case .outdoors: (app.text("Nature and survival", table: "GuideBrowser"), "mountain.2")
        case .safety: (app.text("Personal safety", table: "GuideBrowser"), "shield")
        case .civil: (app.text("Civil protection", table: "GuideBrowser"), "building.2")
        case .travel: (app.text("Transport and travel", table: "GuideBrowser"), "car")
        case .digital: (app.text("Communication, money and digital safety", table: "GuideBrowser"), "antenna.radiowaves.left.and.right")
        case .evacuation: (app.text("Evacuation and recovery", table: "GuideBrowser"), "backpack")
        case .other: (app.text("Other guides", table: "GuideBrowser"), "books.vertical")
        case .home: (app.text("At home", table: "GuideBrowser"), "house")
        case .street: (app.text("On the street", table: "GuideBrowser"), "figure.walk")
        case .car: (app.text("In a car", table: "GuideBrowser"), "car")
        case .work: (app.text("At work", table: "GuideBrowser"), "briefcase")
        case .school: (app.text("At school", table: "GuideBrowser"), "graduationcap")
        case .transit: (app.text("On public transport", table: "GuideBrowser"), "bus")
        case .wilderness: (app.text("In nature", table: "GuideBrowser"), "tree")
        case .water: (app.text("On the water", table: "GuideBrowser"), "water.waves")
        case .abroad: (app.text("Abroad", table: "GuideBrowser"), "globe")
        case .shelter: (app.text("In a shelter", table: "GuideBrowser"), "tent")
        case .myself: (app.text("Myself", table: "GuideBrowser"), "person")
        case .adult: (app.text("An adult", table: "GuideBrowser"), "person.2")
        case .child: (app.text("A child", table: "GuideBrowser"), "figure.child")
        case .infant: (app.text("A baby", table: "GuideBrowser"), "figure.and.child.holdinghands")
        case .pregnancy: (app.text("During pregnancy", table: "GuideBrowser"), "heart")
        case .older: (app.text("An older person", table: "GuideBrowser"), "figure.walk")
        case .disability: (app.text("A person with a disability", table: "GuideBrowser"), "figure.roll")
        case .pet: (app.text("A pet", table: "GuideBrowser"), "pawprint")
        case .prepare: (app.text("Prepare in advance", table: "GuideBrowser"), "checklist")
        case .danger: (app.text("Immediate danger", table: "GuideBrowser"), "exclamationmark.triangle")
        case .hours: (app.text("First hours", table: "GuideBrowser"), "clock")
        case .day: (app.text("First day", table: "GuideBrowser"), "sun.max")
        case .extended: (app.text("Long disruptions", table: "GuideBrowser"), "calendar")
        case .recovery: (app.text("Recovery", table: "GuideBrowser"), "arrow.counterclockwise")
        case .noPower: (app.text("No electricity", table: "GuideBrowser"), "bolt.slash")
        case .noWater: (app.text("No running water", table: "GuideBrowser"), "drop")
        case .noSignal: (app.text("No connection", table: "GuideBrowser"), "antenna.radiowaves.left.and.right.slash")
        case .noHeat: (app.text("No heating", table: "GuideBrowser"), "thermometer.snowflake")
        case .noTransport: (app.text("No transport", table: "GuideBrowser"), "car")
        case .noCare: (app.text("No access to medical care", table: "GuideBrowser"), "cross.case")
        case .noDocuments: (app.text("No money or documents", table: "GuideBrowser"), "wallet.bifold")
        }
    }
}

/// Index only the public catalog supplied by the caller. Keep the regional call above the browser.
/// A new guide from a package can arrive before this version of the app knows its subject.
struct GuideTopics {
    private var rows: [GuideGroup: [Guide]] = [:]

    init(_ catalog: [Guide]) {
        for guide in catalog where guide.id != SearchTerms.call {
            var groups = Self.membership[guide.id] ?? [.other]
            switch guide.urgency {
            case .immediate: groups.insert(.danger)
            case .plan: groups.insert(.prepare)
            case .soon: break
            }
            for group in groups {
                rows[group, default: []].append(guide)
            }
        }
    }

    subscript(group: GuideGroup) -> [Guide] { rows[group] ?? [] }

    func groups(in grouping: GuideGrouping) -> [GuideGroup] {
        grouping.groups.filter { rows[$0] != nil }
    }

    /// One topic per guide. Add tags only for situations that the guide covers.
    static let membership: [String: Set<GuideGroup>] = [
        "abuse-warning-signs": [.safety, .home, .myself],
        "account-access": [.digital, .hours, .myself],
        "after-assault": [.safety, .hours, .recovery, .myself],
        "after-earthquake": [.disasters, .hours, .day, .recovery, .home, .street],
        "after-flood": [.disasters, .recovery, .home, .noWater],
        "after-sexual-assault": [.safety, .hours, .day, .recovery, .myself],
        "after-strangulation": [.health, .pregnancy, .myself],
        "allergic-reaction": [.health, .adult, .child, .pregnancy],
        "altitude-sickness": [.outdoors, .hours, .wilderness, .myself],
        "animal-bite": [.health, .hours, .street, .wilderness],
        "armed-attack": [.safety, .street, .work, .school, .transit, .myself],
        "assisted-evacuation": [.evacuation, .older, .disability, .shelter, .noTransport],
        "asthma-attack": [.health, .adult, .child],
        "avalanche": [.disasters, .wilderness],
        "bank-fraud": [.digital, .hours, .myself, .noDocuments],
        "battery-fire": [.utilities, .home, .work],
        "being-followed": [.safety, .street, .car, .myself],
        "break-free": [.safety, .myself],
        "broken-bone": [.health, .hours, .adult, .child],
        "burns": [.health, .hours, .home, .child, .adult],
        "camp-site": [.outdoors, .wilderness],
        "campfire": [.outdoors, .wilderness],
        "campfire-out": [.outdoors, .wilderness],
        "camping-carbon-monoxide": [.outdoors, .hours, .wilderness],
        "car-in-flood": [.travel, .car, .water, .myself],
        "car-in-snow": [.travel, .hours, .car, .myself, .noHeat],
        "car-tracking": [.digital, .hours, .car],
        "carbon-monoxide": [.utilities, .home],
        "carbon-monoxide-prevention": [.utilities, .home, .noPower],
        "chemical-release": [.civil, .home, .street, .work, .shelter],
        "child-blackmail": [.digital, .hours, .child, .school],
        "child-dehydration": [.family, .hours, .child, .infant],
        "child-fever": [.family, .hours, .child, .infant],
        "choking": [.health, .adult, .child, .pregnancy],
        "choking-infant": [.health, .infant],
        "clothes-on-fire": [.utilities, .myself],
        "cold-water": [.outdoors, .water, .myself],
        "contact-plan": [.digital, .home, .school, .abroad, .noSignal],
        "cook-without-power": [.supplies, .extended, .home, .noPower],
        "cooking-fire": [.utilities, .home],
        "cpr-adult": [.health, .adult],
        "cpr-child": [.health, .child, .infant],
        "danger-at-home": [.safety, .home, .myself],
        "dehydration": [.health, .hours, .day, .adult, .child],
        "digital-evidence": [.digital, .hours, .myself],
        "distress-signals": [.outdoors, .hours, .wilderness, .noSignal],
        "doxxing": [.digital, .hours, .home, .work, .school],
        "earthquake": [.disasters, .home, .street, .car, .work, .school],
        "earthquake-prepare": [.disasters, .home],
        "electric-shock": [.health, .home, .work],
        "email-access": [.digital, .hours, .myself],
        "emergency-shelter": [.outdoors, .hours, .wilderness, .noHeat],
        "evacuation": [.evacuation, .hours, .home, .street],
        "evacuation-plan": [.evacuation, .home, .noTransport],
        "extreme-cold": [.disasters, .hours, .extended, .street, .home, .noHeat],
        "eye-injury": [.health, .hours, .home, .work],
        "fell-through-ice": [.outdoors, .water, .wilderness],
        "fight-back": [.safety, .myself],
        "flood-at-home": [.disasters, .home],
        "flood-warning": [.disasters, .hours, .home],
        "food-after-flood": [.supplies, .recovery, .home],
        "food-after-power-cut": [.supplies, .hours, .day, .home, .noPower],
        "food-supply": [.supplies, .extended, .home],
        "forced-labour": [.safety, .hours, .work, .abroad, .myself, .noDocuments],
        "forced-marriage": [.safety, .hours, .abroad, .home, .myself],
        "forced-unlock": [.digital, .hours, .myself, .street, .home],
        "fridge-without-power": [.supplies, .hours, .day, .home, .noPower],
        "frostbite": [.health, .hours, .street, .wilderness, .noCare],
        "gas-cylinder": [.utilities, .home],
        "gas-smell": [.utilities, .home],
        "generator-safety": [.utilities, .extended, .home, .noPower],
        "go-bag": [.evacuation, .home],
        "head-injury": [.health, .adult, .child],
        "heart-attack": [.health, .adult],
        "heatstroke": [.health, .street, .wilderness, .child, .adult],
        "help-someone-abused": [.psychology, .recovery],
        "hidden-camera": [.digital, .hours, .home, .work, .abroad],
        "hidden-tracker": [.digital, .hours, .car, .myself],
        "home-fire": [.utilities, .home],
        "hot-weather": [.disasters, .hours, .extended, .home, .street, .child, .older, .pregnancy],
        "hygiene-without-water": [.supplies, .day, .extended, .home, .shelter, .noWater],
        "hypothermia": [.health, .wilderness, .street, .noHeat, .noCare],
        "impersonation": [.digital, .hours, .myself],
        "infant-feeding": [.family, .day, .extended, .infant, .noWater, .shelter],
        "intimate-image-threats": [.digital, .hours, .myself],
        "intimate-images-shared": [.digital, .hours, .myself],
        "intruder-at-home": [.safety, .home, .myself],
        "kidnap-prevention": [.safety, .street, .school, .abroad, .child, .myself],
        "kidnapped": [.safety, .abroad, .myself],
        "known-passcode": [.digital, .hours, .myself],
        "landslide": [.disasters, .home, .street, .wilderness],
        "leaving-safely-online": [.digital, .home, .shelter, .child],
        "light-and-heat-without-power": [.utilities, .hours, .extended, .home, .noPower, .noHeat],
        "lightning": [.disasters, .street, .wilderness, .water, .car],
        "location-sharing": [.digital, .hours, .myself, .abroad],
        "lost-outdoors": [.outdoors, .hours, .wilderness, .myself, .noSignal],
        "lost-phone": [.digital, .hours, .street, .abroad, .noSignal],
        "low-blood-sugar": [.health, .adult, .child],
        "medical-devices-without-power": [.health, .hours, .extended, .home, .disability, .noPower],
        "meeting-point": [.evacuation, .noSignal],
        "mercury-spill": [.utilities, .hours, .home, .pregnancy, .child],
        "messenger-access": [.digital, .hours, .myself],
        "missing-child": [.family, .child, .school, .street],
        "missing-relative": [.family, .hours, .day, .noSignal],
        "no-running-water": [.supplies, .hours, .day, .home, .noWater],
        "nosebleed": [.health, .hours, .child, .adult],
        "older-fall": [.family, .hours, .home, .older, .myself],
        "overloaded-networks": [.digital, .hours, .noSignal],
        "person-in-water": [.outdoors, .water],
        "pets": [.family, .pet, .home, .shelter],
        "phone-preparation": [.digital, .noSignal, .noPower],
        "phone-surveillance": [.digital, .hours, .myself],
        "poisoning": [.health, .home, .child, .adult],
        "power-cut": [.utilities, .hours, .home, .noPower],
        "power-line-down": [.utilities, .street, .car],
        "radiation-emergency": [.civil, .hours, .shelter, .home, .street],
        "ransom-demand": [.safety],
        "recovery-position": [.health, .adult, .child, .infant],
        "rip-current": [.outdoors, .water, .myself],
        "river-crossing": [.outdoors, .wilderness, .water],
        "road-crash": [.travel, .street, .car],
        "robbery": [.safety, .hours, .street, .myself, .noDocuments],
        "safer-meeting": [.safety, .street, .car, .myself],
        "safer-water": [.supplies, .extended, .home, .noWater, .pregnancy],
        "seizure": [.health, .adult, .child, .pregnancy],
        "self-defence-law": [.safety],
        "severe-bleeding": [.health, .adult, .child, .noSignal],
        "sewage-spill": [.utilities, .hours, .recovery, .home],
        "share-status": [.digital, .hours],
        "sim-takeover": [.digital, .hours, .noSignal],
        "smart-home-access": [.digital, .hours, .home],
        "snake-bite": [.health, .wilderness],
        "spiked-drink": [.safety, .hours, .myself],
        "stroke": [.health, .adult],
        "strong-wind": [.disasters, .hours, .home, .street],
        "stuck-in-lift": [.utilities, .hours, .home, .work, .myself],
        "sudden-confusion": [.health, .adult, .older],
        "suspicious-link": [.digital, .hours, .myself],
        "tap-water-notice": [.supplies, .hours, .day, .home, .noWater],
        "tick-bite": [.health, .hours, .wilderness],
        "toilet-without-water": [.supplies, .day, .extended, .home, .noWater],
        "trapped-by-fire": [.utilities, .home, .work, .myself],
        "trapped-under-rubble": [.civil, .myself, .noSignal],
        "tsunami": [.disasters, .street, .water],
        "under-attack": [.safety, .street, .myself],
        "unexploded-device": [.civil, .street, .wilderness],
        "unsafe-cans": [.supplies, .hours, .home],
        "violence-at-home-now": [.safety, .home, .myself],
        "water-containers": [.supplies, .extended, .home],
        "water-supply": [.supplies, .extended, .home, .pregnancy, .noWater],
        "wildfire-near-home": [.disasters, .home, .car],
        "wildfire-smoke": [.disasters, .hours, .day, .home, .street, .pregnancy, .child, .older],
        "wood-stove": [.utilities, .extended, .home, .noHeat],
    ]
}

/// Communication guides share the topic but do not have a digital safety section.
enum DigitalSection: String, CaseIterable, Decodable {
    case tracking, accounts, threats, fraud, protection, communication

    func title(_ app: AppLocale) -> String {
        switch self {
        case .tracking: app.text("Tracking and surveillance", table: "GuideBrowser")
        case .accounts: app.text("Devices and accounts", table: "GuideBrowser")
        case .threats: app.text("Threats and blackmail", table: "GuideBrowser")
        case .fraud: app.text("Fraud and payments", table: "GuideBrowser")
        case .protection: app.text("Planning and evidence", table: "GuideBrowser")
        case .communication: app.text("Communication", table: "GuideBrowser")
        }
    }

    static let sections: [String: DigitalSection] = GuideLibrary.bundledFiles.compactMapValues { data in
        (try? JSONDecoder().decode(GuideDocument.self, from: data))?.digitalSection
    }

    static func related(to id: String, in catalog: [Guide]) -> [Guide] {
        guard let group = sections[id] else { return [] }
        let links: [String: [String]] = [
            "hidden-tracker": ["being-followed", "digital-evidence"],
            "phone-surveillance": ["known-passcode", "leaving-safely-online", "digital-evidence"],
            "leaving-safely-online": ["danger-at-home", "phone-surveillance", "location-sharing"],
            "digital-evidence": ["phone-surveillance", "intimate-image-threats"],
            "forced-unlock": ["known-passcode", "bank-fraud"],
            "lost-phone": ["bank-fraud", "forced-unlock"],
            "sim-takeover": ["bank-fraud"],
            "suspicious-link": ["email-access", "account-access"],
            "intimate-image-threats": ["digital-evidence", "bank-fraud"],
            "child-blackmail": ["digital-evidence"],
            "intimate-images-shared": ["digital-evidence"],
            "doxxing": ["digital-evidence", "being-followed"],
        ]
        return catalog.filter {
            $0.id != id && ($0.digitalSection == group || links[id]?.contains($0.id) == true)
        }
    }
}
