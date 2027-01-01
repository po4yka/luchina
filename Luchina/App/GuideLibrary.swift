import CryptoKit
import Foundation
import Synchronization
import UIKit

/// One bundled guide file. `docs/GUIDES.md` describes each field.
struct GuideDocument: Decodable {
    /// The list shows guides in this order.
    enum Urgency: String, Decodable, CaseIterable {
        case immediate, soon, plan
    }

    struct Source: Decodable {
        let title: String
        let publisher: String
        let url: URL
        let region: String
        let published: String
        let checked: String
        let license: String
    }

    /// A time, rate or quantity. The text contains `{name}` and never the number itself.
    struct Value: Decodable {
        let amount: Double
        let unit: String
        let source: String
    }

    /// A link to a numbered step is valid only in the specified edition.
    struct Link: Decodable {
        let guide: String
        let step: Int
        let content: String
        let label: GuideText
    }

    struct Step: Decodable {
        let entries: [Link]?
        let next: Int?
        struct Support: Decodable {
            let source: String
            let passage: String
        }

        struct Illustration: Decodable {
            let name: String
            let label: GuideText
        }

        struct Choice: Decodable {
            let label: GuideText
            let step: Int?
            let guide: String?
        }

        let continuations: [Link]?
        let choices: [Choice]?
        let end: Bool?

        struct Shortcut: Decodable {
            let step: Int
            let label: GuideText
        }

        struct Regional: Decodable {
            let text: GuideText
            let support: [Support]
        }

        let shortcuts: [Shortcut]?
        let regional: [String: Regional]?
        let text: GuideText
        let speech: GuideText?
        let support: [Support]?
        let illustration: Illustration?
        struct StepLink: Decodable {
            let guide: String
            let version: Int
            let step: Int
            let label: GuideText
        }

        /// A step uses either named entry points or versioned, labelled destinations.
        struct Links: Decodable {
            let names: [String]
            let destinations: [StepLink]

            init(from decoder: Decoder) throws {
                let values = try decoder.singleValueContainer()
                if let names = try? values.decode([String].self) {
                    self.names = names
                    destinations = []
                } else {
                    names = []
                    destinations = try values.decode([StepLink].self)
                }
            }
        }

        let links: Links?
        let timerAction: GuideText?
        let timer: String?
        let timerEnd: GuideText?
        let rhythm: String?
        /// A named entry point remains valid when a new version moves the step.
        let anchor: String?
        /// A choice starts an alternative path. It ends before the next choice.
        let choice: GuideText?
        let category: GuideText?
    }

    let format: Int
    let id: String
    let version: Int
    let urgency: Urgency
    let medical: Bool
    /// The reader can be in danger if another person sees this guide open.
    let discreet: Bool?
    let digitalSection: DigitalSection?
    /// Discreet warnings use the interface language. Format 2 warnings use the guide language.
    let callWarning: GuideText?
    let symbol: String
    let license: String
    let updated: String
    let sources: [String: Source]
    let values: [String: Value]
    let title: GuideText
    let scope: GuideText?
    let terms: GuideText
    let steps: [Step]
    fileprivate(set) var bundledContent: String?

    private(set) var navigationContent: String?

    /// Only a bundled guide has translations. A package can bring another edition of the text.
    static func load(_ data: Data, id: String, bundled: Bool = false) throws -> Self {
        let decoder = JSONDecoder()
        if bundled { decoder.userInfo[GuideText.guide] = id }
        var guide = try decoder.decode(Self.self, from: data)
        // Only the library may associate a file with an example in this build.
        guide.bundledContent = nil
        guide.navigationContent = GuideReview.content(data)
        guard guide.id == id, guide.valid else { throw CocoaError(.fileReadCorruptFile) }
        return guide
    }

