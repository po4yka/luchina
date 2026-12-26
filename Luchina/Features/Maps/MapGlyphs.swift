import CoreText
import Foundation
import UIKit

/// Draws the letters of the map labels with the system font. Thus the app needs no font files and no font server.
///
/// MapLibre reads the letters as signed distance fields in parts of 256 characters:
/// https://github.com/mapbox/node-fontnik/blob/master/proto/glyphs.proto
enum MapGlyphs {
    static let font = "System"
    /// Change this number after a change of the drawing.
    private static let version = 1
    /// Latin, Greek, Cyrillic, Armenian, Georgian and punctuation: the writing systems of the countries in `Regions.json`.
    /// MapLibre draws Chinese, Japanese and Korean itself. The map shows no name in another writing system.
    private static let drawn = [0x20 ... 0x587, 0x10A0 ... 0x10FF, 0x1C80 ... 0x1CBF, 0x2000 ... 0x215F]
    private static let size = 24.0
    private static let border = 3
    private static let radius = 8.0
    /// The distance from the top of a line to the baseline that MapLibre expects at this size.
    private static let ascent = 25

    /// Returns the address for the `glyphs` field of a style. The first call draws the files, and later calls use them again.
    static func prepare(in folder: URL = .cachesDirectory.appending(path: "MapGlyphs-\(version)")) throws -> String {
        try turn.withLock { try draw(folder) }
    }

    /// Two maps can open at the same time.
    private static let turn = NSLock()

    private static func draw(_ folder: URL) throws -> String {
        let files = FileManager.default
        let target = folder.appending(path: font)
        // iOS can delete a part of this folder.
        if (try? files.contentsOfDirectory(atPath: target.path).count) != 256 {
            let work = folder.appending(path: UUID().uuidString)
            defer { try? files.removeItem(at: work) }
            try files.createDirectory(at: work, withIntermediateDirectories: true)
            let failed = Failures()
            DispatchQueue.concurrentPerform(iterations: 256) { part in
                let first = part * 256
                // MapLibre waits for a missing file and shows no label of the tile, so the other parts are empty files.
                let data = file(first, (first ..< first + 256).filter { code in drawn.contains { $0.contains(code) } }.compactMap(glyph))
                do { try data.write(to: work.appending(path: "\(first)-\(first + 255).pbf")) } catch { failed.add(error) }
            }
            if let error = failed.first { throw error }
            try? files.removeItem(at: target)
            try files.moveItem(at: work, to: target)
        }
        // The address of a new folder has no slash at the end.
        return target.deletingLastPathComponent().absoluteString + "{fontstack}/{range}.pbf"
    }

    private final class Failures: @unchecked Sendable {
        private let lock = NSLock()
        private var errors: [any Error] = []
        func add(_ error: any Error) { lock.withLock { errors.append(error) } }
        var first: (any Error)? { lock.withLock { errors.first } }
    }

    // MARK: Protocol buffers

    private static func file(_ first: Int, _ glyphs: [Data]) -> Data {
        var stack = Data()
        stack.append(field: 1, Data(font.utf8))
        stack.append(field: 2, Data("\(first)-\(first + 255)".utf8))
        glyphs.forEach { stack.append(field: 3, $0) }
        var result = Data()
        result.append(field: 1, stack)
        return result
    }

    // MARK: Drawing

    static func glyph(_ code: Int) -> Data? {
        guard let scalar = Unicode.Scalar(code), scalar.properties.generalCategory != .control, scalar.properties.generalCategory != .unassigned else { return nil }
        let text = String(Character(scalar)) as CFString
        let font = CTFontCreateForString(CTFontCreateUIFontForLanguage(.system, size, nil) ?? UIFont.systemFont(ofSize: size), text, CFRange(location: 0, length: 1))
        guard CTFontCopyPostScriptName(font) as String != "LastResort" else { return nil }
        var character = UniChar(code)
        var glyph = CGGlyph()
        guard CTFontGetGlyphsForCharacters(font, &character, &glyph, 1) else { return nil }
        var advance = CGSize.zero
        CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
        var data = Data()
        data.append(field: 1, number: code)
        let box = CTFontGetBoundingRectsForGlyphs(font, .horizontal, &glyph, nil, 1)
        let (left, bottom) = (Int(box.minX.rounded(.down)), Int(box.minY.rounded(.down)))
        let (width, height) = box.isEmpty || box.isNull ? (0, 0) : (Int(box.maxX.rounded(.up)) - left, Int(box.maxY.rounded(.up)) - bottom)
        if width > 0, height > 0, let bitmap = distances(font, glyph, left, bottom, width, height) {
            data.append(field: 2, bitmap)
            data.append(field: 3, number: width)
            data.append(field: 4, number: height)
            data.append(field: 5, signed: left)
            data.append(field: 6, signed: bottom + height - ascent)
        } else {
            for number in 3 ... 6 { data.append(field: number, number: 0) }
        }
        data.append(field: 7, number: max(0, Int(advance.width.rounded())))
        return data
    }

