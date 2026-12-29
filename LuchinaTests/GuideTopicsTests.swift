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
        #expect(topics.count == 13)
        #expect(index[.injuries].count == 34)
        #expect(index[.injuries].contains { $0.id == "severe-bleeding" })
        #expect(index[.injuries].contains { $0.id == "marine-sting" })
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

    @Test(arguments: [AppLanguage.russian, .english])
    func injuryStepsAndTimers(_ language: AppLanguage) throws {
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let restricted = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals)
        func guide(_ id: String) throws -> Guide {
            Guide(try #require(library.guides.first { $0.id == id }), language)
        }
        let bleeding = try guide("severe-bleeding")
        #expect(bleeding.steps.first?.shortcuts.first?.index == 3)
        #expect(bleeding.steps[3].text.contains("5") && bleeding.steps[3].text.contains("7"))
        #expect(!bleeding.steps.contains { $0.timer != nil })
        #expect(bleeding.related(at: 0, in: library, language: language).contains { $0.id == "tourniquet" })
        #expect(bleeding.related(at: 0, in: restricted, language: language).isEmpty)
        let burns = try guide("burns")
        #expect(burns.steps.compactMap(\.timer) == [1200, 3600, 1200])
        #expect(try guide("nosebleed").steps[1].timer == 600)
        #expect(try guide("animal-bite").steps[3].timer == 900)
        #expect(try guide("marine-sting").steps[3].timer == 1800)
        #expect(try guide("sprain").steps[3].timer == 1200)
        #expect(burns.spokenInstruction(at: 0).hasPrefix(burns.steps[0].text))
        let scope = try #require(burns.scope)
        #expect(burns.spokenInstruction(at: 0).hasSuffix(scope))
        for item in library.guides {
            let card = Guide(item, language)
            for shortcut in card.steps[0].shortcuts {
                #expect(!shortcut.label.isEmpty && shortcut.index > 0 && card.steps.indices.contains(shortcut.index))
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
}
