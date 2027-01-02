import Foundation
import Observation
import Vision

enum CameraOCR: Sendable, Equatable {
    case script(URL, String)
    case vision(Locale.Language)

    static let languages = RecognizeTextRequest().supportedRecognitionLanguages

    @MainActor static func engine(_ source: String) -> Self? {
        if let code = PackageManifest.scripts[source] {
            if let package = PackageStore.shared.installed["ocr." + source], package.manifest.type == .ocr,
               package.manifest.languages == [source], let file = package.url(code + ".traineddata") {
                return .script(file, code)
            }
            if source == "ka", let file = Bundle.main.url(forResource: code, withExtension: "traineddata") {
                return .script(file, code)
            }
        }
        return languages.first { $0.languageCode?.identifier == source }.map(Self.vision)
    }

    @concurrent func read(_ image: CGImage) async throws -> [NoticeRecognition.Line] {
        switch self {
        case let .script(file, code):
            return try ScriptOCR.lines(image, file: file, code: code, limit: NoticeRecognition.maxPixels)
        case let .vision(language):
            var request = RecognizeTextRequest()
            request.recognitionLanguages = [language]
            request.usesLanguageCorrection = false
            return try await request.perform(on: image).compactMap { observation in
                guard let candidate = observation.topCandidates(1).first, !candidate.string.trimmed.isEmpty else { return nil }
                let rect = observation.boundingBox.cgRect
                let box = CGRect(x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
                    .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
                guard !box.isEmpty else { return nil }
                return .init(text: candidate.string.trimmed, confidence: candidate.confidence, box: box)
            }
        }
    }
}

struct CameraPlan: Sendable {
    let source: String
    let target: String
    let engine: CameraOCR
    let route: TranslationRoute?

    @MainActor func translate(_ text: String) async throws -> RoutedTranslation? {
        if source == "ka", route == nil || route == .opus, let result = GeorgianSigns.camera(text, target: target) {
            return RoutedTranslation(text: result, trace: TranslationTrace(route: .opus, dictionary: true))
        }
        return try await route?.allParts(text, source, target)
    }
}

struct CameraLine: Identifiable {
    let id: Int
    let original: NoticeRecognition.Line
    var translation: RoutedTranslation?
    var finished = false

    var changedFacts = false
    var uncertain: Bool { original.confidence < NoticeRecognition.clear || changedFacts }

    @MainActor mutating func finish(_ value: RoutedTranslation?) {
        translation = value
        finished = true
        if let value { changedFacts = !TranslationChecks.differences(original.text, value.text).isEmpty }
    }
}

@MainActor @Observable
final class CameraReader {
    enum Mode { case live, photo, frozen, unavailable, denied, interrupted, badPhoto, closed }
    enum Status { case reading, empty, failed, ready }

    let plan: CameraPlan
    private(set) var mode: Mode
    private(set) var frame: CameraFrame?
    private(set) var lines: [CameraLine] = []
    private(set) var status = Status.reading
    private(set) var limited = false
    @ObservationIgnored private var anchor: CameraFrame?
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var nextRead = ContinuousClock.now

    init(plan: CameraPlan, mode: Mode) {
        self.plan = plan
        self.mode = mode
    }

    func capture() async {
        guard mode == .live else { return }
        let feed = CameraFeed()
        defer { feed.stop() }
        do {
            for try await incoming in try await feed.frames() {
                guard !Task.isCancelled, mode == .live else { return }
                receive(incoming)
            }
        } catch {
            guard !Task.isCancelled, mode == .live else { return }
            switch error {
            case CameraFeed.Failure.denied: clear(.denied)
            case CameraFeed.Failure.unavailable: clear(.unavailable)
            default: clear(.interrupted)
            }
        }
    }

    func photo(_ image: CGImage?) {
        guard mode == .photo else { return }
        guard let image else { clear(.badPhoto); return }
        receive(CameraFrame(image))
    }

    func receive(_ incoming: CameraFrame) {
        guard mode == .live || mode == .photo else { return }
        frame = incoming
        if let anchor, !anchor.matches(incoming, regions: lines.map(\.original.box)) {
            self.anchor = nil
            lines = []
            limited = false
            status = .reading
        }
        guard work == nil, .now >= nextRead else { return }
        scan(incoming)
    }

    func freeze() {
        guard mode == .live, let frame else { return }
        mode = .frozen
        work?.cancel()
        scan(frame)
    }

    func resume() { clear(.live) }
    func close() { clear(.closed) }

    private func clear(_ mode: Mode) {
        work?.cancel()
        work = nil
        self.mode = mode
        anchor = nil
        frame = nil
        limited = false
        lines = []
        status = .reading
        nextRead = .now
    }

    private func scan(_ input: CameraFrame) {
        let live = mode == .live
        if !live && lines.isEmpty { status = .reading }
        nextRead = .now.advanced(by: .milliseconds(850))
        work = Task {
            defer { if !Task.isCancelled { work = nil } }
            do {
                let found = try await plan.engine.read(input.image)
                let visible = found.prefix(live ? 16 : 64)
                guard !Task.isCancelled, let frame, input.matches(frame, regions: visible.map(\.box)) else { return }
                var known = [String: CameraLine]()
                for line in lines where line.translation != nil { known[line.original.text] = line }
                anchor = input
                limited = found.count > visible.count
                lines = visible.enumerated().map { index, item in
                    let previous = known[item.text]
                    return CameraLine(id: index, original: item, translation: previous?.translation,
                                      finished: previous != nil, changedFacts: previous?.changedFacts ?? false)
                }
                status = lines.isEmpty ? .empty : .ready
                for index in lines.indices {
                    guard !Task.isCancelled, anchor != nil else { return }
                    let text = lines[index].original.text
                    if lines[index].finished { continue }
                    let result = if let saved = known[text] { saved.translation } else { try? await plan.translate(text) }
                    guard !Task.isCancelled, anchor != nil else { return }
                    lines[index].finish(result)
                    known[text] = lines[index]
                }
            } catch {
                guard !Task.isCancelled else { return }
                lines = []
                limited = false
                status = .failed
            }
        }
    }

    func waitForResult() async {
        await work?.value
    }
}
