import Foundation

/// The order of each list is independent of the selected language.
enum GuideGrouping: String, CaseIterable, Identifiable {
    case topic, place, person, stage, resources
    var id: Self { self }

    var groups: [GuideGroup] {
        switch self {
        case .topic: [.health, .family, .psychology, .utilities, .supplies, .disasters, .outdoors, .waterSafety, .safety, .civil, .travel, .digital, .evacuation, .other]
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
    case health, family, psychology, utilities, supplies, disasters, outdoors, waterSafety, safety, civil, travel, digital, evacuation, other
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
        case .waterSafety: (app.text("Water and ice safety", table: "GuideBrowser"), "water.waves")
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
        "after-assault": [.safety, .hours, .recovery, .myself],
        "after-drowning": [.waterSafety, .water, .child, .infant, .hours, .adult],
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
        "bath-safety": [.waterSafety, .water, .home, .child, .infant],
        "battery-fire": [.utilities, .home, .work],
        "being-followed": [.safety, .street, .car, .myself],
        "boating-safety": [.waterSafety, .water],
        "break-free": [.safety, .myself],
        "broken-bone": [.health, .hours, .adult, .child],
        "burns": [.health, .hours, .home, .child, .adult],
        "camp-site": [.outdoors, .wilderness],
        "campfire": [.outdoors, .wilderness],
        "campfire-out": [.outdoors, .wilderness],
        "camping-carbon-monoxide": [.outdoors, .hours, .wilderness],
        "capsized-boat": [.waterSafety, .water, .myself],
        "car-in-flood": [.travel, .car, .water, .myself],
        "car-in-snow": [.travel, .hours, .car, .myself, .noHeat],
        "carbon-monoxide": [.utilities, .home],
        "carbon-monoxide-prevention": [.utilities, .home, .noPower],
        "chemical-release": [.civil, .home, .street, .work, .shelter],
        "child-dehydration": [.family, .hours, .child, .infant],
        "child-fever": [.family, .hours, .child, .infant],
        "children-near-water": [.waterSafety, .water, .home, .child],
        "choking": [.health, .adult, .child, .pregnancy],
        "choking-infant": [.health, .infant],
        "clothes-on-fire": [.utilities, .myself],
        "cold-water": [.waterSafety, .water, .myself],
        "contact-plan": [.digital, .home, .school, .abroad, .noSignal],
        "cook-without-power": [.supplies, .extended, .home, .noPower],
        "cooking-fire": [.utilities, .home],
        "cpr-adult": [.health, .adult],
        "cpr-child": [.health, .child, .infant],
        "cracking-ice": [.waterSafety, .water, .myself],
        "cut-off-by-tide": [.waterSafety, .water, .myself],
        "dam-danger": [.waterSafety, .water, .wilderness],
        "danger-at-home": [.safety, .home, .myself],
        "dehydration": [.health, .hours, .day, .adult, .child],
        "distress-signals": [.outdoors, .hours, .wilderness, .noSignal],
        "diving-injury": [.waterSafety, .water],
        "drifting-ice": [.waterSafety, .water, .myself],
        "drowning-symptoms": [.waterSafety, .water, .myself, .child, .hours],
        "earthquake": [.disasters, .home, .street, .car, .work, .school],
        "earthquake-prepare": [.disasters, .home],
        "electric-shock": [.health, .home, .work],
        "emergency-shelter": [.outdoors, .hours, .wilderness, .noHeat],
        "evacuation": [.evacuation, .hours, .home, .street],
        "evacuation-plan": [.evacuation, .home, .noTransport],
        "extreme-cold": [.disasters, .hours, .extended, .street, .home, .noHeat],
        "eye-injury": [.health, .hours, .home, .work],
        "fell-through-ice": [.waterSafety, .water],
        "fight-back": [.safety, .myself],
        "flood-at-home": [.disasters, .home],
        "flood-warning": [.disasters, .hours, .home],
        "food-after-flood": [.supplies, .recovery, .home],
        "food-after-power-cut": [.supplies, .hours, .day, .home, .noPower],
        "food-supply": [.supplies, .extended, .home],
        "forced-labour": [.safety, .hours, .work, .abroad, .myself, .noDocuments],
        "forced-marriage": [.safety, .hours, .abroad, .home, .myself],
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
        "hidden-tracker": [.digital, .hours, .car, .myself],
        "home-fire": [.utilities, .home],
        "hot-weather": [.disasters, .hours, .extended, .home, .street, .child, .older, .pregnancy],
        "hygiene-without-water": [.supplies, .day, .extended, .home, .shelter, .noWater],
        "hypothermia": [.health, .wilderness, .street, .noHeat, .noCare],
        "ice-fishing": [.waterSafety, .water, .wilderness],
        "ice-safety": [.waterSafety, .water, .wilderness],
        "ice-self-rescue": [.waterSafety, .water, .myself],
        "infant-feeding": [.family, .day, .extended, .infant, .noWater, .shelter],
        "intimate-image-threats": [.digital, .hours, .myself],
        "intruder-at-home": [.safety, .home, .myself],
        "kidnap-prevention": [.safety, .street, .school, .abroad, .child, .myself],
        "kidnapped": [.safety, .abroad, .myself],
        "landslide": [.disasters, .home, .street, .wilderness],
        "life-jacket": [.waterSafety, .water, .child],
        "light-and-heat-without-power": [.utilities, .hours, .extended, .home, .noPower, .noHeat],
        "lightning": [.disasters, .street, .wilderness, .water, .car],
        "lost-outdoors": [.outdoors, .hours, .wilderness, .myself, .noSignal],
        "low-blood-sugar": [.health, .adult, .child],
        "man-overboard": [.waterSafety, .water],
        "marine-injury": [.waterSafety, .water, .myself],
        "medical-devices-without-power": [.health, .hours, .extended, .home, .disability, .noPower],
        "meeting-point": [.evacuation, .noSignal],
        "mercury-spill": [.utilities, .hours, .home, .pregnancy, .child],
        "missing-child": [.family, .child, .school, .street],
        "missing-relative": [.family, .hours, .day, .noSignal],
        "no-running-water": [.supplies, .hours, .day, .home, .noWater],
        "nosebleed": [.health, .hours, .child, .adult],
        "older-fall": [.family, .hours, .home, .older, .myself],
        "overloaded-networks": [.digital, .hours, .noSignal],
        "person-in-water": [.waterSafety, .water],
        "pet-in-water": [.waterSafety, .water, .pet],
        "pets": [.family, .pet, .home, .shelter],
        "phone-surveillance": [.digital, .hours, .myself],
        "poisoning": [.health, .home, .child, .adult],
        "power-cut": [.utilities, .hours, .home, .noPower],
        "power-line-down": [.utilities, .street, .car],
        "quarry-swimming": [.waterSafety, .water, .wilderness],
        "radiation-emergency": [.civil, .hours, .shelter, .home, .street],
        "ransom-demand": [.safety],
        "recovery-position": [.health, .adult, .child, .infant],
        "rip-current": [.waterSafety, .water, .myself],
        "river-crossing": [.waterSafety, .water, .wilderness],
        "river-rescue": [.waterSafety, .water, .wilderness],
        "road-crash": [.travel, .street, .car],
        "robbery": [.safety, .hours, .street, .myself, .noDocuments],
        "safe-swimming": [.waterSafety, .water],
        "safer-meeting": [.safety, .street, .car, .myself],
        "safer-water": [.supplies, .extended, .home, .noWater, .pregnancy],
        "seizure": [.health, .adult, .child, .pregnancy],
        "self-defence-law": [.safety],
        "self-rescue-water": [.waterSafety, .water, .myself],
        "severe-bleeding": [.health, .adult, .child, .noSignal],
        "sewage-spill": [.utilities, .hours, .recovery, .home],
        "share-status": [.digital, .hours],
        "sinking-car": [.waterSafety, .water, .myself, .car],
        "snake-bite": [.health, .wilderness],
        "spiked-drink": [.safety, .hours, .myself],
        "spot-drowning": [.waterSafety, .water],
        "storm-on-water": [.waterSafety, .water, .myself],
        "stroke": [.health, .adult],
        "strong-wind": [.disasters, .hours, .home, .street],
        "stuck-in-lift": [.utilities, .hours, .home, .work, .myself],
        "submerged-person": [.waterSafety, .water],
        "sudden-confusion": [.health, .adult, .older],
        "swept-downstream": [.waterSafety, .water, .myself, .wilderness],
        "swept-off-rocks": [.waterSafety, .water, .myself],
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
        "water-seizure": [.waterSafety, .water],
        "water-supply": [.supplies, .extended, .home, .pregnancy, .noWater],
        "wildfire-near-home": [.disasters, .home, .car],
        "wildfire-smoke": [.disasters, .hours, .day, .home, .street, .pregnancy, .child, .older],
        "wood-stove": [.utilities, .extended, .home, .noHeat],
    ]
}

/// Keep the first actions for swimmers separate from those for witnesses.
enum WaterSection: CaseIterable {
    case selfRescue, witness, after, vehicles, prevention

