import Foundation
@testable import Luchina
import Testing

@Suite struct GuideTranslationTests {
    private static let translated = AppLanguage.allCases.filter { !AppLanguage.sourceLanguages.contains($0) }

    @Test(arguments: translated)
    func everyBundledGuideIsInTheLanguage(language: AppLanguage) throws {
        for document in GuideLibrary.bundled.guides {
            #expect(document.title[language.rawValue] != nil, "\(document.id)")
            let guide = Guide(document, language), english = Guide(document, .english)
            #expect(guide.language == language)
            #expect(guide.scope?.isEmpty != true)
            #expect(guide.steps.count == english.steps.count)
            for (step, original) in zip(guide.steps, english.steps) {
                #expect(!step.text.isEmpty && step.text != original.text, "\(document.id)")
                #expect(!step.text.contains("{"))
                #expect((step.speech == nil) == (original.speech == nil))
                #expect(step.choices.allSatisfy { !$0.label.isEmpty } && step.shortcuts.allSatisfy { !$0.label.isEmpty })
                #expect(step.continuations.allSatisfy { !$0.label.isEmpty } && step.destinations.allSatisfy { !$0.label.isEmpty })
                #expect([step.timerEnd, step.timerAction, step.choice, step.illustration?.label].allSatisfy { $0?.isEmpty != true })
                if let category = original.category {
                    let translated = try #require(step.category)
                    #expect(!translated.isEmpty && translated != category, "\(document.id)")
                }
                #expect(step.mentionsCPR == original.mentionsCPR)
            }
        }
    }

    /// The cards that each step of the English text opens. All languages use them, so the test finds them one time.
    private static let englishCards: [String: [Set<String>]] = {
        let english = AppLocale(language: .english, region: "GE")
        let catalog = Guide.catalog(english)
        return Dictionary(uniqueKeysWithValues: catalog.map { guide in
            (guide.id, guide.steps.indices.map { Set(guide.related(at: $0, in: english, catalog: catalog).map(\.id)) })
        })
    }()

    @Test(arguments: translated)
    func aNamedCardStillOpens(language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        let catalog = Guide.catalog(app)
        for guide in catalog {
            let originals = Self.englishCards[guide.id] ?? []
            for index in guide.steps.indices where originals.indices.contains(index) && !originals[index].isEmpty {
                let missing = originals[index].subtracting(guide.related(at: index, in: app, catalog: catalog).map(\.id))
                #expect(missing.isEmpty, "\(guide.id) \(index + 1)")
            }
        }
    }

    @Test(arguments: translated)
    func numbersUseTheLanguage(language: AppLanguage) throws {
        let guide = try #require(GuideLibrary.bundled.guides.first { $0.values.values.contains { $0.amount == 0.5 } })
        let steps = Guide(guide, language).steps.map(\.text).joined()
        #expect(steps.contains("0,5") && !steps.contains("0.5"))
    }

    @Test(arguments: translated)
    func theShelterAndRegionalTextIsInTheLanguage(language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        #expect(GuideTranslation.all(language.rawValue)[GuideTranslation.shelter]?.text.count == ShelterGuide.all.count)
        #expect(ShelterGuide.all.allSatisfy { $0.text(app) != $0.english && !$0.text(app).isEmpty })
        #expect(app.resources.silentHelp?.text[language.rawValue]?.contains("112") == true)
        for profile in RegionalCatalog.bundled?.profiles.values.map(\.self) ?? [] where profile.instructions != nil {
            let steps = profile.instructions?[language.rawValue] ?? []
            #expect(profile.contacts.allSatisfy { contact in steps.contains { $0.contains(contact.number) } })
        }
    }

    /// A package can bring another edition. A translation of the old edition must not describe it.
    @Test func anUpdatedGuideIsCompletelyInEnglish() throws {
        let data = try #require(GuideLibrary.bundledFiles["burns"])
        let guide = Guide(try GuideDocument.load(data, id: "burns"), .german)
        #expect(guide.language == .english)
        #expect(guide.steps.first?.text == Guide(try GuideDocument.load(data, id: "burns"), .english).steps.first?.text)
    }

    @Test(arguments: translated)
    func aCompletePhraseFindsItsGuide(language: AppLanguage) throws {
        let search = GuideSearch(AppLocale(language: language, region: "GE"))
        let phrase = try #require(GuideTranslation.all(language.rawValue)["burns"]?.phrases.first)
        #expect(search.find(phrase).first?.id == "burns")
    }
}
