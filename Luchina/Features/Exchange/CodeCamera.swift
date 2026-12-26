import AVFoundation
import SwiftUI

/// The camera view for codes. iOS asks for access only when the user opens the scanner.
struct CodeCamera: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    let read: (String) -> Void
    @State private var allowed: Bool?

    var body: some View {
        Group {
            if allowed == true, let camera = AVCaptureDevice.default(for: .video) {
                CameraPreview(camera: camera, read: read).accessibilityLabel(app.text("Camera", table: "Exchange"))
            } else if allowed != nil {
                VStack(spacing: 12) {
                    Label(app.text("The camera is not available", table: "Exchange"), systemImage: "camera.fill").font(.headline)
                    Text(app.text("A new iPhone needs the camera on both sides. With an iPhone that you already trust, Connect nearby and SMS still work.", table: "Exchange"))
                        .foregroundStyle(.secondary)
                    if allowed == false {
                        Button(app.text("Open iPhone settings", table: "Exchange")) {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                }.multilineTextAlignment(.center).padding()
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task { allowed = AVCaptureDevice.default(for: .video) == nil ? true : await AVCaptureDevice.requestAccess(for: .video) }
    }
}

private struct CameraPreview: UIViewRepresentable {
    let camera: AVCaptureDevice
    let read: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.preview.session = context.coordinator.session
        view.preview.videoGravity = .resizeAspectFill
        view.clipsToBounds = true
        context.coordinator.read = read
        context.coordinator.start(camera)
        return view
    }

    func updateUIView(_: PreviewView, context: Context) { context.coordinator.read = read }

    static func dismantleUIView(_: PreviewView, coordinator: Coordinator) { coordinator.stop() }

    final class PreviewView: UIView {
        let preview = AVCaptureVideoPreviewLayer()

        override init(frame: CGRect) {
            super.init(frame: frame)
            layer.addSublayer(preview)
        }

        @available(*, unavailable) required init?(coder _: NSCoder) { nil }

        override func layoutSubviews() {
            super.layoutSubviews()
            preview.frame = bounds
        }
    }

    @MainActor final class Coordinator: NSObject, @MainActor AVCaptureMetadataOutputObjectsDelegate {
        /// Only `queue` starts and stops the session, because these calls block their thread.
        nonisolated(unsafe) let session = AVCaptureSession()
        private let queue = DispatchQueue(label: "Luchina.codes")
        var read: (String) -> Void = { _ in }
        private var last: String?

        func start(_ camera: AVCaptureDevice) {
            let output = AVCaptureMetadataOutput()
            guard let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input), session.canAddOutput(output) else { return }
            session.addInput(input)
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
            queue.async { [self] in session.startRunning() }
        }

        func stop() { queue.async { [self] in session.stopRunning() } }

        func metadataOutput(_: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from _: AVCaptureConnection) {
            for case let object as AVMetadataMachineReadableCodeObject in objects {
                guard let text = object.stringValue, text != last else { continue }
                last = text
                read(text)
            }
        }
    }
}
