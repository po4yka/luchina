import CoreGraphics
import Foundation
import libtesseract

enum ScriptOCR {
    static func recognize(_ image: CGImage, file: URL, code: String, limit: Int) throws -> (String, Bool) {
        try withImage(image, file: file, code: code, limit: limit) { api in
            guard let raw = TessBaseAPIGetUTF8Text(api) else { return ("", true) }
            defer { TessDeleteText(raw) }
            try Task.checkCancellation()
            return (String(cString: raw), TessBaseAPIMeanTextConf(api) < 60)
        }
    }

    static func lines(_ image: CGImage, file: URL, code: String, limit: Int) throws -> [NoticeRecognition.Line] {
        try withImage(image, file: file, code: code, limit: limit) { api in
            TessBaseAPISetPageSegMode(api, PSM_SPARSE_TEXT)
            guard TessBaseAPIRecognize(api, nil) == 0 else { throw CocoaError(.fileReadCorruptFile) }
            guard let iterator = TessBaseAPIGetIterator(api) else { return [] }
            defer { TessResultIteratorDelete(iterator) }
            guard let page = TessResultIteratorGetPageIterator(iterator) else { return [] }
            var result: [NoticeRecognition.Line] = []
            let width = CGFloat(image.width), height = CGFloat(image.height)
            repeat {
                try Task.checkCancellation()
                var left: Int32 = 0, top: Int32 = 0, right: Int32 = 0, bottom: Int32 = 0
                guard TessPageIteratorBoundingBox(page, RIL_TEXTLINE, &left, &top, &right, &bottom) != 0,
                      left >= 0, top >= 0, right > left, bottom > top, right <= image.width, bottom <= image.height,
                      let raw = TessResultIteratorGetUTF8Text(iterator, RIL_TEXTLINE) else { continue }
                defer { TessDeleteText(raw) }
                let text = String(cString: raw).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { continue }
                let box = CGRect(x: CGFloat(left) / width, y: CGFloat(top) / height,
                                 width: CGFloat(right - left) / width, height: CGFloat(bottom - top) / height)
                result.append(.init(text: text, confidence: TessResultIteratorConfidence(iterator, RIL_TEXTLINE) / 100, box: box))
            } while TessResultIteratorNext(iterator, RIL_TEXTLINE) != 0
            return result
        }
    }

    private static func withImage<T>(_ image: CGImage, file: URL, code: String, limit: Int, body: (OpaquePointer) throws -> T) throws -> T {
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
        return try body(api)
    }
}
