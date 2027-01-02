import RealityKit
import UIKit

/// Small, deterministic maps. Use the same resources for every pose and camera direction.
@MainActor private enum SurfaceMaps {
    static let weave = texture { x, y in
        let warp = (x / 4 + y / 4).isMultiple(of: 2)
        let thread = (warp ? x : y) % 4
        return [0.78, 0.93, 1, 0.94][thread]
    }

    static let grain = texture { x, y in
        let angle = Float(x) * .pi / 64
        let bend = 1.6 * sin(angle) + 0.6 * sin(angle * 3)
        let rings = sin(Float(y) * .pi / 4 + bend)
        return 0.93 + 0.045 * rings + 0.024 * sin(3 * rings + angle)
    }

    static let brushed = texture { x, y in
        let stripe = Float((y * 71 + y * y * 13 + x / 32) % 29)
        return 0.91 + 0.09 * stripe / 28
    }

    // Vary the width of the reflection as the viewer turns a machined surface.
    static let machining = texture(scalar: true) { x, y in
        let stroke = Float((y * 37 + y * y * 5 + x / 64) % 19)
        return 0.66 + 0.34 * stroke / 18
    }

    static let hide = texture(scalar: true) { x, y in
        let a = Float(x) * .pi / 64, b = Float(y) * .pi / 64
        let fold = sin(17 * a + 4 * cos(7 * b)) * cos(19 * b + 3 * sin(8 * a))
        return 0.86 + 0.14 * fold
    }

    static let white = texture { _, _ in 1 }
    static let whiteScalar = texture(scalar: true) { _, _ in 1 }

    static let penumbra = texture(scalar: true) { x, y in
        let dx = (Float(x) - 63.5) / 63.5
        let dy = (Float(y) - 63.5) / 63.5
        let radiusSquared = dx * dx + dy * dy
        let f = max(0, 1 - radiusSquared)
        // A narrow core at the support and a broad, faint edge share one plane.
        return f * f * (0.42 + 0.58 * f * f * f * f)
    }

