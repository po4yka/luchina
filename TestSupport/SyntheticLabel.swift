import UIKit

/// Draws a package label with an EAN-13 barcode. It is not a real product.
enum SyntheticLabel {
    /// The number is free for tests, because it is the example of the standard.
    static let code = "4006381333931"

    @MainActor static func jpeg(_ lines: [String], code: String? = code) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 1500, height: 1500)
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.9) { renderer in
            UIColor.white.setFill()
            renderer.fill(CGRect(origin: .zero, size: size))
            for (index, line) in lines.enumerated() {
                (line as NSString).draw(at: CGPoint(x: 90, y: 70 + CGFloat(index) * 170), withAttributes: [
                    .font: UIFont.systemFont(ofSize: index == 0 ? 120 : 80, weight: .medium), .foregroundColor: UIColor.black,
                ])
            }
            guard let code else { return }
            UIColor.black.setFill()
            for (index, bar) in modules(code).enumerated() where bar == "1" {
                renderer.fill(CGRect(x: 275 + CGFloat(index) * 10, y: 1000, width: 10, height: 400))
            }
        }
    }

    private static func modules(_ code: String) -> String {
        let odd = ["0001101", "0011001", "0010011", "0111101", "0100011", "0110001", "0101111", "0111011", "0110111", "0001011"]
        let parity = ["LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG", "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL"]
        let digits = code.compactMap(\.wholeNumberValue)
        func inverted(_ text: String) -> String { String(text.map { $0 == "0" ? "1" : "0" }) }
        let left = zip(digits[1 ... 6], parity[digits[0]]).map { digit, set in set == "L" ? odd[digit] : String(inverted(odd[digit]).reversed()) }
        return "101" + left.joined() + "01010" + digits[7 ... 12].map { inverted(odd[$0]) }.joined() + "101"
    }
}
