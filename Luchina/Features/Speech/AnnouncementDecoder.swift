import Foundation

struct AnnouncementDecoder {
    struct Update: Sendable, Equatable {
        var language: String
        var candidates: [String] = []
        var captions: [Announcement.Caption] = []
        var target: String?
        var translating = false
    }

    private var speech: LiveSpeech?
    private let packages: [InstalledPackage]
    private var samples: [Float] = []
    private var nextAttempt = Int(speechSampleRate()) * 3
    private(set) var update: Update
    private(set) var expected = false
    private(set) var text = ""
    private(set) var draft = ""
    private(set) var failed = false

    init(language: String, package: InstalledPackage?, packages: [InstalledPackage], target: String?) {
        self.packages = packages
        update = Update(language: language, target: target)
        if language != "auto" { open(package) }
    }

    private mutating func open(_ package: InstalledPackage?) {
        guard let model = package?.url(SpeechModels.model), let detector = package?.url(SpeechModels.voiceDetector) else { return }
        expected = true
        speech = try? LiveSpeech(model: model.path(percentEncoded: false), voiceDetector: detector.path(percentEncoded: false),
                                 language: SpeechModels.decoderLanguage(update.language))
        failed = speech == nil
    }

    private mutating func identify(_ end: Bool) -> Bool {
        guard samples.count >= nextAttempt || end, !samples.isEmpty,
              let lid = packages.first(where: { $0.manifest.type == .languageID }),
              let model = lid.url("tinylid.bin"), let detector = lid.url("vad.onnx") else { return false }
        let rate = Int(speechSampleRate())
        nextAttempt = samples.count + rate * 4
        do {
            let scores = try identifySpeech(model: model.path(percentEncoded: false), voiceDetector: detector.path(percentEncoded: false),
                                            samples: Array(samples.suffix(rate * 12)))
            guard let first = scores.first, !["nospeech", "other"].contains(first.language) else { return false }
            update.candidates = scores.filter { !["nospeech", "other"].contains($0.language) }.map { Self.base($0.language) }
            guard first.probability >= 0.5 || end || samples.count >= rate * 12 else { return false }
            update.language = Self.base(first.language)
            open(SpeechModels.package(for: update.language, in: packages))
            return true
        } catch {
            failed = true
            return false
        }
    }

    static func base(_ code: String) -> String {
        String(code.prefix { $0 != "-" && $0 != "_" }).lowercased()
    }

    mutating func consume(_ chunk: [Float], end: Bool = false) {
        guard !failed else { return }
        var input = chunk
        if update.language == "auto" {
            guard packages.contains(where: { $0.manifest.type == .languageID }) else { return }
            samples += chunk
            guard identify(end) else { return }
            input = samples
            samples = []
        }
        guard let speech else { return }
        do {
            if !input.isEmpty { receive(try speech.push(samples: input)) }
            if end { receive(try speech.finish()) }
        } catch {
            failed = true
            draft = ""
            text = update.captions.map(\.text).joined(separator: " ")
            self.speech = nil
        }
    }

    private mutating func receive(_ value: SpeechUpdate) {
        text = value.text.trimmed
        draft = value.draft
        var index = 0
        while index < min(value.spans.count, update.captions.count), update.captions[index].matches(value.spans[index]) { index += 1 }
        if index < update.captions.count { update.captions.removeSubrange(index...) }
        for span in value.spans.dropFirst(index) {
            guard !Task.isCancelled else { return }
            update.captions.append(Announcement.Caption(start: span.start, end: span.end, text: span.text))
        }
    }
}

@MainActor final class CaptionTranslations {
    typealias Update = AnnouncementDecoder.Update
    private var current = Update(language: "")
    private var finished = 0
    private var worker: Task<Void, Never>?
    private let publish: (@MainActor @Sendable (Update) -> Void)?
    private let translate: @MainActor (String, String, String) async -> RoutedTranslation?

    init(publish: (@MainActor @Sendable (Update) -> Void)?,
         translate: @escaping @MainActor (String, String, String) async -> RoutedTranslation? = Translator.caption) {
        self.publish = publish
        self.translate = translate
    }

    func submit(_ value: Update) {
        var next = value
        var shared = 0
        if current.language == next.language && current.target == next.target {
            while shared < min(finished, next.captions.count) {
                let old = current.captions[shared]
                let new = next.captions[shared]
                guard old.start == new.start, old.end == new.end, old.text == new.text else { break }
                next.captions[shared] = old
                shared += 1
            }
        }
        finished = shared
        current = next
        current.translating = next.target != nil && next.target != next.language && finished < next.captions.count
        publish?(current)
        if current.translating && worker == nil {
            worker = Task { await drain() }
        }
    }

    private func drain() async {
        defer { worker = nil }
        while current.translating, let target = current.target, !Task.isCancelled {
            let index = finished
            let caption = current.captions[index]
            let language = current.language
            let result = await translate(caption.text, language, target)
            guard !Task.isCancelled else { return }
            guard current.language == language, current.target == target, finished == index,
                  current.captions.indices.contains(index), current.captions[index] == caption else { continue }
            current.captions[index].translation = result?.text
            current.captions[index].trace = result?.trace
            finished += 1
            current.translating = finished < current.captions.count
            publish?(current)
        }
    }

    func finish() async -> Update {
        if let worker {
            await withTaskCancellationHandler { await worker.value } onCancel: { worker.cancel() }
        }
        return current
    }

    func cancel() { worker?.cancel() }
}
