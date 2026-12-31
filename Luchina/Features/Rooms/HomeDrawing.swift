import SwiftUI

extension HomePlan.Mark.Kind {
    var symbol: String {
        switch self {
        case .exit: "rectangle.portrait.and.arrow.right"
        case .extinguisher: "fire.extinguisher.fill"
        case .gas: "flame.fill"
        case .water: "drop.fill"
        case .electricity: "bolt.fill"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .exit: app.text("Exit from the home", table: "Home")
        case .extinguisher: app.text("Fire extinguisher", table: "Home")
        case .gas: app.text("Gas shutoff", table: "Home")
        case .water: app.text("Water shutoff", table: "Home")
        case .electricity: app.text("Electricity shutoff", table: "Home")
        }
    }
}

/// Draws the plan on the screen and on paper. It shows the entries of the user and adds no route.
@MainActor
struct HomeDrawing {
    struct Colors {
        var ink: UIColor
        var fill: UIColor
        var accent: UIColor
        var paper: UIColor

        static let print = Colors(ink: .black, fill: UIColor(white: 0.95, alpha: 1), accent: UIColor(red: 0, green: 0.25, blue: 0.7, alpha: 1), paper: .white)

        static func screen(_ scheme: ColorScheme) -> Colors {
            let traits = UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light)
            func color(_ value: UIColor) -> UIColor { value.resolvedColor(with: traits) }
            return Colors(ink: color(.label), fill: color(.tertiarySystemFill), accent: color(.systemBlue), paper: color(.secondarySystemGroupedBackground))
        }
    }

    /// One room with its place on the plan. A preview of a single room has numbers at its parts instead of a number in the middle.
    struct Room {
        let number: Int
        let room: ScannedRoom
        let place: HomePlan.Place
    }

    var rooms: [Room]
    var marks: [HomePlan.Mark] = []
    var colors: Colors
    var selected: UUID?
    /// Numbers for the walls or the openings of a single room.
    var labels: [(point: FloorPoint, text: String, strong: Bool)] = []
    var showsNumbers = true
    var textSize: CGFloat = 15
    var locale = Locale.current

    init(_ plan: Household, colors: Colors, selected: UUID? = nil) {
        let home = plan.homePlan
        rooms = (plan.rooms ?? []).enumerated().compactMap { index, room in
            home.place(of: room.id).map { Room(number: index + 1, room: room, place: $0) }
        }
        marks = home.marks
        self.colors = colors
        self.selected = selected
    }

    init(_ room: ScannedRoom, ways: [HomePlan.Way] = [], marks: [HomePlan.Mark] = [], colors: Colors) {
        rooms = [Room(number: 1, room: room, place: HomePlan.Place(room: room.id, ways: ways))]
        self.marks = marks
        self.colors = colors
        showsNumbers = false
    }

    /// The rooms with a margin for the arrows of the ways out.
    var bounds: CGRect {
        let boxes = rooms.map { $0.place.box(of: $0.room) }.map { CGRect(x: $0.start.x, y: $0.start.y, width: $0.end.x - $0.start.x, height: $0.end.y - $0.start.y) }
        guard let first = boxes.first else { return CGRect(x: 0, y: 0, width: 4, height: 3) }
        return boxes.dropFirst().reduce(first) { $0.union($1) }.insetBy(dx: -0.8, dy: -0.8)
    }

    struct Scale {
        let factor: Double
        let offset: CGPoint

        init(_ bounds: CGRect, in rect: CGRect) {
            factor = min(rect.width / bounds.width, rect.height / bounds.height)
            offset = CGPoint(x: rect.midX - bounds.midX * factor, y: rect.midY - bounds.midY * factor)
        }

        func screen(_ point: FloorPoint) -> CGPoint { CGPoint(x: point.x * factor + offset.x, y: point.y * factor + offset.y) }
        func plan(_ point: CGPoint) -> FloorPoint { FloorPoint(x: (point.x - offset.x) / factor, y: (point.y - offset.y) / factor) }
    }

    func room(at point: FloorPoint) -> UUID? {
        rooms.last { $0.room.contains($0.place.local(point, in: $0.room)) }?.room.id
    }

    func draw(in rect: CGRect, bounds: CGRect? = nil, _ context: CGContext) {
        let scale = Scale(bounds ?? self.bounds, in: rect)
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        context.setLineCap(.butt)
        for item in rooms { drawRoom(item, scale, context) }
        // The ways and the text are above all walls, because two rooms can share a wall.
        for item in rooms { drawWays(item, scale, context) }
        if showsNumbers {
            for item in rooms { drawBadge("\(item.number)", at: scale.screen(item.place.point(item.room.middle, in: item.room)), strong: item.room.id == selected, context) }
        }
        for mark in marks {
            guard let id = mark.room, let item = rooms.first(where: { $0.room.id == id }) else { continue }
            drawMark(mark.kind, at: scale.screen(item.place.point(mark.spot, in: item.room)), context)
        }
        for label in labels { drawBadge(label.text, at: scale.screen(label.point), strong: label.strong, context) }
        drawMetre(scale, in: rect, context)
    }

    private func drawRoom(_ item: Room, _ scale: Scale, _ context: CGContext) {
        func point(_ value: FloorPoint) -> CGPoint { scale.screen(item.place.point(value, in: item.room)) }
        let path = CGMutablePath()
        path.addLines(between: item.room.outline.map(point))
        path.closeSubpath()
        context.addPath(path)
        context.setFillColor((item.room.id == selected ? colors.accent.withAlphaComponent(0.2) : colors.fill).cgColor)
        context.fillPath()
        context.setStrokeColor(colors.ink.withAlphaComponent(0.35).cgColor)
        context.setLineWidth(1)
        for thing in item.room.items {
            context.addLines(between: thing.corners.map(point))
            context.closePath()
            context.strokePath()
        }
        func line(_ part: ScannedRoom.Surface, _ width: CGFloat, _ color: UIColor) {
            context.setStrokeColor(color.cgColor)
            context.setLineWidth(width)
            context.strokeLineSegments(between: [point(part.ends.start), point(part.ends.end)])
        }
        for wall in item.room.walls { line(wall, 4, colors.ink) }
        for part in item.room.openings {
            // A gap in the wall. A window keeps two thin lines, and a door gets one.
            line(part, 6, colors.paper)
            switch part.kind {
            case .window:
                line(part, 5, colors.ink)
                line(part, 3, colors.paper)
            case .door: line(part, 1.5, colors.ink)
            case .wall, .opening: break
            }
        }
    }

    private func drawWays(_ item: Room, _ scale: Scale, _ context: CGContext) {
        for way in item.place.ways {
            guard let part = item.room.surfaces.first(where: { $0.id == way.opening }) else { continue }
            let out = item.room.outward(part)
            func point(_ distance: Double) -> CGPoint { scale.screen(item.place.point(part.center + out * distance, in: item.room)) }
            let (start, end) = (point(-0.35), point(0.45))
            let angle = atan2(end.y - start.y, end.x - start.x)
            context.setStrokeColor(colors.accent.cgColor)
            context.setLineWidth(3)
            context.strokeLineSegments(between: [start, end])
            for side in [-0.6, 0.6] {
                let tip = CGPoint(x: end.x - 9 * cos(angle + side), y: end.y - 9 * sin(angle + side))
                context.strokeLineSegments(between: [end, tip])
            }
        }
    }

    private func drawBadge(_ text: String, at point: CGPoint, strong: Bool, _ context: CGContext) {
        let label = NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: textSize, weight: .bold), .foregroundColor: strong ? colors.paper : colors.ink,
        ])
        let size = label.size()
        let side = max(size.width + 8, size.height + 4)
        let box = CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)
        context.setFillColor((strong ? colors.accent : colors.paper).cgColor)
        context.fillEllipse(in: box)
        context.setStrokeColor(colors.ink.cgColor)
        context.setLineWidth(1)
        context.strokeEllipse(in: box)
        label.draw(at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2))
    }

    private func drawMark(_ kind: HomePlan.Mark.Kind, at point: CGPoint, _ context: CGContext) {
        let side = textSize * 1.7
        let box = CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)
        context.addPath(CGPath(roundedRect: box, cornerWidth: 5, cornerHeight: 5, transform: nil))
        context.setFillColor(colors.ink.cgColor)
        context.fillPath()
        let configuration = UIImage.SymbolConfiguration(pointSize: textSize, weight: .semibold)
        guard let image = UIImage(systemName: kind.symbol, withConfiguration: configuration)?.withTintColor(colors.paper, renderingMode: .alwaysOriginal) else { return }
        let fit = min((side - 6) / image.size.width, (side - 6) / image.size.height)
        let size = CGSize(width: image.size.width * fit, height: image.size.height * fit)
        // A PDF draws a tinted symbol as a filled rectangle, so the symbol goes there as pixels.
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.opaque) = (4, false)
        let pixels = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        pixels.draw(in: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height))
    }

    /// A line of one metre in the lower left corner.
    private func drawMetre(_ scale: Scale, in rect: CGRect, _ context: CGContext) {
        let start = CGPoint(x: rect.minX + 10, y: rect.maxY - 8)
        let end = CGPoint(x: start.x + scale.factor, y: start.y)
        context.setStrokeColor(colors.ink.cgColor)
        context.setLineWidth(1.5)
        for (from, to) in [(start, end), (CGPoint(x: start.x, y: start.y - 4), CGPoint(x: start.x, y: start.y + 4)),
                           (CGPoint(x: end.x, y: end.y - 4), CGPoint(x: end.x, y: end.y + 4))] {
            context.strokeLineSegments(between: [from, to])
        }
        let metre = Measurement(value: 1, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(locale))
        NSAttributedString(string: metre, attributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: colors.ink])
            .draw(at: CGPoint(x: end.x + 5, y: end.y - 8))
    }
}

/// The drawing in a list row. The text list next to it has the same data for VoiceOver.
struct HomeCanvas: View {
    @Environment(\.appLocale) private var app
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .body) private var textSize = 15.0
    let make: (HomeDrawing.Colors) -> HomeDrawing
    /// A fixed area, so that the plan does not move below a finger.
    var bounds: CGRect?

    var body: some View {
        Canvas { context, size in
            var drawing = make(.screen(scheme))
            drawing.textSize = min(textSize, 24)
            drawing.locale = app.locale
            context.withCGContext { drawing.draw(in: CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4), bounds: bounds, $0) }
        }
        .accessibilityHidden(true)
    }
}
