import SwiftUI

struct RoomSketch {
    let room: ScannedRoom

    func image(width: CGFloat) -> UIImage {
        let margin: CGFloat = 24
        let size = room.size
        let scale = (width - margin * 2) / CGFloat(max(size.x, size.y, 0.1))
        let canvas = CGSize(width: CGFloat(size.x) * scale + margin * 2, height: CGFloat(size.y) * scale + margin * 2)
        func place(_ point: FloorPoint) -> CGPoint { CGPoint(x: CGFloat(point.x) * scale + margin, y: CGFloat(point.y) * scale + margin) }
        func path(_ points: [FloorPoint]) -> UIBezierPath {
            let path = UIBezierPath()
            for (index, point) in points.enumerated() { if index == 0 { path.move(to: place(point)) } else { path.addLine(to: place(point)) } }
            return path
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: canvas, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: canvas))
            for item in room.items {
                let box = path(item.corners)
                box.close()
                UIColor(white: 0.88, alpha: 1).setFill()
                UIColor(white: 0.5, alpha: 1).setStroke()
                box.fill()
                box.stroke()
            }
            for part in room.walls + room.openings {
                let line = path([part.ends.start, part.ends.end])
                let color: UIColor = switch part.kind {
                case .wall: .black
                case .window: .systemBlue
                case .door, .opening: .systemOrange
                }
                color.setStroke()
                line.lineWidth = part.kind == .wall ? 8 : 10
                line.stroke()
            }
        }
    }
}

extension ScannedRoom {
    func origin(_ app: AppLocale) -> String {
        let day = app.timestamp(date)
        return source == .scan ? app.text("Measured with the iPhone on \(day)", table: "Belongings") : app.text("Drawn by hand on \(day)", table: "Belongings")
    }
}
