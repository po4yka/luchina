import CoreGraphics
import Foundation
import ImageIO
import NaturalLanguage
import Vision

struct NoticeText: Equatable, Sendable {
    /// Paragraphs and table rows in reading order.
    let blocks: [NoticeBlock]
    /// The parts of the photo with text that the iPhone could not read, for example Georgian text.
    let unreadParts: Int
    /// The probable language, or nil if the text is too short to tell.
    let language: String?
    let facts: [NoticeFact]
    let isAnnouncement: Bool
    var plain: String { blocks.map(\.text).joined(separator: "\n\n") }

    init(announcement: Announcement) {
        isAnnouncement = true
        blocks = [NoticeBlock(lines: [announcement.text])]
        unreadParts = 0
        language = announcement.language
        facts = []
    }

    init(blocks: [NoticeBlock], unreadParts: Int = 0) {
        isAnnouncement = false
        self.blocks = blocks
        self.unreadParts = unreadParts
        language = Self.language(of: blocks.map(\.text).joined(separator: "\n"))
        facts = NoticeFact.find(in: blocks)
    }

    static func language(of text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first, confidence >= 0.6 else { return nil }
        return Locale.Language(identifier: language.rawValue).languageCode?.identifier
    }
}

enum NoticeResult: Equatable, Sendable {
    case text(NoticeText)
    /// The photo has no text.
    case empty
    /// The photo has text, but in a writing system that iOS does not read.
    case unknownScript
}

enum NoticeRecognition {
    /// Small print on a full page needs more pixels than a package label.
    static let maxPixels = 3000
    /// The average of clear printed text is 0.65 or more. Georgian and Armenian letters read as Latin have less.
    static let clear: Float = 0.6
    static let certain: Float = 0.5

    struct Line: Equatable, Sendable {
        let text: String
        let confidence: Float
        let box: CGRect
    }

    /// Turns the photo upright and drops its metadata, such as the location. The app keeps the result only in memory.
    @concurrent static func prepare(_ data: Data) async throws -> CGImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard data.count <= 64 * 1024 * 1024, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw VaultError.corrupted }
        return image
    }

    /// Reads the text with Vision on the iPhone. It needs no internet.
    @concurrent static func read(_ image: CGImage) async throws -> NoticeResult {
        var request = RecognizeDocumentsRequest()
        request.textRecognitionOptions.automaticallyDetectLanguage = true
        request.barcodeDetectionOptions.enabled = false
        let documents = try await request.perform(on: image).map(\.document)
        try Task.checkCancellation()
        // Without this check, the screen cannot tell that it left out a part of the notice.
        let regions = (try? await DetectTextRectanglesRequest().perform(on: image).map(\.boundingBox.cgRect)) ?? []
        try Task.checkCancellation()
        let paragraphs = documents.flatMap { document in
            document.paragraphs.map { $0.lines.map { Line(text: $0.transcript, confidence: $0.confidence, box: $0.boundingRegion.boundingBox.cgRect) } }
        }
        let tables = documents.flatMap(\.tables).map { table in
            (box: table.boundingRegion.boundingBox.cgRect, rows: table.rows.map { $0.map(\.content.text.transcript) })
        }
        return result(paragraphs: paragraphs, tables: tables, regions: regions)
    }

    static func result(paragraphs: [[Line]], tables: [(box: CGRect, rows: [[String]])] = [], regions: [CGRect]) -> NoticeResult {
        let paragraphs = paragraphs.map { $0.filter { !$0.text.trimmed.isEmpty } }.filter { !$0.isEmpty }
        let lines = paragraphs.flatMap(\.self)
        let unread = regions.count { region in !lines.contains { covers($0.box, region) } }
        guard !lines.isEmpty else { return unread > 0 ? .unknownScript : .empty }
        // Vision reads a few Georgian letters as Latin ones. Such a text has no meaning, so the app does not show it.
        let average = lines.map(\.confidence).reduce(0, +) / Float(lines.count)
        if average < clear, unread >= lines.count { return .unknownScript }
        // Vision can fill every area with unrelated letters. One line can give a
        // false language for the whole page. Check the weak lines separately.
        // One borderline line cannot establish that the rest of the page is readable.
        if lines.count > 1, average < certain, lines.allSatisfy({ $0.confidence < clear }) {
            let samples = lines.filter { $0.text.filter(\.isLetter).count >= 3 }
            if samples.count > 1, samples.lazy.compactMap({ NoticeText.language(of: $0.text) }).prefix(2).count < 2 {
                return .unknownScript
            }
        }
        var blocks: [NoticeBlock] = []
        var used = Set<Int>()
        for paragraph in paragraphs {
            let uncertain = paragraph.contains { $0.confidence < certain }
            // The time in one column belongs to the address in the next column, so a row stays together.
            if let index = tables.firstIndex(where: { table in paragraph.allSatisfy { table.box.contains(CGPoint(x: $0.box.midX, y: $0.box.midY)) } }) {
                guard used.insert(index).inserted else { continue }
                let table = tables[index]
                let isUncertain = lines.contains { $0.confidence < certain && table.box.contains(CGPoint(x: $0.box.midX, y: $0.box.midY)) }
                blocks += table.rows.map { row in
                    row.map { $0.replacing("\n", with: " ").trimmed }.filter { !$0.isEmpty }.joined(separator: " · ")
                }.filter { !$0.isEmpty }.map { NoticeBlock(lines: [$0], isUncertain: isUncertain) }
            } else {
                blocks.append(NoticeBlock(lines: paragraph.map(\.text), isUncertain: uncertain))
            }
        }
        return .text(NoticeText(blocks: blocks, unreadParts: unread))
    }

    private static func covers(_ line: CGRect, _ region: CGRect) -> Bool {
        let common = line.intersection(region)
        return !common.isNull && common.width * common.height >= region.width * region.height * 0.3
    }
}

enum RecognizedLanguages {
    /// Georgian is not in this list, see `docs/NOTICES.md`.
    static var codes: [String] { Array(Set(RecognizeDocumentsRequest().supportedRecognitionLanguages.compactMap { $0.languageCode?.identifier })) }
}
