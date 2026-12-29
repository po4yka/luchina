import Foundation
@testable import Luchina
import Testing
import UIKit

@Suite struct GuideTopicsTests {
    @Test func trackingAlertRequirementsKeepTheVersionSeparator() throws {
        let data = try #require(GuideLibrary.bundledFiles["hidden-tracker"])
        let document = try GuideDocument.load(data, id: "hidden-tracker")
        for language in AppLanguage.guideLanguages {
            let guide = Guide(document, language)
            #expect(guide.steps.contains { $0.text.contains("iOS 14.5") && $0.text.contains("iOS 17.5") })
        }
    }

    @Test func digitalSectionsUseOnlyTheSuppliedCatalog() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(AppLocale(language: .english, region: "GE"), library: library)
        let ids = Set(DigitalSection.sections.keys)
        #expect(ids.count == 23)
        #expect(ids.isSubset(of: Set(GuideTopics(catalog)[.digital].map(\.id))))
        for card in catalog where ids.contains(card.id) {
            #expect(card.discreet && card.medical)
            #expect(UIImage(systemName: card.icon) != nil, "\(card.icon)")
            let related = DigitalSection.related(to: card.id, in: catalog)
            #expect(!related.isEmpty && !related.contains { $0.id == card.id })
            #expect(DigitalSection.related(to: card.id, in: [card]).isEmpty)
        }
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

    @Test func everyBundledGuideHasOneSubjectAndAStage() throws {
        let groups = GuideGrouping.allCases.flatMap(\.groups)
        #expect(Set(groups) == Set(GuideGroup.allCases))
        #expect(groups.count == Set(groups).count)
        #expect(Set(GuideTopics.membership.keys) == Set(GuideLibrary.bundledFiles.keys))
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let app = AppLocale(language: .russian, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        let topics = index.groups(in: .topic)
        #expect(topics.count == 13)
        #expect(index[.infant].contains { $0.id == "cpr-child" })
        #expect(!index[.infant].contains { $0.id == "cpr-adult" })
        #expect(index[.noPower].contains { $0.id == "power-cut" })
        #expect(index[.noWater].contains { $0.id == "infant-feeding" })
        #expect(index[.home].contains { $0.id == "home-fire" })
        #expect(!topics.contains(.other))
        let all = topics.flatMap { index[$0].map(\.id) }
        #expect(all.sorted() == GuideLibrary.bundledFiles.keys.sorted())
        let stages = index.groups(in: .stage).flatMap { index[$0].map(\.id) }
        #expect(Set(stages) == Set(all))
        #expect(index[.danger].map(\.id) == catalog.filter { $0.urgency == .immediate && $0.id != SearchTerms.call }.map(\.id))
        for group in groups {
            #expect(UIImage(systemName: group.label(app).symbol) != nil, "\(group)")
            let ids = index[group].map(\.id)
            #expect(ids == catalog.map(\.id).filter { ids.contains($0) })
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func onlyVisibleGuidesContributeToCollections(_ language: AppLanguage) {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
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

    @Test func withdrawalRemovesTheLastItemAndUnknownPackagesRemainDiscoverable() {
        let withdrawals = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[1]}]}"#.utf8)
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: withdrawals)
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

    @Test(arguments: AppLanguage.allCases)
    func waterLinksStayInsideVisibleCatalog(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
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
            for link in guide.steps.flatMap(\.links) {
                let target = try #require(Guide.destination(link, in: catalog))
                #expect(target.id != guide.id)
                #expect(Guide.destination(link, in: catalog.filter { $0.id != target.id }) == nil)
            }
        }
        #expect(Guide.destination("hygiene-without-water#wash", in: catalog)?.step == 1)
        #expect(Guide.destination("hygiene-without-water#removed", in: catalog) == nil)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"safer-water","versions":[1]}]}"#.utf8)
        let filtered = GuideLibrary(files: files, withdrawals: withdrawn, showHidden: true)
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

    @Test(arguments: AppLanguage.guideLanguages)
    func noticesNeverContinueIntoAnotherRestriction(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "001")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: library)
        var place = try #require(Guide.destination("tap-water-notice", in: catalog))
        #expect(place.selecting && place.next == nil && place.previous == nil)
        #expect(place.choices == [1, 2, 6, 8])
        place.step = 1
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

@Suite struct NaturalDisasterTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)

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
            #expect(guide.instruction(at: 0).hasPrefix(scope + " "))
            #expect(guide.instruction(at: 1) == (guide.steps[1].speech ?? guide.steps[1].text))
            #expect(GuideLibrary.urgentOrder.contains(guide.id) == (guide.urgency == .immediate))
        }
    }

    @Test(arguments: AppLanguage.guideLanguages)
    func regionalInstructionsUseTheCurrentCountry(_ language: AppLanguage) throws {
        var app = AppLocale(language: .german, region: "KG")
        app.homeRegion = "GE"
        app.guideLanguage = language
        func quake(_ app: AppLocale) throws -> Guide {
            try #require(Guide.catalog(app, library: library).first { $0.id == "earthquake" })
        }
        let local = try quake(app)
        #expect(local.steps[0].text.contains(language == .english ? "Kyrgyzstan" : "Кыргызстан"))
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
        let hidden = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        #expect(Guide.destination(link, in: Guide.catalog(app, library: hidden)) == nil)
    }
}
