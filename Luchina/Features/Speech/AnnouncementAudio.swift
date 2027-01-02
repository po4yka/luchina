import AVFoundation

enum AnnouncementAudio {
    static let limit = 600.0
    enum Source: Sendable {
        case microphone(SpeechSound)
        case file(URL)
        case saved(Announcement)
    }

    enum Problem: Error { case invalid, tooLong, storage, recognition, silent }

    struct Result: Sendable {
        let entry: Announcement
        let problem: Problem?
    }

    @concurrent static func process(
        _ source: Source, language: String, package: InstalledPackage?, store: AnnouncementStore,
        packages: [InstalledPackage] = [], target: String? = nil,
        update: (@MainActor @Sendable (AnnouncementDecoder.Update) -> Void)? = nil,
        progress: @MainActor @Sendable (Double, String) -> Void
    ) async throws -> Result {
        try Task.checkCancellation()
        let file: AVAudioFile?
        let microphone: SpeechSound?
        let previous: Announcement?
        var scoped: URL?
        defer { scoped?.stopAccessingSecurityScopedResource() }
        switch source {
        case let .microphone(sound):
            (file, microphone, previous) = (nil, sound, nil)
        case let .file(url):
            if url.startAccessingSecurityScopedResource() { scoped = url }
            (file, microphone, previous) = (try AVAudioFile(forReading: url), nil, nil)
        case let .saved(entry):
            (file, microphone, previous) = (try AVAudioFile(forReading: store.audio(entry.id)), nil, entry)
        }

        guard let input = file?.processingFormat ?? microphone.flatMap({ AVAudioFormat(standardFormatWithSampleRate: $0.rate, channels: 1) }),
              (8000 ... 384000).contains(input.sampleRate), (1 ... 8).contains(input.channelCount) else { throw Problem.invalid }
        if let file, Double(file.length) > limit * input.sampleRate { throw Problem.tooLong }
        let rate = Double(speechSampleRate())
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let converter = AVAudioConverter(from: input, to: format) else { throw Problem.invalid }
        converter.downmix = true
        let id = previous?.id ?? UUID()
        let date = previous?.date ?? Date.now
        var directory: URL?
        defer { if let directory { try? FileManager.default.removeItem(at: directory) } }
        var output: AVAudioFile?
        if previous == nil {
            do {
                let place = try store.prepare(id)
                directory = place
                let audio = place.appending(path: "Audio.wav")
                output = try AVAudioFile(forWriting: audio, settings: [
                    AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1,
                    AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false
                ])
                try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: audio.path(percentEncoded: false))
            } catch { throw Problem.storage }
        }
        var decoder = AnnouncementDecoder(language: language, package: package, packages: packages, target: target)
        let translations = await CaptionTranslations(publish: update)
        defer { Task { await translations.cancel() } }
        var frames = 0
        let maximum = Int(rate * limit)
        while frames < maximum {
            try Task.checkCancellation()
            let buffer: AVAudioPCMBuffer?
            if let file {
                buffer = try read(file, format: input)
            } else if let samples = microphone?.take() {
                if samples.isEmpty {
                    try await Task.sleep(for: .milliseconds(250))
                    continue
                }
                guard let block = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: AVAudioFrameCount(samples.count)),
                      let start = block.floatChannelData?[0] else { throw Problem.invalid }
                start.update(from: samples, count: samples.count)
                block.frameLength = block.frameCapacity
                buffer = block
            } else {
                buffer = nil
            }
            let converted = try convert(buffer, with: converter)
            if converted.frameLength > 0 {
                converted.frameLength = min(converted.frameLength, AVAudioFrameCount(maximum - frames))
                guard let start = converted.floatChannelData?[0] else { throw Problem.invalid }
                let count = Int(converted.frameLength)
                do { try output?.write(from: converted) } catch { throw Problem.storage }
                frames += count
                let previous = decoder.update
                decoder.consume(Array(UnsafeBufferPointer(start: start, count: count)))
                if decoder.update != previous { await translations.submit(decoder.update) }
                await progress(Double(frames) / rate, decoder.draft)
            }
            if buffer == nil { break }
        }
        output?.close()
        guard frames > 0 else { throw Problem.invalid }
        try Task.checkCancellation()
        decoder.consume([], end: true)
        try Task.checkCancellation()
        await translations.submit(decoder.update)
        let result = await translations.finish()
        try Task.checkCancellation()
        let problem: Problem? = if decoder.failed { .recognition } else if decoder.text.isEmpty && (decoder.expected || language == "auto" && result.language == "auto") { .silent } else { nil }
        let entry = Announcement(id: id, date: date, language: result.language, duration: Double(frames) / rate, text: decoder.text,
                                 captions: result.captions, candidates: result.candidates, target: result.target)
        do {
            if let directory { try store.save(entry, from: directory) }
            else if let previous, entry.text.isEmpty || decoder.failed { return Result(entry: previous, problem: problem) }
            else { try store.item(id).write(entry) }
        } catch { throw Problem.storage }
        return Result(entry: entry, problem: problem)
    }

    private static func read(_ file: AVAudioFile, format: AVAudioFormat) throws -> AVAudioPCMBuffer? {
        let remaining = file.length - file.framePosition
        guard remaining > 0 else { return nil }
        let count = AVAudioFrameCount(min(remaining, AVAudioFramePosition(format.sampleRate * 0.32)))
        guard let block = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { throw Problem.invalid }
        try file.read(into: block, frameCount: count)
        guard block.frameLength > 0 else { throw Problem.invalid }
        return block
    }

    private static func convert(_ source: AVAudioPCMBuffer?, with converter: AVAudioConverter) throws -> AVAudioPCMBuffer {
        let frames = Double(source?.frameLength ?? 0) * converter.outputFormat.sampleRate / converter.inputFormat.sampleRate
        guard let target = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: AVAudioFrameCount(frames) + 1024) else { throw Problem.invalid }
        nonisolated(unsafe) var next = source
        let finished = source == nil
        var error: NSError?
        let result = converter.convert(to: target, error: &error) { _, status in
            defer { next = nil }
            status.pointee = next == nil ? (finished ? .endOfStream : .noDataNow) : .haveData
            return next
        }
        guard result != .error, error == nil else { throw Problem.invalid }
        return target
    }
}
