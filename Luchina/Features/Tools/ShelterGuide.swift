import CryptoKit
import Foundation

/// An official page that supports the card. `date` is the date of the page, not of our check. The ICRP page has no date.
enum ShelterSource: CaseIterable {
    case ready, cdcInside, cdcFood, fema, icrp, epa, bfs, ssk, ssm

    var name: String {
        switch self {
        case .ready: "Ready.gov"
        case .cdcInside: "CDC (Get Inside)"
        case .cdcFood: "CDC (Food and Water)"
        case .fema: "FEMA"
        case .icrp: "ICRP"
        case .epa: "EPA"
        case .bfs: "BfS"
        case .ssk: "SSK"
        case .ssm: "SSM"
        }
    }

    var country: String {
        switch self {
        case .ready, .cdcInside, .cdcFood, .fema, .epa: "US"
        case .icrp: "001"
        case .bfs, .ssk: "DE"
        case .ssm: "SE"
        }
    }

    var date: String? {
        switch self {
        case .ready: "2025-01-07"
        case .cdcInside: "2024-04-15"
        case .cdcFood: "2024-04-15"
        case .fema: "2024-04"
        case .icrp: nil
        case .epa: "2026-02-18"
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
        case .icrp: URL(string: "https://www.icrp.org/page.asp?id=611")
        case .epa: URL(string: "https://www.epa.gov/emergencies-iaq/power-outages-and-indoor-air-quality-iaq")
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

    /// Identifies the card, its sources, the period limits and the interface text in each language.
    /// An approval applies only to this content.
    static let digest: String = {
        let guides = ShelterPeriod.allCases.map(period) + steps
        let text = guides.flatMap { [$0.english, $0.russian] + $0.sources.map(\.name) } +
            ShelterSource.allCases.flatMap { [$0.name, $0.country, $0.date ?? "", $0.url?.absoluteString ?? ""] } +
            ShelterPeriod.allCases.map { String($0.end ?? 0) } +
            AppLanguage.allCases.flatMap(interface)
        return SHA256.hash(data: Data(text.joined(separator: "\n").utf8)).map { String(format: "%02x", $0) }.joined()
    }()

    /// Reads each entry of the compiled catalog, so a new or changed warning also changes the digest.
    static func interface(_ language: AppLanguage) -> [String] {
        let strings = Bundle.main.url(forResource: "Shelter", withExtension: "strings", subdirectory: nil, localization: language.rawValue)
            .flatMap { try? NSDictionary(contentsOf: $0, error: ()) as? [String: String] } ?? [:]
        return [language.rawValue] + strings.sorted { $0.key < $1.key }.flatMap { [$0.key, $0.value] }
    }

    static func period(_ period: ShelterPeriod) -> Self {
        switch period {
        case .firstDay: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Leave earlier only if there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness. Stay in the basement or in the middle of the building. The radiation outside is very dangerous in the first 24 hours. It can stay dangerous after that.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Не выходите раньше, если нет непосредственной опасности, например пожара, утечки газа, обрушения здания или угрожающей жизни травмы или болезни. Находитесь в подвале или в середине здания. В первые 24 часа излучение снаружи очень опасно. Оно может оставаться опасным и позже.",
                sources: [.fema, .ready, .cdcInside, .ssk]
            )
        case .secondDay: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Leave earlier only if there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness. German guidance recommends staying in a building for the first 24 to 48 hours, and then until you receive other instructions. Radiation outside can still be dangerous.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Не выходите раньше, если нет непосредственной опасности, например пожара, утечки газа, обрушения здания или угрожающей жизни травмы или болезни. В Германии рекомендуют находиться в здании первые 24–48 часов и дальше, пока не поступят другие указания. Излучение снаружи всё ещё может быть опасным.",
                sources: [.bfs, .ssk]
            )
        case .later: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Leave earlier only if there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness. The Swedish radiation safety authority says that shelter can be necessary for several days, depending on how much fallout reached your location. In some areas, radiation can stay harmful for days or weeks.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Не выходите раньше, если нет непосредственной опасности, например пожара, утечки газа, обрушения здания или угрожающей жизни травмы или болезни. В рекомендациях шведского ведомства по радиационной безопасности сказано, что, возможно, придётся укрываться несколько суток: это зависит от того, сколько радиоактивных осадков выпало там, где вы находитесь. В некоторых районах излучение может оставаться вредным несколько дней или недель.",
                sources: [.ssm, .ssk, .ready]
            )
        }
    }

    static let steps = [
        ShelterGuide(
            english: "If the shock wave has already passed, start with the next step. If it has not passed, take cover behind anything that can protect you. If you are outside, lie face down. If you are inside, get down on the floor away from windows and doors, under something sturdy if you can. Cover your face and head. After the shock wave passes, go to the next step immediately.",
            russian: "Если ударная волна уже прошла, начните со следующего шага. Если ещё нет, укройтесь за любым предметом, который может вас защитить. Если вы снаружи, лягте лицом вниз. Если вы в здании, лягте на пол подальше от окон и дверей, по возможности под что-нибудь прочное. Закройте лицо и голову. Когда ударная волна пройдёт, сразу переходите к следующему шагу.",
            sources: [.ready, .icrp]
        ),
        ShelterGuide(
            english: "If you are outside or in a vehicle, go inside immediately. If you can safely reach a basement, an underground garage, a subway station or a multi-story brick or concrete building within a few minutes of the explosion, go there. If you cannot, go into the nearest building. Radioactive fallout can arrive a few minutes after the explosion. Cover your nose and mouth until you are inside. If you are already in a building, stay inside unless there is an immediate danger or the authorities tell you to leave.",
            russian: "Если вы снаружи или в машине, немедленно укройтесь в здании. Если в первые минуты после взрыва можно безопасно добраться до подвала, подземной парковки, метро или многоэтажного кирпичного либо бетонного здания, идите туда. Если нельзя, зайдите в ближайшее здание. Радиоактивные осадки могут начать выпадать уже через несколько минут после взрыва. Пока вы снаружи, закрывайте нос и рот. Если вы уже в здании, оставайтесь внутри. Не выходите, если нет непосредственной опасности и власти не велели уйти.",
            sources: [.ready, .cdcInside, .ssk]
        ),
        ShelterGuide(
            english: "Stay in the basement or in the middle of the building, as far as you can from outer walls, windows and the roof. Give children and pregnant women the most protected places.",
            russian: "Оставайтесь в подвале или в середине здания, как можно дальше от наружных стен, окон и крыши. Самые защищённые места отдайте детям и беременным.",
            sources: [.cdcInside, .ready, .icrp]
        ),
        ShelterGuide(
            english: "Close windows and doors. If possible, turn off fans, air conditioning and forced-air heating that bring in air from outside. Close a fireplace damper only if the fire is out and the ashes are cold. If the ashes are still warm, keep the damper open, because poisonous gases can collect inside. Do not use a barbecue or a camp stove inside, do not heat rooms with a gas stove or oven, do not use a gas heater in a closed or poorly ventilated room or where people sleep, and do not run a car engine in a garage. Do not use a fuel generator inside, in a garage, on a balcony or near doors, vents or windows. Keep pets inside.",
            russian: "Закройте окна и двери. По возможности выключите вентиляторы, кондиционер и воздушное отопление, если они подают воздух снаружи. Закрывайте заслонку камина, только если огонь погас и зола остыла. Если зола ещё тёплая, оставьте заслонку открытой: в помещении могут скопиться ядовитые газы. Не пользуйтесь внутри мангалом и походной горелкой, не обогревайте комнаты газовой плитой или духовкой, не включайте газовый обогреватель в закрытой или плохо проветриваемой комнате и там, где спят, и не запускайте двигатель машины в гараже. Не включайте топливный генератор внутри, в гараже, на балконе и рядом с дверями, вентиляцией или окнами. Держите домашних животных внутри.",
            sources: [.ready, .cdcInside, .epa]
        ),
        ShelterGuide(
            english: "If you were outside, carefully take off your outer layer of clothing, before you enter the building if you can. Take off your shoes at the entrance. Do not shake the clothing and do not delay going inside. Put the clothing and shoes in a plastic bag, close it and keep it away from people and pets. Use soap and water to wash skin and hair that were uncovered. If you cannot wash, wipe them with a clean wet cloth, not with household cleaning wipes. Do not touch your eyes, nose or mouth. Put on clean clothing if you can.",
            russian: "Если вы были снаружи, осторожно снимите верхний слой одежды, по возможности до входа в здание. Обувь снимите у входа. Не встряхивайте одежду и не задерживайтесь снаружи. Положите одежду и обувь в пластиковый пакет, закройте его и держите подальше от людей и животных. Вымойте с мылом кожу и волосы, которые были открыты. Если помыться не получается, протрите их чистой влажной тканью. Не используйте чистящие салфетки для дома. Не трогайте глаза, нос и рот. По возможности наденьте чистую одежду.",
            sources: [.ready, .cdcInside, .fema, .bfs, .ssk]
        ),
        ShelterGuide(
            english: "You can eat food and drink bottled or packaged drinks that were already inside the building. Do not go outside for food or water in the first 24 hours. If you run out of drinks, use the water in a water heater or a toilet tank, not the bowl. If you have no other water, drink tap water so that you do not become dehydrated. After the first 24 hours, if you have nothing left and cannot survive without food or water, listen for official instructions first. If there are none, go out only for food or water, and for as short a time as possible. Boiling does not remove radioactive material. If you already have sealed containers that were outside, wipe them with a damp cloth before you open them. Do not pick or eat garden food, and do not eat or drink anything unsealed that was outside, until the authorities say that it is safe.",
            russian: "Можно есть продукты и пить бутилированные или упакованные напитки, которые уже были в здании. В первые 24 часа не выходите за едой или водой. Если напитки закончились, используйте воду из водонагревателя или сливного бачка, но не из унитаза. Если другой воды нет, пейте воду из-под крана, чтобы не допустить обезвоживания. Если после первых 24 часов ничего не осталось и без еды или воды не выжить, сначала узнайте, нет ли официальных указаний. Если их нет, выходите только за едой или водой и на как можно более короткое время. Кипячение не удаляет радиоактивные вещества. Если у вас уже есть герметичная упаковка, которая была снаружи, протрите её влажной тканью, прежде чем открыть. Не собирайте и не ешьте ничего с огорода или из сада, не ешьте и не пейте ничего, что было снаружи без герметичной упаковки, пока власти не скажут, что это безопасно.",
            sources: [.cdcFood, .ready, .icrp]
        ),
        ShelterGuide(
            english: "Do not go outside to look for family members. This can expose you and them to dangerous radiation. Do not try to leave the area on your own, on foot or by car, unless the authorities tell you to leave. A car does not protect you enough from radiation.",
            russian: "Не выходите искать родных. Так вы и они можете получить опасную дозу облучения. Не пытайтесь самостоятельно покинуть район, пешком или на машине, если власти не велели уйти. Автомобиль недостаточно защищает от излучения.",
            sources: [.cdcInside, .ssk, .bfs]
        ),
        ShelterGuide(
            english: "Do not leave shelter unless there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness, or the authorities tell you that you can or must leave. If you must go outside, cover your nose and mouth with an FFP2 or FFP3 mask if you have one, or with a cloth. Stay outside for as short a time as possible. When you come back, take off your shoes and outer clothing and wash uncovered skin. If the building is in danger, go straight into the nearest building that is not in danger. If the authorities tell you to leave, follow their instructions.",
            russian: "Не выходите из укрытия, если нет непосредственной опасности (например, пожара, утечки газа, обрушения здания, угрожающей жизни травмы или болезни) и власти не сообщили, что можно или нужно уйти. Если выйти необходимо, закройте нос и рот маской FFP2 или FFP3, если она есть, или тканью. Проводите снаружи как можно меньше времени. Когда вернётесь, снимите обувь и верхнюю одежду и вымойте открытую кожу. Если опасность угрожает зданию, сразу идите в ближайшее безопасное здание. Если уйти велят власти, следуйте их указаниям.",
            sources: [.ready, .cdcInside, .fema, .icrp, .bfs, .ssk]
        ),
        ShelterGuide(
            english: "Call the emergency number for medical help only if a person's life is in danger. Help can take longer than usual. Do not go to a hospital unless a person's life is in danger. Give first aid for other injuries in the shelter.",
            russian: "За медицинской помощью звоните в экстренную службу, только если жизнь человека в опасности. Помощь может прийти позже, чем обычно. Не отправляйтесь в больницу, если жизни ничего не угрожает. При других травмах оказывайте первую помощь в укрытии.",
            sources: [.icrp]
        ),
        ShelterGuide(
            english: "Listen to official broadcasts. If other communication fails, use a battery-powered or hand-crank radio. If you receive no instructions, stay inside unless life is in danger. You may have to shelter for several days. Radiation decreases with time, but this app cannot show whether it is safe to go outside at your location.",
            russian: "Слушайте официальные сообщения. Если другая связь не работает, используйте радио на батарейках или с ручной подзарядкой. Если никаких указаний нет, оставайтесь внутри и не выходите, если нет угрозы жизни. Возможно, укрываться придётся несколько дней. Излучение со временем слабеет, но приложение не может показать, безопасно ли выходить там, где вы находитесь.",
            sources: [.ready, .icrp, .bfs, .ssm]
        ),
    ]
}

/// The review record of the card. To approve the card, the owner sets `open` to null and `ownerApproved` to the date in ShelterReview.json.
struct ShelterReview: Decodable {
    struct Entry: Decodable {
        /// The closed list of the guide library. An unknown spelling makes the record invalid and hides the card.
        let vendor: GuideReview.Vendor
        let model: String
        let date: String
        let findings: String
        /// The digest of the reviewed content. A review of an earlier draft does not count.
        let content: String?
    }

    let content: String
    let checked: String
    let reviews: [Entry]
    /// An open finding or a missing review withholds the card.
    let open: String?
    let ownerApproved: String?

    static let bundled: Self? = Bundle.main.url(forResource: "ShelterReview", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode(Self.self, from: $0) }

    /// The specification requires models from two vendors and the decision of the owner for the current text.
    var isApproved: Bool {
        let vendors = Set(reviews.filter { $0.content == ShelterGuide.digest }.map(\.vendor))
        return ownerApproved?.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil && open == nil && vendors.count >= 2 &&
            content == ShelterGuide.digest
    }

    static var isVisible: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-showUnapprovedShelter") { return true }
        #endif
        return bundled?.isApproved == true
    }
}
