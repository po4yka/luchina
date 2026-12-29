import Foundation
@testable import Luchina
import Testing
import UIKit

@Suite struct GuideTopicsTests {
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

@Suite struct PersonalSafetyTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)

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
        #expect(uk.steps[1].text.contains("55"))
        #expect(georgia.steps[1].text.contains("GPS"))
        #expect(other.steps.count + 1 == uk.steps.count)
        #expect(!other.steps.contains { $0.text.contains("55") || $0.text.contains("GPS") })
        #expect(!georgia.steps.contains { $0.text.contains("55") })
        let law = try guide("self-defence-law", "001")
        for country in ["GE", "RU", "BY", "UA", "AM", "AZ", "KZ", "UZ", "TJ", "TM", "KG", "DE", "FR", "GB"] {
            let local = try guide("self-defence-law", country)
            #expect(local.steps.count == law.steps.count + 1)
            #expect(local.steps.first?.text == law.steps.first?.text)
        }
    }

    @Test func discreetLinksAndJumpLabels() throws {
        let all = Guide.catalog(AppLocale(language: .russian, region: "GE"), library: library)
        let guide = try #require(all.first { $0.id == "intruder-at-home" })
        #expect(guide.discreet)
        #expect(guide.steps[2].part != nil)
        #expect(guide.spokenStep(2).hasPrefix(guide.steps[2].text))
        let scope = try #require(guide.scope)
        #expect(guide.spokenStep(2).contains(scope))
        let passages = AnswerFinder.steps([guide], AppLocale(language: .russian, region: "GE"))
        #expect(String(passages[2].spoken.characters).contains(scope))
        #expect(guide.destinations(at: 0, in: all).map(\.id) == ["silent-help"])
        #expect(guide.destinations(at: 0, in: [guide]).isEmpty)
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
