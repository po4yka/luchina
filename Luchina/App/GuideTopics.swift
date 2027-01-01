import Foundation

/// The order of each list is independent of the selected language.
enum GuideGrouping: String, CaseIterable, Identifiable {
    case topic, place, person, stage, resources, evacuationFamily
    var id: Self { self }

    var groups: [GuideGroup] {
        switch self {
        case .topic: [.health, .injuries, .family, .psychology, .fire, .utilities, .wash, .supplies, .disasters, .outdoors, .waterSafety, .safety, .violence, .civil, .travel, .digital, .evacuation, .other]
        case .evacuationFamily: [.actNow, .reunite, .stayInTouch, .leaveArea, .afterEvacuation, .familyPreparation]
        case .place: [.home, .street, .car, .work, .school, .transit, .wilderness, .water, .abroad, .shelter]
        case .person: [.myself, .adult, .child, .infant, .pregnancy, .older, .disability, .pet]
        case .stage: [.prepare, .danger, .hours, .day, .extended, .recovery]
        case .resources: [.noPower, .noWater, .noSignal, .noHeat, .noTransport, .noCare, .noDocuments]
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .evacuationFamily: app.text("Evacuation, family and communication", table: "GuideBrowser")
        case .topic: app.text("By topic", table: "GuideBrowser")
        case .place: app.text("By place", table: "GuideBrowser")
        case .person: app.text("By person", table: "GuideBrowser")
        case .stage: app.text("By stage", table: "GuideBrowser")
        case .resources: app.text("What is unavailable?", table: "GuideBrowser")
        }
    }
}

enum GuideGroup: String, CaseIterable, Identifiable {
    case health, injuries, family, psychology, fire, utilities, wash, supplies, disasters, outdoors, waterSafety, safety, violence, civil, travel, digital, evacuation, other
    case actNow, reunite, stayInTouch, leaveArea, afterEvacuation, familyPreparation
    case home, street, car, work, school, transit, wilderness, water, abroad, shelter
    case myself, adult, child, infant, pregnancy, older, disability, pet
    case prepare, danger, hours, day, extended, recovery
    case noPower, noWater, noSignal, noHeat, noTransport, noCare, noDocuments

    var id: Self { self }