    func title(_ app: AppLocale) -> String {
        switch self {
        case .selfRescue: app.text("I am in danger", table: "GuideBrowser")
        case .witness: app.text("Help someone else", table: "GuideBrowser")
        case .after: app.text("After a rescue", table: "GuideBrowser")
        case .vehicles: app.text("Boats and vehicles", table: "GuideBrowser")
        case .prevention: app.text("Prevent accidents", table: "GuideBrowser")
        }
    }

    var ids: [String] {
        switch self {
        case .selfRescue:
            ["self-rescue-water", "ice-self-rescue", "cold-water", "rip-current", "swept-downstream", "cracking-ice", "drifting-ice", "cut-off-by-tide", "swept-off-rocks", "storm-on-water"]
        case .witness:
            ["person-in-water", "submerged-person", "fell-through-ice", "river-rescue", "spot-drowning", "water-seizure", "diving-injury", "pet-in-water"]
        case .after:
            ["after-drowning", "drowning-symptoms", "marine-injury"]
        case .vehicles:
            ["sinking-car", "man-overboard", "capsized-boat", "life-jacket", "boating-safety"]
        case .prevention:
            ["children-near-water", "bath-safety", "ice-safety", "safe-swimming", "river-crossing", "ice-fishing", "dam-danger", "quarry-swimming"]
        }
    }
}
