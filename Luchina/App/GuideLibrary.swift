import Foundation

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

        let text: [String: String]
        let speech: [String: String]?
        let support: [Support]?
        let illustration: Illustration?
        let timer: String?
        let rhythm: String?
    }

    struct Review: Decodable {
        struct Check: Decodable {
            struct Finding: Decodable {
                let text: String
                let resolution: String?
            }

            let vendor: String
            let model: String
            let version: Int
            let findings: [Finding]
        }

        struct Decision: Decodable {
            let result: String
            let version: Int
            let date: String
        }

        let checks: [Check]
        let decision: Decision?
    }

    let format: Int
    let id: String
    let version: Int
    let urgency: Urgency
    let medical: Bool
    let symbol: String
    let license: String
    let updated: String
    let sources: [String: Source]
    let values: [String: Value]
    let title: [String: String]
    let scope: [String: String]?
    let terms: [String: String]
    let steps: [Step]
    let review: Review

    static func load(_ data: Data, id: String) throws -> Self {
        let guide = try JSONDecoder().decode(Self.self, from: data)
        guard guide.id == id, guide.valid else { throw CocoaError(.fileReadCorruptFile) }
        return guide
    }

    /// The owner's decision applies to one version. An open finding or a missing second vendor blocks the guide.
    var approved: Bool {
        guard let decision = review.decision, decision.result == "approved", decision.version == version else { return false }
        let checks = review.checks.filter { $0.version == version }
        return Set(checks.map(\.vendor)).count >= 2
            && checks.allSatisfy { $0.findings.allSatisfy { $0.resolution?.isEmpty == false } }
    }

    private var valid: Bool {
        guard format == 1, version > 0, !steps.isEmpty, !license.isEmpty,
              sources.values.allSatisfy({ $0.url.scheme == "https" && $0.url.host != nil && !$0.checked.isEmpty }),
              values.values.allSatisfy({ sources[$0.source] != nil && $0.amount > 0 }),
              !medical || !sources.isEmpty,
              readable(title), readable(terms), scope.map(readable) ?? !medical else { return false }
        return steps.allSatisfy(valid)
    }

    private func valid(_ step: Step) -> Bool {
        let support = step.support ?? []
        guard readable(step.text), !medical || !support.isEmpty,
              support.allSatisfy({ sources[$0.source] != nil && !$0.passage.isEmpty }) else { return false }
        if let speech = step.speech, !readable(speech) { return false }
        if let image = step.illustration, !readable(image.label) { return false }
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

/// Guides that the user can open. Lists, search and speech receive bundled guides only from here.
struct GuideLibrary {
    /// These two guides explain the app. They predate the review record and give no safety advice.
    static let appGuides: Set = ["meeting-point", "share-status"]

    let guides: [GuideDocument]

    static let bundled: GuideLibrary = {
        #if DEBUG
        let showHidden = ProcessInfo.processInfo.arguments.contains("-showHiddenGuides")
        #else
        let showHidden = false
        #endif
        return GuideLibrary(files: bundledFiles, withdrawals: bundledWithdrawals, showHidden: showHidden)
    }()

    static var bundledFiles: [String: Data] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "Guides") ?? []
        return urls.reduce(into: [:]) { $0[$1.deletingPathExtension().lastPathComponent] = try? Data(contentsOf: $1) }
    }

    static var bundledWithdrawals: Data {
        Bundle.main.url(forResource: "GuideWithdrawals", withExtension: "json").flatMap { try? Data(contentsOf: $0) } ?? Data()
    }

    /// An invalid guide is left out. Without a valid withdrawal list, no guide from a file is shown.
    init(files: [String: Data], withdrawals: Data, showHidden: Bool = false) {
        guard let list = try? JSONDecoder().decode(Withdrawals.self, from: withdrawals), list.format == 1 else {
            guides = []
            return
        }
        guides = files.compactMap { try? GuideDocument.load($0.value, id: $0.key) }.filter { guide in
            !list.withdrawn.contains { $0.id == guide.id && $0.versions.contains(guide.version) }
                && (guide.approved || (!guide.medical && Self.appGuides.contains(guide.id)) || showHidden)
        }
    }

    private struct Withdrawals: Decodable {
        struct Entry: Decodable {
            let id: String
            let versions: [Int]
        }

        let format: Int
        let withdrawn: [Entry]
    }
}
