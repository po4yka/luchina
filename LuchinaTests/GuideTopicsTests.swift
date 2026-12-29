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
        #expect(topics.count == 12)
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
}
