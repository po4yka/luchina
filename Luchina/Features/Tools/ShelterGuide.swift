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
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Выходите раньше только при непосредственной опасности, например при пожаре, утечке газа, обрушении здания, угрожающей жизни травме или болезни. Находитесь в подвале или в середине здания. В первые 24 часа излучение снаружи очень опасно. Оно может оставаться опасным и позже.",
                sources: [.fema, .ready, .cdcInside, .ssk]
            )
        case .secondDay: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Leave earlier only if there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness. If you cannot survive without food or water, first read the steps about food and about going outside. German guidance recommends staying in a building for the first 24 to 48 hours, and then until you receive other instructions. Radiation outside can still be dangerous.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Выходите раньше только при непосредственной опасности, например при пожаре, утечке газа, обрушении здания, угрожающей жизни травме или болезни. Если без еды или воды не выжить, сначала прочитайте шаги о еде и о выходе наружу. В Германии рекомендуют находиться в здании первые 24–48 часов и дальше, пока не поступят другие указания. Излучение снаружи всё ещё может быть опасным.",
                sources: [.bfs, .ssk, .icrp]
            )
        case .later: ShelterGuide(
                english: "Stay inside until the authorities tell you that you can leave. Leave earlier only if there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness. If you cannot survive without food or water, first read the steps about food and about going outside. The Swedish radiation safety authority says that shelter can be necessary for several days, depending on how much fallout reached your location. In some areas, radiation can stay harmful for days or weeks.",
                russian: "Оставайтесь в здании, пока власти не сообщат, что можно выйти. Выходите раньше только при непосредственной опасности, например при пожаре, утечке газа, обрушении здания, угрожающей жизни травме или болезни. Если без еды или воды не выжить, сначала прочитайте шаги о еде и о выходе наружу. В рекомендациях шведского ведомства по радиационной безопасности сказано, что, возможно, придётся укрываться несколько суток: это зависит от того, сколько радиоактивных осадков выпало там, где вы находитесь. В некоторых районах излучение может оставаться вредным несколько дней или недель.",
                sources: [.ssm, .ssk, .ready, .icrp]
            )
        }
    }

    static let steps = [
        ShelterGuide(
            english: "If you think that a nuclear explosion has occurred and the shock wave has not passed, drop to the ground immediately and lie face down. Cover your face and head. If you are outside and a solid object is very near, lie behind it, so that you cannot see the place of the explosion. If you are inside, stay away from windows and doors, and get under something sturdy if you can. If you are in a car and there is no protective building near, pull off the road. An overpass or an embankment can give some cover. After the shock wave passes, go to the next step immediately. If it has already passed, start with the next step.",
            russian: "Если вы думаете, что произошёл ядерный взрыв, а ударная волна ещё не прошла, немедленно лягте на землю или на пол лицом вниз. Закройте лицо и голову. Если вы снаружи и совсем рядом есть прочный предмет, лягте за ним так, чтобы место взрыва не было видно. Если вы в здании, держитесь подальше от окон и дверей и по возможности укройтесь под чем-нибудь прочным. Если вы в машине и рядом нет здания, которое может защитить, съезжайте с дороги. Некоторую защиту может дать место под мостом или за насыпью. Когда ударная волна пройдёт, сразу переходите к следующему шагу. Если она уже прошла, начните со следующего шага.",
            sources: [.ready, .icrp]
        ),
        ShelterGuide(
            english: "If you are outside or in a vehicle, go inside immediately. If you are driving, stop and go into a building. Do not try to drive away from the fallout. If you can safely reach a basement, an underground garage, a subway station or a multi-story building within a few minutes of the explosion, go there. Brick or concrete buildings protect best. If you cannot, go into the nearest building. Radioactive fallout can arrive a few minutes after the explosion. Cover your nose and mouth with a mask, a cloth or a towel until you are inside. If you are already in a building, stay inside unless there is an immediate danger or the authorities tell you to leave. A mobile home does not protect you enough: go into a building.",
            russian: "Если вы снаружи, в машине или в другом транспорте, немедленно укройтесь в здании. Если вы за рулём, остановитесь и зайдите в здание. Не пытайтесь уехать от радиоактивных осадков. Если в первые минуты после взрыва можно безопасно добраться до подвала, подземной парковки, метро или многоэтажного здания, идите туда. Лучше всего защищают кирпичные и бетонные здания. Если добраться нельзя, зайдите в ближайшее здание. Радиоактивные осадки могут начать выпадать уже через несколько минут после взрыва. Пока вы не в здании, закрывайте нос и рот маской, тканью или полотенцем. Если вы уже в здании, оставайтесь внутри. Выходите, только если есть непосредственная опасность или уйти велели власти. Дом на колёсах защищает недостаточно: перейдите в здание.",
            sources: [.ready, .cdcInside, .fema, .icrp, .ssk]
        ),
        ShelterGuide(
            english: "If you were outside, carefully take off your outer layer of clothing, before you enter the building if you can. Do not delay going inside. If fallout fell on you, brush it off the clothing first. Do not shake the clothing. Do not touch your eyes, nose or mouth. Take off your shoes at the entrance. Put the clothing and shoes in a plastic bag, close it and keep it away from people and pets, outside your home or shelter room if you can do this without going outside again. Wash skin and hair that were uncovered with soap and water, or take a shower. If you cannot wash, wipe them with a clean wet cloth or a wipe for skin, not with household cleaning wipes. Put on clean clothing if you can. If a pet was outside, brush it in a room away from people and wash it if you can.",
            russian: "Если вы были снаружи, осторожно снимите верхний слой одежды, по возможности до входа в здание. Не задерживайтесь снаружи. Если на вас попали радиоактивные осадки, сначала стряхните их с одежды. Саму одежду не трясите. Не трогайте глаза, нос и рот. Обувь снимите у входа. Положите одежду и обувь в пластиковый пакет, закройте его и держите подальше от людей и животных: вне квартиры или комнаты, где вы укрываетесь, если для этого не нужно снова выходить наружу. Вымойте водой с мылом кожу и волосы, которые были открыты, или примите душ. Если помыться не получается, протрите их чистой влажной тканью или салфеткой для кожи, но не чистящей салфеткой для дома. По возможности наденьте чистую одежду. Если снаружи было домашнее животное, вычешите его щёткой в комнате, где нет людей, и по возможности вымойте.",
            sources: [.ready, .cdcInside, .fema, .icrp, .bfs, .ssk]
        ),
        ShelterGuide(
            english: "Stay in the basement or in the middle of the building, as far as you can from outer walls, windows and the roof. Put as many walls as you can between you and the outside. Give the most protected places to children and pregnant women, because they are more sensitive to radiation. They must stay there as much as possible.",
            russian: "Оставайтесь в подвале или в середине здания, как можно дальше от наружных стен, окон и крыши. Между вами и улицей должно быть как можно больше стен. Самые защищённые места отдайте детям и беременным: они чувствительнее к излучению. Им нужно находиться там как можно больше времени.",
            sources: [.cdcInside, .ready, .icrp]
        ),
        ShelterGuide(
            english: "Close and lock windows and doors. If possible, turn off fans, air conditioning and forced-air heating that bring in air from outside. Keep pets and service animals inside.",
            russian: "Закройте окна и двери на замок или задвижку. По возможности выключите вентиляторы, кондиционер и воздушное отопление, если они подают воздух снаружи. Держите домашних животных и собак-помощников внутри.",
            sources: [.ready, .cdcInside]
        ),
        ShelterGuide(
            english: "Carbon monoxide can kill in a closed building. Do not use a barbecue, a camp stove or another appliance without a flue inside. Do not heat rooms with a gas stove, an oven or a dryer. Do not use a gas heater or another gas appliance in a closed or poorly ventilated room or where people sleep. Do not run a vehicle engine in a garage, even with the door open. Use a fuel generator only outside, far from buildings and from places where people sleep, never in a garage, on a balcony or near doors, vents or windows. Do not go outside for a generator while you must stay in shelter.",
            russian: "В закрытом здании угарный газ может убить. Не пользуйтесь внутри мангалом, походной горелкой и другими приборами без дымохода. Не обогревайте комнаты газовой плитой, духовкой или сушильной машиной. Не пользуйтесь газовым обогревателем и другими газовыми приборами в закрытой или плохо проветриваемой комнате и там, где спят. Двигатель машины не должен работать в гараже, даже если ворота открыты. Топливным генератором пользуйтесь только снаружи, далеко от зданий и мест, где спят. Он не должен работать в гараже, на балконе и рядом с дверями, вентиляцией или окнами. Не выходите ради генератора, пока нужно оставаться в укрытии.",
            sources: [.epa]
        ),
        ShelterGuide(
            english: "If you have a fireplace that is not lit, close the damper and do not light it. If there is a fire, or the ashes are still warm, keep the damper open and do not go to bed, because poisonous gases can collect inside. Close the damper only when the ashes are cold. Never burn charcoal in a fireplace, and never use gasoline or lighter fluid for the fire.",
            russian: "Если камин не горит, закройте заслонку и не разжигайте его. Если огонь горит или зола ещё тёплая, держите заслонку открытой и не ложитесь спать: в помещении могут скопиться ядовитые газы. Закройте заслонку, только когда зола остынет. Никогда не жгите в камине древесный уголь и не используйте для огня бензин или жидкость для розжига.",
            sources: [.ready, .epa]
        ),
        ShelterGuide(
            english: "You can eat food and drink drinks that were already inside the building. Use them sparingly, because you may have to shelter for several days. Wash your hands before you touch food. Do not go outside for food or water in the first 24 hours. If you run out of drinks, use the water in a water heater or a toilet tank, not the bowl. If you have no other water, drink tap water so that you do not become dehydrated, unless the authorities tell you not to. You can wash with tap water unless the authorities tell you not to. Boiling does not remove radioactive material. If you already have sealed containers that were outside, wipe them with a damp cloth before you open them. Do not pick or eat garden food, and do not eat or drink anything unsealed that was outside, until the authorities say that it is safe.",
            russian: "Можно есть продукты и пить напитки, которые уже были в здании. Расходуйте их экономно: возможно, укрываться придётся несколько дней. Перед едой и приготовлением пищи мойте руки. В первые 24 часа не выходите за едой или водой. Если напитки закончились, используйте воду из водонагревателя или из бачка унитаза, но не из чаши. Если другой воды нет, пейте воду из-под крана, чтобы не допустить обезвоживания, если власти этого не запретили. Мыться водой из-под крана можно, если власти этого не запретили. Кипячение не удаляет радиоактивные вещества. Если у вас уже есть герметичная упаковка, которая была снаружи, протрите её влажной тканью, прежде чем открыть. Не собирайте и не ешьте ничего с огорода или из сада, не ешьте и не пейте ничего, что было снаружи без герметичной упаковки, пока власти не скажут, что это безопасно.",
            sources: [.cdcFood, .ready, .icrp]
        ),
        ShelterGuide(
            english: "Do not go outside to look for family members. This can expose you and them to dangerous radiation. Do not go to a school or a childcare facility for your children unless the authorities tell you to. Do not try to leave the area on your own, on foot or by car, unless the authorities tell you to leave. A car does not protect you enough from radiation.",
            russian: "Не выходите искать родных. Так вы и они можете получить опасную дозу облучения. Не ходите за детьми в школу или детский сад, если этого не велели власти. Не пытайтесь сами покинуть район пешком или на машине, если власти не велели уйти. Автомобиль недостаточно защищает от излучения.",
            sources: [.cdcInside, .icrp, .ssk, .bfs]
        ),
        ShelterGuide(
            english: "Leave shelter only in one of these cases: there is an immediate danger, such as fire, a gas leak, building collapse or a life-threatening injury or illness; the authorities tell you that you can or must leave; or more than 24 hours have passed and you cannot survive without more food or water or a better shelter that has them. If the building is in danger, leave immediately and go straight into the nearest building that is not in danger. If you go for food, water or a better shelter, first listen for official instructions and follow them.",
            russian: "Выходите из укрытия только в одном из этих случаев: есть непосредственная опасность, например пожар, утечка газа, обрушение здания, угрожающая жизни травма или болезнь; власти сообщили, что можно или нужно уйти; прошло больше 24 часов и без еды, воды или более надёжного укрытия, где они есть, не выжить. Если опасность угрожает зданию, немедленно выходите и сразу идите в ближайшее безопасное здание. Если вы идёте за едой, водой или в более надёжное укрытие, сначала узнайте, нет ли официальных указаний, и следуйте им.",
            sources: [.ready, .cdcInside, .fema, .icrp, .bfs]
        ),
        ShelterGuide(
            english: "If you must go outside and there is time, cover your nose and mouth with an FFP2 or FFP3 mask if you have one, or with a cloth. Wear washable clothing and rubber boots, or cover your clothes and shoes with another layer, such as plastic. Stay outside for as short a time as possible. When you come back into the shelter, take off the covering, your shoes and your outer clothing. Then wash or wipe uncovered skin and hair, as after the first time outside.",
            russian: "Если выйти необходимо и время есть, закройте нос и рот маской FFP2 или FFP3, если она есть, или тканью. Наденьте одежду, которую можно вымыть, и резиновые сапоги или закройте одежду и обувь ещё одним слоем, например плёнкой. Оставайтесь снаружи как можно меньше времени. Когда вернётесь в укрытие, снимите этот слой, обувь и верхнюю одежду. Затем вымойте или протрите открытую кожу и волосы, как после первого выхода.",
            sources: [.icrp, .bfs, .ssk, .ready]
        ),
        ShelterGuide(
            english: "If the authorities tell you to leave the area, listen for the routes, shelters and procedures and follow them. Take necessary medicines, a change of clothes and shoes, phones, important papers, food and water. Take your pets with a cage or a leash and their food. Do not go back until the authorities say that it is safe.",
            russian: "Если власти велят покинуть район, узнайте маршруты, адреса укрытий и порядок действий и следуйте им. Возьмите необходимые лекарства, сменную одежду и обувь, телефоны, важные документы, еду и воду. Возьмите домашних животных, для них переноску или поводок и корм. Не возвращайтесь, пока власти не скажут, что это безопасно.",
            sources: [.ready, .icrp]
        ),
        ShelterGuide(
            english: "Call the emergency number for medical help only if a person's life is in danger. Help can take longer than usual. Do not go to a hospital unless a person's life is in danger. For other injuries, give first aid in the shelter if you can. Help children, older people and people with disabilities.",
            russian: "Звоните по номеру экстренной помощи за медицинской помощью, только если жизнь человека в опасности. Помощь может прийти позже, чем обычно. Отправляйтесь в больницу, только если жизнь человека в опасности. При других травмах по возможности оказывайте первую помощь в укрытии. Помогайте детям, пожилым людям и людям с инвалидностью.",
            sources: [.icrp]
        ),
        ShelterGuide(
            english: "Listen to official broadcasts. If other communication fails, use a battery-powered or hand-crank radio. FM stations can stop, so also try AM stations. If you receive no instructions, stay inside. The step about leaving shelter gives the only exceptions. You may have to shelter for several days. Radiation decreases with time, but this app cannot show whether it is safe to go outside at your location.",
            russian: "Слушайте официальные сообщения. Если другая связь не работает, используйте радиоприёмник на батарейках или с ручным генератором. Станции FM могут не работать, поэтому попробуйте и станции AM (средние волны). Если никаких указаний нет, оставайтесь внутри. Единственные исключения перечислены в шаге о выходе из укрытия. Возможно, укрываться придётся несколько дней. Излучение со временем слабеет, но приложение не может показать, безопасно ли выходить там, где вы находитесь.",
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
