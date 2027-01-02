import AVFoundation
import CoreImage
import Foundation

struct CameraFrame: Sendable {
    let image: CGImage
    private let sample: [UInt8]
    private static let edge = 80

    init(_ image: CGImage) {
        self.image = image
        let side = Self.edge
        var pixels = [UInt8](repeating: 0, count: side * side)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                          bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        sample = drawn ? pixels : []
    }

    func matches(_ other: CameraFrame, regions: [CGRect]) -> Bool {
        guard image.width == other.image.width, image.height == other.image.height,
              !sample.isEmpty, sample.count == other.sample.count else { return false }
        let side = Self.edge
        func changed(_ box: CGRect, tolerance: Int) -> Bool {
            let area = box.applying(CGAffineTransform(scaleX: CGFloat(side), y: CGFloat(side))).integral
                .intersection(CGRect(x: 0, y: 0, width: side, height: side))
            guard !area.isEmpty else { return true }
            var difference = 0
            let budget = Int(area.width * area.height) * tolerance
            for row in Int(area.minY)..<Int(area.maxY) {
                for column in Int(area.minX)..<Int(area.maxX) {
                    let i = row * side + column
                    difference += abs(Int(sample[i]) - Int(other.sample[i]))
                }
                if difference > budget { return true }
            }
            return false
        }
        return !changed(CGRect(x: 0, y: 0, width: 1, height: 1), tolerance: 12)
            && !regions.contains { changed($0, tolerance: 24) }
    }
}

final class CameraFeed: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    enum Failure: Error { case unavailable, denied, interrupted }
    private let queue = DispatchQueue(label: "Luchina.camera.translation", qos: .userInitiated)
    private let session = AVCaptureSession()
    private let context = CIContext(options: [.cacheIntermediates: false])
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var observers: [NSObjectProtocol] = []
    private var continuation: AsyncThrowingStream<CameraFrame, any Error>.Continuation?
    private var lastFrame = -Double.infinity

    func frames() async throws -> AsyncThrowingStream<CameraFrame, any Error> {
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
            throw Failure.unavailable
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure.denied }
        try Task.checkCancellation()
        return AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            queue.async { [self] in
                self.continuation = continuation
                do {
                    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else { throw Failure.unavailable }
                    let input = try AVCaptureDeviceInput(device: device)
                    let output = AVCaptureVideoDataOutput()
                    output.alwaysDiscardsLateVideoFrames = true
                    guard session.canAddInput(input) else { throw Failure.unavailable }
                    session.addInput(input)
                    if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
                    guard session.canAddOutput(output) else { throw Failure.unavailable }
                    session.addOutput(output)
                    output.setSampleBufferDelegate(self, queue: queue)
                    rotation = .init(device: device, previewLayer: nil)
                    let center = NotificationCenter.default
                    observers = [AVCaptureSession.runtimeErrorNotification, AVCaptureSession.wasInterruptedNotification].map { name in
                        center.addObserver(forName: name, object: session, queue: nil) { _ in
                            continuation.finish(throwing: Failure.interrupted)
                        }
                    }
                    session.startRunning()
                    if !session.isRunning { throw Failure.interrupted }
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    func stop() {
        queue.async { [self] in
            continuation?.finish()
            continuation = nil
            for observer in observers { NotificationCenter.default.removeObserver(observer) }
            observers.removeAll()
            session.stopRunning()
            rotation = nil
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        guard let continuation, time - lastFrame >= 0.1, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastFrame = time
        let angle = (rotation?.videoRotationAngleForHorizonLevelCapture ?? 90) - connection.videoRotationAngle
        let turns = (Int((angle / 90).rounded()) % 4 + 4) % 4
        let orientation: [CGImagePropertyOrientation] = [.up, .right, .down, .left]
        let input = CIImage(cvPixelBuffer: buffer).oriented(orientation[turns])
        guard let image = context.createCGImage(input, from: input.extent, format: .BGRA8,
                                                colorSpace: CGColorSpaceCreateDeviceRGB(), deferred: false) else { return }
        continuation.yield(CameraFrame(image))
    }
}
