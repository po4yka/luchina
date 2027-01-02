import AppKit
import Metal
import RealityKit

let usage = """
scenes sheet <out.png> <scene,scene> <time,time|key> [-|yaw:elevation[:zoom],...] [size]
scenes skin <scene> [steps] [floor height]
scenes cost <scene>
Add + to a scene name for its comparison state. Set MODE=dark for the dark appearance.
"""

@MainActor final class Studio {
    let renderer: RealityRenderer
    let scene: SceneRenderer
    let texture: any MTLTexture
    let size: Int
    let dark = ProcessInfo.processInfo.environment["MODE"] == "dark"

    init(_ scene: VisualScene, size: Int) async throws {
        self.size = size
        self.scene = try await SceneRenderer(scene)
        renderer = try RealityRenderer()
        renderer.cameraSettings.colorBackground = .color(dark ? CGColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)
            : CGColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1))
        renderer.cameraSettings.antialiasing = .multisample4X
        let stage = self.scene.stage
        for entity in stage.entities { renderer.entities.append(entity) }
        renderer.activeCamera = stage.camera
        let format = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm_srgb, width: size, height: size, mipmapped: false)
        format.usage = [.renderTarget, .shaderRead]
        guard let made = MTLCreateSystemDefaultDevice()?.makeTexture(descriptor: format) else { throw CocoaError(.featureUnsupported) }
        texture = made
    }

    func pose(at time: Float, alternate: Bool, view: SceneViewpoint) {
        scene.render(at: time, view: view, aspect: 1, dark: dark, contrast: false, highlight: false, alternate: alternate, showsJoints: false)
    }

    func draw() async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            do {
                try renderer.updateAndRender(deltaTime: 0.1, cameraOutput: .init(.singleProjection(colorTexture: texture)),
                                             onComplete: { _ in done.resume() })
            } catch { done.resume(throwing: error) }
        }
    }

    func picture() throws -> CGImage {
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        texture.getBytes(&pixels, bytesPerRow: size * 4, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: &pixels, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue), let image = context.makeImage()
        else { throw CocoaError(.fileWriteUnknown) }
        return image
    }
}

@MainActor func parse(_ name: String) throws -> (scene: VisualScene, alternate: Bool) {
    guard let scene = VisualScene(rawValue: name.replacingOccurrences(of: "+", with: "")) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: name]) }
    return (scene, name.hasSuffix("+"))
}

@MainActor func sheet(_ path: String, scenes: String, times: String, views: String, size: Int) async throws {
    var rows: [[CGImage]] = [], labels: [String] = []
    for name in scenes.split(separator: ",").map(String.init) {
        let (scene, alternate) = try parse(name), studio = try await Studio(scene, size: size)
        let positions = times == "key" ? (scene.keyPoses(alternate: alternate) ?? SceneKeyPose.uniform).map(\.position) : times.split(separator: ",").compactMap { Float($0) }
        for text in views.split(separator: ",") {
            let angles = text.split(separator: ":").compactMap { Float($0) }, overview = SceneViewpoint.overview(scene)
            let view = angles.isEmpty ? overview : SceneViewpoint(yaw: angles[0], elevation: angles.count > 1 ? angles[1] : overview.elevation,
                                                                  zoom: angles.count > 2 ? angles[2] : 1)
            var row: [CGImage] = []
            for time in positions {
                studio.pose(at: time, alternate: alternate, view: view)
                for _ in 0 ..< 2 { try await studio.draw() }
                row.append(try studio.picture())
            }
            rows.append(row)
            labels.append(text == "-" ? name : "\(name) \(text)")
        }
    }
    let columns = rows.map(\.count).max() ?? 0
    guard columns > 0, let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(data: nil, width: columns * size, height: rows.count * size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw CocoaError(.fileWriteUnknown) }
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    for (index, row) in rows.enumerated() {
        let low = (rows.count - 1 - index) * size
        for (column, image) in row.enumerated() { context.draw(image, in: CGRect(x: column * size, y: low, width: size, height: size)) }
        (labels[index] as NSString).draw(at: CGPoint(x: 6, y: low + size - 18), withAttributes: [.foregroundColor: NSColor.red, .font: NSFont.systemFont(ofSize: 12)])
    }
    guard let image = context.makeImage(), let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: URL(fileURLWithPath: path))
}

@MainActor func cost(_ scene: VisualScene) async throws {
    func triangles(_ entity: Entity) -> Int {
        let own = (entity as? ModelEntity)?.model?.mesh.contents.models.reduce(0) { sum, model in
            sum + model.parts.reduce(0) { $0 + ($1.triangleIndices?.count ?? 0) / 3 }
        } ?? 0
        return own + entity.children.reduce(0) { $0 + triangles($1) }
    }
    let clock = ContinuousClock(), start = clock.now
    let studio = try await Studio(scene, size: 1024), view = SceneViewpoint.overview(scene)
    studio.pose(at: 0, alternate: false, view: view)
    try await studio.draw()
    let load = clock.now - start, count = 240
    var poses: [Duration] = [], frames: [Duration] = []
    for step in 1 ... count {
        let time = Float(step) / Float(count)
        poses.append(clock.measure { studio.pose(at: time, alternate: false, view: view) })
        let before = clock.now
        try await studio.draw()
        frames.append(clock.now - before)
    }
    func show(_ times: [Duration]) -> String {
        let sorted = times.sorted().map { Double($0.components.attoseconds) / 1e15 + Double($0.components.seconds) * 1000 }
        return String(format: "%.2f ms median, %.2f ms p95", sorted[sorted.count / 2], sorted[sorted.count * 95 / 100])
    }
    print("\(scene.rawValue): \(scene.drawing(at: 0).people.count) people, \(studio.scene.stage.entities.reduce(0) { $0 + triangles($1) }) triangles, load and first frame \(load)")
    print("  pose \(show(poses))\n  frame \(show(frames))")
}

Task { @MainActor in
    let words = Array(CommandLine.arguments.dropFirst())
    do {
        switch (words.first, words.count) {
        case ("sheet", 4...): try await sheet(words[1], scenes: words[2], times: words[3], views: words.count > 4 ? words[4] : "-", size: words.count > 5 ? Int(words[5]) ?? 420 : 420)
        case ("skin", 2...):
            let (scene, alternate) = try parse(words[1])
            try await report(scene, alternate: alternate, steps: words.count > 2 ? max(1, Int(words[2]) ?? 40) : 40, floor: words.count > 3 ? Float(words[3]) ?? 0 : 0)
        case ("cost", 2): try await cost(parse(words[1]).scene)
        default: print(usage); exit(2)
        }
    } catch { print("failed", error); exit(1) }
    exit(0)
}
RunLoop.main.run()