    private var valid: Bool {
        guard (1...2).contains(format), version > 0, digitalSection == nil || (discreet == true && digitalSection != .communication), !steps.isEmpty, !license.isEmpty,
              sources.values.allSatisfy({ $0.url.scheme == "https" && $0.url.host != nil && !$0.checked.isEmpty }),
              values.values.allSatisfy({ sources[$0.source] != nil && $0.amount > 0 }),
              !medical || !sources.isEmpty,
              readable(title), readable(terms), scope.map(readable) ?? !medical else { return false }
        if let callWarning, format == 1 {
            guard discreet == true, medical, AppLanguage.allCases.allSatisfy({ language in
                callWarning[language.rawValue]?.trimmed.isEmpty == false
            }) else { return false }
        }
        let anchors = steps.compactMap(\.anchor)
        let choices = steps.indices.filter { steps[$0].choice != nil }
        guard Set(anchors).count == anchors.count,
              choices.isEmpty || (format == 1 && choices.first == 1 && choices.count > 1) else { return false }
        if let callWarning, format == 2, discreet == true || !medical || !readable(callWarning) { return false }
        var reachable: Set = [0]
        for (index, step) in steps.enumerated() {
            guard reachable.contains(index), valid(step, at: index) else { return false }
            if format == 1, step.continuations != nil || step.choices != nil || step.end != nil { return false }
            var destinations = Set<String>()
            for target in step.continuations ?? [] {
                guard readable(target.label), !target.guide.isEmpty, target.guide != id, target.step > 0,
                      target.content.wholeMatch(of: /[0-9a-f]{16}/) != nil,
                      destinations.insert("\(target.guide)/\(target.step)").inserted else { return false }
            }
            if let end = step.end, !end || step.choices != nil { return false }
            var links = step.links?.names ?? []
            if let choices = step.choices {
                guard choices.count >= 2, choices.contains(where: { $0.step != nil }) else { return false }
                for choice in choices {
                    guard readable(choice.label), (choice.guide == nil) != (choice.step == nil) else { return false }
                    if let target = choice.step {
                        guard target > index + 1, target <= steps.count else { return false }
                        reachable.insert(target - 1)
                    }
                    if let key = choice.guide {
                        guard key != id, key.wholeMatch(of: /[a-z]+(-[a-z]+)*/) != nil else { return false }
                        links.append(key)
                    }
                }
                for language in AppLanguage.sourceLanguages {
                    let labels = choices.compactMap { $0.label[language.rawValue]?.trimmed }
                    guard Set(labels).count == choices.count else { return false }
                }
            } else if step.end != true {
                reachable.insert(index + 1)
            }
            guard Set(links).count == links.count,
                  links.isEmpty || format == 1 || discreet != true else { return false }
        }
        return true
    }

