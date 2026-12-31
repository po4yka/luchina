#if DEBUG
import Foundation

/// Synthetic rooms for tests and previews. They have no data of a real home.
extension RoomParts {
    /// Two rooms from one walk, turned by 30 degrees: a living room of 5 × 4 m and a bedroom of 3 × 4 m to the right of it.
    static let sampleWalk: [RoomParts] = {
        let turn = Double.pi / 6
        func part(_ kind: Part.Kind, _ x: Double, _ y: Double, _ z: Double, _ width: Double, _ height: Double, _ depth: Double = 0,
                  _ angle: Double = 0, parent: UUID? = nil, id: UUID = UUID()) -> Part {
            let place = FloorPoint(x: x, y: z).rotated(turn)
            // The floor of a scan is below the start of the camera.
            return Part(id: id, kind: kind, x: place.x, y: y - 1.4, z: place.y, width: width, height: height, depth: depth, angle: angle + turn, parent: parent)
        }
        func room(_ use: ScannedRoom.Use, left: Double, width: Double, _ extra: (UUID, UUID) -> [Part]) -> RoomParts {
            let (top, right) = (UUID(), UUID())
            let corners = [(left, 0.0), (left + width, 0), (left + width, 4), (left, 4)].map { FloorPoint(x: $0, y: $1).rotated(turn) }
            return RoomParts(use: use, floor: corners, parts: [
                part(.floor, left + width / 2, 0, 2, width, 4),
                part(.surface(.wall), left + width / 2, 1.25, 0, width, 2.5, id: top),
                part(.surface(.wall), left + width, 1.25, 2, 4, 2.5, 0, .pi / 2, id: right),
                part(.surface(.wall), left + width / 2, 1.25, 4, width, 2.5, 0, .pi),
                part(.surface(.wall), left, 1.25, 2, 4, 2.5, 0, -.pi / 2),
            ] + extra(top, right))
        }
        return [
            room(.livingRoom, left: 0, width: 5) { top, right in [
                part(.surface(.window), 2, 1.5, 0, 1.4, 1.2, parent: top),
                part(.surface(.door), 5, 1, 3, 0.9, 2, 0, .pi / 2, parent: right),
                part(.surface(.door), 0, 1, 3, 0.9, 2, 0, -.pi / 2),
                part(.item(.sofa), 2.5, 0.4, 3.4, 2, 0.8, 0.9),
                part(.item(.storage), 4.6, 1, 0.8, 1.2, 2, 0.4, .pi / 2),
                part(.item(.television), 0.2, 1, 1.5, 1.2, 0.7, 0.1, .pi / 2),
            ] },
            room(.bedroom, left: 5, width: 3) { _, _ in [
                part(.surface(.door), 5, 1, 3, 0.9, 2, 0, -.pi / 2),
                part(.item(.bed), 7, 0.25, 1.2, 1.6, 0.5, 2),
            ] },
        ]
    }()
}

extension ScannedRoom {
    /// The rooms of `RoomParts.sampleWalk`.
    static var samples: [ScannedRoom] { rooms(from: RoomParts.sampleWalk) }
}
#endif
