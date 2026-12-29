import Foundation
@testable import Luchina
import Testing

@Suite struct PowerTests {
    private let ru = Locale(identifier: "ru_RU")

    @Test func thePlanSurvivesAHouseholdRoundTripAndOldPlansHaveNoEquipment() throws {
        var house = Household()
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        let original = try encoder.encode(house)
        #expect(try decoder.decode(Household.self, from: original).outagePlan == nil)
        var plan = StoredPowerPlan()
        plan.supplier = "Example supplier"
        plan.network = "Example utility"
        plan.appliances[0].name = "Router"
        house.outagePlan = plan
        #expect(try decoder.decode(Household.self, from: encoder.encode(house)).outagePlan == plan)
        plan.appliances.append(plan.appliances[0])
        house.outagePlan = plan
        #expect(!house.valid)
    }

    @Test func noPartialSumOrRuntimeWhenInputsAreMissingOrTheStartingLoadIsTooHigh() throws {
        var plan = StoredPowerPlan(capacity: "1000", charge: "90", reserve: "10", rated: "120",
                                   surge: "200", lower: "75", upper: "90", fuel: "6", consumption: "1,5")
        #expect(plan.fuelTime(in: ru) == 4)
        #expect(plan.estimate(in: ru) == nil)
        plan.appliances[0] = .init(watts: "50", start: "200", hours: "12")
        let estimate = try #require(plan.estimate(in: ru))
        #expect(estimate.shortestHours == 24)
        let high = try #require(estimate.longestHours)
        #expect(abs(high - 28.8) < 0.000001)
        plan.appliances.append(.init())
        #expect(plan.estimate(in: ru) == nil)
        plan.appliances[1].enabled = false
        plan.appliances[0].start = "201"
        let overload = try #require(plan.estimate(in: ru))
        #expect(overload.shortestHours == nil && overload.longestHours == nil)
        plan.lower = "70,5"
        #expect(plan.estimate(in: ru) == nil)
    }

    #if DEBUG
    @Test(arguments: [AppLanguage.english, .russian])
    func separateMedicalQuestionsAndWithdrawnTargets(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let search = GuideSearch(app, library: library)
        for id in ["medical-devices-without-power", "cold-medicines", "insulin-outage"] {
            let example = try #require(GuidePhrases.bundled[language.rawValue]?[id]?.first)
            let best = try #require(search.near(example.text).first)
            #expect(best.guide.id == id)
            #expect(best.isDanger == (id == "medical-devices-without-power"))
        }
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"insulin-outage","versions":[1]}]}"#.utf8)
        let limited = GuideLibrary(files: files, withdrawals: withdrawn, showHidden: true)
        let catalog = Guide.catalog(app, library: limited)
        let main = try #require(catalog.first { $0.id == "power-cut" })
        let step = try #require(main.steps.firstIndex { $0.links.contains("insulin-outage") })
        let available = main.steps[step].links.compactMap { Guide.destination($0, in: catalog)?.id }
        #expect(available.contains("cold-medicines"))
        #expect(!available.contains("insulin-outage"))
        #expect(!GuideTopics(catalog)[.noPower].contains { $0.id == "insulin-outage" })
    }

    @Test(arguments: AppLanguage.allCases)
    func allSectionsUseOnlyVisibleGuides(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let withdrawals = Data(#"{"format":1,"withdrawn":[]}"#.utf8)
        let library = GuideLibrary(files: files, withdrawals: withdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: library)
        let groups = OutageGroup.allCases
        #expect(groups.count == 6)
        let topic = GuideTopics(catalog)
        #expect(Set(Mode.blackout.guides).isSubset(of: topic[.noPower].map(\.id)))
        let ordered = groups.flatMap { $0.visible(in: catalog) }
        #expect(ordered.count == 33 && Set(ordered.map(\.id)).count == 33)
        #expect(groups.allSatisfy { !$0.title(app).isEmpty && $0.visible(in: []).isEmpty })
        let medical = try #require(ordered.first { $0.id == "medical-devices-without-power" })
        #expect(medical.urgency == .immediate)
        let wire = try #require(ordered.first { $0.id == "power-line-down" })
        #expect(wire.steps.compactMap(\.choice).count == 4)
        let start = OpenGuide(guide: wire)
        #expect(start.selecting && start.next == nil && start.choices == [1, 3, 5, 7])
        for index in wire.steps.indices {
            let expected = index == 0 ? start.choices : ([5, 6].contains(index) ? [7] : [])
            #expect(OpenGuide(guide: wire, step: index).availableChoices == expected)
        }
        for index in start.choices {
            let branch = OpenGuide(guide: wire, step: index)
            #expect(branch.previous == 0)
            #expect(OpenGuide(guide: wire, step: branch.path.upperBound - 1).next == nil)
        }
        for guide in ordered {
            for (i, step) in guide.steps.enumerated() where !step.links.isEmpty {
                #expect(step.links.compactMap { Guide.destination($0, in: catalog)?.id } == step.links)
                #expect(step.links.allSatisfy { Guide.destination($0, in: []) == nil })
                #expect(OpenGuide(guide: guide, step: i).spoken.contains(step.speech ?? step.text))
            }
        }
    }
    #endif
}
