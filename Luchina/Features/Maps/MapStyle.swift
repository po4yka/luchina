import SwiftUI

/// Fills `MapStyle.json`. The style uses the Protomaps schema and has no address of a server.
enum MapStyle {
    private static let light = [
        "background": "#dfe5ea", "earth": "#f4f2ec", "built": "#eae6dd", "green": "#d3e6c6", "bare": "#e6e3dc", "hospital": "#f7dcdc", "water": "#9ccbe8",
        "casing": "#b9b2a4", "road": "#ffffff", "major": "#fbe3a1", "highway": "#f5b56b", "path": "#8a5a2b", "rail": "#8c8c96", "building": "#d8d1c4",
        "border": "#8f7aa8", "text": "#1c1c1e", "quiet": "#55555c", "waterText": "#1d5c86", "halo": "#ffffff", "accent": "#0a63d8",
    ]
    private static let dark = [
        "background": "#101418", "earth": "#1d2024", "built": "#26292e", "green": "#1f3226", "bare": "#2c2d30", "hospital": "#432629", "water": "#1c4058",
        "casing": "#0c0e10", "road": "#4b5057", "major": "#6e6238", "highway": "#91602a", "path": "#c39a6b", "rail": "#6b6b76", "building": "#33373d",
        "border": "#9d8bb5", "text": "#f2f2f7", "quiet": "#b4b4bd", "waterText": "#8ec5ea", "halo": "#101418", "accent": "#5aa9ff",
    ]

    /// - Parameter glyphs: `nil` makes a map without text.
    static func json(tiles: URL, glyphs: String?, images: URL? = nil, language: AppLanguage, isDark: Bool) throws -> String {
        guard let url = Bundle.main.url(forResource: "MapStyle", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        var text = try String(contentsOf: url, encoding: .utf8)
        // The dark streets have too little contrast on the images.
        var values = (isDark && images == nil ? dark : light).mapValues { "\"\($0)\"" }
        values["tiles"] = try quoted("pmtiles://" + tiles.absoluteString)
        values["glyphs"] = try quoted(glyphs ?? "")
        values["font"] = try quoted(MapGlyphs.font)
        values["name"] = #"["coalesce", ["get", "name:\#(language.rawValue)"], ["get", "name"], ""]"#
        for (key, value) in values { text = text.replacingOccurrences(of: "\"@\(key)\"", with: value) }
        if let images { text = try withImages(text, images) }
        return glyphs == nil ? try withoutText(text) : text
    }

    /// The images cover the colors of the ground. Streets, buildings and names stay on top, because an image of 10 m does not show them.
    private static func withImages(_ text: String, _ tiles: URL) throws -> String {
        guard var style = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
              var sources = style["sources"] as? [String: Any], var layers = style["layers"] as? [[String: Any]],
              let water = layers.firstIndex(where: { $0["id"] as? String == "water" }),
              let runways = layers.firstIndex(where: { $0["id"] as? String == "runways" }),
              let paths = layers.firstIndex(where: { $0["id"] as? String == "paths" }) else { throw CocoaError(.fileReadCorruptFile) }
        sources["images"] = ["type": "raster", "url": "pmtiles://" + tiles.absoluteString, "tileSize": 512]
        // The ground of an airport would cover its image.
        layers[runways]["filter"] = ["in", ["get", "kind"], ["literal", ["runway", "taxiway"]]]
        var casing = layers[paths]
        casing["id"] = "paths-casing"
        casing["paint"] = ["line-color": "#ffffff", "line-width": ["interpolate", ["exponential", 1.5], ["zoom"], 12, 2.4, 18, 8]]
        layers.insert(casing, at: paths)
        layers.insert(["id": "images", "type": "raster", "source": "images"], at: water + 1)
        (style["sources"], style["layers"]) = (sources, layers)
        return try String(decoding: JSONSerialization.data(withJSONObject: style, options: .withoutEscapingSlashes), as: UTF8.self)
    }

    /// The library shows no icon of a symbol if its letters are missing.
    private static func withoutText(_ text: String) throws -> String {
        var style = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] ?? [:]
        style["glyphs"] = nil
        style["layers"] = (style["layers"] as? [[String: Any]])?.compactMap { layer -> [String: Any]? in
            guard let layout = layer["layout"] as? [String: Any], layout["text-field"] != nil else { return layer }
            guard layout["icon-image"] != nil else { return nil }
            return layer.mapValues { ($0 as? [String: Any])?.filter { !$0.key.hasPrefix("text-") } ?? $0 }
        }
        return try String(decoding: JSONSerialization.data(withJSONObject: style), as: UTF8.self)
    }

    private static func quoted(_ text: String) throws -> String {
        String(decoding: try JSONEncoder().encode(text), as: UTF8.self)
    }
}

extension PlaceKind {
    var symbol: String {
        switch self {
        case .hospital: "cross.fill"
        case .clinic: "stethoscope"
        case .pharmacy: "pills.fill"
        case .water: "drop.fill"
        case .police: "shield.fill"
        case .fire: "flame.fill"
        case .fuel: "fuelpump.fill"
        case .shop: "cart.fill"
        case .transport: "bus.fill"
        }
    }

    var color: UIColor {
        switch self {
        case .hospital: .systemRed
        case .clinic: .systemPink
        case .pharmacy: UIColor(red: 0.05, green: 0.5, blue: 0.25, alpha: 1)
        case .water: UIColor(red: 0, green: 0.4, blue: 0.75, alpha: 1)
        case .police: .systemIndigo
        case .fire: UIColor(red: 0.8, green: 0.3, blue: 0, alpha: 1)
        case .fuel: .brown
        case .shop: .purple
        case .transport: .darkGray
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .hospital: app.text("Hospitals", table: "Maps")
        case .clinic: app.text("Clinics and doctors", table: "Maps")
        case .pharmacy: app.text("Pharmacies", table: "Maps")
        case .water: app.text("Water points", table: "Maps")
        case .police: app.text("Police", table: "Maps")
        case .fire: app.text("Fire stations", table: "Maps")
        case .fuel: app.text("Fuel", table: "Maps")
        case .shop: app.text("Food shops", table: "Maps")
        case .transport: app.text("Transport", table: "Maps")
        }
    }

    /// The name of one place without its own name.
    func single(_ app: AppLocale) -> String {
        switch self {
        case .hospital: app.text("Hospital", table: "Maps")
        case .clinic: app.text("Clinic or doctor", table: "Maps")
        case .pharmacy: app.text("Pharmacy", table: "Maps")
        case .water: app.text("Water point", table: "Maps")
        case .police: app.text("Police", table: "Maps")
        case .fire: app.text("Fire station", table: "Maps")
        case .fuel: app.text("Fuel station", table: "Maps")
        case .shop: app.text("Food shop", table: "Maps")
        case .transport: app.text("Station or stop", table: "Maps")
        }
    }
}
