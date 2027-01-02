import CoreGraphics
import Foundation

enum ScriptRecognition {
    @concurrent static func read(_ image: CGImage, package: InstalledPackage) async throws -> NoticeResult {
        guard package.manifest.type == .ocr, let language = package.manifest.languages?.first,
              let code = PackageManifest.scripts[language], let file = package.url(code + ".traineddata") else { throw VaultError.corrupted }
        let (text, uncertain) = try ScriptOCR.recognize(image, file: file, code: code, limit: NoticeRecognition.maxPixels)
        let paragraphs = text.components(separatedBy: "\n\n").compactMap { paragraph -> NoticeBlock? in
            let lines = paragraph.split(whereSeparator: \.isNewline).map { String($0).trimmed }.filter { !$0.isEmpty }
            return lines.isEmpty ? nil : NoticeBlock(lines: lines, isUncertain: uncertain)
        }
        guard !paragraphs.isEmpty else { return .empty }
        let rows = paragraphs.flatMap { paragraph in
            paragraph.lines.map { line in
                NoticeBlock(lines: [line.replacing(/\h{3,}/, with: " · ")], isUncertain: uncertain)
            }
        }
        return .text(NoticeText(blocks: rows, languageOverride: language))
    }
}
