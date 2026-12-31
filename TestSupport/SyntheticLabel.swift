import CoreImage.CIFilterBuiltins
import UIKit

/// Draws a package label with the number of an EAN-13 barcode in a QR code. It is not a real product.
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
            // The simulator cannot create the barcode detector of Vision. The app then reads QR codes in another way.
            let filter = CIFilter.qrCodeGenerator()
            filter.message = Data(code.utf8)
            guard let output = filter.outputImage, let image = CIContext().createCGImage(output, from: output.extent) else { return }
            renderer.cgContext.interpolationQuality = .none
            UIImage(cgImage: image).draw(in: CGRect(x: 520, y: 950, width: 460, height: 460))
        }
    }
}