    private static func texture(scalar: Bool = false, sample: (Int, Int) -> Float) -> TextureResource? {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(128 * 128 * 4)
        for y in 0 ..< 128 {
            for x in 0 ..< 128 {
                let value = UInt8(clamping: Int((255 * sample(x, y)).rounded()))
                bytes.append(contentsOf: [value, value, value, 255])
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(width: 128, height: 128, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: 512, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }
        return try? TextureResource(image: image, options: .init(semantic: scalar ? .scalar : .color))
    }
}

/// Soft light from all sides, as in a photo studio. A fixed picture gives the same look on each iPhone and iOS version.
@MainActor enum SceneStudio {
    private static var made: EnvironmentResource?

    static func light() async throws -> EnvironmentResource {
        if let made { return made }
        let width = 128, height = 64
        var pixels: [Float] = []
        pixels.reserveCapacity(width * height * 4)
        for y in 0 ..< height {
            let up = cos(.pi * (Float(y) + 0.5) / Float(height)), level = sqrt(1 - up * up)
            for x in 0 ..< width {
                let turn = 2 * .pi * (Float(x) + 0.5) / Float(width)
                // The picture runs from left to right with -Z in the middle, so the first quarter is -X.
                let way = SIMD3(-level * sin(turn), up, level * cos(turn))
                // A light ceiling, a gray floor, one large lamp in front that fills the shadows of the main light, and a cool one behind.
                let room = 0.42 + 0.3 * smooth(up, -0.5, 0.9)
                let lamp = 2.4 * smooth(simd_dot(way, simd_normalize([0.4, 0.8, 0.5])), 0.72, 0.95)
                let back = 0.9 * smooth(simd_dot(way, simd_normalize([-0.7, 0.35, -0.7])), 0.7, 0.95)
                let color = room * SIMD3(1, 0.99, 0.98) + lamp * SIMD3(1, 0.97, 0.93) + back * SIMD3(0.86, 0.94, 1)
                // A bright room keeps the shadows light next to the weaker main light.
                let lit = 1.12 * color
                pixels += [lit.x, lit.y, lit.z, 1]
            }
        }
        guard let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB),
              let provider = CGDataProvider(data: pixels.withUnsafeBytes { Data($0) } as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: width * 16, space: space,
                                  bitmapInfo: [.floatComponents, .byteOrder32Little, .init(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)],
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { throw CocoaError(.coderInvalidValue) }
        let light = try await EnvironmentResource(equirectangular: image)
        made = light
        return light
    }

    /// A faint soft patch under the whole model, so that a mat or a board does not float.
    static func floor() -> UnlitMaterial? {
        let side = 128
        var bytes: [UInt8] = []
        bytes.reserveCapacity(side * side * 4)
        for y in 0 ..< side {
            for x in 0 ..< side {
                let at = SIMD2(Float(x), Float(y)) / Float(side - 1) * 2 - 1
                // A rounded square, so that the patch follows a rectangular mat or board.
                let reach = pow(pow(at.x, 4) + pow(at.y, 4), 0.25)
                let value = UInt8(255 * (1 - smooth(reach, 0.3, 1)))
                bytes += [value, value, value, 255]
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent),
              let falloff = try? TextureResource(image: image, options: .init(semantic: .scalar))
        else { return nil }
        var material = UnlitMaterial(color: .black)
        material.blending = .transparent(opacity: .init(texture: .init(falloff)))
        material.writesDepth = false
        return material
    }

    private static func smooth(_ value: Float, _ low: Float, _ high: Float) -> Float {
        let t = simd_clamp((value - low) / (high - low), 0, 1)
        return t * t * (3 - 2 * t)
    }
}

extension SceneTint {
    func rgb(dark: Bool) -> Int {
        switch self {
        case .porcelain: dark ? 0xDBE4EF : 0xE5EBF2
        case .silver: 0xC6D4E4
        case .graphite: dark ? 0x495D76 : 0x34455B
        case .ink: dark ? 0x304158 : 0x1C2737
        case .slate: dark ? 0x6D87A6 : 0x4E6887
        case .blue: 0x257BC5
        case .sky: 0x8FC8EF
        case .water: 0x63C1CE
        case .teal: 0x258887
        case .amber: 0xFC8122
        case .gold: 0xFFC453
        case .sand: 0xE1C7A6
        case .mat: dark ? 0x5F7088 : 0x8FA9C4
        case .still: dark ? 0x4F6078 : 0xA3B1C1
        case .clay: 0xC87855
        case .sage: 0x73AE92
        case .wood: 0xC68B58
        case .skin: 0xF4C9B0
        case .nail: 0xF8DDD0
        case .helperSkin: 0xE6B08D
        case .grayHair: 0xA4A2A0
        case .chestnut: 0x7A5238
        case .darkHair: 0x4A352B
        case .bone: 0xF5E6CE
        case .fabric: 0x37658C
        case .rubber: dark ? 0x333F51 : 0x202C38
        case .brass: 0xF5B868
        case .aluminum: 0xABBDCF
        case .leather: 0x965535
        case .glass: 0xA5E6F7
        }
    }

    /// Red, green and blue from 0 to 1. With Increase Contrast, pale parts become darker on the light background
    /// and dark parts become lighter on the dark background. The hue and the order of the tints stay the same.
    func color(dark: Bool, contrast: Bool) -> SIMD3<Double> {
        let rgb = rgb(dark: dark)
        let color = SIMD3(Double(rgb >> 16), Double(rgb >> 8 & 255), Double(rgb & 255)) / 255
        guard contrast else { return color }
        let light = Self.luminance(color)
        return color * pow((dark ? max(light, 0.13 + 0.3 * light) : min(light, 0.12 + 0.4 * light)) / light, 1 / 2.2)
    }

    static func luminance(_ color: SIMD3<Double>) -> Double {
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(color.x) + 0.7152 * linear(color.y) + 0.0722 * linear(color.z)
    }

    @MainActor func material(dark: Bool, contrast: Bool) -> PhysicallyBasedMaterial {
        let color = color(dark: dark, contrast: contrast)
        let tint = UIColor(red: color.x, green: color.y, blue: color.z, alpha: 1)
        var surface = PhysicallyBasedMaterial()
        surface.roughness = 0.53
        if SceneRenderer.variant == "plain" { surface.baseColor = .init(tint: tint); return surface }
        var texture: TextureResource?
        switch self {
        case .silver, .brass, .aluminum:
            surface.metallic = self == .brass ? 0.82 : 0.72
            surface.roughness = .init(scale: self == .silver ? 0.29 : 0.45,
                                      texture: SurfaceMaps.machining.map { .init($0) })
            if self == .aluminum { texture = SurfaceMaps.brushed }
        case .fabric:
            texture = SurfaceMaps.weave
            surface.roughness = 0.91
        case .leather:
            surface.roughness = .init(scale: 0.78, texture: SurfaceMaps.hide.map { .init($0) })
            surface.clearcoat = 0.12
            surface.clearcoatRoughness = 0.53
        case .wood:
            texture = SurfaceMaps.grain
            surface.roughness = 0.64
        case .rubber, .sand, .mat, .still, .clay, .sage:
            surface.roughness = 0.85
        case .glass:
            surface.roughness = 0.11
            surface.clearcoat = 0.9
            surface.blending = .transparent(opacity: 0.42)
        case .water:
            surface.roughness = 0.22
            surface.clearcoat = 0.7
        case .porcelain, .amber, .gold:
            surface.clearcoat = 0.27
            surface.clearcoatRoughness = 0.34
        case .graphite, .ink, .slate:
            surface.metallic = 0.23
            surface.roughness = 0.46
        case .bone, .skin, .helperSkin, .grayHair, .chestnut, .darkHair:
            surface.roughness = 0.72
            surface.specular = 0.24
        case .nail:
            surface.roughness = 0.39
            surface.clearcoat = 0.18
            surface.clearcoatRoughness = 0.36
        case .sky, .blue, .teal:
            surface.roughness = 0.61
        }
        switch SceneRenderer.variant {
        case "nocoat": surface.clearcoat = 0.0
        case "notex":
            texture = nil
            surface.roughness = .init(scale: surface.roughness.scale, texture: nil)
        case "even":
            texture = texture ?? SurfaceMaps.white
            surface.roughness.texture = surface.roughness.texture ?? SurfaceMaps.white.map { .init($0) }
        case "slots", "maps":
            texture = texture ?? SurfaceMaps.white
            if surface.roughness.texture == nil {
                surface.roughness = .init(scale: surface.roughness.scale, texture: SurfaceMaps.whiteScalar.map { .init($0) })
            }
            if SceneRenderer.variant == "slots", surface.clearcoat.scale == 0 { surface.clearcoat = 0.001 }
        default: break
        }
        surface.baseColor = .init(tint: tint, texture: texture.map { .init($0) })
        return surface
    }
}

extension SceneDrawing.Contact {
    @MainActor static func material() -> UnlitMaterial? {
        guard let falloff = SurfaceMaps.penumbra else { return nil }
        var material = UnlitMaterial(color: .black)
        material.blending = .transparent(opacity: .init(texture: .init(falloff)))
        material.writesDepth = false
        return material
    }
}
