import CoreLocation
import SwiftUI

struct AddressRows: View {
    private struct Query: Equatable {
        let area: String
        let search: String
        let latitude: Double
        let longitude: Double
    }

    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let search: String
    let close: () -> Void
    @State private var found: Result<[AddressIndex.Hit], any Error>?

    var body: some View {
        let start = model.start
        Section {
            if let addresses = area.addresses {
                switch found {
                case nil: ProgressView()
                case .failure: AddressFailure()
                case let .success(hits):
                    if hits.isEmpty {
                        Text(app.text("No such address in the data of this map. Try fewer words, for example only the street.", table: "Navigation"))
                            .foregroundStyle(.secondary).accessibilityIdentifier("address.none")
                    }
                    ForEach(hits) { hit in
                        NavigationLink {
                            if let house = hit.house { AddressView(model: model, area: area, street: hit.street, house: house, close: close) }
                            else { StreetView(model: model, area: area, street: hit.street, close: close) }
                        } label: {
                            DetailLabel(title: app.address(hit.street, hit.house), detail: detail(hit), symbol: hit.house == nil ? "road.lanes" : "house.fill", color: .blue)
                        }
                        .accessibilityIdentifier("address.\(hit.id)")
                    }
                    if hits.count >= AddressIndex.hitLimit {
                        Text(app.text("Only the nearest addresses are here. Add the town or the postal code to find others.", table: "Navigation"))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                AddressNote(date: addresses.date)
            } else if area.addressesFailed {
                AddressFailure()
            } else {
                Text(app.text("This map has no addresses, so the search finds only the places in the list. Look for a newer version of the map.", table: "Navigation"))
                    .foregroundStyle(.secondary).accessibilityIdentifier("address.unavailable")
            }
        } header: { Text(app.text("Addresses", table: "Navigation")) }
            .task(id: Query(area: area.id, search: search, latitude: start.latitude, longitude: start.longitude)) {
                guard let addresses = area.addresses else { return }
                try? await Task.sleep(for: .milliseconds(150))
                guard !Task.isCancelled else { return }
                let search = area.manifest.regions?.contains("GE") == true ? GeorgianNames.query(search) : search
                let result = await Task.detached(priority: .userInitiated) { Result { try addresses.find(search, from: start) } }.value
                if !Task.isCancelled { found = result }
            }
    }

    private func detail(_ hit: AddressIndex.Hit) -> String {
        let town = hit.street.town(app.language)
        return [hit.missing.map { app.text("No. \($0) is not in the data", table: "Navigation") }, [hit.street.code, town].compactMap(\.self).joined(separator: " "),
                app.distance(hit.meters)].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

private struct AddressFailure: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        DetailLabel(title: app.text("The addresses cannot be opened", table: "Navigation"), detail: app.text("Remove this map and download it again.", table: "Maps"),
                    symbol: "exclamationmark.triangle.fill", color: .orange).accessibilityIdentifier("address.failed")
    }
}

private struct AddressNote: View {
    @Environment(\.appLocale) private var app
    let date: String
    var body: some View {
        Text(app.text("Data of \(app.day(date))", table: "Maps") + ". " + app.text("An address can be missing or in a wrong position. The town can be the nearest one in the data.", table: "Navigation"))
            .font(.footnote).foregroundStyle(.secondary).accessibilityIdentifier("address.note")
    }
}

struct StreetView: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let street: Street
    let close: () -> Void
    @State private var houses: Result<[House], any Error>?
    @State private var filter = ""

    var body: some View {
        List {
            AddressActions(model: model, area: area, street: street, house: nil, coordinate: street.coordinate, close: close)
            if let addresses = area.addresses { Section { AddressNote(date: addresses.date) } }
            Section(app.text("House numbers", table: "Navigation")) {
                switch houses {
                case nil: ProgressView()
                case .failure: AddressFailure()
                case let .success(all):
                    let shown = all.filter { filter.isEmpty || $0.number.localizedStandardContains(filter) }
                    if all.isEmpty {
                        Text(app.text("The data has no house numbers here.", table: "Navigation")).foregroundStyle(.secondary)
                    } else if shown.isEmpty {
                        Text(app.text("No. \(filter) is not in the data", table: "Navigation")).foregroundStyle(.secondary)
                    }
                    ForEach(shown) { house in
                        NavigationLink(house.number) { AddressView(model: model, area: area, street: street, house: house, close: close) }
                    }
                }
            }
        }
        .searchable(text: $filter, prompt: app.text("House numbers", table: "Navigation"))
        .navigationTitle(app.address(street, nil))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task {
            let (addresses, street) = (area.addresses, street)
            houses = await Task.detached(priority: .userInitiated) { Result { try addresses?.houses(of: street) ?? [] } }.value
        }
    }
}

struct AddressView: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let street: Street
    let house: House
    let close: () -> Void

    var body: some View {
        List {
            AddressActions(model: model, area: area, street: street, house: house, coordinate: house.coordinate, close: close)
            if let addresses = area.addresses { Section { AddressNote(date: addresses.date) } }
            OriginSection(model: model)
        }
        .navigationTitle(app.address(street, house))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct AddressActions: View {
    @Environment(\.appLocale) private var app
    let model: MapModel
    let area: SavedArea
    let street: Street
    let house: House?
    private var title: String { app.address(street, house) }
    let coordinate: CLLocationCoordinate2D
    let close: () -> Void

    var body: some View {
        let local = [street.name, house?.number, street.town].compactMap(\.self).joined(separator: ", ")
        let translated = [title, street.town(app.language)].compactMap(\.self).joined(separator: ", ")
        DestinationCard(area: area, local: local, translated: translated, coordinate: coordinate)
        Section {
            LabeledContent(app.text("Distance", table: "Maps"), value: app.distance(model.start.meters(to: coordinate)) + " · " + app.direction(model.start.sector(to: coordinate)))
            RouteLink(model: model, area: area, destination: Destination(name: title, coordinate: coordinate), title: app.text("Route to this place", table: "Maps"), close: close)
                .accessibilityIdentifier("address.route")
            Button(app.text("Show on the map", table: "Maps"), systemImage: "map") {
                model.show(coordinate)
                close()
            }.accessibilityIdentifier("address.show")
        }
    }
}

extension AppLocale {
    func address(_ street: Street, _ house: House?) -> String { [street.name(language), house?.number].compactMap(\.self).joined(separator: ", ") }
}
