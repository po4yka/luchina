import Foundation

/// The order of each list is independent of the selected language.
enum GuideGrouping: String, CaseIterable, Identifiable {
    case topic, place, person, stage, resources
    var id: Self { self }

    var groups: [GuideGroup] {
        switch self {
        case .topic: [.health, .family, .psychology, .utilities, .supplies, .disasters, .outdoors, .safety, .violence, .civil, .travel, .digital, .evacuation, .other]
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
    case health, family, psychology, utilities, supplies, disasters, outdoors, safety, violence, civil, travel, digital, evacuation, other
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
        case .violence: (app.text("Domestic and sexual violence", table: "GuideBrowser"), "hand.raised")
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
        "abuse-warning-signs": [.violence, .home, .myself],
        "after-assault": [.safety, .hours, .recovery, .myself],
        "after-earthquake": [.disasters, .hours, .day, .recovery, .home, .street],
        "after-flood": [.disasters, .recovery, .home, .noWater],
        "after-leaving-abuse": [.violence, .myself, .recovery, .home],
        "after-sexual-assault": [.violence, .hours, .day, .recovery, .myself],
        "after-strangulation": [.violence, .pregnancy, .myself],
        "after-violence-support": [.violence, .myself, .recovery],
        "allergic-reaction": [.health, .adult, .child, .pregnancy],
        "altitude-sickness": [.outdoors, .hours, .wilderness, .myself],
        "animal-bite": [.health, .hours, .street, .wilderness],
        "armed-attack": [.safety, .street, .work, .school, .transit, .myself],
        "assault-medical-follow-up": [.violence, .hours, .day, .recovery, .myself],
        "assisted-evacuation": [.evacuation, .older, .disability, .shelter, .noTransport],
        "asthma-attack": [.health, .adult, .child],
        "avalanche": [.disasters, .wilderness],
        "battery-fire": [.utilities, .home, .work],
        "being-followed": [.safety, .street, .car, .myself],
        "break-free": [.safety, .myself],
        "broken-bone": [.health, .hours, .adult, .child],
        "burns": [.health, .hours, .home, .child, .adult],
        "camp-site": [.outdoors, .wilderness],
        "campfire": [.outdoors, .wilderness],
        "campfire-out": [.outdoors, .wilderness],
        "camping-carbon-monoxide": [.outdoors, .hours, .wilderness],
        "cannot-call-safely": [.violence, .myself, .home],
        "car-in-flood": [.travel, .car, .water, .myself],
        "car-in-snow": [.travel, .hours, .car, .myself, .noHeat],
        "carbon-monoxide": [.utilities, .home],
        "carbon-monoxide-prevention": [.utilities, .home, .noPower],
        "caregiver-abuse": [.violence, .hours, .myself, .older, .disability, .home],
        "chemical-release": [.civil, .home, .street, .work, .shelter],
        "child-dehydration": [.family, .hours, .child, .infant],
        "child-discloses-abuse": [.violence, .child, .adult, .home],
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
        "danger-at-home": [.violence, .home, .myself],
        "dehydration": [.health, .hours, .day, .adult, .child],
        "distress-signals": [.outdoors, .hours, .wilderness, .noSignal],
        "earthquake": [.disasters, .home, .street, .car, .work, .school],
        "earthquake-prepare": [.disasters, .home],
        "electric-shock": [.health, .home, .work],
        "emergency-shelter": [.outdoors, .hours, .wilderness, .noHeat],
        "evacuation": [.evacuation, .hours, .home, .street],
        "evacuation-plan": [.evacuation, .home, .noTransport],
        "extreme-cold": [.disasters, .hours, .extended, .street, .home, .noHeat],
        "eye-injury": [.health, .hours, .home, .work],
        "fell-through-ice": [.outdoors, .water, .wilderness],
        "fight-back": [.safety, .myself],
        "financial-abuse": [.violence, .day, .myself, .noDocuments, .home],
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
        "help-someone-abused": [.violence, .recovery],
        "hidden-tracker": [.digital, .hours, .car, .myself],
        "home-fire": [.utilities, .home],
        "hot-weather": [.disasters, .hours, .extended, .home, .street, .child, .older, .pregnancy],
        "hygiene-without-water": [.supplies, .day, .extended, .home, .shelter, .noWater],
        "hypothermia": [.health, .wilderness, .street, .noHeat, .noCare],
        "infant-feeding": [.family, .day, .extended, .infant, .noWater, .shelter],
        "intimate-image-threats": [.violence, .hours, .myself],
        "intruder-at-home": [.safety, .home, .myself],
        "kidnap-prevention": [.safety, .street, .school, .abroad, .child, .myself],
        "kidnapped": [.safety, .abroad, .myself],
        "landslide": [.disasters, .home, .street, .wilderness],
        "light-and-heat-without-power": [.utilities, .hours, .extended, .home, .noPower, .noHeat],
        "lightning": [.disasters, .street, .wilderness, .water, .car],
        "lost-outdoors": [.outdoors, .hours, .wilderness, .myself, .noSignal],
        "low-blood-sugar": [.health, .adult, .child],
        "medical-devices-without-power": [.health, .hours, .extended, .home, .disability, .noPower],
        "meeting-point": [.evacuation, .noSignal],
        "mercury-spill": [.utilities, .hours, .home, .pregnancy, .child],
        "missing-child": [.family, .child, .school, .street],
        "missing-relative": [.family, .hours, .day, .noSignal],
        "no-running-water": [.supplies, .hours, .day, .home, .noWater],
        "nosebleed": [.health, .hours, .child, .adult],
        "older-fall": [.family, .hours, .home, .older, .myself],
        "overloaded-networks": [.digital, .hours, .noSignal],
        "partner-stalking": [.violence, .myself, .street, .home, .hours],
        "person-in-water": [.outdoors, .water],
        "pets": [.family, .pet, .home, .shelter],
        "phone-surveillance": [.digital, .hours, .myself],
        "poisoning": [.health, .home, .child, .adult],
        "power-cut": [.utilities, .hours, .home, .noPower],
        "power-line-down": [.utilities, .street, .car],
        "radiation-emergency": [.civil, .hours, .shelter, .home, .street],
        "ransom-demand": [.safety],
        "recovery-position": [.health, .adult, .child, .infant],
        "reproductive-coercion": [.violence, .myself, .pregnancy, .hours],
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
        "sexual-coercion": [.violence, .myself, .hours, .home],
        "share-status": [.digital, .hours],
        "snake-bite": [.health, .wilderness],
        "spiked-drink": [.violence, .hours, .myself],
        "staying-safe-at-home": [.violence, .myself, .home, .child],
        "stroke": [.health, .adult],
        "strong-wind": [.disasters, .hours, .home, .street],
        "stuck-in-lift": [.utilities, .hours, .home, .work, .myself],
        "sudden-confusion": [.health, .adult, .older],
        "tap-water-notice": [.supplies, .hours, .day, .home, .noWater],
        "tick-bite": [.health, .hours, .wilderness],
        "toilet-without-water": [.supplies, .day, .extended, .home, .noWater],
        "trapped-by-fire": [.utilities, .home, .work, .myself],
        "trapped-under-rubble": [.civil, .myself, .noSignal],
        "tsunami": [.disasters, .street, .water],
        "under-attack": [.safety, .street, .myself],
        "unexploded-device": [.civil, .street, .wilderness],
        "unsafe-at-home-child": [.violence, .child, .home],
        "unsafe-cans": [.supplies, .hours, .home],
        "violence-at-home-now": [.violence, .home, .myself],
        "water-containers": [.supplies, .extended, .home],
        "water-supply": [.supplies, .extended, .home, .pregnancy, .noWater],
        "wildfire-near-home": [.disasters, .home, .car],
        "wildfire-smoke": [.disasters, .hours, .day, .home, .street, .pregnancy, .child, .older],
        "wood-stove": [.utilities, .extended, .home, .noHeat],
    ]
}

extension GuideTopics {
    /// Use the current catalog after a package change. A link must never reveal a hidden title.
    static func related(to guide: Guide, step: Int, catalog: [Guide]) -> [Guide] {
        guard guide.discreet, guide.steps.indices.contains(step) else { return [] }
        let text = guide.steps[step].text
        let named = catalog.filter { text.contains("“\($0.title)”") || text.contains("«\($0.title)»") }
        let ids = routes[guide.id] ?? []
        let destinations = named + ids.compactMap { id in catalog.first { $0.id == id } }
        var seen: Set<String> = [guide.id]
        return destinations.compactMap { destination in
            guard seen.insert(destination.id).inserted else { return nil }
            // A linked first aid guide also has to close with the sensitive navigation stack.
            var next = destination
            next.discreet = true
            return next
        }
    }