    func label(_ app: AppLocale) -> (title: String, symbol: String) {
        switch self {
        case .actNow: (app.text("Act now", table: "GuideBrowser"), "exclamationmark.triangle")
        case .reunite: (app.text("Find each other", table: "GuideBrowser"), "person.2")
        case .stayInTouch: (app.text("Contact your family", table: "GuideBrowser"), "message")
        case .leaveArea: (app.text("Leave the danger area", table: "GuideBrowser"), "figure.walk.departure")
        case .afterEvacuation: (app.text("After evacuation", table: "GuideBrowser"), "house")
        case .familyPreparation: (app.text("Prepare as a family", table: "GuideBrowser"), "checklist")
        case .health: (app.text("Health and first aid", table: "GuideBrowser"), "cross.case")
        case .injuries: (app.text("Injuries, wounds and bites", table: "GuideBrowser"), "bandage")
        case .family: (app.text("Children, older adults and pets", table: "GuideBrowser"), "figure.2.and.child.holdinghands")
        case .psychology: (app.text("Psychological support and crises", table: "GuideBrowser"), "heart.text.square")
        case .fire: (app.text("Fire and smoke", table: "GuideBrowser"), "flame")
        case .utilities: (app.text("Home and utilities", table: "GuideBrowser"), "house")
        case .wash: (app.text("Water, hygiene and sanitation", table: "GuideBrowser"), "drop.circle")
        case .supplies: (app.text("Food and self-sufficiency", table: "GuideBrowser"), "fork.knife")
        case .disasters: (app.text("Natural disasters", table: "GuideBrowser"), "cloud.bolt.rain")
        case .outdoors: (app.text("Outdoor survival", table: "GuideBrowser"), "mountain.2")
        case .waterSafety: (app.text("Water and ice safety", table: "GuideBrowser"), "water.waves")
        case .safety: (app.text("Personal safety and self-defence", table: "GuideBrowser"), "shield")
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
    // Keep one main topic per guide. The digital collection also includes guides from the violence and personal safety topics.
    private var digital: [Guide] = []

    func collection(_ group: GuideGroup) -> [Guide] { group == .digital ? digital : self[group] }

    private var safety: [String: Guide] = [:]
    private var rows: [GuideGroup: [Guide]] = [:]

    /// This collection crosses topics. Only visible guides can create a section.
    struct IncidentSection: Identifiable {
        let id: String
        let guides: [Guide]
    }

    private(set) var incidents: [IncidentSection] = []

    static let incidentGroups: [(String, Set<String>)] = [
        ("Road crashes and breakdowns", ["road-crash", "crash-occupant", "road-breakdown", "vehicle-fire", "electric-vehicle-crash", "hot-car", "road-tunnel", "rail-crossing"]),
        ("Vehicles in water or snow", ["sinking-car", "car-in-flood", "car-in-snow"]),
        ("Passenger transport", ["train-emergency", "metro-emergency", "person-on-tracks", "bus-emergency", "aircraft-emergency", "ferry-emergency", "cable-car"]),
        ("Buildings and infrastructure", ["building-explosion", "trapped-under-rubble", "rubble-witness", "stuck-in-lift", "power-line-down", "dam-failure"]),
        ("Chemicals and spills", ["industrial-incident", "chemical-release", "chemical-decontamination", "hazardous-spill", "mercury-spill"]),
        ("Radiation and fallout", ["nuclear-blast", "radiation-emergency", "radioactive-dust"]),
        ("Suspicious items and ammunition", ["suspicious-item", "unexploded-device"]),
    ]

    init(_ catalog: [Guide]) {
        incidents = Self.incidentGroups.compactMap { title, ids in
            let matches = catalog.filter { !$0.discreet && ids.contains($0.id) }
            return matches.isEmpty ? nil : IncidentSection(id: title, guides: matches)
        }
        let related = Set(SafetySection.allCases.flatMap(\.ids))
        for guide in catalog where guide.id != SearchTerms.call {
            var groups = Self.membership[guide.id] ?? [.other]
            if groups.contains(.digital) || guide.digitalSection != nil { digital.append(guide) }
            if related.contains(guide.id) { safety[guide.id] = guide }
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

    // A related guide keeps its primary topic. Never look up an ID outside the supplied catalog.
    func safetyGuides(in section: SafetySection) -> [Guide] {
        section.ids.compactMap { safety[$0] }
    }

    func count(in group: GuideGroup) -> Int {
        group == .safety ? safety.count : collection(group).count
    }

    func groups(in grouping: GuideGrouping) -> [GuideGroup] {
        grouping.groups.filter { count(in: $0) > 0 }
    }

    static let fireIDs = Set(membership.compactMap { $0.value.contains(.fire) ? $0.key : nil })

    /// Each guide has one topic. The sinking car guide also appears under water and ice safety.
    static let membership: [String: Set<GuideGroup>] = [
        "abdominal-injury": [.injuries],
        "abdominal-pain": [.health, .adult, .child],
        "abduction-attempt": [.safety, .street, .car, .myself, .child],
        "abuse-warning-signs": [.violence, .home, .myself],
        "accessible-alerts": [.family, .older, .disability, .noSignal],
        "account-access": [.digital, .hours, .myself],
        "account-backup": [.digital, .noSignal, .familyPreparation],
        "acute-distress": [.psychology, .hours, .adult],
        "after-assault": [.safety, .hours, .recovery, .myself],
        "after-captivity": [.safety, .recovery, .abroad, .myself, .noDocuments],
        "after-disaster-support": [.psychology, .day, .recovery, .adult],
        "after-drowning": [.waterSafety, .water, .child, .infant, .hours, .adult],
        "after-earthquake": [.disasters, .hours, .day, .recovery, .home, .street, .afterEvacuation],
        "after-fire": [.fire, .home, .recovery, .day],
        "after-flood": [.disasters, .recovery, .home, .noWater, .afterEvacuation],
        "after-leaving": [.safety, .home, .work, .child, .recovery, .myself],
        "after-leaving-abuse": [.violence, .myself, .recovery, .home],
        "after-sexual-assault": [.violence, .hours, .day, .recovery, .myself],
        "after-storm": [.disasters, .recovery, .home, .street, .noPower],
        "after-strangulation": [.pregnancy, .myself, .violence],
        "after-trauma": [.safety, .recovery, .myself, .adult],
        "after-violence-support": [.violence, .myself, .recovery],
        "aggressive-person": [.safety, .work, .street, .transit, .myself],
        "aircraft-emergency": [.travel, .transit, .abroad, .disability],
        "alert-updates": [.digital, .noSignal, .hours],
        "algae-water": [.wash, .hours, .water, .wilderness, .pet],
        "allergic-reaction": [.health, .adult, .child, .pregnancy],
        "altitude-sickness": [.outdoors, .hours, .wilderness, .myself],
        "amateur-radio": [.digital, .home, .noSignal],
        "amputation": [.injuries, .work],
        "animal-bite": [.injuries, .hours, .street, .wilderness],
        "armed-attack": [.safety, .street, .work, .school, .transit, .myself],
        "assault-medical-follow-up": [.violence, .hours, .day, .recovery, .myself],
        "assisted-evacuation": [.evacuation, .older, .disability, .shelter, .noTransport, .leaveArea, .familyPreparation],
        "assisted-hygiene": [.wash, .day, .extended, .older, .disability, .home, .noWater],
        "asthma-attack": [.health, .adult, .child],
        "avalanche": [.disasters, .wilderness],
        "avalanche-caught": [.disasters, .wilderness, .myself],
        "avalanche-self": [.outdoors, .wilderness, .myself],
        "await-rescue": [.outdoors, .wilderness, .hours, .noCare],
        "backfeed": [.utilities, .home, .noPower],
        "backup-communication": [.digital, .home, .noSignal, .stayInTouch, .familyPreparation],
        "bank-fraud": [.digital, .hours, .myself, .noDocuments],
        "bath-safety": [.waterSafety, .water, .home, .child, .infant],
        "battery-fire": [.fire, .home, .work, .noPower],
        "battery-warning": [.fire, .home, .work, .transit, .noPower],
        "bear-encounter": [.outdoors, .wilderness, .hours, .myself],
        "being-followed": [.safety, .street, .car, .myself],
        "bereavement": [.psychology, .recovery, .myself],
        "black-ice": [.travel, .hours, .street, .car, .older],
        "blizzard": [.disasters, .street, .wilderness, .noHeat],
        "blocked-exit": [.safety, .street, .transit, .myself],
        "boating-safety": [.waterSafety, .water],
        "borrowed-phone": [.digital, .noSignal, .familyPreparation, .stayInTouch],
        "botulism": [.supplies, .infant, .adult, .child],
        "break-free": [.safety, .myself],
        "broken-bone": [.hours, .adult, .child, .injuries],
        "building-explosion": [.civil, .home, .street, .work],
        "burns": [.hours, .home, .child, .adult, .injuries],
        "bus-emergency": [.travel, .transit, .child, .disability],
        "cable-car": [.travel, .transit, .wilderness],
        "camp-hygiene": [.outdoors, .wilderness, .noWater],
        "camp-site": [.outdoors, .wilderness],
        "campfire": [.outdoors, .wilderness],
        "campfire-out": [.outdoors, .wilderness],
        "camping-carbon-monoxide": [.outdoors, .hours, .wilderness],
        "cannot-call-safely": [.violence, .myself, .home],
        "cannot-evacuate": [.evacuation, .disability, .older, .noTransport, .home, .actNow, .leaveArea],
        "canyon-flood": [.outdoors, .wilderness, .water],
        "capsized-boat": [.waterSafety, .water, .myself],
        "car-in-flood": [.travel, .car, .water, .myself],
        "car-in-snow": [.travel, .hours, .car, .myself, .noHeat],
        "car-tracking": [.digital, .hours, .car],
        "carbon-monoxide": [.utilities, .home, .noPower],
        "carbon-monoxide-prevention": [.utilities, .home, .noPower],
        "care-interrupted": [.family, .hours, .older, .noCare, .disability],
        "caregiver-abuse": [.violence, .hours, .myself, .older, .disability, .home],
        "caregiver-exhaustion": [.psychology, .extended, .myself],
        "chemical-burn": [.health, .adult, .child],
        "chemical-decontamination": [.civil, .work, .street, .home, .child],
        "chemical-exposure": [.civil, .home, .street, .work, .myself, .actNow],
        "chemical-indoors": [.civil, .home, .work, .school, .actNow],
        "chemical-release": [.civil, .home, .street, .work, .shelter, .actNow],
        "chemical-water": [.wash, .hours, .home, .noWater],
        "child-abducted": [.safety, .child, .street, .abroad],
        "child-blackmail": [.digital, .hours, .child, .school],
        "child-coping": [.family, .child, .recovery],
        "child-danger": [.family, .child, .infant],
        "child-dehydration": [.family, .hours, .child, .infant],
        "child-discloses-abuse": [.violence, .child, .adult, .home],
        "child-disclosure": [.safety, .home, .school, .child, .hours],
        "child-fever": [.family, .hours, .child, .infant],
        "child-separated": [.family, .hours, .child, .street, .school],
        "child-support": [.family, .child, .disability, .noPower, .noTransport, .shelter],
        "children-near-water": [.waterSafety, .water, .home, .child],
        "chimney-fire": [.utilities, .home],
        "choking": [.health, .adult, .child, .pregnancy],
        "choking-infant": [.health, .infant],
        "clothes-on-fire": [.fire, .myself],
        "cold-medicines": [.health, .home, .hours, .day, .extended, .noPower],
        "cold-water": [.waterSafety, .water, .myself],
        "communication-drill": [.digital, .home, .noSignal, .stayInTouch, .familyPreparation],
        "communication-kit": [.digital, .noSignal, .familyPreparation, .noPower],
        "communication-log": [.digital, .noSignal, .familyPreparation, .stayInTouch, .extended],
        "communication-power": [.digital, .noSignal, .familyPreparation, .noPower, .extended],
        "communication-privacy": [.digital, .home, .abroad, .noSignal],
        "communication-schedule": [.digital, .noSignal, .familyPreparation, .stayInTouch, .extended],
        "confined-space": [.safety, .home, .street, .car, .myself],
        "conflicting-reports": [.digital, .noSignal, .hours],
        "contact-plan": [.digital, .home, .school, .abroad, .noSignal, .stayInTouch, .familyPreparation],
        "cook-without-power": [.supplies, .extended, .home, .noPower],
        "cooking-fire": [.fire, .home],
        "cooking-temperatures": [.supplies, .home],
        "cpr-adult": [.health, .adult],
        "cpr-child": [.health, .child, .infant],
        "cracking-ice": [.waterSafety, .water, .myself],
        "crash-occupant": [.travel, .car, .street, .myself],
        "crisis-anxiety": [.psychology, .hours, .day, .myself],
        "crush-injury": [.injuries, .work],
        "cup-feeding": [.family, .hours, .infant, .noWater],
        "cut-off-by-tide": [.waterSafety, .water, .myself],
        "dam-danger": [.waterSafety, .water, .wilderness],
        "dam-failure": [.disasters, .street, .home, .car, .water],
        "danger-at-home": [.home, .myself, .violence],
        "de-escalation": [.safety, .street, .work, .myself],
        "debris-flow": [.disasters, .street, .home, .wilderness, .car],
        "dehydration": [.health, .hours, .day, .adult, .child],
        "dementia-evacuation": [.family, .hours, .older, .disability, .shelter],
        "dementia-missing": [.family, .older, .street, .home, .disability],
        "dense-fog": [.travel, .hours, .car],
        "diaper-change": [.wash, .day, .extended, .infant, .child, .home, .shelter, .noWater],
        "difficulty-breathing": [.health, .adult, .child],
        "digital-evidence": [.digital, .hours, .myself],
        "disaster-scams": [.digital, .noSignal, .hours],
        "dishwashing": [.wash, .day, .extended, .home, .shelter, .noWater],
        "dislocation": [.injuries, .hours],
        "distress-signals": [.outdoors, .hours, .wilderness, .noSignal],
        "diving-injury": [.waterSafety, .water],
        "doxxing": [.digital, .hours, .home, .work, .school],
        "doxing": [.safety, .home, .work, .school, .hours, .myself],
        "drifting-ice": [.waterSafety, .water, .myself],
        "drought": [.disasters, .home, .noWater, .extended],
        "drowning-symptoms": [.waterSafety, .water, .myself, .child, .hours],
        "dry-food": [.supplies, .home, .extended],
        "dust-storm": [.disasters, .car, .street, .home],
        "earthquake": [.disasters, .disability, .home, .street, .car, .work, .school],
        "earthquake-prepare": [.disasters, .home],
        "electric-shock": [.home, .work, .injuries, .noPower],
        "electric-vehicle-crash": [.travel, .car, .street],
        "electrical-fire": [.fire, .home, .work, .noPower],
        "electricity-water": [.utilities, .home, .water, .work, .noPower],
        "email-access": [.digital, .hours, .myself],
        "embedded-object": [.injuries, .work],
        "emergency-laundry": [.wash, .extended, .home, .shelter, .noWater],
        "emergency-shelter": [.outdoors, .hours, .wilderness, .noHeat],
        "evacuate-or-shelter": [.evacuation, .home, .street, .shelter, .actNow],
        "evacuation": [.evacuation, .hours, .home, .street, .leaveArea],
        "evacuation-abroad": [.travel, .hours, .day, .abroad, .noDocuments, .leaveArea],
        "evacuation-by-car": [.evacuation, .hours, .car, .leaveArea],
        "evacuation-no-car": [.evacuation, .hours, .noTransport, .transit, .leaveArea],
        "evacuation-plan": [.evacuation, .home, .noTransport, .familyPreparation],
        "evacuation-route-blocked": [.evacuation, .hours, .street, .car, .leaveArea],
        "evacuation-shelter": [.evacuation, .day, .extended, .shelter, .afterEvacuation],
        "evacuation-with-infant": [.evacuation, .hours, .infant, .shelter, .leaveArea],
        "explain-crisis-to-child": [.psychology, .child, .recovery],
        "exposed-heat": [.outdoors, .wilderness, .hours, .myself],
        "expressed-milk": [.family, .hours, .infant, .noPower],
        "extension-cords": [.utilities, .home, .work, .noPower],
        "extreme-cold": [.disasters, .hours, .extended, .street, .home, .noHeat],
        "eye-injury": [.injuries, .hours, .home, .work],
        "face-injury": [.injuries, .hours],
        "fainting": [.health, .adult, .child, .hours],
        "fall-alone": [.family, .older, .home, .myself],
        "fall-prevention": [.family, .older, .home],
        "family-abduction": [.safety, .child, .home, .school, .abroad],
        "family-drill": [.family, .home, .school, .familyPreparation],
        "family-separated": [.family, .hours, .day, .noSignal, .reunite],
        "family-tracing": [.family, .extended, .recovery, .abroad, .reunite],
        "febrile-seizure": [.family, .child, .infant],
        "fell-through-ice": [.water, .waterSafety],
        "ferry-emergency": [.travel, .transit, .water, .child, .disability],
        "field-toilet": [.wash, .extended, .wilderness, .noWater],
        "fight-back": [.safety, .myself],
        "financial-abuse": [.violence, .day, .myself, .noDocuments, .home],
        "find-water": [.outdoors, .wilderness, .noWater],
        "finger-injury": [.injuries, .hours, .work],
        "flash-flood": [.disasters, .street, .wilderness, .water, .hours],
        "flood-at-home": [.disasters, .home],
        "flood-mould": [.wash, .recovery, .home],
        "flood-warning": [.disasters, .home],
        "flooded-well": [.wash, .recovery, .home, .noWater],
        "followed-driving": [.safety, .car, .myself],
        "food-after-fire": [.supplies, .home, .recovery],
        "food-after-flood": [.supplies, .recovery, .home],
        "food-after-power-cut": [.supplies, .hours, .day, .home, .noPower],
        "food-allergies": [.supplies, .home, .infant, .pregnancy, .older],
        "food-dates": [.supplies, .home],
        "food-hygiene": [.supplies, .home, .shelter],
        "food-plan": [.supplies, .home, .extended, .noPower, .noWater],
        "food-poisoning": [.supplies, .hours, .day, .child, .pregnancy, .older],
        "food-supply": [.supplies, .extended, .home],
        "forced-crime": [.safety, .work, .abroad, .myself, .child, .noDocuments],
        "forced-labour": [.safety, .hours, .work, .abroad, .myself, .noDocuments],
        "forced-marriage": [.safety, .abroad, .home, .transit, .child, .myself, .noDocuments],
        "forced-travel": [.safety, .abroad, .transit, .myself, .noDocuments],
        "forced-unlock": [.safety, .street, .home, .myself],
        "forest-night": [.outdoors, .wilderness, .hours, .noHeat],
        "fridge-without-power": [.supplies, .hours, .day, .home, .noPower],
        "frightened-child": [.psychology, .child, .hours, .day],
        "frostbite": [.injuries, .hours, .street, .wilderness, .noCare],
        "frozen-or-unresponsive": [.psychology, .adult],
        "gas-alarm": [.utilities, .home],
        "gas-appliance-fault": [.utilities, .home, .hours],
        "gas-cylinder": [.utilities, .home],
        "gas-cylinder-fire": [.utilities, .home],
        "gas-cylinder-safety": [.utilities, .home],
        "gas-leak-outside": [.utilities, .home, .street],
        "gas-smell": [.utilities, .home],
        "generator-fuel": [.utilities, .home, .extended, .noPower],
        "generator-safety": [.utilities, .extended, .home, .noPower],
        "go-bag": [.evacuation, .home, .familyPreparation],
        "hail": [.disasters, .street, .home, .car, .school, .work, .hours],
        "handwashing-station": [.wash, .day, .extended, .home, .shelter, .noWater],
        "hazardous-spill": [.travel, .car, .street, .work],
        "head-injury": [.adult, .child, .injuries],
        "heart-attack": [.health, .adult],
        "heat-and-smoke": [.disasters, .hours, .home, .noPower],
        "heat-exhaustion": [.health, .hours, .street, .wilderness, .myself],
        "heater-water": [.wash, .extended, .home, .noWater],
        "heatstroke": [.health, .street, .wilderness, .child, .adult],
        "help-someone-abused": [.violence, .recovery],
        "hidden-camera": [.digital, .hours, .home, .work, .abroad],
        "hidden-tracker": [.digital, .hours, .car, .myself],
        "hiking-kit": [.outdoors, .wilderness, .myself],
        "home-fire": [.home, .fire],
        "home-fire-plan": [.fire, .home, .child, .disability],
        "hostage-rescue": [.safety, .myself],
        "hostage-witness": [.safety, .street, .work],
        "hot-car": [.family, .child, .infant, .car, .street],
        "hot-weather": [.disasters, .hours, .extended, .home, .street, .child, .older, .pregnancy],
        "household-diarrhoea": [.wash, .hours, .day, .home, .shelter, .child, .adult],
        "hygiene-without-water": [.wash, .day, .extended, .home, .shelter, .noWater],
        "hypothermia": [.health, .wilderness, .street, .noHeat, .noCare],
        "ice-fishing": [.waterSafety, .water, .wilderness],
        "ice-safety": [.waterSafety, .water, .wilderness],
        "ice-self-rescue": [.waterSafety, .water, .myself],
        "ice-storm": [.disasters, .hours, .home, .street, .noHeat, .noPower],
        "impersonation": [.digital, .hours, .myself],
        "industrial-incident": [.civil, .home, .work, .street, .school, .shelter],
        "infant-feeding": [.family, .day, .extended, .infant, .noWater, .shelter, .noPower],
        "infant-sleep": [.family, .infant, .shelter],
        "insect-sting": [.injuries, .hours, .wilderness],
        "insulin-outage": [.health, .home, .hours, .day, .extended, .noPower],
        "internal-bleeding": [.injuries],
        "intimate-image-threats": [.violence, .hours, .myself],
        "intimate-images-shared": [.digital, .hours, .myself],
        "intruder-at-home": [.safety, .home, .myself],
        "ketoacidosis": [.health, .adult, .child],
        "kidnap-prevention": [.safety, .street, .school, .child],
        "kidnap-travel": [.safety, .abroad, .transit, .car, .myself],
        "kidnapped": [.safety, .abroad, .myself],
        "kitchen-cleaning": [.supplies, .home, .recovery, .noWater],
        "known-passcode": [.digital, .hours, .myself],
        "landslide": [.disasters, .home, .street, .wilderness],
        "leave-now": [.evacuation, .home, .actNow],
        "leaving-safely-online": [.digital, .home, .shelter, .child],
        "leftovers": [.supplies, .home, .hours, .day],
        "life-jacket": [.waterSafety, .water, .child],
        "light-and-heat-without-power": [.utilities, .hours, .extended, .home, .noPower, .noHeat],
        "lightning": [.disasters, .street, .wilderness, .water, .car],
        "lightning-strike": [.disasters, .street, .water, .wilderness, .adult, .child],
        "living-with-uncertainty": [.psychology, .extended, .myself],
        "local-network": [.digital, .home, .work, .noSignal],
        "local-outage": [.utilities, .home, .hours, .noPower],
        "location-sharing": [.digital, .hours, .myself, .abroad],
        "lost-child": [.family, .child, .street, .school, .transit, .actNow, .reunite],
        "lost-child-outdoors": [.outdoors, .wilderness, .child, .myself],
        "lost-outdoors": [.outdoors, .hours, .wilderness, .myself, .noSignal],
        "lost-phone": [.digital, .hours, .street, .abroad, .noSignal],
        "low-blood-sugar": [.health, .adult, .child],
        "man-overboard": [.waterSafety, .water],
        "marine-injury": [.waterSafety, .water, .myself],
        "map-compass": [.outdoors, .wilderness, .myself],
        "marine-sting": [.injuries, .hours, .water],
        "maternal-emergency": [.health, .pregnancy],
        "medical-devices-without-power": [.health, .hours, .extended, .home, .disability, .noPower],
        "medicine-shortage": [.family, .hours, .older, .noCare, .noPower],
        "meeting-point": [.evacuation, .noSignal, .reunite, .familyPreparation],
        "meningitis": [.health, .adult, .child],
        "menstrual-hygiene": [.wash, .day, .extended, .home, .shelter, .noWater],
        "mercury-spill": [.utilities, .hours, .home, .pregnancy, .child],
        "message-relay": [.digital, .noSignal, .hours, .stayInTouch],
        "messenger-access": [.digital, .hours, .myself],
        "metro-emergency": [.travel, .transit],
        "minor-wound": [.injuries, .hours],
        "missed-check-in": [.family, .hours, .noSignal, .reunite, .stayInTouch],
        "missing-child": [.family, .child, .school, .street, .actNow, .reunite],
        "missing-relative": [.family, .hours, .day, .noSignal, .actNow, .reunite],
        "missing-vulnerable-adult": [.family, .older, .adult, .disability, .actNow, .reunite],
        "nearby-messengers": [.digital, .home, .noSignal, .stayInTouch],
        "neighbourhood-communication": [.digital, .noSignal, .familyPreparation, .stayInTouch, .extended],
        "newborn-ill": [.family, .infant],
        "no-communication": [.digital, .hours, .noSignal, .stayInTouch],
        "no-running-water": [.wash, .hours, .day, .home, .noWater],
        "nosebleed": [.hours, .child, .adult, .injuries],
        "nuclear-blast": [.civil, .home, .street, .car, .shelter],
        "offline-communication": [.digital, .hours, .noSignal, .stayInTouch],
        "offline-file-transfer": [.digital, .home, .work, .noSignal],
        "offline-library": [.digital, .noSignal, .familyPreparation, .extended],
        "offline-phone": [.digital, .noSignal, .familyPreparation],
        "older-fall": [.hours, .home, .older, .myself, .injuries],
        "older-weather": [.family, .older, .noHeat, .home],
        "open-chest": [.injuries],
        "opioid-overdose": [.health, .adult],
        "out-of-water": [.outdoors, .wilderness, .hours, .noWater],
        "outage-communications": [.utilities, .home, .noSignal, .extended, .noPower],
        "outage-plan": [.utilities, .home, .disability, .extended, .noPower],
        "oven-fire": [.fire, .home],
        "overloaded-networks": [.digital, .hours, .noSignal, .stayInTouch],
        "panic-attack": [.psychology, .hours, .myself, .adult],
        "paper-message": [.digital, .noSignal, .familyPreparation, .stayInTouch],
        "partner-stalking": [.violence, .myself, .street, .home, .hours],
        "person-in-water": [.water, .waterSafety],
        "person-on-tracks": [.travel, .transit],
        "pet-breathing": [.family, .pet],
        "pet-evacuate": [.family, .hours, .pet, .shelter],
        "pet-heat": [.family, .pet, .car],
        "pet-in-water": [.waterSafety, .water, .pet],
        "pet-injury": [.family, .pet],
        "pet-livestock": [.family, .pet],
        "pet-lost": [.family, .hours, .pet, .street],
        "pet-poisoning": [.family, .pet],
        "pet-return": [.family, .hours, .pet, .recovery, .home],
        "pet-shelter": [.family, .hours, .pet, .home, .shelter],
        "pet-small": [.family, .pet],
        "pet-supplies": [.family, .hours, .pet, .noWater, .shelter],
        "pets": [.family, .pet, .home, .shelter, .leaveArea, .familyPreparation],
        "phone-preparation": [.digital, .noSignal, .noPower],
        "phone-surveillance": [.digital, .hours, .myself],
        "phone-unavailable": [.digital, .hours, .noSignal, .noPower, .stayInTouch],
        "poisoning": [.health, .home, .child, .adult],
        "power-bank": [.utilities, .home, .transit, .noPower],
        "power-budget": [.utilities, .home, .extended, .noPower],
        "power-cut": [.utilities, .hours, .home, .noPower],
        "power-line-down": [.utilities, .street, .car, .noPower],
        "power-restored": [.utilities, .home, .recovery, .noPower],
        "power-saving": [.utilities, .home, .extended, .noPower],
        "power-station": [.utilities, .home, .noPower],
        "public-building-fire": [.fire, .work, .school],
        "public-harassment": [.safety, .street, .transit, .myself],
        "public-posts": [.digital, .noSignal, .familyPreparation],
        "puncture-wound": [.injuries, .hours],
        "quarry-swimming": [.waterSafety, .water, .wilderness],
        "radiation-emergency": [.civil, .hours, .shelter, .home, .street],
        "radio-mesh": [.digital, .home, .wilderness, .noSignal],
        "radio-news": [.digital, .home, .noSignal, .noPower],
        "radio-procedure": [.digital, .noSignal, .familyPreparation, .stayInTouch],
        "radioactive-dust": [.civil, .shelter, .home, .pet],
        "rail-crossing": [.travel, .car, .street],
        "ransom-demand": [.safety],
        "recovery-position": [.health, .adult, .child, .infant],
        "relative-abducted": [.safety, .abroad],
        "report-coordinates": [.outdoors, .wilderness, .hours, .noSignal],
        "reproductive-coercion": [.violence, .myself, .pregnancy, .hours],
        "return-home": [.evacuation, .recovery, .home, .afterEvacuation],
        "rib-injury": [.injuries, .hours],
        "rip-current": [.water, .myself, .waterSafety],
        "river-crossing": [.wilderness, .water, .waterSafety],
        "river-rescue": [.waterSafety, .water, .wilderness],
        "road-breakdown": [.travel, .car, .street],
        "road-crash": [.travel, .street, .car],
        "road-tunnel": [.travel, .car, .street],
        "robbery": [.safety, .hours, .street, .myself, .noDocuments],
        "rockfall": [.disasters, .wilderness, .street, .car],
        "rubble-witness": [.civil, .street, .work, .home],
        "safe-location-sharing": [.digital, .hours, .myself, .stayInTouch],
        "safe-swimming": [.waterSafety, .water],
        "safer-meeting": [.safety, .street, .car, .myself],
        "safer-water": [.wash, .extended, .home, .noWater, .pregnancy],
        "safety-tools": [.safety, .street, .myself],
        "satellite-communication": [.digital, .wilderness, .abroad, .noSignal],
        "school-pickup": [.family, .child, .school, .noSignal],
        "school-reunification": [.family, .school, .hours, .child, .reunite],
        "seizure": [.health, .adult, .child, .pregnancy],
        "self-defence-law": [.safety],
        "self-harm-risk": [.psychology, .adult, .child],
        "self-rescue-water": [.waterSafety, .water, .myself],
        "sepsis": [.health, .adult, .child],
        "separated-hiker": [.outdoors, .wilderness, .adult, .child],
        "septic-failure": [.wash, .hours, .recovery, .home, .noWater],
        "severe-bleeding": [.injuries, .adult, .child, .noSignal],
        "sewage-spill": [.wash, .hours, .recovery, .home],
        "sewer-backup": [.wash, .hours, .home, .noWater],
        "sexual-coercion": [.violence, .myself, .hours, .home],
        "sexual-exploitation": [.safety, .home, .work, .child, .myself],
        "shared-offline-library": [.digital, .home, .noSignal, .familyPreparation, .extended],
        "share-status": [.digital, .hours, .stayInTouch],
        "shelter-hygiene": [.wash, .day, .extended, .shelter, .noWater],
        "short-message": [.digital, .noSignal, .hours, .stayInTouch],
        "silent-help": [.safety, .myself, .disability, .home, .street],
        "sim-takeover": [.digital, .hours, .noSignal],
        "sinking-car": [.disasters, .waterSafety, .car, .water, .child, .infant, .myself],
        "smart-home-access": [.digital, .hours, .home],
        "smoke-inhalation": [.fire, .adult, .child],
        "snake-bite": [.injuries, .wilderness],
        "snow-squall": [.travel, .car],
        "solar-outage": [.utilities, .home, .noPower],
        "spare-phone": [.digital, .noSignal, .familyPreparation, .noPower],
        "spider-scorpion": [.injuries, .hours, .wilderness],
        "spiked-drink": [.violence, .hours, .myself],
        "spine-injury": [.injuries],
        "splinter": [.injuries, .hours],
        "spot-drowning": [.waterSafety, .water],
        "sprain": [.injuries, .hours],
        "stairwell-smoke": [.fire, .home],
        "stalking": [.safety, .home, .street, .work, .hours, .myself],
        "staying-safe-at-home": [.violence, .myself, .home, .child],
        "stolen-phone": [.safety, .street, .hours, .myself],
        "storage-fire": [.utilities, .home, .noPower],
        "storm-on-water": [.waterSafety, .water, .myself],
        "storm-surge": [.disasters, .water, .home, .street],
        "stove-season-preparation": [.utilities, .home, .noHeat],
        "stove-smoke": [.utilities, .home],
        "stranded-injury": [.outdoors, .wilderness, .noCare, .noTransport],
        "stroke": [.health, .adult],
        "strong-wind": [.disasters, .home, .street],
        "stuck-in-lift": [.utilities, .hours, .home, .work, .myself, .noPower],
        "submerged-person": [.waterSafety, .water],
        "sudden-confusion": [.adult, .older, .family],
        "suicidal-thoughts": [.psychology, .myself],
        "suicide-concern": [.psychology, .adult, .child],
        "suicide-risk": [.psychology, .adult],
        "sunburn": [.injuries, .hours, .wilderness],
        "suspicious-item": [.civil, .transit, .work, .school, .street],
        "suspicious-link": [.digital, .hours, .myself],
        "swallowed-battery-magnet": [.family, .child, .infant],
        "swept-away": [.disasters, .water, .myself],
        "swept-downstream": [.waterSafety, .water, .myself, .wilderness],
        "swept-off-rocks": [.waterSafety, .water, .myself],
        "tap-water-notice": [.wash, .hours, .day, .home, .noWater],
        "thawed-food": [.supplies, .hours, .day, .home, .noPower],
        "threat-now": [.safety, .street, .home, .myself],
        "threats-family": [.safety, .home, .school, .child, .adult],
        "tick-bite": [.injuries, .hours, .wilderness],
        "toilet-without-water": [.wash, .day, .extended, .home, .noWater],
        "tooth-injury": [.injuries, .hours],
        "tornado": [.disasters, .home, .street, .car, .work, .school],
        "tourniquet": [.injuries],
        "trail-wildfire": [.outdoors, .wilderness],
        "train-emergency": [.travel, .transit],
        "trapped-by-fire": [.home, .work, .myself, .fire],
        "trapped-under-rubble": [.civil, .myself, .noSignal],
        "travel-food": [.supplies, .car, .transit, .shelter],
        "trip-plan": [.outdoors, .wilderness, .myself],
        "trusted-iphones": [.digital, .home, .noSignal, .stayInTouch, .familyPreparation],
        "tsunami": [.disasters, .street, .water],
        "under-attack": [.safety, .street, .myself],
        "unexploded-device": [.civil, .street, .wilderness],
        "unlawful-confinement": [.safety, .home, .myself],
        "unresponsive": [.health, .adult, .child, .infant],
        "unsafe-at-home-child": [.violence, .child, .home],
        "unsafe-cans": [.supplies, .hours, .home],
        "unsafe-ride": [.safety, .car, .transit, .myself],
        "ups": [.utilities, .work, .home, .noPower],
        "vehicle-charging": [.utilities, .car, .noPower],
        "vehicle-fire": [.car, .street, .fire],
        "verify-alert": [.digital, .noSignal, .hours],
        "verify-contact": [.digital, .noSignal, .hours, .stayInTouch],
        "violence-at-home-now": [.home, .myself, .violence],
        "virtual-kidnapping": [.safety, .abroad, .myself],
        "volcanic-ash": [.disasters, .home, .car, .street, .day],
        "volcanic-eruption": [.disasters, .wilderness, .street, .home],
        "walkie-talkies": [.digital, .home, .wilderness, .noSignal, .stayInTouch],
        "washing-without-shower": [.wash, .day, .extended, .home, .shelter, .noWater],
        "waste-storage": [.wash, .extended, .home, .shelter],
        "water-containers": [.wash, .extended, .home],
        "water-restored": [.wash, .recovery, .home, .noWater],
        "water-seizure": [.waterSafety, .water],
        "water-supply": [.wash, .extended, .home, .pregnancy, .noWater],
        "water-temperature": [.wash, .extended, .home, .car],
        "water-transport": [.wash, .day, .extended, .home, .shelter, .noWater],
        "water-uses": [.wash, .hours, .day, .home, .shelter, .noWater],
        "weapon-threat": [.safety, .street, .myself],
        "weather-prepare": [.disasters, .home, .car, .pet],
        "wet-clothes": [.outdoors, .wilderness, .hours, .noHeat],
        "whiteout": [.outdoors, .wilderness, .myself],
        "wild-animals": [.outdoors, .wilderness, .hours, .myself],
        "wild-food": [.supplies, .wilderness, .child],
        "wilderness-no-signal": [.outdoors, .wilderness, .hours, .noSignal],
        "wildfire-near-home": [.home, .car, .fire],
        "wildfire-outdoors": [.disasters, .wilderness, .myself],
        "wildfire-preparation": [.fire, .home, .wilderness],
        "wildfire-smoke": [.fire, .hours, .day, .home, .street, .pregnancy, .child, .older],
        "wildfire-trapped": [.fire, .car, .street, .wilderness, .home],
        "witness-attack": [.safety, .street, .transit, .work, .adult],
        "wood-stove": [.utilities, .extended, .home, .noHeat],
        "wound-infection": [.injuries, .hours],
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
            "hidden-tracker": ["phone-surveillance", "being-followed", "digital-evidence"],
            "location-sharing": ["safe-location-sharing", "leaving-safely-online"],
            "phone-surveillance": ["known-passcode", "leaving-safely-online", "digital-evidence"],
            "leaving-safely-online": ["danger-at-home", "phone-surveillance", "location-sharing"],
            "digital-evidence": ["phone-surveillance", "intimate-image-threats"],
            "forced-unlock": ["known-passcode", "bank-fraud"],
            "lost-phone": ["stolen-phone", "bank-fraud", "forced-unlock"],
            "sim-takeover": ["bank-fraud"],
            "suspicious-link": ["email-access", "account-access"],
            "intimate-image-threats": ["digital-evidence", "bank-fraud"],
            "child-blackmail": ["digital-evidence"],
            "intimate-images-shared": ["digital-evidence"],
            "doxxing": ["doxing", "digital-evidence", "being-followed"],
        ]
        let targets = links[id] ?? []
        let direct = targets.compactMap { target in catalog.first { $0.id == target && $0.id != id } }
        return direct + catalog.filter {
            $0.id != id && $0.digitalSection == group && !targets.contains($0.id)
        }
    }
}

enum SafetySection: String, CaseIterable, Identifiable {
    case now, street, violence, tracking, defence, help, after
    var id: Self { self }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .now: app.text("Immediate danger", table: "GuideBrowser")
        case .street: app.text("Street and transport", table: "GuideBrowser")
        case .violence: app.text("Violence and coercion", table: "GuideBrowser")
        case .tracking: app.text("Stalking and digital safety", table: "GuideBrowser")
        case .defence: app.text("Self-defence and conflict prevention", table: "GuideBrowser")
        case .help: app.text("Children and helping others", table: "GuideBrowser")
        case .after: app.text("After an incident", table: "GuideBrowser")
        }
    }

    var ids: [String] {
        switch self {
        case .now: ["under-attack", "threat-now", "weapon-threat", "armed-attack", "robbery", "intruder-at-home", "silent-help", "blocked-exit", "abduction-attempt", "violence-at-home-now", "after-strangulation", "hostage-rescue", "unlawful-confinement"]
        case .street: ["being-followed", "followed-driving", "unsafe-ride", "public-harassment", "confined-space", "aggressive-person", "safer-meeting", "kidnap-travel"]
        case .violence: ["violence-at-home-now", "sexual-coercion", "abuse-warning-signs", "danger-at-home", "forced-labour", "forced-marriage", "threats-family", "kidnapped", "ransom-demand", "after-leaving", "forced-crime", "forced-travel", "sexual-exploitation", "virtual-kidnapping"]
        case .tracking: ["stalking", "hidden-tracker", "phone-surveillance", "intimate-image-threats", "doxing", "forced-unlock", "stolen-phone"]
        case .defence: ["break-free", "fight-back", "de-escalation", "safety-tools", "self-defence-law"]
        case .help: ["witness-attack", "child-disclosure", "kidnap-prevention", "missing-child", "missing-relative", "help-someone-abused", "hostage-witness", "child-abducted", "family-abduction", "relative-abducted"]
        case .after: ["after-strangulation", "after-assault", "after-sexual-assault", "spiked-drink", "after-trauma", "after-captivity"]
        }
    }
}

/// Shortcuts repeat selected guides. Each guide also has one place in the five sections.
enum WaterSection: CaseIterable, Identifiable {
    case situations, supplyLoss, storage, hygiene, sanitation, recovery
    var id: Self { self }

