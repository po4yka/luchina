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

    @Test(arguments: AppLanguage.allCases)
    func evacuationRoutesRespectTheCurrentLibrary(_ language: AppLanguage) throws {
        let files = GuideLibrary.bundledFiles
        let app = AppLocale(language: language, region: "GE")
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        #expect(index.groups(in: .evacuationFamily) == GuideGrouping.evacuationFamily.groups)
        let location = try #require(catalog.first { $0.id == "safe-location-sharing" })
        #expect(location.discreet && location.callWarning?[language.rawValue]?.isEmpty == false)
        #expect(location.related(at: 0, in: app, library: library).isEmpty)
        let selection = Set(GuideGrouping.evacuationFamily.groups.flatMap { index[$0].map(\.id) })
        #expect(selection.isSuperset(of: ["chemical-release", "chemical-exposure", "chemical-indoors", "evacuation-with-infant", "family-drill"]))
        let publicOnly = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        for mode in [Mode.offline, .evacuating] {
            #expect(Set(mode.availableGuides(in: Guide.catalog(app, library: publicOnly)).map(\.id)) == GuideLibrary.appGuides)
        }
        var decision = try #require(catalog.first { $0.id == "evacuate-or-shelter" })
        #expect(decision.related(at: 1, in: app, library: library).first?.id == "earthquake")
        #expect(decision.related(at: 6, in: app, library: library).first?.id == "chemical-release")
        decision.version += 1
        #expect(decision.related(at: 1, in: app, library: library).isEmpty)
        let outside = try #require(catalog.first { $0.id == "chemical-release" })
        #expect(outside.related(at: 0, in: app, library: publicOnly).isEmpty)
        #expect(outside.related(at: 0, in: app, library: library).prefix(2).map(\.id) == ["chemical-indoors", "chemical-exposure"])
        for (id, step, target) in [("contact-plan", 1, "meeting-point"), ("overloaded-networks", 2, "share-status")] {
            let source = try #require(catalog.first { $0.id == id })
            let link = try #require(source.related(at: step, in: app, library: publicOnly).first)
            #expect(link.id == target && link.title == catalog.first { $0.id == target }?.title)
            let list = Data(#"{"format":1,"withdrawn":[{"id":"\#(target)","versions":[2]}]}"#.utf8)
            let revoked = GuideLibrary(files: files, withdrawals: list, showHidden: true)
            #expect(!source.related(at: step, in: app, library: revoked).contains { $0.id == target })
        }
    }

    @Test func correctedChildSearchKeepsTheCallAvailable() throws {
        let app = AppLocale(language: .russian, region: "GE")
        let list = GuideLibrary.bundledWithdrawals
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list, showHidden: true)
        #expect(library.withdrawals.contains("missing-child", 1))
        let corrected = try #require(library.guides.first { $0.id == "missing-child" })
        #expect(corrected.version > 1)
        let locked = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list)
        #expect(GuideSearch(app, library: locked).find("пропал ребёнок").first?.id == SearchTerms.call)
    }

    @Test func withdrawalRemovesTheLastItemAndUnknownPackagesRemainDiscoverable() {
        let withdrawals = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[2]}]}"#.utf8)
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
