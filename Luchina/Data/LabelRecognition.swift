import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

enum LabelRecognition {
    static let maxPixels = 1800

    static func validImage(_ data: Data) -> Bool {
        guard !data.isEmpty, data.count <= LabelPhoto.limit,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) == UTType.jpeg.identifier as CFString,
              CGImageSourceGetCount(source) == 1,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              (1 ... maxPixels).contains(width), (1 ... maxPixels).contains(height),
              properties[kCGImagePropertyGPSDictionary] == nil else { return false }
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateImageAtIndex(source, 0, options) != nil && CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
    }

    @concurrent static func prepare(_ data: Data) async throws -> LabelPhoto {
        guard data.count <= 32 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw VaultError.corrupted }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw VaultError.corrupted }
        for quality in [0.85, 0.65, 0.45, 0.25] {
            try Task.checkCancellation()
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
                throw VaultError.corrupted
            }
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            if CGImageDestinationFinalize(destination), output.length <= LabelPhoto.limit {
                return try LabelPhoto(jpeg: output as Data)
            }
        }
        throw VaultError.corrupted
    }

    @concurrent static func candidates(_ photo: LabelPhoto) async throws -> [LabelCandidate] {
        var text = RecognizeTextRequest()
        text.automaticallyDetectsLanguage = true
        text.usesLanguageCorrection = false
        let codes = try? await DetectBarcodesRequest().perform(on: photo.jpeg)
        try Task.checkCancellation()
        let lines = try? await text.perform(on: photo.jpeg)
        try Task.checkCancellation()
        var payloads = (codes ?? []).compactMap(\.payloadString)
        // Some devices can read the text even if Vision cannot create its barcode detector.
        if payloads.isEmpty, let image = CIImage(data: photo.jpeg),
           let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) {
            payloads = detector.features(in: image).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
        }
        try Task.checkCancellation()
        guard codes != nil || lines != nil || !payloads.isEmpty else { throw VaultError.corrupted }
        var results = payloads.map { LabelCandidate(value: $0, isCode: true) }
        results += (lines ?? []).compactMap { $0.topCandidates(1).first?.string }.map { LabelCandidate(value: $0, isCode: false) }
        var seen = Set<LabelCandidate>()
        return results.filter { !$0.value.trimmed.isEmpty && seen.insert($0).inserted }
    }
}