    var ids: [String] {
        switch self {
        case .situations: ["no-running-water", "water-uses", "tap-water-notice", "toilet-without-water", "sewer-backup", "water-supply"]
        case .supplyLoss: ["no-running-water", "water-uses", "tap-water-notice", "chemical-water", "algae-water", "water-restored"]
        case .storage: ["water-supply", "water-containers", "water-transport", "heater-water", "safer-water", "water-temperature"]
        case .hygiene: ["hygiene-without-water", "handwashing-station", "washing-without-shower", "menstrual-hygiene",
                        "diaper-change", "assisted-hygiene", "emergency-laundry", "shelter-hygiene"]
        case .sanitation: ["toilet-without-water", "sewer-backup", "septic-failure", "field-toilet", "waste-storage"]
        case .recovery: ["sewage-spill", "flooded-well", "flood-mould", "household-diarrhoea", "dishwashing"]
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .situations: app.text("What happened?", table: "GuideBrowser")
        case .supplyLoss: app.text("No safe water", table: "GuideBrowser")
        case .storage: app.text("Water storage and treatment", table: "GuideBrowser")
        case .hygiene: app.text("Personal and family hygiene", table: "GuideBrowser")
        case .sanitation: app.text("Toilets and waste", table: "GuideBrowser")
        case .recovery: app.text("Contamination and recovery", table: "GuideBrowser")
        }
    }

