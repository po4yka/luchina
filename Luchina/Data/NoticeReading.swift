import Foundation
import PDFKit
import UniformTypeIdentifiers

struct NoticeReading: Codable, Equatable, Sendable {
    struct Page: Codable, Equatable, Sendable {
        let blocks: [NoticeBlock]
        let partial: Bool
        var text: String { blocks.map(\.text).joined(separator: "\n") }
    }

    static let limit = 20
    let pages: [Page]
    var language: String
    var target: String?
    var translations: [String?]?
    var traces: [TranslationTrace?]?

    var blocks: [NoticeBlock] { pages.flatMap(\.blocks) }
    var searchText: String { (pages.map(\.text) + (translations ?? []).compactMap(\.self)).joined(separator: "\n") }

    func valid(for count: Int) -> Bool {
        guard pages.count == count, (1 ... Self.limit).contains(count), language.utf8.count <= 32,
              (target?.utf8.count ?? 0) <= 32, (translations == nil) == (target == nil),
              traces == nil || (translations != nil && traces?.count == blocks.count),
              translations == nil || translations?.count == blocks.count else { return false }
        let extra = traces?.reduce(0) { $0 + ($1?.intermediate?.utf8.count ?? 0) } ?? 0
        return blocks.count <= 4000 && searchText.utf8.count + extra <= 1 << 20 && blocks.allSatisfy { !$0.lines.isEmpty && !$0.text.trimmed.isEmpty }
    }

    func range(_ index: Int) -> Range<Int> {
        let start = pages.prefix(index).reduce(0) { $0 + $1.blocks.count }
        return start ..< start + pages[index].blocks.count
    }

    func matches(_ index: Int, _ query: String) -> Bool {
        query.isEmpty || pages[index].text.localizedStandardContains(query) ||
            range(index).contains { translations?[$0]?.localizedStandardContains(query) == true }
    }
}

extension DocumentPDF {
    enum ReadingError: Error { case pageLimit, textLimit }

    @concurrent static func incoming(_ url: URL) async throws -> Self {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let info = try url.resourceValues(forKeys: [.contentTypeKey, .isRegularFileKey])
        guard info.isRegularFile == true else { throw Problem.unreadable }
        if info.contentType?.conforms(to: .pdf) == true { return try await file(url) }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: (64 << 20) + 1) ?? Data()
        guard data.count <= 64 << 20 else { throw Problem.tooLarge }
        return try await images([data])
    }

    @concurrent func image(_ index: Int) async throws -> CGImage {
        guard let page = PDFDocument(data: data)?.page(at: index)?.pageRef else { throw Problem.unreadable }
        let bounds = page.getBoxRect(.cropBox)
        let size = page.rotationAngle % 180 == 0 ? bounds.size : CGSize(width: bounds.height, height: bounds.width)
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { throw Problem.unreadable }
        let scale = CGFloat(NoticeRecognition.maxPixels) / max(size.width, size.height)
        guard scale.isFinite, bounds.midX.isFinite, bounds.midY.isFinite else { throw Problem.unreadable }
        let width = Int((size.width * scale).rounded()), height = Int((size.height * scale).rounded())
        guard width > 0, height > 0, let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw Problem.unreadable }
        let box = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(box)
        context.translateBy(x: box.midX, y: box.midY)
        context.scaleBy(x: scale, y: scale)
        context.rotate(by: -CGFloat(page.rotationAngle % 360) * .pi / 180)
        context.translateBy(x: -bounds.midX, y: -bounds.midY)
        context.drawPDFPage(page)
        guard let result = context.makeImage() else { throw Problem.unreadable }
        return result
    }

    private func embedded(_ index: Int) -> [NoticeBlock] {
        guard let pdf = PDFDocument(data: data), pdf.allowsCopying, let page = pdf.page(at: index),
              let lines = page.selection(for: page.bounds(for: .cropBox))?.selectionsByLine(), lines.count <= 4000 else { return [] }
        let values = lines.compactMap { line -> (CGRect, String)? in
            guard let value = line.string?.trimmed, !value.isEmpty else { return nil }
            return (line.bounds(for: page), value)
        }.sorted { $0.0.midY > $1.0.midY }
        var rows = [[(CGRect, String)]]()
        for value in values {
            if let last = rows.last?.first, abs(last.0.midY - value.0.midY) < min(last.0.height, value.0.height) * 0.45 {
                rows[rows.count - 1].append(value)
            } else { rows.append([value]) }
        }
        return rows.map { row in
            NoticeBlock(lines: [row.sorted { $0.0.minX < $1.0.minX }.map(\.1).joined(separator: " · ")])
        }
    }

    @concurrent func readNotices(package: InstalledPackage?, useEmbedded: Bool = true,
                                 progress: @MainActor @Sendable (Int) -> Void) async throws -> NoticeReading {
        guard pages <= NoticeReading.limit else { throw ReadingError.pageLimit }
        var results: [NoticeReading.Page] = []
        var bytes = 0
        for index in 0 ..< pages {
            try Task.checkCancellation()
            await progress(index + 1)
            let text = useEmbedded ? autoreleasepool { embedded(index) } : []
            if !text.isEmpty {
                results.append(.init(blocks: text, partial: false))
            } else {
                let image = try await image(index)
                let result = if let package { try await ScriptRecognition.read(image, package: package) }
                             else { try await NoticeRecognition.read(image) }
                if case let .text(recognized) = result {
                    results.append(.init(blocks: recognized.blocks, partial: recognized.unreadParts > 0))
                } else { results.append(.init(blocks: [], partial: true)) }
            }
            bytes += results[index].text.utf8.count
            guard bytes <= 1 << 20, results.reduce(0, { $0 + $1.blocks.count }) <= 4000 else { throw ReadingError.textLimit }
        }
        let sample = results.map(\.text).joined(separator: "\n")
        let script = sample.contains { ("ა" ... "ჰ").contains($0) } ? "ka" : nil
        return NoticeReading(pages: results, language: script ?? NoticeText.language(of: sample) ?? package?.manifest.languages?.first ?? "")
    }
}
