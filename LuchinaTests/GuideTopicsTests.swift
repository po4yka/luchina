import Foundation
@testable import Luchina
import Testing
import UIKit

@Suite struct GuideTopicsTests {
    @Test func foodSectionsUseVisibleGuidesOnly() {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let app = AppLocale(language: .english, region: "GE")
        let index = GuideTopics(Guide.catalog(app, library: library))
        let ids = Set(index[.supplies].map(\.id))
        #expect(FoodGuideSection.allCases.map(\.ids.count) == [3, 3, 5, 4, 5])
        #expect(FoodGuideSection.allIDs.isSubset(of: ids))
        #expect(index[.danger].filter { FoodGuideSection.allIDs.contains($0.id) }.map(\.id) == ["botulism", "wild-food"])
        for language in AppLanguage.allCases {
            let locale = AppLocale(language: language, region: "001")
            #expect(Set(FoodGuideSection.allCases.map { $0.title(locale) }).count == 5)
        }
    }

    private static let appGuideFiles = GuideLibrary.bundledFiles.filter { GuideLibrary.appGuides.contains($0.key) }

    @Test func trackingAlertRequirementsKeepTheVersionSeparator() throws {
        let data = try #require(GuideLibrary.bundledFiles["hidden-tracker"])
        let document = try GuideDocument.load(data, id: "hidden-tracker", bundled: true)
        for language in AppLanguage.allCases {
            let guide = Guide(document, language)
            // Finnish and Estonian have a word between the name and the number.
            #expect(guide.steps.contains { $0.text.contains("iOS") && $0.text.contains(" 14.5") && $0.text.contains(" 17.5") }, "\(language)")
        }
    }

