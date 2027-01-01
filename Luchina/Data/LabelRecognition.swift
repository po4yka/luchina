import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

enum LabelRecognition {
    static let maxPixels = 1800

    static func validImage(_ data: Data, isStored: Bool = false) -> Bool {
        guard !data.isEmpty, data.count <= LabelPhoto.limit,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) == UTType.jpeg.identifier as CFString,
              CGImageSourceGetCount(source) == 1,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              (1 ... maxPixels).contains(width), (1 ... maxPixels).contains(height),
              properties[kCGImagePropertyGPSDictionary] == nil else { return false }
        if isStored { return true }
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateImageAtIndex(source, 0, options) != nil && CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
    }

    @concurrent static func image(_ jpeg: Data, size: Int = maxPixels) async -> CGImage? {
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: size,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    @concurrent static func prepare(_ data: Data) async throws -> LabelPhoto {
        guard data.count <= 32 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw VaultError.corrupted }
        guard let jpeg = try jpeg(source, pixels: maxPixels, limit: LabelPhoto.limit, qualities: [0.85, 0.65, 0.45, 0.25]) else { throw VaultError.corrupted }
        return try LabelPhoto(jpeg: jpeg)
    }

    static func jpeg(_ source: CGImageSource, pixels: Int, limit: Int, qualities: [Double]) throws -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw VaultError.corrupted }
        for quality in qualities {
            try Task.checkCancellation()
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
                throw VaultError.corrupted
            }
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            if CGImageDestinationFinalize(destination), output.length <= limit { return output as Data }
        }
        return nil
    }

    @concurrent static func candidates(_ photo: LabelPhoto) async throws -> [LabelCandidate] {
        let reading = try await read(photo)
        var seen = Set<LabelCandidate>()
        return (reading.codes.map { LabelCandidate(value: $0, isCode: true) } + reading.lines.map { LabelCandidate(value: $0.text, isCode: false) })
            .filter { seen.insert($0).inserted }
    }

    @concurrent static func unreadable(_ languages: Set<String>) async -> [String] {
        let known = Set(RecognizeTextRequest().supportedRecognitionLanguages.compactMap(\.languageCode?.identifier))
        return languages.subtracting(known).sorted()
    }

    @concurrent static func read(_ photo: LabelPhoto) async throws -> LabelReading {
        var text = RecognizeTextRequest()
        text.automaticallyDetectsLanguage = true
        text.usesLanguageCorrection = false
        let codes = try? await DetectBarcodesRequest().perform(on: photo.jpeg)
        try Task.checkCancellation()
        let lines = try? await text.perform(on: photo.jpeg)
        try Task.checkCancellation()
        var payloads = (codes ?? []).compactMap(\.payloadString)
        if payloads.isEmpty, let image = CIImage(data: photo.jpeg),
           let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) {
            payloads = detector.features(in: image).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
        }
        try Task.checkCancellation()
        guard codes != nil || lines != nil || !payloads.isEmpty else { throw VaultError.corrupted }
        let printed = (lines ?? []).compactMap { line in
            line.topCandidates(1).first.map { LabelLine(text: $0.string, height: line.boundingBox.height) }
        }
        return LabelReading(codes: payloads.filter { !$0.trimmed.isEmpty }, lines: printed.filter { !$0.text.trimmed.isEmpty })
    }
}
