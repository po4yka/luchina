import CoreLocation
import Foundation

struct FavoritePlace: Identifiable, Codable, Equatable {
    var id = UUID()
    let areaID: String
    let local: String
    let translated: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
    var valid: Bool {
        CLLocationCoordinate2DIsValid(coordinate) && !local.trimmed.isEmpty && !areaID.isEmpty &&
            [areaID, local, translated].allSatisfy { $0.utf8.count <= 4096 }
    }
}

extension Household {
    var favoritePlacesValid: Bool {
        guard let places = favoritePlaces else { return true }
        return places.count <= 500 && places.allSatisfy(\.valid) && Set(places.map(\.id)).count == places.count
    }
}