    @Test func digitalSectionsUseOnlyTheSuppliedCatalog() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(AppLocale(language: .english, region: "GE"), library: library)
        let ids = Set(DigitalSection.sections.keys)
        #expect(ids.count == 23)
        #expect(ids.isSubset(of: Set(GuideTopics(catalog).collection(.digital).map(\.id))))
        for card in catalog where ids.contains(card.id) {
            #expect(card.discreet && card.medical)
            #expect(UIImage(systemName: card.icon) != nil, "\(card.icon)")
            let related = DigitalSection.related(to: card.id, in: catalog)
            #expect(!related.isEmpty && !related.contains { $0.id == card.id })
            #expect(DigitalSection.related(to: card.id, in: [card]).isEmpty)
        }
        let shared = GuideTopics(catalog.filter { $0.id == "forced-unlock" })
        #expect(shared.count(in: .digital) == 1)
        #expect(shared.count(in: .safety) == 1)
        #expect(shared.groups(in: .topic).contains(.digital))
        #expect(shared.safetyGuides(in: .tracking).map(\.id) == ["forced-unlock"])
        let limited = catalog.filter { $0.id != "child-blackmail" }
        #expect(!DigitalSection.related(to: "intimate-image-threats", in: limited).contains { $0.id == "child-blackmail" })
    }

    @Test(arguments: AppLanguage.allCases)
    func supportDependsOnTheRegionAndSituation(_ language: AppLanguage) {
        let georgia = AppLocale(language: language, region: "GE").resources
        let worldwide = AppLocale(language: language, region: "001").resources
        for id in ["phone-surveillance", "hidden-tracker", "intimate-image-threats", "leaving-safely-online", "child-blackmail"] {
            #expect(georgia.helplines(for: id).map(\.digits) == ["116006"])
            #expect(worldwide.helplines(for: id).isEmpty)
        }
        #expect(georgia.helplines(for: "bank-fraud").isEmpty)
        let spain = AppLocale(language: language, region: "ES").resources
        #expect(spain.helplines(for: "bank-fraud").map(\.digits) == ["017"])
        #expect(spain.helplines(for: "bank-fraud").first?.spoken == "0 1 7")
        let france = AppLocale(language: language, region: "FR").resources
        #expect(france.helplines(for: "child-blackmail").contains { $0.digits == "3018" && $0.hours == "09:00–23:00" })
        #expect(france.helplines(for: "bank-fraud").isEmpty)
        let moldova = AppLocale(language: language, region: "MD").resources
        #expect(moldova.helplines(for: "child-blackmail").contains { $0.digits == "116111" })
        #expect(!moldova.helplines(for: "car-tracking").contains { $0.digits == "116111" })
    }

    @Test func firstAidIncludesEveryHealthGuideAndOnlyVisibleLinks() throws {
        let app = AppLocale(language: .russian, region: "001")
        let full = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: full)
        let sections = FirstAidSection.sections(in: catalog)
        let ids = sections.flatMap { $0.cards.map(\.id) }
        #expect(sections.count == 11)
        #expect(ids.count == Set(ids).count)
        #expect(Set(ids) == FirstAidSection.identifiers)
        #expect(Set(ids).isSuperset(of: ["child-danger", "newborn-ill", "fall-alone", "hot-car"]))
        let topics = GuideTopics(catalog)
        #expect(Set((topics[.health] + topics[.injuries]).map(\.id)).isSubset(of: Set(ids)))
        #expect(FirstAidSection.sections(in: []).isEmpty)
        let partial = FirstAidSection.sections(in: catalog.filter { $0.id == "child-fever" })
        #expect(partial.map(\.id) == ["children"])
        #expect(partial.first?.cards.map(\.id) == ["child-fever"])
    }

    @Test func familyCoverage() {
        let groups = GuideTopics.membership.filter { $0.value.contains(.family) }
        #expect(groups.count == 45)
        #expect(groups.values.filter { $0.contains(.pet) }.count == 12)
        #expect(groups["sudden-confusion"]?.contains(.older) == true)
        #expect(groups["infant-feeding"]?.contains(.noPower) == true)
        #expect(groups["child-support"]?.contains(.disability) == true)
        #expect(GuideTopics.membership["older-fall"]?.contains(.injuries) == true)
    }

    @Test func relatedGuidesRespectTheCatalogAndKeepQuickClose() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "001")
            let catalog = Guide.catalog(app, library: library)
            let topic = GuideTopics(catalog)[.violence]
            #expect(Set(GuideTopics.routes.keys) == Set(topic.map(\.id)))
            for guide in topic {
                let ids = try #require(GuideTopics.routes[guide.id])
                let links = guide.related(at: 0, in: app, library: library)
                #expect(Set(ids).isSubset(of: Set(links.map(\.id))))
                #expect(links.allSatisfy { $0.discreet && $0.id != guide.id })
                #expect(guide.related(at: 0, in: app, library: GuideLibrary(files: [:], withdrawals: GuideLibrary.bundledWithdrawals)).isEmpty)
            }
        }
    }

    @Test func everyBundledGuideHasTheExpectedTopicsAndAStage() throws {
        let groups = GuideGrouping.allCases.flatMap(\.groups)
        #expect(Set(groups) == Set(GuideGroup.allCases))
        #expect(groups.count == Set(groups).count)
        #expect(Set(GuideTopics.membership.keys) == Set(GuideLibrary.bundledFiles.keys))
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let app = AppLocale(language: .russian, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        let topics = index.groups(in: .topic)
        #expect(topics == GuideGrouping.topic.groups.filter { $0 != .other })
        #expect(Set(index[.violence].map(\.id)) == [
            "abuse-warning-signs", "after-leaving-abuse", "after-sexual-assault", "after-strangulation",
            "after-violence-support", "assault-medical-follow-up", "cannot-call-safely", "caregiver-abuse",
            "child-discloses-abuse", "danger-at-home", "financial-abuse", "help-someone-abused",
            "intimate-image-threats", "partner-stalking", "reproductive-coercion", "sexual-coercion",
            "spiked-drink", "staying-safe-at-home", "unsafe-at-home-child", "violence-at-home-now",
        ])
        #expect(index[.violence].allSatisfy { $0.discreet })
        #expect(Set(index[.fire].map(\.id)) == GuideTopics.fireIDs)
        #expect(index[.fire].count == 18)
        #expect(index[.injuries].count == 34)
        #expect(index[.injuries].contains { $0.id == "severe-bleeding" })
        #expect(index[.injuries].contains { $0.id == "marine-sting" })
        #expect(topics.count == 17)
        let water = WaterSafetySection.allCases.flatMap(\.ids)
        #expect(water.count == 34)
        #expect(water.sorted() == index[.waterSafety].map(\.id).sorted())
        #expect(Set(water).isSubset(of: Set(index[.water].map(\.id))))
        #expect(index[.infant].contains { $0.id == "cpr-child" })
        #expect(!index[.infant].contains { $0.id == "cpr-adult" })
        #expect(index[.noPower].contains { $0.id == "power-cut" })
        #expect(index[.noWater].contains { $0.id == "infant-feeding" })
        #expect(index[.home].contains { $0.id == "home-fire" })
        #expect(!topics.contains(.other))
        let all = topics.flatMap { index[$0].map(\.id) }
        let shared = topics.filter { topic in index[topic].contains { $0.id == "sinking-car" } }
        #expect(shared == [.disasters, .waterSafety])
        #expect(all.sorted() == (Array(GuideLibrary.bundledFiles.keys) + ["sinking-car"]).sorted())
        let stages = index.groups(in: .stage).flatMap { index[$0].map(\.id) }
        #expect(Set(stages) == Set(all))
        #expect(index[.danger].map(\.id) == catalog.filter { $0.urgency == .immediate && $0.id != SearchTerms.call }.map(\.id))
        for group in groups {
            #expect(UIImage(systemName: group.label(app).symbol) != nil, "\(group)")
            let ids = index[group].map(\.id)
            #expect(ids == catalog.map(\.id).filter { ids.contains($0) })
        }
    }

    @Test(arguments: [AppLanguage.english, .russian])
    func crisisGuideLinksToFirstAidInBothGuideLanguages(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let guides = GuideTopics(Guide.catalog(app, library: library))[.psychology]
        let guide = try #require(guides.first { $0.id == "frozen-or-unresponsive" })
        for (step, target) in [(2, "cpr-adult"), (4, "recovery-position")] {
            #expect(guide.related(at: step, in: app, library: library).contains { $0.id == target })
        }
    }

    @Test func crisisGuidesProtectPrivacyAndKeepTheExistingViolenceNotice() {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let index = GuideTopics(Guide.catalog(AppLocale(language: .english, region: "001"), library: library))
        let guides = index[.psychology]
        let crisis = ["suicidal-thoughts", "suicide-concern", "self-harm-risk", "suicide-risk"]
        for id in crisis {
            #expect(guides.contains { $0.id == id && $0.discreet && $0.medical && !$0.showsViolenceNotice })
        }
        #expect(index[.violence].contains { $0.id == "help-someone-abused" && $0.showsViolenceNotice })
        #expect(index[.child].contains { $0.id == "frightened-child" })
        #expect(index[.recovery].contains { $0.id == "bereavement" })
        #expect(index[.extended].contains { $0.id == "caregiver-exhaustion" })
        for guide in guides { #expect(UIImage(systemName: guide.icon) != nil, "\(guide.id)") }
    }

    @Test(arguments: AppLanguage.allCases)
    func onlyVisibleGuidesContributeToCollections(_ language: AppLanguage) {
        let library = GuideLibrary(files: Self.appGuideFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for region in ["001", "GE", "KZ"] {
            let app = AppLocale(language: language, region: region)
            let index = GuideTopics(Guide.catalog(app, library: library))
            #expect(index.groups(in: .topic) == [.digital, .evacuation])
            #expect(index[.noSignal].map(\.id) == ["meeting-point"])
            #expect(index.groups(in: .person).isEmpty)
            #expect(index[.prepare].count == 2)
            #expect(index[.danger].isEmpty)
            for group in GuideGroup.allCases {
                #expect(!group.label(app).title.isEmpty)
                #expect(Set(index[group].map(\.id)).isSubset(of: GuideLibrary.appGuides))
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func evacuationRoutesRespectTheCurrentLibrary(_ language: AppLanguage) throws {
        let files = GuideLibrary.bundledFiles
        let app = AppLocale(language: language, region: "GE")
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        #expect(index.groups(in: .evacuationFamily) == GuideGrouping.evacuationFamily.groups)
        let location = try #require(catalog.first { $0.id == "safe-location-sharing" })
        #expect(location.actionWarning == nil)
        #expect(location.discreet && location.callWarning?[language.rawValue]?.isEmpty == false)
        #expect(location.related(at: 0, in: app, library: library).isEmpty)
        let selection = Set(GuideGrouping.evacuationFamily.groups.flatMap { index[$0].map(\.id) })
        #expect(selection.isSuperset(of: ["chemical-release", "chemical-exposure", "chemical-indoors", "evacuation-with-infant", "family-drill"]))
        let limited = GuideLibrary(files: Self.appGuideFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for mode in [Mode.offline, .evacuating] {
            #expect(Set(mode.availableGuides(in: catalog).map(\.id)) == Set(mode.guides))
            #expect(Set(mode.availableGuides(in: Guide.catalog(app, library: limited)).map(\.id)) == GuideLibrary.appGuides)
        }
        var decision = try #require(catalog.first { $0.id == "evacuate-or-shelter" })
        #expect(decision.related(at: 1, in: app, library: library).first?.id == "earthquake")
        #expect(decision.related(at: 6, in: app, library: library).first?.id == "chemical-release")
        decision.version += 1
        #expect(decision.related(at: 1, in: app, library: library).isEmpty)
        let outside = try #require(catalog.first { $0.id == "chemical-release" })
        #expect(outside.related(at: 0, in: app, library: limited).isEmpty)
        #expect(outside.related(at: 0, in: app, library: library).prefix(2).map(\.id) == ["chemical-indoors", "chemical-exposure"])
        for (id, step, target) in [("contact-plan", 1, "meeting-point"), ("overloaded-networks", 2, "share-status")] {
            let source = try #require(catalog.first { $0.id == id })
            let link = try #require(source.related(at: step, in: app, library: limited).first)
            #expect(link.id == target && link.title == catalog.first { $0.id == target }?.title)
            let list = Data(#"{"format":1,"withdrawn":[{"id":"\#(target)","versions":[2]}]}"#.utf8)
            let revoked = GuideLibrary(files: files, withdrawals: list)
            #expect(!source.related(at: step, in: app, library: revoked).contains { $0.id == target })
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func offlineCommunicationGuidesAreConnected(_ language: AppLanguage) throws {
        let ids = ["offline-communication", "backup-communication", "walkie-talkies", "nearby-messengers", "radio-mesh", "satellite-communication",
                   "local-network", "radio-news", "amateur-radio", "offline-file-transfer", "communication-privacy", "communication-drill"]
        let app = AppLocale(language: language, region: "GE")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        for group in [GuideGroup.digital, .noSignal] {
            #expect(Set(index[group].map(\.id)).isSuperset(of: ids))
        }
        #expect(Mode.offline.availableGuides(in: catalog).contains { $0.id == "offline-communication" })
        let outage = try #require(catalog.first { $0.id == "no-communication" })
        #expect(outage.related(at: 0, in: app, library: library).first?.id == "offline-communication")
        // A complete local name must select the guide even when the steps use another language.
        let name = try #require(SearchTerms.bundled["offline-communication"]?[language.rawValue]?.exact?.first)
        let search = GuideSearch(app, library: library)
        #expect(search.find(name).first?.id == "offline-communication", "\(language) \(name)")
        for (query, id) in [("Meshtastic", "radio-mesh"), ("Briar", "nearby-messengers"), ("Starlink", "satellite-communication"), ("AirDrop", "offline-file-transfer")] {
            #expect(search.find(query).first?.id == id, "\(language) \(query)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func offlineCommunicationChoicesAndRegionalSteps(_ language: AppLanguage) throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let start = try #require(library.destination("offline-communication"))
        var place = OpenGuide(guide: Guide(start, language))
        let choices = place.guide.steps[0].choices
        let links = ["overloaded-networks", "local-network", "communication-privacy", "walkie-talkies", "satellite-communication"]
        #expect(choices.compactMap(\.step) == [1, 2, 3, 4, 5])
        for (choice, target) in zip(choices, links) {
            let step = try #require(choice.step)
            place.advance(to: step)
            #expect(place.step == step && !place.canAdvance)
            #expect(place.guide.steps[place.step].links.contains(target))
            #expect(library.destination(target) != nil)
            place.back()
            #expect(place.step == 0 && !place.canGoBack)
        }

        let localSteps = ["amateur-radio": [1], "backup-communication": [2], "radio-mesh": [1],
                          "satellite-communication": [1, 5], "walkie-talkies": [0]]
        for (id, steps) in localSteps {
            let document = try #require(library.destination(id))
            let local = Guide(document, language, region: "GE")
            let world = Guide(document, language, region: "001")
            #expect(local.steps.indices.filter { local.steps[$0].isRegional } == steps, "\(id)")
            #expect(!world.steps.contains { $0.isRegional })
            for step in steps {
                #expect(local.spokenStep(step) != world.spokenStep(step))
            }
        }
    }

    private static let coordination: Set<String> = [
        "short-message", "communication-schedule", "message-relay", "communication-log", "radio-procedure",
        "neighbourhood-communication", "paper-message", "verify-alert", "conflicting-reports", "verify-contact",
        "disaster-scams", "public-posts", "alert-updates", "borrowed-phone", "offline-phone", "account-backup",
        "spare-phone", "communication-kit", "offline-library", "communication-power",
    ]

    @Test(arguments: AppLanguage.allCases)
    func coordinationGuidesHaveLocalSearchPhrases(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let search = GuideSearch(app, library: library)
        for id in Self.coordination {
            let phrases = try #require(SearchTerms.bundled[id]?[language.rawValue]?.exact)
            #expect(!phrases.isEmpty)
            for phrase in phrases {
                #expect(search.find(phrase).first?.id == id, "\(language) \(phrase)")
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func coordinationRoutesReachAllGuides(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "001")
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        for group in [GuideGroup.digital, .noSignal] {
            #expect(Set(index[group].map(\.id)).isSuperset(of: Self.coordination))
        }

        let start = try #require(catalog.first { $0.id == "offline-communication" })
        let roots = start.related(at: 0, in: app, library: library).map(\.id).filter(Self.coordination.contains)
        #expect(roots == ["short-message", "verify-alert", "offline-phone"])
        #expect(Set(Mode.offline.availableGuides(in: catalog).map(\.id)).isSuperset(of: roots))
        var pending = roots
        var seen = Set<String>()
        while let id = pending.popLast() {
            guard seen.insert(id).inserted else { continue }
            let guide = try #require(catalog.first { $0.id == id })
            for step in guide.steps.indices {
                #expect(!guide.spokenStep(step).isEmpty && !guide.spokenStep(step).contains("{"))
                pending += guide.steps[step].links.filter(Self.coordination.contains)
            }
        }
        #expect(seen == Self.coordination)

        let limited = GuideLibrary(files: files.filter { $0.key != "verify-alert" }, withdrawals: GuideLibrary.bundledWithdrawals)
        let links = start.related(at: 0, in: app, library: limited).map(\.id)
        #expect(!links.contains("verify-alert") && links.contains("short-message"))
        #expect(!Mode.offline.availableGuides(in: Guide.catalog(app, library: limited)).contains { $0.id == "verify-alert" })
    }

    @Test func correctedChildSearchKeepsTheCallAvailable() throws {
        let app = AppLocale(language: .russian, region: "GE")
        let list = GuideLibrary.bundledWithdrawals
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list)
        #expect(library.withdrawals.contains("missing-child", 1))
        let corrected = try #require(library.guides.first { $0.id == "missing-child" })
        #expect(corrected.version > 1)
        let query = "пропал ребёнок"
        #expect(GuideSearch(app, library: library).find(query).first?.id == corrected.id)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"missing-child","versions":[1,\#(corrected.version)]}]}"#.utf8)
        let limited = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: withdrawn)
        #expect(Set(limited.guides.map(\.id)) == Set(library.guides.map(\.id)).subtracting([corrected.id]))
        #expect(GuideSearch(app, library: limited).find(query).first?.id == SearchTerms.call)
        let locked = GuideLibrary(files: Self.appGuideFiles, withdrawals: list)
        #expect(GuideSearch(app, library: locked).find("пропал ребёнок").first?.id == SearchTerms.call)
    }

    @Test func withdrawalRemovesTheLastItemAndUnknownPackagesRemainDiscoverable() {
        let withdrawals = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[2]}]}"#.utf8)
        let library = GuideLibrary(files: Self.appGuideFiles, withdrawals: withdrawals)
        let app = AppLocale(language: .english, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        #expect(index.groups(in: .topic) == [.digital])
        #expect(index.groups(in: .resources).isEmpty)
        let callOnly = GuideTopics(catalog.filter { $0.id == SearchTerms.call })
        #expect(GuideGrouping.allCases.allSatisfy { callOnly.groups(in: $0).isEmpty })
        let extra = Guide(id: "new-package", title: "New", icon: "book", keywords: "", steps: [.init(text: "Step")], urgency: .plan)
        let updated = GuideTopics(catalog + [extra])
        #expect(updated.groups(in: .topic) == [.digital, .other])
        #expect(updated[.other].map(\.id) == [extra.id])
        #expect(updated[.prepare].map(\.id) == ["share-status", extra.id])
    }

    @Test(arguments: [AppLanguage.russian, .english])
    func injuryStepsAndTimers(_ language: AppLanguage) throws {
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        func guide(_ id: String) throws -> Guide {
            Guide(try #require(library.guides.first { $0.id == id }), language)
        }
        let locale = AppLocale(language: language, region: "GE")
        let bleeding = try guide("severe-bleeding")
        #expect(bleeding.steps.first?.shortcuts.first?.step == 3)
        #expect(bleeding.steps[3].text.contains("5") && bleeding.steps[3].text.contains("7"))
        #expect(!bleeding.steps.contains { $0.timer != nil })
        #expect(bleeding.related(at: 0, in: locale, library: library).contains { $0.id == "tourniquet" })
        let revoked = Data(#"{"format":1,"withdrawn":[{"id":"severe-bleeding","versions":[\#(bleeding.version)]}]}"#.utf8)
        let restricted = GuideLibrary(files: files, withdrawals: revoked)
        #expect(bleeding.related(at: 0, in: locale, library: restricted).isEmpty)
        let tourniquet = try guide("tourniquet")
        let removed = Data(#"{"format":1,"withdrawn":[{"id":"tourniquet","versions":[\#(tourniquet.version)]}]}"#.utf8)
        let remaining = GuideLibrary(files: files, withdrawals: removed)
        let routes = bleeding.related(at: 0, in: locale, library: remaining)
        #expect(!routes.contains { $0.id == "tourniquet" })
        #expect(routes.contains { $0.id == "open-chest" })
        let shock = try #require(bleeding.steps[2].shortcuts.first)
        #expect(shock.step == 6)
        for id in ["insect-sting", "marine-sting", "dislocation", "spider-scorpion"] {
            #expect(try guide(id).urgency == .immediate)
            #expect(GuideLibrary.urgentOrder.contains(id))
        }
        let eye = try guide("eye-injury")
        #expect(eye.steps[0].timer == 3600)
        #expect(eye.steps[4].timer == 1200)
        #expect(eye.steps[0].timerEnd?.contains(language == .russian ? "промывать" : "rinsing") == true)
        #expect(try guide("older-fall").steps[9].timerEnd?.contains(language == .russian ? "безопасно" : "safe") == true)
        for id in ["sprain", "broken-bone"] {
            let timer = try #require(guide(id).steps.first { $0.timer != nil })
            #expect(timer.timer == 1200)
            #expect(timer.timerEnd?.contains(language == .russian ? "Прекратите" : "Stop") == true)
        }
        let burns = try guide("burns")
        #expect(burns.steps.compactMap(\.timer) == [1200, 3600, 1200])
        #expect(try guide("nosebleed").steps[1].timer == 600)
        #expect(try guide("animal-bite").steps[3].timer == 900)
        #expect(try guide("marine-sting").steps[3].timer == 1800)
        #expect(try guide("sprain").steps[3].timer == 1200)
        #expect(burns.instruction(at: 0).hasPrefix(burns.steps[0].text))
        let scope = try #require(burns.scope)
        #expect(burns.instruction(at: 0).hasSuffix(scope))
        for item in library.guides {
            let card = Guide(item, language)
            for shortcut in card.steps[0].shortcuts {
                #expect(!shortcut.label.isEmpty && shortcut.step > 0 && card.steps.indices.contains(shortcut.step))
            }
        }
    }

    @Test func badShortcutCannotOpenAnotherStep() throws {
        let data = try #require(GuideLibrary.bundledFiles["burns"])
        let source = String(decoding: data, as: UTF8.self)
        for target in [0, 1, 4, 999] {
            let changed = source.replacingOccurrences(of: #""step": 3"#, with: "\"step\": \(target)")
            #expect(source != changed)
            #expect(throws: (any Error).self) { try GuideDocument.load(Data(changed.utf8), id: "burns") }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func waterLinksStayInsideVisibleCatalog(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: library)
        let guides = GuideTopics(catalog)[.wash]
        #expect(guides.count == 30)
        #expect(WaterSection.situations.guides(in: guides).count == 6)
        for section in WaterSection.allCases {
            #expect(!section.title(app).isEmpty)
            #expect(section.guides(in: []).isEmpty)
            #expect(section.guides(in: guides).map(\.id) == section.ids)
        }
        for guide in guides {
            for (index, step) in guide.steps.enumerated() where !step.links.isEmpty {
                let related = guide.related(at: index, in: app, library: library).map(\.id)
                for link in step.links {
                    let target = try #require(Guide.destination(link, in: catalog))
                    #expect(!related.contains(target.id))
                    #expect(target.id != guide.id)
                    #expect(Guide.destination(link, in: catalog.filter { $0.id != target.id }) == nil)
                }
            }
        }
        #expect(Guide.destination("hygiene-without-water#wash", in: catalog)?.step == 1)
        #expect(Guide.destination("hygiene-without-water#removed", in: catalog) == nil)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"safer-water","versions":[1]}]}"#.utf8)
        let filtered = GuideLibrary(files: files, withdrawals: withdrawn)
        #expect(Guide.destination("safer-water", in: Guide.catalog(app, library: filtered)) == nil)
    }

    @Test func utilityNumbersDependOnTheRegionAndSituation() {
        let numbers = WaterSupplier.directory(region: "GE", guide: "tap-water-notice").map(\.number)
        #expect(numbers == ["+995 32 2 93 11 11", "+995 32 2 93 00 00"])
        for region in ["001", "KZ", "RU", "US"] {
            #expect(WaterSupplier.directory(region: region, guide: "tap-water-notice").isEmpty)
        }
        #expect(WaterSupplier.directory(region: "GE", guide: "hygiene-without-water").isEmpty)
    }

    @Test(arguments: AppLanguage.allCases)
    func noticesNeverContinueIntoAnotherRestriction(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "001")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let catalog = Guide.catalog(app, library: library)
        var place = try #require(Guide.destination("tap-water-notice", in: catalog))
        #expect(place.selecting && place.next == nil && place.previous == nil)
        #expect(place.choices == [1, 2, 6, 8])
        place.advance(to: 1)
        place.advance(to: 2)
        #expect(place.step == 1 && !place.canAdvance)
        place.jump(to: 2)
        #expect(place.step == 1)
        place.goBack()
        #expect(place.selecting)
        for branch in [1 ..< 2, 2 ..< 6, 6 ..< 8, 8 ..< 9] {
            let choice = try #require(place.guide.steps[branch.lowerBound].choice)
            for index in branch {
                place.step = index
                #expect(place.path == branch)
                #expect(place.previous == (index == branch.lowerBound ? 0 : index - 1))
                #expect(place.next == (index + 1 == branch.upperBound ? nil : index + 1))
                #expect(place.spoken.contains(choice))
            }
        }
        let treatment = try #require(Guide.destination("safer-water", in: catalog))
        let scope = try #require(treatment.guide.scope)
        let wait = try #require(treatment.guide.steps.first { $0.timer == 1800 })
        #expect(wait.timerEnd?.isEmpty == false)
        let answers = AnswerFinder.steps([treatment.guide], app)
        #expect(answers.count == 1)
        let first = try #require(answers.first)
        #expect(first.text.hasPrefix(scope))
        #expect(!first.isForModel)
        guard case .step(_, 0) = first.target else {
            Issue.record("An answer must open the hazard exclusions before any treatment.")
            return
        }
    }
}

@Test(arguments: AppLanguage.allCases)
func incidentSectionsUseOnlyVisibleGuides(_ language: AppLanguage) {
    let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
    let app = AppLocale(language: language, region: "001")
    let catalog = Guide.catalog(app, library: library)
    let index = GuideTopics(catalog)
    let ids = index.incidents.flatMap { $0.guides.map(\.id) }
    #expect(index.incidents.count == 7)
    #expect(ids.count == 34 && Set(ids).count == ids.count)
    #expect(GuideTopics([]).incidents.isEmpty)
    let subset = GuideTopics(catalog.filter { $0.id == "sinking-car" })
    #expect(subset.incidents.flatMap { $0.guides.map(\.id) } == ["sinking-car"])
}

@Suite struct PersonalSafetyTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)

    @Test(arguments: AppLanguage.allCases)
    func sectionsCoverEverySafetyGuideAndOnlyVisibleTargets(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        let ids = Set(SafetySection.allCases.flatMap(\.ids))
        #expect(SafetySection.allCases.count == 7)
        #expect(Set(index[.safety].map(\.id)).isSubset(of: ids))
        #expect(index.count(in: .safety) == ids.count)
        for section in SafetySection.allCases {
            #expect(!section.title(app).isEmpty)
            #expect(index.safetyGuides(in: section).map(\.id) == section.ids)
            #expect(Set(section.ids).count == section.ids.count)
        }
        let limited = GuideTopics(catalog.filter { $0.id == "hidden-tracker" })
        #expect(limited.groups(in: .topic).contains(.safety))
        #expect(limited.count(in: .safety) == 1)
        #expect(limited.safetyGuides(in: .now).isEmpty)
        #expect(GuideTopics([]).groups(in: .topic).isEmpty)
    }

    @Test(arguments: [AppLanguage.english, .russian])
    func regionIsIndependentOfLanguage(_ language: AppLanguage) throws {
        func guide(_ id: String, _ region: String) throws -> Guide {
            try #require(Guide.catalog(AppLocale(language: language, region: region), library: library).first { $0.id == id })
        }
        let uk = try guide("silent-help", "GB")
        let georgia = try guide("silent-help", "GE")
        let other = try guide("silent-help", "001")
        #expect(uk.steps[1].text.contains("999"))
        #expect(uk.steps[1].text.contains("55"))
        let domestic = try guide("violence-at-home-now", "GB")
        #expect(domestic.steps[0].text.contains("999"))
        #expect(domestic.steps[0].text.contains("55"))
        for region in ["GE", "001"] {
            let local = try guide("violence-at-home-now", region)
            #expect(!local.steps[0].isRegional)
            #expect(!local.steps[0].text.contains("999") && !local.steps[0].text.contains("55"))
        }
        #expect(georgia.localHelp?.contains("GPS") == true)
        #expect(other.steps.count == uk.steps.count && !other.steps[1].isRegional)
        #expect(!other.steps.contains { $0.text.contains("55") || $0.text.contains("GPS") })
        #expect(!georgia.steps.contains { $0.text.contains("55") })
        let sweden = try guide("after-assault", "SE")
        let outside = try guide("after-assault", "001")
        #expect(sweden.steps[0].isRegional && !outside.steps[0].isRegional)
        #expect(sweden.steps[0].text.contains(language == .russian ? "В Швеции" : "In Sweden"))
        #expect(!outside.steps[0].text.contains(language == .russian ? "В Швеции" : "In Sweden"))
        let law = try guide("self-defence-law", "001")
        for country in ["GE", "RU", "BY", "UA", "AM", "AZ", "KZ", "UZ", "TJ", "TM", "KG", "DE", "FR", "GB"] {
            let local = try guide("self-defence-law", country)
            #expect(local.steps.count == law.steps.count && local.steps[1].isRegional && !law.steps[1].isRegional)
            #expect(local.steps.first?.text == law.steps.first?.text)
        }
    }

    @Test func discreetLinksAndJumpLabels() throws {
        let all = Guide.catalog(AppLocale(language: .russian, region: "GE"), library: library)
        let guide = try #require(all.first { $0.id == "intruder-at-home" })
        #expect(guide.discreet)
        #expect(guide.steps[0].shortcuts.contains { $0.step == 2 })
        #expect(guide.instruction(at: 2).hasPrefix(guide.steps[2].text))
        let scope = try #require(guide.scope)
        #expect(guide.instruction(at: 2).contains(scope))
        #expect(OpenGuide(guide: guide, step: 2).spoken == guide.instruction(at: 2))
        #expect(Guide.destination("silent-help", in: all) == nil)
        let passages = AnswerFinder.steps([guide], AppLocale(language: .russian, region: "GE"))
        #expect(String(passages[2].spoken.characters).contains(scope))
        #expect(guide.destinations(at: 0, in: all).map(\.id) == ["silent-help"])
        #expect(guide.destinations(at: 0, in: [guide]).isEmpty)
    }

    @Test func dangerInANonUrgentGuideDoesNotDependOnAvailableNumbers() {
        let question = "she passed out at the club and i think her drink was drugged"
        for region in ["GE", AppLocale.worldwide] {
            let app = AppLocale(language: .english, region: region)
            let search = GuideSearch(app, library: library)
            #expect(search.isNearDanger(question))
            #expect(search.subjects(question).isEmpty)
            #expect(search.urgent(question, certain: [])?.id == (region == "GE" ? SearchTerms.call : nil))
            #expect(search.find(question).first?.id == "spiked-drink")
        }
    }

    @Test func exactQuestionsRespectVisibilityAndTheRegionalCall() {
        for (language, query, id) in [(AppLanguage.english, "A man is attacking me!", "under-attack"),
                                      (.russian, "Меня тащат к машине!", "abduction-attempt")] {
            let app = AppLocale(language: language, region: "GE")
            let search = GuideSearch(app, library: library)
            #expect(search.find(query).first?.id == id)
            #expect(search.isNearDanger(query))
            #expect(search.urgent(query, certain: []).map(\.id) == id)
            let hidden = GuideLibrary(files: [:], withdrawals: GuideLibrary.bundledWithdrawals)
            #expect(GuideSearch(app, library: hidden).find(query).first?.id == SearchTerms.call)
            #expect(GuideSearch(AppLocale(language: language, region: "001"), library: hidden).find(query).isEmpty)
        }
    }
}

@Suite struct NaturalDisasterTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)

    @Test(arguments: AppLanguage.allCases)
    func disasterGuidesHaveAnActionAndAStage(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let topics = GuideTopics(Guide.catalog(app, library: library))
        let added: Set<String> = [
            "flash-flood", "sinking-car", "avalanche-caught", "debris-flow", "rockfall", "dam-failure", "tornado",
            "wildfire-outdoors", "lightning-strike", "storm-surge", "dust-storm", "blizzard", "hail",
            "volcanic-eruption", "volcanic-ash", "drought",
        ]
        let guides = topics[.disasters].filter { added.contains($0.id) }
        #expect(Set(guides.map(\.id)) == added)
        for guide in guides {
            let scope = try #require(guide.scope)
            if guide.id == "sinking-car" {
                let warning = try #require(guide.actionWarning)
                #expect(guide.instruction(at: 0).hasPrefix(warning + " " + guide.steps[0].text))
                #expect(guide.instruction(at: 0).hasSuffix(scope))
            } else {
                #expect(guide.instruction(at: 0).hasPrefix(scope + " "))
            }
            #expect(guide.instruction(at: 1) == (guide.steps[1].speech ?? guide.steps[1].text))
            #expect(GuideLibrary.urgentOrder.contains(guide.id) == (guide.urgency == .immediate))
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func regionalInstructionsUseTheCurrentCountry(_ language: AppLanguage) throws {
        var app = AppLocale(language: .german, region: "KG")
        app.homeRegion = "GE"
        app.guideLanguage = language
        func quake(_ app: AppLocale) throws -> Guide {
            try #require(Guide.catalog(app, library: library).first { $0.id == "earthquake" })
        }
        let local = try quake(app)
        let decision = try #require(Guide.catalog(app, library: library).first { $0.id == "evacuate-or-shelter" })
        let linked = try #require(decision.related(at: 1, in: app, library: library).first)
        #expect(linked.id == local.id)
        #expect(linked.steps[0].isRegional && linked.steps[0].text == local.steps[0].text)
        // The name can change with the grammatical case in the instruction.
        let country = switch language {
        case .english: "Kyrgyzstan"
        case .russian: "Кыргызстане"
        case .german: "Kirgisistan"
        case .french, .italian: "Kirghizistan"
        case .spanish: "Kirguistán"
        case .polish: "Kirgistanie"
        case .ukrainian: "Киргизстані"
        case .georgian: "ყირგიზეთში"
        case .romanian: "Kârgâzstan"
        case .portuguese: "Quirguistão"
        case .greek: "Κιργιστάν"
        case .hungarian: "Kirgizisztánban"
        case .czech: "Kyrgyzstánu"
        case .uzbek: "Qirg‘izistonda"
        case .kazakh: "Қырғызстанда"
        case .lithuanian: "Kirgizstane"
        case .latvian: "Kirgizstānā"
        case .estonian: "Kõrgõzstanis"
        case .swedish: "Kirgizistan"
        case .danish: "Kirgisistan"
        case .finnish: "Kirgisiassa"
        case .slovenian: "Kirgizistanu"
        case .armenian: "Ղրղզստանում"
        case .azerbaijani: "Qırğızıstanda"
        case .kyrgyz: "Кыргызстанда"
        case .tajik: "Қирғизистон"
        case .turkmen: "Gyrgyzystanda"
        }
        #expect(local.language == language && local.steps[0].text.contains(country))
        #expect(local.steps[0].isRegional && local.steps[2].isRegional)
        #expect(local.instruction(at: 0).hasSuffix(local.steps[0].text))
        app.region = "GE"
        let georgia = try quake(app)
        #expect(georgia.steps[0].isRegional && georgia.steps[0].text != local.steps[0].text)
        app.region = AppLocale.worldwide
        let other = try quake(app)
        #expect(!other.steps[0].isRegional && other.steps[0].text != local.steps[0].text)
    }

    @Test func theReaderCanReturnToTheStepWithTheShortcut() throws {
        let app = AppLocale(language: .russian, region: "KG")
        let guide = try #require(Guide.catalog(app, library: library).first { $0.id == "earthquake" })
        let driver = try #require(guide.steps[0].shortcuts.first { $0.label == "За рулём" })
        var place = OpenGuide(guide: guide)
        place.jump(to: driver.step)
        #expect(place.step == 8)
        place.step += 1
        place.goBack()
        #expect(place.step == 8)
        place.goBack()
        #expect(place.step == 0)
    }

    @Test func relatedGuidesUseOnlyTheCurrentVisibleLibrary() throws {
        let app = AppLocale(language: .english, region: "GE")
        let guide = try #require(Guide.catalog(app, library: library).first { $0.id == "car-in-flood" })
        let link = try #require(guide.steps[0].links.first)
        #expect(Guide.destination(link, in: Guide.catalog(app, library: library))?.guide.id == "sinking-car")
        let hidden = GuideLibrary(files: GuideLibrary.bundledFiles.filter { $0.key != "sinking-car" }, withdrawals: GuideLibrary.bundledWithdrawals)
        #expect(Guide.destination(link, in: Guide.catalog(app, library: hidden)) == nil)
    }
}

extension GuideTopicsTests {
    @Test(arguments: AppLanguage.allCases)
    func outdoorRoutesUseTheVisibleCatalog(_ language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let withdrawals = GuideLibrary.bundledWithdrawals
        let catalog = Guide.catalog(app, library: GuideLibrary(files: files, withdrawals: withdrawals))
        let limited = Guide.catalog(app, library: GuideLibrary(files: files.filter { !OutdoorTopic.allIDs.contains($0.key) }, withdrawals: withdrawals))
        let installed = Guide.catalog(app)
        let all = OutdoorTopic.allIDs
        #expect(all.isSubset(of: Set(catalog.map(\.id))))
        #expect(Set(GuideTopics(catalog)[.outdoors].map(\.id)).isSubset(of: all))
        #expect(OutdoorTopic.injury.ids.isSuperset(of: ["sprain", "spine-injury", "tourniquet"]))
        #expect(OutdoorTopic.wildlife.ids.contains("marine-sting"))
        #expect(OutdoorTopic.water.ids.isSuperset(of: ["marine-sting", "ice-self-rescue", "fell-through-ice",
                                                        "self-rescue-water", "person-in-water", "after-drowning"]))
        #expect(OutdoorTopic.weather.ids.contains("sunburn"))
        let urgent = OutdoorTopic.urgent.guides(in: catalog).map(\.id)
        #expect(urgent == catalog.filter { all.contains($0.id) && $0.urgency == .immediate }.map(\.id))
        #expect(urgent.contains("altitude-sickness"))
        #expect(urgent.contains("camping-carbon-monoxide"))
        for topic in OutdoorTopic.allCases {
            #expect(!topic.guides(in: catalog).isEmpty)
            #expect(topic.guides(in: limited).isEmpty)
            #expect(topic.guides(in: installed).map(\.id) == topic.guides(in: catalog).map(\.id))
            #expect(!topic.label(app).title.isEmpty)
            #expect(UIImage(systemName: topic.label(app).symbol) != nil)
        }
    }

    @Test func iceRescueFollowsTheSelectedPath() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let document = try #require(library.guides.first { $0.id == "fell-through-ice" })
        let guide = Guide(document, .russian)
        var place = OpenGuide(guide: guide)
        let scope = try #require(guide.scope)
        #expect(place.spoken.hasSuffix(scope))
        #expect(guide.steps[0].choices.compactMap(\.step) == [1, 5])
        #expect(guide.steps[0].choices.compactMap(\.guide) == ["submerged-person", "ice-self-rescue"])
        place.advance(to: 1)
        #expect(place.step == 1)
        place.goBack()
        #expect(place.step == 0)
        place.advance(to: 5)
        #expect(place.step == 5 && !place.canAdvance)
        #expect(guide.steps[place.step].links.contains("after-drowning"))
        place.goBack()
        #expect(place.step == 0)
        for target in [1, 2, 3, 4, 5] {
            place.advance(to: target)
            #expect(place.step == target)
        }
        place.goBack()
        #expect(place.step == 4)
        let care = try #require(library.destination("after-drowning"))
        for (id, branch, firstCompression) in [("cpr-adult", 4, 4), ("cpr-child", 5, 7)] {
            let link = try #require(care.steps[branch].continuations?.first { $0.guide == id })
            let destination = try #require(link.destination(in: library, language: .english))
            #expect(destination.step == firstCompression - 1 && !destination.canGoBack)
            let stale = GuideDocument.Link(guide: id, step: firstCompression, content: "obsolete", label: link.label)
            #expect(stale.destination(in: library, language: .english) == nil)
            let target = try #require(library.guides.first { $0.id == id })
            let list = Data(#"{"format":1,"withdrawn":[{"id":"\#(id)","versions":[\#(target.version)]}]}"#.utf8)
            let withdrawn = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list)
            #expect(withdrawn.withdrawals.contains(id, target.version))
            #expect(link.destination(in: withdrawn, language: .english) == nil)
        }
    }
}
