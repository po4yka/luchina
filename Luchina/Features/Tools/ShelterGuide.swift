import CryptoKit
import Foundation

/// An official page that supports the card. `date` is the date of the page, not of our check.
enum ShelterSource: CaseIterable {
    case ready, cdcInside, cdcFood, fema, bfs, ssk, ssm

    var name: String {
        switch self {
        case .ready: "Ready.gov"
        case .cdcInside: "CDC (Get Inside)"
        case .cdcFood: "CDC (Food and Water)"
        case .fema: "FEMA"
        case .bfs: "BfS"
        case .ssk: "SSK"
        case .ssm: "SSM"
        }
    }

    var country: String {
        switch self {
        case .ready, .cdcInside, .cdcFood, .fema: "US"
        case .bfs, .ssk: "DE"
        case .ssm: "SE"
        }
    }

    var date: String {
        switch self {
        case .ready: "2025-01-07"
        case .cdcInside: "2024-04-15"
        case .cdcFood: "2024-04-15"
        case .fema: "2024-04"
        case .bfs: "2026-11-18"
        case .ssk: "2024-10-10"
        case .ssm: "2025-05-23"
        }
    }

    var url: URL? {
        switch self {
        case .ready: URL(string: "https://www.ready.gov/radiation")
        case .cdcInside: URL(string: "https://www.cdc.gov/radiation-emergencies/response/get-inside.html")
        case .cdcFood: URL(string: "https://www.cdc.gov/radiation-emergencies/safety/food-drinking-water-medicine-safety.html")
        case .fema: URL(string: "https://www.fema.gov/sites/default/files/documents/fema_oet_nuclear-detonation-preparedness-communicating-aftermath_052024.pdf")
        case .bfs: URL(string: "https://www.bfs.de/DE/themen/ion/notfallschutz/verhalten/aufenthalt-haus/aufenthalt-haus_node.html")
        case .ssk: URL(string: "https://ssk.de/en/publikationen/2024/2024-10-10-schutzstrategien-nuklearwaffen")
        case .ssm: URL(string: "https://www.stralsakerhetsmyndigheten.se/omraden/krisberedskap-och-civilt-forsvar/fragor-och-svar-karnvapen/")
        }
    }
}

/// Guide text exists only in the guide languages. Complete the content review in docs/SPECIFICATION.md before you change it.
struct ShelterGuide {
    let english: String
    let russian: String
    let sources: [ShelterSource]

    func text(_ app: AppLocale) -> String {
        app.guides.language == .russian ? russian : english
    }

    /// Identifies the exact card text and its sources. An approval applies only to this text.
    static var digest: String {
        let guides = ShelterPeriod.allCases.map(period) + steps
        let text = guides.flatMap { [$0.english, $0.russian] + $0.sources.map(\.name) } +
            ShelterSource.allCases.flatMap { [$0.name, $0.date, $0.url?.absoluteString ?? ""] }
        return SHA256.hash(data: Data(text.joined(separator: "\n").utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func period(_ period: ShelterPeriod) -> Self {
        switch period {
        case .firstDay: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Stay in the basement or in the middle of the building. The radiation outside is very dangerous in the first 24 hours.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Находитесь в подвале или в середине здания. В первые 24 часа излучение снаружи очень опасно.",
                sources: [.fema, .ready, .cdcInside]
            )
        case .secondDay: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. German guidance recommends staying in a building for the first 24 to 48 hours, and then until you receive other instructions.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. В Германии рекомендуют находиться в здании первые 24–48 часов и дальше, пока не поступят другие указания.",
                sources: [.bfs, .ssk]
            )
        case .later: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Swedish guidance says that shelter can be necessary for several days, depending on how much fallout reached your location.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. В Швеции сообщают, что укрываться может понадобиться несколько суток: это зависит от того, сколько радиоактивных осадков выпало там, где вы находитесь.",
                sources: [.ssm]
            )
        }
    }

