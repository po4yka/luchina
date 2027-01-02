import Foundation
@preconcurrency import Translation

struct TranslationTrace: Codable, Hashable, Sendable {
    let route: TranslationRoute
    var intermediate: String?
    var dictionary = false
}

struct RoutedTranslation: Sendable {
    let text: String
    let trace: TranslationTrace
}

enum TranslationRoute: String, CaseIterable, Codable, Sendable {
    case opus, apple, gemma, tbilisi, madlad, viaGemma, viaMadlad

    var models: [TravelModel] {
        switch self {
        case .opus, .apple: []
        case .gemma: [.translategemma]
        case .tbilisi: [.tbilisi]
        case .madlad: [.madlad]
        case .viaGemma: [.tbilisi, .translategemma]
        case .viaMadlad: [.tbilisi, .madlad]
        }
    }

    var name: String {
        switch self {
        case .opus: "OPUS-MT"
        case .apple: "Apple Translation"
        default: models.map(\.title).joined(separator: " → ")
        }
    }

    func supports(_ source: String, _ target: String) -> Bool {
        guard source != target else { return false }
        switch self {
        case .apple: return true
        case .opus: return source == "ka" && ["en", "ru"].contains(target)
        case .viaGemma, .viaMadlad: return source == "ka" && target == "ru"
        default: return models.first?.supports(source, target) == true
        }
    }

    @MainActor func ready(_ source: String, _ target: String, apple: Translator.Pair) -> Bool {
        guard supports(source, target) else { return false }
        switch self {
        case .apple: return apple == .ready
        case .opus: return Translator.package(source, target) != nil
        default: return models.allSatisfy { $0.folder != nil }
        }
    }

    @MainActor func run(_ text: String, _ source: String, _ target: String) async throws -> RoutedTranslation {
        guard supports(source, target) else { throw TranslationFailure.unavailable }
        var trace = TranslationTrace(route: self)
        let result: String
        switch self {
        case .apple:
            let session = TranslationSession(installedSource: .init(identifier: source), target: .init(identifier: target))
            result = try await session.translate(text).targetText
        case .opus:
            guard let package = Translator.package(source, target), let weights = package.url("weights.bin"),
                  let vocabulary = package.url("vocabulary.json") else { throw TranslationFailure.unavailable }
            if let sign = GeorgianSigns.match(text, target: target) {
                trace.dictionary = true
                result = sign
            } else {
                result = try await Opus.shared.translate(text, weights: weights, vocabulary: vocabulary)
            }
        default:
            guard let last = models.last, let folder = last.folder else { throw TranslationFailure.unavailable }
            if models.count == 2 {
                guard let first = TravelModel.tbilisi.folder else { throw TranslationFailure.unavailable }
                trace.intermediate = try await TravelInference.shared.translate(text, from: source, to: "en", model: .tbilisi, folder: first)
            }
            try Task.checkCancellation()
            result = try await TravelInference.shared.translate(trace.intermediate ?? text, from: trace.intermediate == nil ? source : "en",
                                                                to: target, model: last, folder: folder)
        }
        guard !result.trimmed.isEmpty else { throw TranslationFailure.incomplete }
        return RoutedTranslation(text: result, trace: trace)
    }

    @MainActor func allParts(_ text: String, _ source: String, _ target: String) async throws -> RoutedTranslation {
        var parts = [String](), english = [String]()
        var trace = TranslationTrace(route: self, dictionary: self == .opus)
        for part in NoticeDetails.parts(text) {
            try Task.checkCancellation()
            let value = try await run(part, source, target)
            parts.append(value.text)
            if let pivot = value.trace.intermediate { english.append(pivot) }
            trace.dictionary = trace.dictionary && value.trace.dictionary
        }
        if !english.isEmpty { trace.intermediate = english.joined(separator: " ") }
        guard !parts.isEmpty else { throw TranslationFailure.incomplete }
        return RoutedTranslation(text: parts.joined(separator: " "), trace: trace)
    }
}

extension TravelModel {
    @MainActor var folder: URL? {
        guard let package = PackageStore.shared.installed[id], package.manifest.type == .translation,
              AnswerModels.isSupported(package.manifest) else { return nil }
        return package.url("index.json")?.deletingLastPathComponent()
    }
}

@MainActor @Observable final class TranslationChoices {
    static let shared = TranslationChoices()
    private let defaults: UserDefaults
    private var choices: [String: String]
    private static let key = "translation.engines"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        choices = defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:]
    }

    func preference(_ source: String, _ target: String, second: Bool = false) -> TranslationRoute? {
        guard let raw = choices["\(source).\(target).\(second)"], let route = TranslationRoute(rawValue: raw),
              route.supports(source, target) else { return nil }
        return route
    }

    func select(_ route: TranslationRoute?, _ source: String, _ target: String, second: Bool = false) {
        guard route?.supports(source, target) != false else { return }
        choices["\(source).\(target).\(second)"] = route?.rawValue
        if route != nil && route == preference(source, target, second: !second) {
            choices["\(source).\(target).\(!second)"] = nil
        }
        defaults.set(choices, forKey: Self.key)
    }

    func primary(_ source: String, _ target: String) -> TranslationRoute {
        if let route = preference(source, target), route == .apple || route.ready(source, target, apple: .checking) { return route }
        if Translator.package(source, target) != nil { return .opus }
        return .apple
    }

    func revision(_ source: String, _ target: String) -> String {
        [source, target, preference(source, target)?.rawValue ?? "", primary(source, target).rawValue]
            .joined(separator: " ") + PackageStore.shared.installed.values.filter { $0.manifest.type == .translation }
            .map { $0.folder.path() }.sorted().joined(separator: "|")
    }
}