    func guides(in catalog: [Guide]) -> [Guide] {
        ids.compactMap { id in catalog.first { $0.id == id } }
    }
}

/// Filter the visible catalog so a hidden or withdrawn card cannot create a row or heading.
enum FoodGuideSection: CaseIterable {
    case illness, incident, storage, cooking, supply

    var ids: Set<String> {
        switch self {
        case .illness: ["botulism", "wild-food", "food-poisoning"]
        case .incident: ["food-after-flood", "food-after-fire", "unsafe-cans"]
        case .storage: ["fridge-without-power", "food-after-power-cut", "thawed-food", "leftovers", "travel-food"]
        case .cooking: ["cook-without-power", "cooking-temperatures", "food-hygiene", "kitchen-cleaning"]
        case .supply: ["food-supply", "food-plan", "dry-food", "food-dates", "food-allergies"]
        }
    }

    static let allIDs = Set(allCases.flatMap(\.ids))

    func title(_ app: AppLocale) -> String {
        switch self {
        case .illness: app.text("Illness after eating", table: "GuideBrowser")
        case .incident: app.text("Check food after an incident", table: "GuideBrowser")
        case .storage: app.text("Keep food safe", table: "GuideBrowser")
        case .cooking: app.text("Prepare food safely", table: "GuideBrowser")
        case .supply: app.text("Stock up on food", table: "GuideBrowser")
        }
    }
}

/// A guide has one primary topic, but a hiker can also need first aid or a weather warning.
enum OutdoorTopic: String, CaseIterable, Identifiable {
    case urgent, lost, shelter, supplies, fire, weather, mountains, water, wildlife, injury, preparation

