import Foundation

/// Stable IDs for local examples. An internal preview is never a guide instruction.
enum VisualScene: String, CaseIterable, Identifiable {
    case height, flashlight, compass, meeting, backpack, apartment, filter, hand, body, pair

    var id: String { rawValue }

    static let examples: [Self] = [.height, .flashlight, .compass]

    static func guideScene(id: String, version: Int, content: String?, step: Int) -> Self? {
        // The only binding is the exact bundled app guide. Never match a replacement by ID alone.
        guard id == "meeting-point", version == 1, content == "c0598d4c77454259", step == 0 else { return nil }
        return .meeting
    }

    var symbol: String {
        switch self {
        case .height: "angle"
        case .flashlight: "flashlight.on.fill"
        case .compass: "safari"
        case .meeting: "mappin.and.ellipse"
        case .backpack: "backpack"
        case .apartment: "house"
        case .filter: "drop"
        case .hand: "hand.raised"
        case .body: "figure.stand"
        case .pair: "person.2"
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .height: app.text("Object height", table: "Visualizations")
        case .flashlight: app.text("Flashlight", table: "Visualizations")
        case .compass: app.text("Compass", table: "Visualizations")
        case .meeting: app.text("Meeting points", table: "Visualizations")
        case .backpack: app.text("Packing a backpack", table: "Visualizations")
        case .apartment: app.text("Apartment", table: "Visualizations")
        case .filter: app.text("Water filter", table: "Visualizations")
        case .hand: app.text("Hand", table: "Visualizations")
        case .body: app.text("Body movement", table: "Visualizations")
        case .pair: app.text("Passing a case", table: "Visualizations")
        }
    }

    func description(_ app: AppLocale) -> String {
        switch self {
        case .height: app.text("This example takes no measurements. The phone points first at the base of the tower, then at the top.", table: "Visualizations")
        case .flashlight: app.text("The lens, reflector, battery and cap move apart.", table: "Visualizations")
        case .compass: app.text("This example does not use the compass sensor. The housing turns while the needle stays still.", table: "Visualizations")
        case .meeting: app.text("The marker at the clock tower lowers and the one at the fountain rises.", table: "Visualizations")
        case .backpack: app.text("A bottle, a radio and a flashlight go into the bag.", table: "Visualizations")
        case .apartment: app.text("The roof lifts and the front walls lower to show the rooms.", table: "Visualizations")
        case .filter: app.text("Drops pass through a cutaway filter. This model cannot show if the water is safe.", table: "Visualizations")
        case .hand: app.text("The fingers curl and the thumb moves across them.", table: "Visualizations")
        case .body: app.text("The knees bend and the arms move forward.", table: "Visualizations")
        case .pair: app.text("Two people pass a case from one to the other.", table: "Visualizations")
        }
    }

    func drawing(at progress: Float) -> SceneDrawing {
        var drawing = SceneDrawing()
        let p = progress.isFinite ? min(max(0, progress), 1) : 0
        let t = p * p * (3 - 2 * p)
        switch self {
        case .height: drawing.height(t)
        case .flashlight: drawing.flashlight(t)
        case .compass: drawing.compass(t)
        case .meeting: drawing.meeting(t)
        case .backpack: drawing.backpack(t)
        case .apartment: drawing.apartment(t)
        case .filter: drawing.filter(t)
        case .hand: drawing.hand(t)
        case .body: drawing.body(t)
        case .pair: drawing.pair(t)
        }
        return drawing
    }
}