    static let steps = [
        ShelterGuide(
            english: "If you are outside, go into the nearest building immediately. Go instead to a basement, an underground garage, a subway station or a multi-story brick or concrete building only if you can safely reach it within a few minutes of the explosion. Radioactive fallout can arrive from 10 minutes after the explosion. Cover your nose and mouth until you are inside. If you are already in a building, do not go outside unless the building is in immediate danger.",
            russian: "Если вы снаружи, немедленно зайдите в ближайшее здание. Идите вместо этого в подвал, подземную парковку, метро или многоэтажное кирпичное либо бетонное здание, только если до них можно безопасно добраться в первые минуты после взрыва. Радиоактивные осадки могут начать выпадать уже через 10 минут после взрыва. Пока вы снаружи, закрывайте нос и рот. Если вы уже в здании, не выходите, если зданию не угрожает непосредственная опасность.",
            sources: [.ready, .cdcInside, .ssk]
        ),
        ShelterGuide(
            english: "Stay in the basement or in the middle of the building, as far as you can from outer walls, windows and the roof.",
            russian: "Оставайтесь в подвале или в середине здания, как можно дальше от наружных стен, окон и крыши.",
            sources: [.cdcInside, .ready]
        ),
        ShelterGuide(
            english: "Close windows and doors. If possible, turn off fans, air conditioning and forced-air heating that bring in air from outside. Keep pets inside.",
            russian: "Закройте окна и двери. По возможности выключите вентиляторы, кондиционер и воздушное отопление, если они подают воздух снаружи. Держите животных внутри.",
            sources: [.ready, .cdcInside]
        ),
        ShelterGuide(
            english: "If you were outside, carefully take off your outer layer of clothing, before you enter the building if you can. Do not shake it and do not delay going inside. Use soap and water to wash skin and hair that were uncovered. If you cannot wash, wipe them with a clean wet cloth, not with household cleaning wipes. Do not touch your eyes, nose or mouth. Put on clean clothing if you can.",
            russian: "Если вы были снаружи, осторожно снимите верхний слой одежды, по возможности до входа в здание. Не встряхивайте её и не задерживайтесь снаружи. Вымойте с мылом кожу и волосы, которые были открыты. Если помыться нельзя, протрите их чистой влажной тканью, но не салфетками для уборки. Не трогайте глаза, нос и рот. По возможности наденьте чистую одежду.",
            sources: [.ready, .cdcInside]
        ),
        ShelterGuide(
            english: "You can eat food and drink bottled or packaged drinks that were already inside the building. If you have no other water, drink tap water. Boiling does not remove radioactive material. Wipe sealed containers that were outside with a damp cloth before you open them. Do not eat garden food, and do not eat or drink anything unsealed that was outside, until the authorities say that it is safe.",
            russian: "Можно есть продукты и пить бутилированные или упакованные напитки, которые уже были в здании. Если другой воды нет, пейте воду из-под крана. Кипячение не удаляет радиоактивные вещества. Герметичную упаковку, которая была снаружи, протрите влажной тканью, прежде чем открыть. Не ешьте продукты с огорода, не ешьте и не пейте ничего, что было снаружи без герметичной упаковки, пока власти не скажут, что это безопасно.",
            sources: [.cdcFood, .ready]
        ),
        ShelterGuide(
            english: "Do not go outside to look for family members. This can expose you and them to dangerous radiation. Do not try to drive away unless the authorities tell you to leave: a car does not protect you enough from radiation.",
            russian: "Не выходите искать родных. Так вы и они можете получить опасную дозу облучения. Не пытайтесь уехать, если власти не велели эвакуироваться: автомобиль недостаточно защищает от излучения.",
            sources: [.cdcInside, .ssk]
        ),
        ShelterGuide(
            english: "Do not leave shelter unless there is an immediate danger, such as fire, a gas leak, building collapse or a serious injury, or the authorities tell you to leave. If danger forces you out, cover your nose and mouth with a mask or cloth and go straight into the nearest safe building. If the authorities tell you to leave, follow their instructions.",
            russian: "Оставайтесь в укрытии. Выходите, только если есть непосредственная опасность (например, пожар, утечка газа, обрушение здания или серьёзная травма) или если власти велят уйти. Если опасность вынуждает выйти, закройте нос и рот маской или тканью и сразу идите в ближайшее безопасное здание. Если уйти велят власти, следуйте их указаниям.",
            sources: [.ready, .cdcInside, .bfs]
        ),
        ShelterGuide(
            english: "Listen to official broadcasts. If other communication fails, use a battery-powered or hand-crank radio. Radiation decreases with time, but this app cannot show whether it is safe to go outside at your location.",
            russian: "Слушайте официальные сообщения. Если другая связь не работает, используйте радио на батарейках или с ручной подзарядкой. Излучение со временем слабеет, но приложение не может показать, безопасно ли выходить там, где вы находитесь.",
            sources: [.ready, .bfs, .ssm]
        ),
    ]
}

/// The review record of the card. To approve the card, the owner sets `ownerApproved` to the date in ShelterReview.json.
struct ShelterReview: Decodable {
    struct Entry: Decodable {
        let vendor: String
        let model: String
        let date: String
        let findings: String
    }

    let content: String
    let checked: String
    let reviews: [Entry]
    let ownerApproved: String?

    static let bundled: Self? = Bundle.main.url(forResource: "ShelterReview", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode(Self.self, from: $0) }

    /// The specification requires models from two vendors and the decision of the owner for the current text.
    var isApproved: Bool {
        ownerApproved != nil && Set(reviews.map(\.vendor)).count >= 2 && content == ShelterGuide.digest
    }

    static var isVisible: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-showUnapprovedShelter") { return true }
        #endif
        return bundled?.isApproved == true
    }
}
