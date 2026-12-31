import CryptoKit
import Foundation
import ImageIO
import PDFKit

/// A record in the plan whose sealed content is in a separate row. The key is only in the encrypted plan.
protocol SealedRecord {
    var id: UUID { get }
    /// The size of the content before the encryption.
    var size: Int { get }
    var key: Data { get }
}

extension SealedRecord {
    /// AES-GCM adds the nonce and the tag.
    static var overhead: Int { 28 }
    var sealedSize: Int { size + Self.overhead }

    func seal(_ content: Data) throws -> Data {
        guard content.count == size, let sealed = try AES.GCM.seal(content, using: SymmetricKey(data: key), authenticating: id.data).combined else {
            throw VaultError.corrupted
        }
        return sealed
    }

    func open(_ sealed: Data) throws -> Data {
        guard sealed.count == sealedSize else { throw VaultError.corrupted }
        return try AES.GCM.open(AES.GCM.SealedBox(combined: sealed), using: SymmetricKey(data: key), authenticating: id.data)
    }
}

/// The record of one PDF. The sealed file is in a separate row, so a save of the plan does not write it again.
struct FamilyDocument: SealedRecord, Identifiable, Codable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case identity, insurance, prescription, authorization, child, pet, other
        var id: Self { self }
    }

    static let sizeLimit = 20 * 1024 * 1024
    static let totalLimit = 100 * 1024 * 1024
    static let countLimit = 200
    static let nameLimit = 200

    private(set) var id = UUID()
    var kind = Kind.identity
    var name = ""
    /// A member or a pet.
    var person: UUID?
    var renewal: ExpirationDay?
    let pages: Int
    let size: Int
    let added: Date
    let key: Data

    init(_ pdf: DocumentPDF, at date: Date = .now) {
        pages = pdf.pages
        size = pdf.data.count
        added = date
        key = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
    }

    var valid: Bool {
        (1 ... Self.sizeLimit).contains(size) && pages > 0 && key.count == 32 && !name.trimmed.isEmpty && name.count <= Self.nameLimit
    }

    /// A new passport or policy takes longer than new food.
    static let renewalDays = 60

    /// The first day of the reminder.
    func reminder(in zone: TimeZone = .current) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return renewal?.date(in: zone).flatMap { calendar.date(byAdding: .day, value: -Self.renewalDays, to: $0) }
    }

    func needsRenewal(at date: Date) -> Bool { reminder().map { Calendar.current.startOfDay(for: $0) <= date } ?? false }
}

/// A PDF that the app can show. A scan or a photo becomes a PDF without the metadata of the photo.
struct DocumentPDF: Equatable {
    enum Problem: Error { case unreadable, protected, tooLarge }

    let data: Data
    let pages: Int

    init(_ data: Data) throws {
        guard data.count <= FamilyDocument.sizeLimit else { throw Problem.tooLarge }
        guard let document = PDFDocument(data: data) else { throw Problem.unreadable }
        guard !document.isLocked else { throw Problem.protected }
        guard document.pageCount > 0 else { throw Problem.unreadable }
        self.data = data
        pages = document.pageCount
    }

    @concurrent static func file(_ url: URL) async throws -> DocumentPDF {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { throw Problem.unreadable }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        return try DocumentPDF(handle.read(upToCount: FamilyDocument.sizeLimit + 1) ?? Data())
    }

    /// One page for each image. The longer side of the page is that of A4 paper.
    static func images(_ images: [Data]) async throws -> DocumentPDF { try await Self.images(images.count) { images[$0] } }

    /// Loads one image at a time, because the originals can be large.
    @concurrent static func images(_ count: Int, load: @Sendable (Int) async throws -> Data) async throws -> DocumentPDF {
        let output = NSMutableData()
        guard let consumer = CGDataConsumer(data: output), let context = CGContext(consumer: consumer, mediaBox: nil, nil) else { throw Problem.unreadable }
        for index in 0 ..< count {
            try Task.checkCancellation()
            let clean = try await smaller(load(index))
            var page = CGRect(origin: .zero, size: CGSize(width: clean.width, height: clean.height))
            let scale = 842 / max(page.width, page.height)
            page.size = CGSize(width: page.width * scale, height: page.height * scale)
            context.beginPage(mediaBox: &page)
            context.draw(clean, in: page)
            context.endPage()
        }
        context.closePDF()
        return try DocumentPDF(output as Data)
    }

    /// Small print stays readable at 2400 pixels, which is about 200 dots per inch on A4.
    private static func smaller(_ data: Data) throws -> CGImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 2400,
        ]
        let jpeg = NSMutableData()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let destination = CGImageDestinationCreateWithData(jpeg, "public.jpeg" as CFString, 1, nil) else { throw Problem.unreadable }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.6] as CFDictionary)
        // The PDF keeps the compressed JPEG data. Without this step it would store all pixels.
        guard CGImageDestinationFinalize(destination), let provider = CGDataProvider(data: jpeg),
              let result = CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { throw Problem.unreadable }
        return result
    }
}

extension Household {
    var documentsValid: Bool {
        let items = documents ?? []
        return items.count <= FamilyDocument.countLimit && items.allSatisfy(\.valid) && Set(items.map(\.id)).count == items.count &&
            items.reduce(0) { $0 + $1.size } <= FamilyDocument.totalLimit
    }

    /// The records whose files a backup has, in the order of the files.
    var sealedRecords: [any SealedRecord] { (documents ?? []) + (belongings?.photos ?? []) }

    /// The rows that belong to this plan.
    var files: Set<UUID> { Set(sealedRecords.map(\.id) + (recovery?.kept ?? []).map(\.id)) }
}
