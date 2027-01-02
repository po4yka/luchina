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
}

@Observable @MainActor
final class OfficialAlerts {
    static let shared = OfficialAlerts()

    let source: PublicSource
    private(set) var copy: SourceCopy<AlertBook>?
    private(set) var error: SourceError?
    private(set) var isUnreadable = false
    private var task: Task<Void, Never>?
    private let consents: SourceConsents
    @ObservationIgnored private let client: SourceClient
    @ObservationIgnored private let file: LocalFile<SourceCopy<AlertBook>>

    init(source: PublicSource = .finnishWeather, consents: SourceConsents = .shared, client: SourceClient = SourceClient(),
         file: LocalFile<SourceCopy<AlertBook>> = LocalFile("OfficialAlerts")) {
        self.source = source
        self.consents = consents
        self.client = client
        self.file = file
    }

    var isAllowed: Bool { consents.allows(source) }
    var isUpdating: Bool { task != nil }

    func list(at date: Date) -> [ListedAlert] {
        copy.map { listAlerts(book: $0.value, now: Int64(date.timeIntervalSince1970)) } ?? []
    }

    func load() {
        guard copy == nil else { return }
        do {
            copy = try file.read()
            isUnreadable = false
        } catch { isUnreadable = true }
    }

    func allowAndUpdate() async {
        do { try consents.allow(source) } catch {
            self.error = .notSaved
            return
        }
        await update()
    }

    func stop() {
        task?.cancel()
        task = nil
        error = nil
        do { try consents.withdraw(source) } catch { self.error = .notSaved }
    }

    func update() async {
        guard task == nil else { return }
        load()
        error = nil
        let running = Task { await run() }
        task = running
        await running.value
        if task == running { task = nil }
    }

    func delete() {
        task?.cancel()
        task = nil
        do {
            try file.delete()
            copy = nil
            error = nil
            isUnreadable = false
        } catch { self.error = .notSaved }
    }

    private func run() async {
        do {
            let next = try await client.update(source, copy: copy, consents: consents) { data, book in
                try addAlerts(book: book, feed: readAlerts(data: data), now: Int64(Date.now.timeIntervalSince1970))
            }
            guard !Task.isCancelled, isAllowed else { return }
            do { try file.write(next) } catch { throw SourceError.notSaved }
            copy = next
            isUnreadable = false
        } catch {
            let error = SourceError(error)
            if error != .cancelled, !Task.isCancelled { self.error = error }
        }
    }
}
