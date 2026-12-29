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

    struct Step: Decodable {
        struct Support: Decodable {
            let source: String
            let passage: String
        }

        struct Illustration: Decodable {
            let name: String
            let label: [String: String]
        }

        struct Choice: Decodable {
            let label: [String: String]
            let step: Int?
            let guide: String?
        }

        let choices: [Choice]?
        let end: Bool?

        struct Shortcut: Decodable {
            let step: Int
            let label: [String: String]
        }

        struct Regional: Decodable {
            let text: [String: String]
            let support: [Support]
        }

        let shortcuts: [Shortcut]?
        let regional: [String: Regional]?
        let text: [String: String]
        let speech: [String: String]?
        let support: [Support]?
        let illustration: Illustration?
        struct Link: Decodable {
            let guide: String
            let version: Int
            let step: Int
            let label: [String: String]
        }

        /// A step uses either named entry points or versioned, labelled destinations.
        struct Links: Decodable {
            let names: [String]
            let destinations: [Link]

            init(from decoder: Decoder) throws {
                let values = try decoder.singleValueContainer()
                if let names = try? values.decode([String].self) {
                    self.names = names
                    destinations = []
                } else {
                    names = []
                    destinations = try values.decode([Link].self)
                }
            }
        }

        let links: Links?
        let timerAction: [String: String]?
        let timer: String?
        let timerEnd: [String: String]?
        let rhythm: String?
        /// A named entry point remains valid when a new version moves the step.
        let anchor: String?
        /// A choice starts an alternative path. It ends before the next choice.
        let choice: [String: String]?
    }

    let format: Int
    let id: String
    let version: Int
    let urgency: Urgency
    let medical: Bool
    /// The reader can be in danger if another person sees this guide open.
    let discreet: Bool?
    /// Discreet warnings use the interface language. Format 2 warnings use the guide language.
    let callWarning: [String: String]?
    let symbol: String
    let license: String
    let updated: String
    let sources: [String: Source]
    let values: [String: Value]
    let title: [String: String]
    let scope: [String: String]?
    let terms: [String: String]
    let steps: [Step]
    fileprivate(set) var bundledContent: String?

    static func load(_ data: Data, id: String) throws -> Self {
        var guide = try JSONDecoder().decode(Self.self, from: data)
        // Only the library may associate a file with an example in this build.
        guide.bundledContent = nil
        guard guide.id == id, guide.valid else { throw CocoaError(.fileReadCorruptFile) }
        return guide
    }

    private var valid: Bool {
        guard (1...2).contains(format), version > 0, !steps.isEmpty, !license.isEmpty,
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
            if format == 1, step.choices != nil || step.end != nil { return false }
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
                for language in AppLanguage.guideLanguages {
                    let labels = choices.compactMap { $0.label[language.rawValue]?.trimmed }
                    guard Set(labels).count == choices.count else { return false }
                }
            } else if step.end != true {
                reachable.insert(index + 1)
            }
            guard Set(links).count == links.count,
                  links.isEmpty || discreet != true else { return false }
        }
        return true
    }

    private func valid(_ step: Step, at index: Int) -> Bool {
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

    /// Every guide language needs text. A number outside the value table makes the guide invalid.
    private func readable(_ text: [String: String]) -> Bool {
        AppLanguage.guideLanguages.allSatisfy { language in
            guard let value = text[language.rawValue], !value.isEmpty else { return false }
            return value.replacing(/\{([a-z-]+)\}/) { values[String($0.output.1)] == nil ? "{" : "" }
                .allSatisfy { !$0.isNumber && $0 != "{" && $0 != "}" }
        }
    }

    func render(_ text: [String: String], _ language: AppLanguage) -> String {
        let style = FloatingPointFormatStyle<Double>.number.grouping(.never).locale(Locale(identifier: language.rawValue))
        return (text[language.rawValue] ?? "").replacing(/\{([a-z-]+)\}/) {
            values[String($0.output.1)]?.amount.formatted(style) ?? ""
        }
    }

    func seconds(_ name: String) -> TimeInterval? {
        guard let value = values[name] else { return nil }
        return switch value.unit {
        case "second": value.amount
        case "minute": value.amount * 60
        default: nil
        }
    }
}

/// The review record of one guide. It is a separate file, so the content code can cover the whole guide file.
struct GuideReview: Decodable {
    /// A fixed list. One vendor with two spellings must not count as two vendors.
    enum Vendor: String, Decodable {
        case anthropic = "Anthropic", google = "Google", meta = "Meta", mistral = "Mistral AI", openAI = "OpenAI", xAI
    }

    struct Check: Decodable {
        struct Finding: Decodable {
            let text: String
            let resolution: String?
        }

        let vendor: Vendor
        let content: String
        let findings: [Finding]
    }

    struct Decision: Decodable {
        let result: String
        let by: String
        let content: String
    }