    /// Draws a larger glyph and measures the distance of each point to the edge.
    private static func distances(_ font: CTFont, _ glyph: CGGlyph, _ left: Int, _ bottom: Int, _ width: Int, _ height: Int) -> Data? {
        let scale = 3
        let (columns, rows) = (width + 2 * border, height + 2 * border)
        let (w, h) = (columns * scale, rows * scale)
        var pixels = [UInt8](repeating: 0, count: w * h)
        let isDrawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.setFillColor(gray: 1, alpha: 1)
            context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            var (glyph, position) = (glyph, CGPoint(x: border - left, y: border - bottom))
            CTFontDrawGlyphs(font, &glyph, &position, 1, context)
            return true
        }
        guard isDrawn else { return nil }
        var result = Data(count: columns * rows)
        var lengths = [Int32](repeating: 0, count: w * h)
        // First the distance to the glyph, and then the distance to the empty part.
        result.withUnsafeMutableBytes { result in
            pixels.withUnsafeBufferPointer { pixels in
                lengths.withUnsafeMutableBufferPointer { lengths in
                    var outside = [Float](repeating: 0, count: columns * rows)
                    for isInside in [false, true] {
                        columnDistances(pixels, lengths, w, h, isInside)
                        for row in 0 ..< rows {
                            let line = (row * scale + scale / 2) * w
                            for column in 0 ..< columns {
                                let x = column * scale + scale / 2
                                var best: Int32 = reach * reach
                                var other = max(0, x - Int(reach))
                                let end = min(w - 1, x + Int(reach))
                                while other <= end {
                                    let (dx, dy) = (Int32(other - x), lengths[line + other])
                                    best = min(best, dx * dx + dy * dy)
                                    other += 1
                                }
                                let distance = Float(best).squareRoot() / Float(scale)
                                let index = row * columns + column
                                if isInside {
                                    let value = 255 - 255 * ((outside[index] - distance) / Float(radius) + 0.25)
                                    result[index] = UInt8(max(0, min(255, value.rounded())))
                                } else {
                                    outside[index] = distance
                                }
                            }
                        }
                    }
                }
            }
        }
        return result
    }

    /// A longer distance has no effect on the result: 6 points in a drawing with a scale of 3.
    private static let reach: Int32 = 18

    /// The distance in each column to the nearest point that is in the glyph, or that is not in it.
    private static func columnDistances(_ pixels: UnsafeBufferPointer<UInt8>, _ lengths: UnsafeMutableBufferPointer<Int32>, _ w: Int, _ h: Int, _ isInside: Bool) {
        var x = 0
        while x < w {
            var length = reach
            var index = x
            while index < w * h {
                length = (pixels[index] > 127) != isInside ? 0 : min(reach, length + 1)
                lengths[index] = length
                index += w
            }
            length = reach
            index -= w
            while index >= 0 {
                length = min(length + 1, lengths[index])
                lengths[index] = length
                index -= w
            }
            x += 1
        }
    }
}

private extension Data {
    mutating func append(varint value: Int) {
        var value = UInt64(value)
        while value > 127 {
            append(UInt8(value & 127) | 128)
            value >>= 7
        }
        append(UInt8(value))
    }

    mutating func append(field: Int, number: Int) {
        append(varint: field << 3)
        append(varint: number)
    }

    mutating func append(field: Int, signed: Int) { append(field: field, number: signed >= 0 ? signed * 2 : -signed * 2 - 1) }

    mutating func append(field: Int, _ data: Data) {
        append(varint: field << 3 | 2)
        append(varint: data.count)
        append(data)
    }
}