    static let routes: [String: [String]] = [
        "violence-at-home-now": ["cannot-call-safely", "after-strangulation", "unsafe-at-home-child", "after-sexual-assault"],
        "cannot-call-safely": ["violence-at-home-now", "unsafe-at-home-child"],
        "unsafe-at-home-child": ["cannot-call-safely", "after-strangulation"],
        "child-discloses-abuse": ["unsafe-at-home-child", "cannot-call-safely"],
        "after-strangulation": ["cannot-call-safely", "violence-at-home-now"],
        "after-sexual-assault": ["after-strangulation", "spiked-drink", "assault-medical-follow-up", "after-violence-support"],
        "spiked-drink": ["after-sexual-assault", "assault-medical-follow-up"],
        "assault-medical-follow-up": ["after-sexual-assault", "after-violence-support"],
        "abuse-warning-signs": ["violence-at-home-now", "staying-safe-at-home", "financial-abuse", "sexual-coercion"],
        "danger-at-home": ["violence-at-home-now", "staying-safe-at-home", "after-leaving-abuse"],
        "staying-safe-at-home": ["violence-at-home-now", "danger-at-home", "caregiver-abuse"],
        "after-leaving-abuse": ["violence-at-home-now", "partner-stalking", "after-violence-support"],
        "partner-stalking": ["cannot-call-safely", "after-leaving-abuse", "phone-surveillance", "hidden-tracker"],
        "financial-abuse": ["staying-safe-at-home", "danger-at-home"],
        "caregiver-abuse": ["cannot-call-safely", "staying-safe-at-home"],
        "sexual-coercion": ["after-sexual-assault", "reproductive-coercion", "staying-safe-at-home"],
        "reproductive-coercion": ["after-sexual-assault", "sexual-coercion"],
        "after-violence-support": ["violence-at-home-now", "assault-medical-follow-up", "help-someone-abused"],
        "help-someone-abused": ["violence-at-home-now", "child-discloses-abuse", "after-sexual-assault"],
        "intimate-image-threats": ["cannot-call-safely", "unsafe-at-home-child", "partner-stalking"],
    ]
}