    var id: Self { self }

    func label(_ app: AppLocale) -> (title: String, symbol: String) {
        switch self {
        case .urgent: (app.text("Immediate action", table: "GuideBrowser"), "exclamationmark.triangle")
        case .lost: (app.text("Lost and calling for help", table: "GuideBrowser"), "location.circle")
        case .shelter: (app.text("Shelter and overnight stays", table: "GuideBrowser"), "tent")
        case .supplies: (app.text("Water and food on the trail", table: "GuideBrowser"), "drop")
        case .fire: (app.text("Fire and cooking", table: "GuideBrowser"), "flame")
        case .weather: (app.text("Cold, heat and storms", table: "GuideBrowser"), "cloud.bolt")
        case .mountains: (app.text("Mountains and snow", table: "GuideBrowser"), "mountain.2")
        case .water: (app.text("Rivers, lakes and sea", table: "GuideBrowser"), "water.waves")
        case .wildlife: (app.text("Wildlife and bites", table: "GuideBrowser"), "pawprint")
        case .injury: (app.text("Injuries far from help", table: "GuideBrowser"), "cross.case")
        case .preparation: (app.text("Plan a hike", table: "GuideBrowser"), "backpack")
        }
    }

    var ids: Set<String> {
        switch self {
        case .urgent: Self.allIDs
        case .lost: ["lost-outdoors", "lost-child-outdoors", "separated-hiker", "report-coordinates", "wilderness-no-signal",
                     "distress-signals", "await-rescue", "map-compass", "missing-child", "lost-child", "missed-check-in",
                     "phone-unavailable", "no-communication"]
        case .shelter: ["camp-site", "forest-night", "emergency-shelter", "wet-clothes", "camping-carbon-monoxide", "field-toilet"]
        case .supplies: ["find-water", "out-of-water", "safer-water", "algae-water", "camp-hygiene", "poisoning"]
        case .fire: ["wildfire-outdoors", "campfire", "campfire-out", "camping-carbon-monoxide", "carbon-monoxide",
                     "trail-wildfire", "wildfire-smoke", "clothes-on-fire", "burns"]
        case .weather: ["wet-clothes", "exposed-heat", "sunburn", "out-of-water", "hypothermia", "frostbite", "extreme-cold", "hot-weather",
                        "heat-exhaustion", "heatstroke", "lightning", "lightning-strike", "strong-wind", "tornado", "blizzard",
                        "hail", "dust-storm", "black-ice", "ice-storm", "weather-prepare"]
        case .mountains: ["avalanche", "avalanche-caught", "avalanche-self", "rockfall", "landslide", "altitude-sickness",
                          "whiteout", "blizzard", "lightning", "canyon-flood", "debris-flow", "volcanic-eruption", "volcanic-ash"]
        case .water: ["canyon-flood", "flash-flood", "swept-away", "river-crossing", "swept-downstream", "river-rescue", "person-in-water",
                      "self-rescue-water", "fell-through-ice", "ice-self-rescue", "after-drowning", "cold-water", "rip-current",
                      "tsunami", "storm-surge", "dam-failure", "algae-water", "marine-sting"]
        case .wildlife: ["bear-encounter", "wild-animals", "animal-bite", "tick-bite", "snake-bite", "allergic-reaction",
                         "insect-sting", "spider-scorpion", "marine-sting"]
        case .injury: ["stranded-injury", "broken-bone", "head-injury", "severe-bleeding", "burns", "cpr-adult", "cpr-child",
                       "recovery-position", "hypothermia", "lightning-strike", "sprain", "dislocation", "spine-injury",
                       "minor-wound", "puncture-wound", "embedded-object", "tourniquet", "wound-infection", "splinter"]
        case .preparation: ["hiking-kit", "trip-plan", "map-compass", "camp-site", "find-water", "camp-hygiene", "field-toilet",
                            "river-crossing", "avalanche-self", "trail-wildfire", "weather-prepare"]
        }
    }

