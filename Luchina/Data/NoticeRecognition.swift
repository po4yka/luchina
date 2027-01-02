import CoreGraphics
import Foundation
import ImageIO
import NaturalLanguage
import Vision

struct NoticeText: Equatable, Sendable {
    let blocks: [NoticeBlock]
    let unreadParts: Int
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

    init(blocks: [NoticeBlock], unreadParts: Int = 0, languageOverride: String? = nil, extractFacts: Bool = true) {
        isAnnouncement = false
        self.blocks = blocks
        self.unreadParts = unreadParts
        language = languageOverride ?? Self.language(of: blocks.map(\.text).joined(separator: "\n"))
        facts = extractFacts ? NoticeFact.find(in: blocks) : []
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
    case empty
    case unknownScript
}

enum NoticeRecognition {
    static let maxPixels = 3000
    static let clear: Float = 0.6
    static let certain: Float = 0.5

    struct Line: Equatable, Sendable {
        let text: String
        let confidence: Float
        let box: CGRect
    }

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

    @concurrent static func read(_ image: CGImage) async throws -> NoticeResult {
        var request = RecognizeDocumentsRequest()
        request.textRecognitionOptions.automaticallyDetectLanguage = true
        request.barcodeDetectionOptions.enabled = false
        let documents = try await request.perform(on: image).map(\.document)
        try Task.checkCancellation()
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
        let average = lines.map(\.confidence).reduce(0, +) / Float(lines.count)
        if average < clear, unread >= lines.count { return .unknownScript }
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
    static var codes: [String] { Array(Set(RecognizeDocumentsRequest().supportedRecognitionLanguages.compactMap { $0.languageCode?.identifier })) }
}