    /// The content that the record describes. A test compares this code with the code that the app calculates.
    let content: String
    let checks: [Check]
    let decision: Decision?

    /// Checks and the owner's decision count only for the exact content. An open finding blocks the guide, also from an earlier check.
    func approves(_ content: String) -> Bool {
        guard let decision, decision.result == "approved", decision.by == "owner", decision.content == content else { return false }
        return Set(checks.filter { $0.content == content }.map(\.vendor)).count >= 2
            && checks.flatMap(\.findings).allSatisfy { $0.resolution?.contains { !$0.isWhitespace } == true }
    }

    /// Identifies the guide file and the interface text around the steps in all languages. Only a discreet guide shows the text of the second catalog.
    static func content(_ guide: Data, interface: Data = interface, discreet: Data = discreetInterface) -> String {
        struct Mark: Decodable {
            struct Step: Decodable { let timerAction: [String: String]? }
            let discreet: Bool?
            let steps: [Step]?
        }
        let mark = try? JSONDecoder().decode(Mark.self, from: guide)
        var data = guide + interface
        if mark?.discreet == true { data += discreet }
        if mark?.steps?.contains(where: { $0.timerAction != nil }) == true { data += timerInterface }
        return SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// Reads the compiled catalog, so a changed warning or button also needs a new review.
    static let interface = catalog("Guides")
    static let discreetInterface = catalog("DiscreetGuides")

    static let timerInterface = catalog("GuideBrowser", key: "Elapsed time")

    private static func catalog(_ table: String, key: String? = nil) -> Data {
        let lines = AppLanguage.allCases.map(\.rawValue).sorted().flatMap { language in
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
        "cpr-adult", "cpr-child", "choking", "choking-infant", "severe-bleeding", "unresponsive", "difficulty-breathing",
        "opioid-overdose", "open-chest", "amputation", "person-in-water", "swept-away", "under-attack", "allergic-reaction",
        "armed-attack", "violence-at-home-now", "earthquake", "home-fire", "trapped-by-fire", "clothes-on-fire",
        "sinking-car", "car-in-flood", "rail-crossing", "person-on-tracks", "vehicle-fire", "nuclear-blast",
        "fell-through-ice", "cold-water", "rip-current",
        "avalanche-caught", "avalanche", "asthma-attack", "recovery-position", "power-line-down",
        "electric-shock", "heart-attack", "after-strangulation",
        "flood-warning", "snow-squall", "flash-flood", "dam-failure", "storm-surge", "tsunami",
        "debris-flow", "rockfall", "landslide",
        "lightning-strike", "tornado", "strong-wind", "dust-storm", "blizzard", "lightning", "road-crash", "crash-occupant",
        "hot-car", "building-explosion", "chemical-decontamination", "hazardous-spill",
        "electric-vehicle-crash", "road-breakdown", "road-tunnel", "train-emergency", "metro-emergency", "bus-emergency",
        "aircraft-emergency", "ferry-emergency", "industrial-incident", "suspicious-item", "radioactive-dust", "rubble-witness", "cable-car",
        "chemical-exposure", "chemical-indoors", "chemical-release", "cannot-evacuate", "leave-now", "evacuate-or-shelter",
        "carbon-monoxide", "gas-smell", "gas-cylinder", "cooking-fire", "battery-fire", "unexploded-device", "intruder-at-home",
        "being-followed", "radiation-emergency", "after-earthquake", "flood-at-home",
        "wildfire-outdoors", "volcanic-eruption", "wildfire-near-home", "trapped-under-rubble",
        "heatstroke", "hypothermia", "stroke", "seizure", "poisoning", "snake-bite", "low-blood-sugar", "head-injury", "sudden-confusion",
        "internal-bleeding", "embedded-object", "spine-injury", "crush-injury", "febrile-seizure", "swallowed-battery-magnet",
        "sepsis", "meningitis", "maternal-emergency", "ketoacidosis", "chemical-burn", "smoke-inhalation", "abdominal-pain", "suicide-risk",
        // Here a call to the police or calm conduct helps, not first aid. The cards for injuries and hazards stay before them.
        "missing-child", "lost-child", "missing-vulnerable-adult", "kidnapped", "ransom-demand",
    ]

    let guides: [GuideDocument]
    let withdrawals: GuideWithdrawals
    private(set) var suspended = Set<String>()

    private static let current = Mutex<GuideLibrary?>(nil)

    /// The bundled guides with the installed guide updates and withdrawals.
    static var bundled: GuideLibrary {
        current.withLock { library in
            if let library { return library }
            #if DEBUG
            let showHidden = ProcessInfo.processInfo.arguments.contains("-showHiddenGuides")
            #else
            let showHidden = false
            #endif
            #if DEBUG && targetEnvironment(simulator)
            let files = filesForTests
            #else
            let files = bundledFiles
            #endif
            let loaded = GuideLibrary(files: files, reviews: bundledReviews, withdrawals: bundledWithdrawals,
                                      packages: .main, showHidden: showHidden)
            library = loaded
            return loaded
        }
    }

    /// Call this after a change of the installed guide updates.
    static func reload() { current.withLock { $0 = nil } }

    static var bundledFiles: [String: Data] { read("Guides") }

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

    static var bundledReviews: [String: Data] { read("Guides/Reviews") }

    private static func read(_ folder: String) -> [String: Data] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? []
        return urls.reduce(into: [:]) { $0[$1.deletingPathExtension().lastPathComponent] = try? Data(contentsOf: $1) }
    }

    static var bundledWithdrawals: Data {
        Bundle.main.url(forResource: "GuideWithdrawals", withExtension: "json").flatMap { try? Data(contentsOf: $0) } ?? Data()
    }

    /// An invalid guide is left out. Without a valid withdrawal list, no guide from a file is shown.
    init(files: [String: Data], reviews: [String: Data] = [:], withdrawals: Data, packages: PackageFolder? = nil, showHidden: Bool = false) {
        let list: GuideWithdrawals
        let bundled: GuideWithdrawals
        do {
            bundled = try GuideWithdrawals.read(withdrawals)
            list = try packages?.savedWithdrawals().map(bundled.adding) ?? bundled
        } catch {
            guides = []
            self.withdrawals = GuideWithdrawals(format: 1, withdrawn: [])
            return
        }

        func visible(_ id: String, _ data: Data, _ review: Data?, bundled: Bool) -> GuideDocument? {
            guard var guide = try? GuideDocument.load(data, id: id), !list.contains(id, guide.version) else { return nil }
            if bundled && Self.appGuides.contains(id) { guide.bundledContent = GuideReview.content(data) }
            #if DEBUG
            // Only the hidden-guide review session can match a safety study to its bundled source.
            if bundled && showHidden && guide.medical { guide.bundledContent = GuideReview.content(data) }
            #endif
            let review = review.flatMap { try? JSONDecoder().decode(GuideReview.self, from: $0) }
            let approved = review?.approves(GuideReview.content(data)) == true
            // A package can change the text of an app guide, so it always needs a record.
            return approved || (bundled && !guide.medical && Self.appGuides.contains(id)) || showHidden ? guide : nil
        }

        var found = files.reduce(into: [String: GuideDocument]()) { $0[$1.key] = visible($1.key, $1.value, reviews[$1.key], bundled: true) }
        for (id, file) in packages.map(Self.updates) ?? [] {
            guard let guide = visible(id, file.guide, file.review, bundled: false), guide.version > found[id]?.version ?? 0,
                  guide.steps.allSatisfy({ $0.illustration.map { UIImage(named: $0.name) != nil } ?? true }) else { continue }
            found[id] = guide
        }
        // A quoted instruction is mandatory. An optional shortcut can simply disappear.
        // Keep the original decisions and restore dependent guides when the replacement is approved.
        var unavailable = Set(bundled.withdrawn.compactMap { entry -> String? in
            guard found[entry.id] == nil, let data = files[entry.id],
                  let replacement = try? GuideDocument.load(data, id: entry.id),
                  entry.versions.contains(where: { $0 < replacement.version }) else { return nil }
            return entry.id
        })
        while !unavailable.isEmpty {
            let titles = unavailable.compactMap { id in
                files[id].flatMap { try? GuideDocument.load($0, id: id) }?.title
            }
            let blocked = found.values.filter { document in
                let texts = [document.scope ?? [:]] + document.steps.map(\.text)
                return texts.contains { text in
                    titles.contains { title in
                        title.contains { language, name in
                            let quoted = language == "ru" ? "«\(name)»" : "“\(name)”"
                            return text[language]?.contains(quoted) == true
                        }
                    }
                }
            }
            unavailable = Set(blocked.map(\.id))
            for id in unavailable { found.removeValue(forKey: id) }
            suspended.formUnion(unavailable)
        }
        guides = Array(found.values)
        self.withdrawals = list
    }

    private static func updates(_ folder: PackageFolder) -> [(id: String, file: (guide: Data, review: Data?))] {
        folder.installed().packages.values.filter { $0.manifest.type == .guides }.flatMap { package in
            let files = Dictionary(uniqueKeysWithValues: package.manifest.files.map { ($0.path, $0) })
            return files.keys.compactMap { path -> (id: String, file: (guide: Data, review: Data?))? in
                guard let id = path.wholeMatch(of: /Guides\/([a-z0-9\-]+)\.json/).map({ String($0.output.1) }),
                      let guide = files[path].flatMap({ folder.data(package, $0) }) else { return nil }
                return (id, (guide, files["Reviews/\(id).json"].flatMap { folder.data(package, $0) }))
            }
        }
    }
}