    static let allIDs = Set(allCases.filter { $0 != .urgent }.flatMap(\.ids))

    func guides(in catalog: [Guide]) -> [Guide] {
        let selected = ids
        return catalog.filter { selected.contains($0.id) && (self != .urgent || $0.urgency == .immediate) }
    }
}

/// The order follows the role of the reader and the stage of danger.
/// The guides about a collection of files share their name with a building.
enum LibraryTopics {
    static let ids: Set = ["offline-library", "shared-offline-library"]
    private static let names = ["librar", "libar", "libra", "библи"]
    private static let files = ["offline", "kiwix", "zim", "hotspot", "wikipedia", "encyclop", "download", "internet", "manual",
                                "офла", "оффла", "википед", "энциклоп", "скача", "интернет", "инструкц", "сервер", "server"]

    /// "When was the library built?" is not about saved files.
    static func isBuilding(_ text: String) -> Bool {
        let words = text.foldedForSearch.split { !$0.isLetter }
        let has = { (stems: [String]) in words.contains { word in stems.contains { word.hasPrefix($0) } } }
        return has(names) && !has(files)
    }
}

enum CoercionTopics {
    static let groups = [
        ["abduction-attempt", "kidnapped", "hostage-rescue", "silent-help", "unlawful-confinement", "forced-travel"],
        ["hostage-witness", "child-abducted", "missing-child", "family-abduction", "relative-abducted", "ransom-demand", "virtual-kidnapping"],
        ["forced-marriage", "forced-labour", "sexual-exploitation", "forced-crime"],
        ["after-captivity"],
        ["kidnap-prevention", "kidnap-travel"],
    ]

    static let ids = Set(groups.joined())
}

extension GuideTopics {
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

/// Keep the first actions for swimmers separate from those for witnesses.
enum WaterSafetySection: CaseIterable, Identifiable {
    case selfRescue, witness, after, vehicles, prevention
    var id: Self { self }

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
