import Foundation
@testable import Luchina
import Testing
import UIKit

@Suite struct GuideTopicsTests {
    @Test func firstAidIncludesEveryHealthGuideAndOnlyVisibleLinks() throws {
        let app = AppLocale(language: .russian, region: "001")
        let full = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: full)
        let sections = FirstAidSection.sections(in: catalog)
        let ids = sections.flatMap { $0.cards.map(\.id) }
        #expect(sections.count == 11)
        #expect(ids.count == Set(ids).count)
        #expect(Set(ids) == FirstAidSection.identifiers)
        #expect(Set(GuideTopics(catalog)[.health].map(\.id)).isSubset(of: Set(ids)))
        #expect(FirstAidSection.sections(in: []).isEmpty)
        let partial = FirstAidSection.sections(in: catalog.filter { $0.id == "child-fever" })
        #expect(partial.map(\.id) == ["children"])
        #expect(partial.first?.cards.map(\.id) == ["child-fever"])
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
