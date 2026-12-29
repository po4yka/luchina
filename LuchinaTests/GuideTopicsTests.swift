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

extension GuideTopicsTests {
    @Test(arguments: AppLanguage.allCases)
    func outdoorRoutesUseTheVisibleCatalog(_ language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let withdrawals = GuideLibrary.bundledWithdrawals
        let preview = GuideLibrary(files: files, withdrawals: withdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: preview)
        let publicCatalog = Guide.catalog(app, library: GuideLibrary(files: files, withdrawals: withdrawals))
        let all = OutdoorTopic.allIDs
        #expect(all.isSubset(of: Set(catalog.map(\.id))))
        #expect(Set(GuideTopics(catalog)[.outdoors].map(\.id)).isSubset(of: all))
        let urgent = OutdoorTopic.urgent.guides(in: catalog).map(\.id)
        #expect(urgent == catalog.filter { all.contains($0.id) && $0.urgency == .immediate }.map(\.id))
        #expect(urgent.contains("altitude-sickness"))
        #expect(urgent.contains("camping-carbon-monoxide"))
        for topic in OutdoorTopic.allCases {
            #expect(!topic.guides(in: catalog).isEmpty)
            #expect(topic.guides(in: publicCatalog).isEmpty)
            #expect(!topic.label(app).title.isEmpty)
            #expect(UIImage(systemName: topic.label(app).symbol) != nil)
        }
    }

    @Test func iceRescueFollowsTheSelectedPath() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let document = try #require(library.guides.first { $0.id == "fell-through-ice" })
        let guide = Guide(document, .russian)
        var place = OpenGuide(guide: guide)
        let scope = try #require(guide.scope)
        #expect(place.spokenInstruction.hasPrefix(scope))
        let jump = try #require(guide.steps[0].links.first { $0.step == 6 })
        place.advance(to: jump.step)
        #expect(place.step == 5)
        place.previous()
        #expect(place.step == 0)
        for _ in 0..<5 { place.advance() }
        #expect(place.step == 9)
        place.previous()
        #expect(place.step == 4)
        for (id, firstCompression) in [("cpr-adult", 4), ("cpr-child", 7)] {
            let link = try #require(guide.steps[9].links.first { $0.guide == id })
            #expect(link.destination(in: library, language: .english)?.step == firstCompression - 1)
            let stale = GuideDocument.Link(guide: id, step: firstCompression, content: "obsolete", label: nil)
            #expect(stale.destination(in: library, language: .english) == nil)
            let hidden = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
            #expect(link.destination(in: hidden, language: .english) == nil)
        }
    }
}
