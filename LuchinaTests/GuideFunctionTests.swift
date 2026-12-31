@testable import Luchina
import SwiftUI
import Testing

@MainActor @Suite struct GuideFunctionTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)

    /// A moved step must not leave a link beside another instruction.
    @Test func eachLinkIsBesideTheStepThatDescribesIt() throws {
        let words: [String: [Int: String]] = [
            "trusted-iphones": [1: "Trusted iPhones", 2: "Connect nearby", 3: "message", 4: "Show codes", 5: "carry", 6: "Large files", 7: "Remove this iPhone"],
            "nearby-messengers": [3: "iPhones"],
            "offline-communication": [4: "walking distance"],
            "offline-file-transfer": [0: "AirDrop"],
            "local-network": [2: "maps"],
            "backup-communication": [5: "times when everyone listens"],
            "communication-schedule": [0: "check-in window", 1: "radio channel"],
            "communication-log": [1: "columns"],
            "short-message": [1: "who the message is for"],
            "satellite-communication": [4: "clear view"],
        ]
        #expect(Set(words.keys) == Set(GuideFunction.steps.keys))
        for (id, steps) in GuideFunction.steps {
            let guide = Guide(try #require(library.destination(id)), .english)
            #expect(!guide.discreet)
            #expect(Set(steps.keys) == Set(words[id]?.keys.map(\.self) ?? []), "\(id)")
            for (step, functions) in steps {
                try #require(guide.steps.indices.contains(step))
                #expect(!functions.isEmpty)
                let word = try #require(words[id]?[step])
                #expect(guide.steps[step].text.localizedCaseInsensitiveContains(word), "\(id) \(step)")
            }
        }
    }

    /// The guide names buttons. A new button text needs a new guide text.
    @Test(arguments: AppLanguage.allCases) func theGuideNamesTheButtonsOfTheApp(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let text = Guide(try #require(library.destination("trusted-iphones")), language).steps.map(\.text).joined(separator: " ")
        let buttons = ["Invite a member", "Scan a code", "Connect nearby", "Show codes", "Remove this iPhone", "Received", "Trust this iPhone", "Scan the answer", "Scan their code", "Send the status"].map { app.text(.init($0), table: "Exchange") }
            + ["Large files", "Carry messages for trusted iPhones", "Give the waiting messages to a carrier"].map { app.text(.init($0), table: "Sharing") }
        for button in buttons { #expect(text.contains(button), "\(language) \(button)") }
    }

    /// Knowledge has no privacy cover, so only the Family tab can show private data.
    @Test func privateFunctionsOpenOnlyInTheFamilyTab() {
        #expect(GuideFunction.allCases.filter(\.isPrivate) == [.exchange, .contactTimes, .communication])
        #expect(EnvironmentValues().openFunction == nil)
    }

    @Test(arguments: AppLanguage.allCases) func theGuideIsConnected(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let name = try #require(SearchTerms.bundled["trusted-iphones"]?[language.rawValue]?.exact?.first)
        #expect(GuideSearch(app, library: library).find(name).first?.id == "trusted-iphones")
        for id in ["offline-communication", "nearby-messengers", "backup-communication", "offline-file-transfer"] {
            let guide = Guide(try #require(library.destination(id)), language)
            #expect(guide.steps.contains { $0.links.contains("trusted-iphones") }, "\(id)")
        }
        #expect(GuideFunction.allCases.allSatisfy { !$0.title(app).isEmpty })
    }
}
