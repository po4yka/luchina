import Foundation

extension PublicSource {
    @MainActor static let finnishWeather: PublicSource = {
        var feed = URL(string: "https://alerts.fmi.fi/cap/feed/atom_en-GB.xml")!
        #if DEBUG && targetEnvironment(simulator)
        if let address = UserDefaults.standard.string(forKey: "sourceServer"), let url = URL(string: address + "/alerts") { feed = url }
        #endif
        return finnishWeather(feed: feed)
    }()

    static func finnishWeather(feed: URL) -> PublicSource {
        PublicSource(id: "fmi-alerts", publisher: "Finnish Meteorological Institute", region: "FI", feed: feed,
                     page: URL(string: "https://en.ilmatieteenlaitos.fi/warnings")!, license: "CC BY 4.0",
                     licensePage: URL(string: "https://creativecommons.org/licenses/by/4.0/")!,
                     linkDomains: ["fmi.fi", "ilmatieteenlaitos.fi"], limit: Int(alertFeedLimit()))
    }
}

enum AlertGuides {
    static let all = [
        "coldWeather": "extreme-cold", "forestFireWeather": "wildfire-preparation", "hotWeather": "hot-weather",
        "pedestrianSafety": "black-ice", "rain": "flood-warning", "seaIcing": "boating-safety", "seaThunderstorm": "storm-on-water",
        "seaWaterHeight": "storm-surge", "seaWaveHeight": "boating-safety", "seaWind": "boating-safety", "thunderstorm": "lightning",
        "trafficWeather": "black-ice", "uvNote": "sunburn", "wind": "strong-wind",
    ]
}

extension AlertMessage {
    func infos(for language: AppLanguage) -> [AlertInfo] {
        func matching(_ code: String) -> [AlertInfo] {
            infos.filter { Locale.Language(identifier: $0.language).languageCode?.identifier == code }
        }
        let own = matching(language.rawValue)
        if !own.isEmpty { return own }
        let english = matching("en")
        return english.isEmpty ? infos.filter { $0.language == infos.first?.language } : english
    }

    func info(for language: AppLanguage, at date: Date) -> AlertInfo? {
        let own = infos(for: language)
        return own.first { $0.start <= date && date < $0.end } ?? own.first { date < $0.end } ?? own.first
    }
}

enum OfficialAlerts {
    @MainActor static let finland = SourceStore(source: .finnishWeather, read: read)

    @Sendable static func read(data: Data, book: AlertBook?) throws -> AlertBook {
        try addAlerts(book: book, feed: readAlerts(data: data), now: Int64(Date.now.timeIntervalSince1970))
    }
}

extension SourceStore<AlertBook> {
    func list(at date: Date) -> [ListedAlert] {
        copy.map { listAlerts(book: $0.value, now: Int64(date.timeIntervalSince1970)) } ?? []
    }
}

extension ListedAlert: Identifiable {
    public var id: [String] { [alert.message.sender, alert.message.identifier] }
}
