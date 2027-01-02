import CoreGraphics
import Foundation
import libtesseract

enum ScriptOCR {
    static func recognize(_ image: CGImage, file: URL, code: String, limit: Int) throws -> (String, Bool) {
        try Task.checkCancellation()
        let width = image.width
        let height = image.height
        guard (1 ... limit).contains(width), (1 ... limit).contains(height),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue),
              let bytes = context.data, let api = TessBaseAPICreate() else { throw CocoaError(.fileReadCorruptFile) }
        defer { TessBaseAPIDelete(api) }
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(bounds)
        context.draw(image, in: bounds)
        let directory = file.deletingLastPathComponent().path(percentEncoded: false)
        guard TessBaseAPIInit3(api, directory, code) == 0 else { throw CocoaError(.fileReadCorruptFile) }
        try Task.checkCancellation()
        TessBaseAPISetVariable(api, "preserve_interword_spaces", "1")
        TessBaseAPISetImage(api, bytes.assumingMemoryBound(to: UInt8.self), Int32(width), Int32(height), 1, Int32(width))
        guard let raw = TessBaseAPIGetUTF8Text(api) else { return ("", true) }
        defer { TessDeleteText(raw) }
        try Task.checkCancellation()
        let uncertain = TessBaseAPIMeanTextConf(api) < 60
        return (String(cString: raw), uncertain)
    }
}