    private func valid(_ step: Step, at index: Int) -> Bool {
        if let next = step.next {
            guard format == 1, next > index + 1, next <= steps.count,
                  steps[(index + 1)..<next].allSatisfy({ $0.choice == nil }) else { return false }
        }
        if let entries = step.entries {
            let linked = Set((step.links?.names ?? []).map { String($0.prefix { $0 != "#" }) } + (step.links?.destinations ?? []).map(\.guide))
            guard format == 1, !entries.isEmpty, Set(entries.map(\.guide)).count == entries.count,
                  entries.allSatisfy({ entry in
                      entry.guide != id && !linked.contains(entry.guide) && entry.step > 1 &&
                      entry.guide.wholeMatch(of: /[a-z]+(-[a-z]+)*/) != nil &&
                      entry.content.wholeMatch(of: /[0-9a-f]{16}/) != nil && readable(entry.label) &&
                      !entry.label.values.contains { $0.contains("{") }
                  }) else { return false }
        }
        if let shortcuts = step.shortcuts {
            let last = steps.indices.first { $0 > index && steps[$0].choice != nil } ?? steps.count
            guard format == 1, !shortcuts.isEmpty, Set(shortcuts.map(\.step)).count == shortcuts.count,
                  shortcuts.allSatisfy({ $0.step > index + 1 && $0.step <= last && readable($0.label) })
            else { return false }
        }
        if let regional = step.regional {
            guard !regional.isEmpty else { return false }
            for (code, variant) in regional {
                guard code.wholeMatch(of: /[A-Z]{2}/) != nil, readable(variant.text), !variant.support.isEmpty,
                      variant.support.allSatisfy({ sources[$0.source] != nil && !$0.passage.isEmpty }) else { return false }
            }
        }
        let support = step.support ?? []
        guard readable(step.text), !medical || !support.isEmpty,
              support.allSatisfy({ sources[$0.source] != nil && !$0.passage.isEmpty }) else { return false }
        if let choice = step.choice, !readable(choice) { return false }
        if let anchor = step.anchor, anchor.wholeMatch(of: /[a-z]+(-[a-z]+)*/) == nil { return false }
        if let links = step.links?.names, step.links?.destinations.isEmpty == true {
            guard !links.isEmpty,
                  links.allSatisfy({ $0 != id && !$0.hasPrefix(id + "#") && $0.wholeMatch(of: /[a-z]+(-[a-z]+)*(#[a-z]+(-[a-z]+)*)?/) != nil }) else { return false }
        }
        if let message = step.timerEnd, step.timer == nil || !readable(message) { return false }
        if let category = step.category, !readable(category) { return false }
        if let speech = step.speech, !readable(speech) { return false }
        if let image = step.illustration, !readable(image.label) { return false }
        if let action = step.timerAction, step.timer == nil || !readable(action) { return false }
        for link in step.links?.destinations ?? [] {
            guard !link.guide.isEmpty, link.step > 0, link.version > 0, readable(link.label) else { return false }
        }
        if let timer = step.timer, seconds(timer) == nil { return false }
        if let rhythm = step.rhythm, values[rhythm]?.unit != "per-minute" { return false }
        return true
    }

    /// Both languages of a guide file need text. A number outside the value table makes the guide invalid.
    private func readable(_ text: GuideText) -> Bool {
        AppLanguage.sourceLanguages.allSatisfy { language in
            guard let value = text[language.rawValue], !value.isEmpty else { return false }
            guard value.utf8.contains(UInt8(ascii: "{")) else { return value.allSatisfy { !$0.isNumber && $0 != "}" } }
            return value.replacing(/\{([a-z-]+)\}/) { values[String($0.output.1)] == nil ? "{" : "" }
                .allSatisfy { !$0.isNumber && $0 != "{" && $0 != "}" }
        }
    }

    /// A guide without a translation is completely in English.
    func language(_ requested: AppLanguage) -> AppLanguage {
        title[requested.rawValue] == nil ? .english : requested
    }

    func render(_ text: GuideText, _ language: AppLanguage) -> String {
        let source = text[language.rawValue] ?? ""
        // Most texts have no value, and each use of the pattern takes much longer than this check.
        guard source.utf8.contains(UInt8(ascii: "{")) else { return source }
        let style = FloatingPointFormatStyle<Double>.number.grouping(.never).locale(Locale(identifier: language.rawValue))
        return source.replacing(/\{([a-z-]+)\}/) {
            guard let value = values[String($0.output.1)] else { return "" }
            // A system version uses a dot even when decimal quantities use a comma.
            return value.amount.formatted(value.unit == "version" ? style.locale(Locale(identifier: "en_US_POSIX")) : style)
        }
    }

    func seconds(_ name: String) -> TimeInterval? {
        guard let value = values[name] else { return nil }
        return switch value.unit {
        case "second": value.amount
        case "minute": value.amount * 60
        case "hour": value.amount * 3600
        default: nil
        }
    }
}

/// The review record of one guide. It is a separate file, so the content code can cover the whole guide file.
enum GuideReview {
    /// The content code covers the text around the steps in these languages. Each other language has its own review record in `docs/guide-translations/reviews`. The same list is in `verify-guides.py`.
    static let languages = ["de", "en", "es", "fr", "it", "ka", "pl", "ru", "uk"]

    /// Identifies the guide file and the interface text around the steps in these languages. Only a discreet guide shows the text of the second catalog.
    static func content(_ guide: Data, interface: Data = interface, discreet: Data = discreetInterface) -> String {
        struct Mark: Decodable {
            struct Step: Decodable { let timerAction: [String: String]? }
            let discreet: Bool?
            let digitalSection: String?
            let steps: [Step]?
        }
        let mark = try? JSONDecoder().decode(Mark.self, from: guide)
        var data = guide + interface
        if mark?.discreet == true { data += discreet }
        if mark?.digitalSection != nil { data += digitalInterface }
        if mark?.steps?.contains(where: { $0.timerAction != nil }) == true { data += timerInterface }
        return SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// Reads the compiled catalog, so a changed warning or button also needs a new review.
    static let interface = catalog("Guides")
    static let discreetInterface = catalog("DiscreetGuides")
    static let digitalInterface = catalog("DigitalSafety")

    static let timerInterface = catalog("GuideBrowser", key: "Elapsed time")

    private static func catalog(_ table: String, key: String? = nil) -> Data {
        let lines = languages.flatMap { language in
            let strings = Bundle.main.url(forResource: table, withExtension: "strings", subdirectory: nil, localization: language)
                .flatMap { try? NSDictionary(contentsOf: $0, error: ()) as? [String: String] } ?? [:]
            let included = strings.filter { key == nil || $0.key == key }
            return [language] + included.sorted { $0.key < $1.key }.flatMap { [$0.key, $0.value] }
        }
        return Data(lines.joined(separator: "\n").utf8)
    }
}

/// Guides that the user can open. Lists, search and speech receive bundled guides only from here.
struct GuideLibrary {
    /// These two guides explain the app. They have no review record and give no safety advice.
    static let appGuides: Set = ["meeting-point", "share-status"]

    /// The order of the urgent guides: how fast the condition kills, then how much a helper can do before the ambulance arrives.
    static let urgentOrder = [
        "cpr-adult", "cpr-child", "choking", "choking-infant", "severe-bleeding", "unresponsive", "difficulty-breathing", "opioid-overdose",
        "tourniquet", "amputation",
        "open-chest", "abdominal-injury", "internal-bleeding", "embedded-object", "spine-injury", "crush-injury",
        "person-in-water", "self-rescue-water", "after-drowning", "submerged-person", "swept-away", "under-attack", "allergic-reaction",
        "armed-attack", "violence-at-home-now", "cannot-call-safely", "unsafe-at-home-child", "child-discloses-abuse",
        "earthquake", "home-fire", "electrical-fire", "storage-fire", "trapped-by-fire", "clothes-on-fire",
        "sinking-car", "car-in-flood", "rail-crossing", "person-on-tracks", "vehicle-fire", "smoke-inhalation", "stairwell-smoke",
        "public-building-fire", "wildfire-trapped", "nuclear-blast",
        "fell-through-ice", "ice-self-rescue", "cold-water", "rip-current", "swept-downstream", "river-rescue",
        "man-overboard", "capsized-boat", "water-seizure", "diving-injury", "drowning-symptoms", "spot-drowning",
        "cracking-ice", "drifting-ice", "cut-off-by-tide", "swept-off-rocks", "storm-on-water", "pet-in-water", "marine-injury",
        "avalanche-caught", "avalanche", "asthma-attack", "medical-devices-without-power", "recovery-position", "power-line-down", "electricity-water",
        "electric-shock", "heart-attack", "after-strangulation",
        "flood-warning", "snow-squall", "flash-flood", "canyon-flood", "dam-failure", "storm-surge", "tsunami",
        "debris-flow", "rockfall", "landslide",
        "lightning-strike", "tornado", "strong-wind", "dust-storm", "blizzard", "lightning", "road-crash", "crash-occupant",
        "hot-car", "building-explosion", "chemical-decontamination", "hazardous-spill",
        "electric-vehicle-crash", "road-breakdown", "road-tunnel", "train-emergency", "metro-emergency", "bus-emergency",
        "aircraft-emergency", "ferry-emergency", "industrial-incident", "suspicious-item", "radioactive-dust", "rubble-witness", "cable-car",
        "chemical-exposure", "chemical-indoors", "chemical-release", "cannot-evacuate", "leave-now", "evacuate-or-shelter",
        "carbon-monoxide", "gas-smell", "gas-cylinder", "gas-cylinder-fire", "gas-leak-outside", "gas-alarm",
        "chimney-fire", "stove-smoke", "camping-carbon-monoxide", "cooking-fire", "oven-fire", "battery-fire", "battery-warning", "unexploded-device", "intruder-at-home",
        "being-followed", "radiation-emergency", "after-earthquake", "flood-at-home",
        "wildfire-outdoors", "volcanic-eruption", "wildfire-near-home", "trapped-under-rubble",
        "child-danger", "newborn-ill", "heatstroke", "hypothermia", "altitude-sickness", "stranded-injury", "whiteout", "bear-encounter",
        "stroke", "seizure", "febrile-seizure",
        "swallowed-battery-magnet", "fall-alone", "poisoning", "snake-bite",
        "insect-sting", "spider-scorpion", "marine-sting", "low-blood-sugar", "head-injury", "sudden-confusion", "dislocation",
        "sepsis", "meningitis", "maternal-emergency", "ketoacidosis", "chemical-burn", "abdominal-pain",
        "frozen-or-unresponsive", "suicidal-thoughts", "suicide-concern", "self-harm-risk", "suicide-risk",
        "botulism", "wild-food",
        // Here a call to the police or calm conduct helps, not first aid. The cards for injuries and hazards stay before them.
        "abduction-attempt", "hostage-rescue", "silent-help", "hostage-witness", "kidnapped", "unlawful-confinement",
        "missing-child", "lost-child", "lost-child-outdoors", "separated-hiker", "missing-vulnerable-adult", "dementia-missing", "child-abducted", "family-abduction", "relative-abducted",
        "ransom-demand", "virtual-kidnapping",
        "forced-travel", "forced-marriage", "sexual-exploitation", "forced-crime", "after-captivity",
        "weapon-threat", "child-disclosure", "break-free", "blocked-exit", "robbery", "fight-back",
        "threat-now", "witness-attack", "sexual-coercion", "threats-family", "unsafe-ride", "followed-driving",
        "confined-space", "forced-unlock", "aggressive-person", "public-harassment",
        // These emergencies need a veterinarian.
        "pet-breathing", "pet-injury", "pet-heat", "pet-poisoning",
    ]

    var guides: [GuideDocument] { didSet { revision = nil } }
    let withdrawals: GuideWithdrawals
    /// Identifies one state of the shared library, so that its prepared guides can stay in memory. A changed copy and a separate library have no revision.
    private(set) var revision: Int?

    private static let current = Mutex<(library: GuideLibrary?, revision: Int)>((nil, 0))

    /// The bundled guides with the installed guide updates and withdrawals.
    static var bundled: GuideLibrary {
        current.withLock { state in
            if let library = state.library { return library }
            var loaded = GuideLibrary(documents: bundledDocuments, withdrawals: bundledWithdrawals, packages: .main)
            loaded.revision = state.revision
            state.library = loaded
            return loaded
        }
    }

    /// Nothing while the library is not ready. It does not wait.
    static var loaded: GuideLibrary? { current.withLockIfAvailable { $0.library } ?? nil }

    /// Call this after a change of the installed guide updates.
    static func reload() { current.withLock { $0 = (nil, $0.revision + 1) } }

    static var bundledFiles: [String: Data] { read("Guides") }

    /// All guides of the app, also the withdrawn ones. The library and the search use them, so the app reads the files one time.
    static let bundledDocuments: [String: GuideDocument] = {
        #if DEBUG && targetEnvironment(simulator)
        documents(filesForTests)
        #else
        documents(bundledFiles)
        #endif
    }()

    private static func documents(_ files: [String: Data]) -> [String: GuideDocument] {
        files.reduce(into: [:]) { $0[$1.key] = try? GuideDocument.load($1.value, id: $1.key, bundled: true) }
    }

    #if DEBUG && targetEnvironment(simulator)
    /// The tests need a discreet guide that does not ship. `-discreetGuide burns` marks one bundled guide.
    private static var filesForTests: [String: Data] {
        var files = bundledFiles
        if let id = UserDefaults.standard.string(forKey: "discreetGuide"), let data = files[id],
           var guide = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            guide["discreet"] = true
            files[id] = try? JSONSerialization.data(withJSONObject: guide)
        }
        return files
    }
    #endif

    static func names(_ folder: String) -> Set<String> {
        Set((Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? []).map { $0.deletingPathExtension().lastPathComponent })
    }

    static func read(_ folder: String) -> [String: Data] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? []
        return urls.reduce(into: [:]) { $0[$1.deletingPathExtension().lastPathComponent] = try? Data(contentsOf: $1) }
    }

    static var bundledWithdrawals: Data {
        Bundle.main.url(forResource: "GuideWithdrawals", withExtension: "json").flatMap { try? Data(contentsOf: $0) } ?? Data()
    }

    /// An invalid guide is left out. Without a valid withdrawal list, no guide from a file is shown.
    init(files: [String: Data], withdrawals: Data, packages: PackageFolder? = nil) {
        self.init(documents: Self.documents(files), withdrawals: withdrawals, packages: packages)
    }

    init(documents: [String: GuideDocument], withdrawals: Data, packages: PackageFolder? = nil) {
        let list: GuideWithdrawals
        do {
            let bundled = try GuideWithdrawals.read(withdrawals)
            list = try packages?.savedWithdrawals().map(bundled.adding) ?? bundled
        } catch {
            guides = []
            self.withdrawals = GuideWithdrawals(format: 1, withdrawn: [])
            return
        }

        var found = documents.filter { !list.contains($0.key, $0.value.version) }.mapValues { document in
            var guide = document
            guide.bundledContent = document.navigationContent
            return guide
        }
        for (id, data) in packages.map(Self.updates) ?? [] {
            guard let guide = try? GuideDocument.load(data, id: id), !list.contains(id, guide.version), guide.version > found[id]?.version ?? 0,
                  guide.steps.allSatisfy({ $0.illustration.map { UIImage(named: $0.name) != nil } ?? true }) else { continue }
            found[id] = guide
        }
        guides = Array(found.values)
        self.withdrawals = list
    }

    /// A package can move an instruction. Never enter a different revision by position.
    func destination(_ id: String, step: Int = 0, content: String? = nil) -> GuideDocument? {
        guides.first { guide in
            guide.id == id && guide.discreet != true && guide.steps.indices.contains(step)
                && (content.map { $0 == guide.navigationContent } ?? (step == 0))
        }
    }

    private static func updates(_ folder: PackageFolder) -> [(id: String, data: Data)] {
        folder.installed().packages.values.filter { $0.manifest.type == .guides }.flatMap { package in
            let files = Dictionary(uniqueKeysWithValues: package.manifest.files.map { ($0.path, $0) })
            return files.keys.compactMap { path -> (id: String, data: Data)? in
                guard let id = path.wholeMatch(of: /Guides\/([a-z0-9\-]+)\.json/).map({ String($0.output.1) }),
                      let guide = files[path].flatMap({ folder.data(package, $0) }) else { return nil }
                return (id, guide)
            }
        }
    }
}
