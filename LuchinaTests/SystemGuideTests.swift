import AppIntents
import CoreSpotlight
import Foundation
import Testing
@testable import Luchina

@MainActor
struct SystemGuideTests {
    private nonisolated static let languages = AppLanguage.allCases

    /// A person who takes the phone must not find these guides in the search, in the suggestions or in a saved shortcut.
    @Test(arguments: languages) func `the system does not get a discreet guide`(language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        let discreet = Guide.catalog(app).filter(\.discreet)
        #expect(discreet.count > 50)
        let guides = GuideEntity.all(app)
        #expect(Set(guides.map(\.id)).isDisjoint(with: discreet.map(\.id)))
        #expect(Set(guides.map(\.title)).isDisjoint(with: discreet.map(\.title)))
        #expect(guides.count == Guide.catalog(app).count - discreet.count)
        #expect(Set(guides.map(\.id)).count == guides.count)
    }

    @Test func `the title of a discreet guide finds nothing`() {
        let app = AppLocale(language: .english, region: "GE")
        let ids = ["violence-at-home-now", "stalking", "suicidal-thoughts", "robbery"]
        let guides = Guide.catalog(app).filter { ids.contains($0.id) }
        #expect(guides.count == ids.count)
        for guide in guides {
            let found = GuideQuery.find(guide.title, app)
            #expect(found.allSatisfy { !ids.contains($0.id) }, "\(guide.id)")
            // A guide about another subject must not replace it.
            if GuideSearch(app).find(guide.title).first?.discreet == true { #expect(found.isEmpty, "\(guide.id)") }
        }
    }

    @Test func `a title finds its guide`() {
        #expect(GuideQuery.find("Burns and scalds", AppLocale(language: .english, region: "GE")).first?.id == "burns")
        #expect(GuideQuery.find("ожог", AppLocale(language: .russian, region: "GE")).first?.id == "burns")
    }

    /// Siri listens in the language of the iPhone, and the user can select another language in the app.
    @Test func `a guide has its title in the language of the iPhone`() throws {
        let app = AppLocale(language: .russian, region: "GE")
        let burns = try #require(GuideEntity.all(app, system: .english).first { $0.id == "burns" })
        #expect(burns.title == "Ожоги")
        #expect(burns.otherTitle == "Burns and scalds")
        #expect(burns.words.contains("scald") && burns.words.contains("ожог"))
        #expect(burns.attributeSet.title == "Ожоги")
        #expect(burns.attributeSet.alternateNames == ["Burns and scalds"])
        #expect(GuideEntity.all(app, system: .russian).first { $0.id == "burns" }?.otherTitle == nil)
    }

    /// An instruction without its conditions can cause harm, and a withdrawal cannot remove it from another screen of the system at once.
    @Test func `the search gets no instruction`() {
        let app = AppLocale(language: .english, region: "GE")
        let steps = Dictionary(uniqueKeysWithValues: Guide.catalog(app).map { ($0.id, $0.steps.map(\.text)) })
        for guide in GuideEntity.all(app, system: .english) {
            let attributes = guide.attributeSet
            #expect(attributes.contentDescription == nil && attributes.textContent == nil, "\(guide.id)")
            #expect(!(steps[guide.id] ?? []).contains(guide.words.joined(separator: " ")))
        }
    }

    @Test func `a withdrawn guide leaves the list`() throws {
        let app = AppLocale(language: .english, region: "GE")
        let burns = try #require(GuideLibrary.bundled.guides.first { $0.id == "burns" })
        let list = Data(#"{"format":1,"withdrawn":[{"id":"burns","versions":[\#(burns.version)]}]}"#.utf8)
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list)
        let guides = GuideEntity.all(app, library: library)
        #expect(!guides.isEmpty && !guides.contains { $0.id == "burns" })
        #expect(SystemGuides.version(guides) != SystemGuides.version(GuideEntity.all(app)))
    }

    @Test func `the list has a stable version for each language`() {
        let english = AppLocale(language: .english, region: "GE"), russian = AppLocale(language: .russian, region: "GE")
        #expect(SystemGuides.version(GuideEntity.all(english)) == SystemGuides.version(GuideEntity.all(english)))
        #expect(SystemGuides.version(GuideEntity.all(english)) != SystemGuides.version(GuideEntity.all(russian)))
    }

    /// The system accepts 1000 phrases of an app and ignores the others.
    @Test func `the phrases stay below the limit of the system`() async throws {
        let guides = try await GuideQuery().suggestedEntities()
        #expect(!guides.isEmpty && guides.count <= GuideQuery.suggestions)
        #expect((guides.count + PublicFunction.allCases.count) * 2 < 1000)
    }

    @Test func `an intent only asks for the guide`() async throws {
        defer { FunctionRequests.shared.next = nil }
        let found = try await GuideQuery().entities(for: ["burns"])
        let guide = try #require(found.first)
        _ = try await OpenGuideIntent(guide).perform()
        #expect(FunctionRequests.shared.next == .guide("burns"))
        // A saved shortcut keeps these names.
        #expect(OpenGuideIntent.persistentIdentifier == "OpenGuideIntent")
        #expect(GuideEntity.persistentIdentifier == "GuideEntity")
        let refused = try await GuideQuery().entities(for: ["violence-at-home-now", "unknown"])
        #expect(refused.isEmpty)
    }
}
