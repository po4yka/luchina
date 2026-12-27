import RealityKit
import simd
import SwiftUI
import UIKit

struct SceneViewpoint: Equatable {
    var yaw: Float
    var elevation: Float
    var zoom: Float = 1

    static func overview(_ scene: VisualScene) -> Self {
        let angles: (Float, Float) = switch scene {
        case .height: (-0.42, 0.24)
        case .compass: (0, 1.08)
        case .flashlight: (-0.58, 0.37)
        case .apartment, .meeting: (0.47, 0.68)
        case .backpack: (0.41, 0.36)
        case .hand: (0.39, 0.23)
        case .body: (0.74, 0.17)
        case .pair, .filter: (0.24, 0.19)
        }
        return Self(yaw: angles.0, elevation: angles.1)
    }

    var direction: V3 {
        [sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation)]
    }

    func magnified(by factor: Float) -> Self {
        var copy = self
        copy.zoom = min(3, max(0.75, zoom * factor))
        return copy
    }
}

private extension SceneTint {
    @MainActor func material(dark: Bool) -> SimpleMaterial {
        // Keep a colored edge on pale objects and lift the dark finishes in low light.
        let rgb: Int = switch self {
        case .porcelain: dark ? 0xD6DFEA : 0xE6EBEF
        case .silver: 0xADBDCF
        case .graphite: dark ? 0x51627A : 0x39475C
        case .ink: dark ? 0x38485F : 0x1E2836
        case .slate: dark ? 0x738BA4 : 0x506984
        case .blue: 0x397EBB
        case .sky: 0x8EC4ED
        case .water: 0x83C5CC
        case .teal: 0x318989
        case .amber: 0xF38721
        case .gold: 0xFFBE48
        case .sand: 0xDECDB1
        case .clay: 0xC77C62
        case .sage: 0x81AC98
        case .wood: 0xA57550
        }
        let color = UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
                            blue: CGFloat(rgb & 255) / 255, alpha: 1)
        return SimpleMaterial(color: color, roughness: 0.68, isMetallic: self == .silver)
    }
}

/// Fit the whole motion once. The composition must stay still while the model moves.
struct SceneLayout {
    private(set) var bounds = BoundingBox()
    private(set) var moving = Set<Int>()

    init(_ scene: VisualScene) {
        let start = scene.drawing(at: 0).parts
        for frame in 0 ... 8 {
            let parts = frame == 0 ? start : scene.drawing(at: Float(frame) / 8).parts
            for (index, part) in parts.enumerated() {
                let initial = start[index]
                if initial.center != part.center || initial.size != part.size || initial.rotation.vector != part.rotation.vector {
                    moving.insert(index)
                }
                let m = simd_float3x3(part.rotation)
                let half = (abs(m.columns.0) * part.size.x + abs(m.columns.1) * part.size.y + abs(m.columns.2) * part.size.z) * 0.5
                bounds.formUnion(part.center - half)
                bounds.formUnion(part.center + half)
            }
        }
    }
}

/// One instance per visible example. Update transforms in place. Never start an AR session.
@MainActor final class SceneRenderer {
    private let camera = Entity()
    private let model = Entity()
    private var nodes: [ModelEntity] = []
    private var baseSizes: [V3] = []
    private var materials: [SceneTint: SimpleMaterial] = [:]
    private var colors: [SceneTint] = []
    private var darkMode: Bool?
    private var view: SceneViewpoint?
    private var ratio: Float = 0
    private let layout: SceneLayout

    init(_ scene: VisualScene) {
        layout = SceneLayout(scene)
    }

    func install(in content: inout RealityViewCameraContent) {
        content.camera = .virtual
        let key = DirectionalLight()
        key.light.intensity = 1450
        key.look(at: .zero, from: [-3, 6, 4], relativeTo: nil)
        content.add(key)
        content.add(camera)
        content.add(model)
    }

    func render(_ scene: VisualScene, at time: Float, view: SceneViewpoint, aspect: Float, dark: Bool, highlight: Bool) {
        let drawing = scene.drawing(at: time)
        let changed = darkMode != dark
        if changed {
            darkMode = dark
            materials = Dictionary(uniqueKeysWithValues: SceneTint.allCases.map { ($0, $0.material(dark: dark)) })
        }
        if nodes.isEmpty { build(drawing) }
        for (index, part) in drawing.parts.enumerated() {
            let node = nodes[index]
            let transform = Transform(scale: part.size / baseSizes[index], rotation: part.rotation, translation: part.center)
            if node.transform != transform { node.transform = transform }
            let tint: SceneTint = highlight ? (layout.moving.contains(index) ? .amber : dark ? .ink : .silver) : part.tint
            if changed || colors[index] != tint, let material = materials[tint] {
                node.model?.materials = [material]
                colors[index] = tint
            }
        }
        if self.view != view || ratio != aspect {
            self.view = view
            ratio = aspect
            frame(view, aspect: aspect)
        }
    }

    private func build(_ drawing: SceneDrawing) {
        let sphere = MeshResource.generateSphere(radius: 0.5)
        let tube = MeshResource.generateCylinder(height: 1, radius: 0.5)
        let cube = MeshResource.generateBox(size: 1)
        for part in drawing.parts {
            let mesh: MeshResource
            var original = V3(repeating: 1)
            switch part.shape {
            case .ball: mesh = sphere
            case .cylinder: mesh = tube
            case .box(let radius) where radius > 0:
                original = part.size
                mesh = .generateBox(size: original, cornerRadius: radius)
            case .box: mesh = cube
            }
            let node = ModelEntity(mesh: mesh, materials: [])
            model.addChild(node)
            nodes.append(node)
            baseSizes.append(original)
            colors.append(part.tint)
        }
    }

    private func frame(_ view: SceneViewpoint, aspect: Float) {
        let bounds = layout.bounds
        let target = bounds.center
        let direction = view.direction
        let right = simd_normalize(simd_cross([0, 1, 0], direction))
        let up = simd_cross(direction, right)
        let width = simd_dot(abs(right), bounds.extents)
        let height = simd_dot(abs(up), bounds.extents)
        var lens = OrthographicCameraComponent()
        lens.scaleDirection = .vertical
        // RealityKit specifies the distance from the axis to the edge of the view.
        let halfSpan = max(height, width / max(0.1, aspect)) / 2
        lens.scale = halfSpan * 1.08 / view.zoom
        camera.components.set(lens)
        camera.look(at: target, from: target + direction * 8, relativeTo: nil)
    }
}
