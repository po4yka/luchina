import AVFoundation
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Luchina

struct RichTextTests {
    struct Examples: Decodable {
        struct Valid: Decodable {
            let name, text, plain, wording: String
            let blocks: [String]
        }

        struct Invalid: Decodable { let name, text: String }

        let valid: [Valid]
        let invalid: [Invalid]
    }

    private final class Token {}

    private static func examples() throws -> Examples {
        let url = try #require(Bundle(for: Token.self).url(forResource: "text-format", withExtension: "json"))
        return try JSONDecoder().decode(Examples.self, from: Data(contentsOf: url))
    }

    private func name(_ list: RichText.List) -> String {
        let nested = list.items.compactMap(\.nested).map(name)
        return (list.numbered ? "steps" : "list") + "(\(list.items.count))" + (nested.isEmpty ? "" : "[\(nested.joined(separator: ","))]")
    }

    private func name(_ block: RichText.Block) -> String {
        switch block {
        case .paragraph: "paragraph"
        case let .list(list): name(list)
        case let .callout(kind, blocks): "callout(\(kind.rawValue))[\(blocks.map(name).joined(separator: ","))]"
        case let .table(table): "table(\(table.rows.count)x\(table.columns.count))"
        case let .picture(name): "picture(\(name))"
        }
    }

    private func file(_ text: String, speech: String? = nil, illustrations: [String] = []) throws -> Data {
        let source = "https://example.com"
        var step: [String: Any] = ["text": ["en": text, "ru": text], "support": [["source": "a", "passage": "b"]]]
        if let speech { step["speech"] = ["en": speech, "ru": speech] }
        if !illustrations.isEmpty { step["illustrations"] = illustrations.map { ["name": $0, "label": ["en": "Water", "ru": "Вода"], "sha256": ""] } }
        return try JSONSerialization.data(withJSONObject: [
            "format": 1, "id": "synthetic", "version": 1, "urgency": "plan", "medical": false, "symbol": "drop", "license": "GPL-3.0-or-later", "updated": "2027-01-02",
            "sources": ["a": ["title": "a", "publisher": "b", "url": source, "region": "001", "published": "", "checked": "2027-01-02", "license": ""]],
            "values": ["cooling": ["amount": 20, "unit": "minute", "source": "a"], "rate": ["amount": 100, "unit": "per-minute", "source": "a"]],
            "title": ["en": "Burn", "ru": "Ожог"], "terms": ["en": "burn", "ru": "ожог"], "steps": [step],
        ])
    }

    private func guide(_ text: String, speech: String? = nil, illustrations: [String] = []) throws -> Guide {
        Guide(try GuideDocument.load(file(text, speech: speech, illustrations: illustrations), id: "synthetic"), .english)
    }

    @Test func `the app reads the shared examples`() throws {
        for example in try Self.examples().valid {
            let rich = RichText.isMarked(example.text) ? try #require(RichText(example.text), "\(example.name)") : nil
            let plain = rich?.plain ?? example.text
            #expect(plain == example.plain, "\(example.name)")
            #expect(plain.split(whereSeparator: \.isWhitespace).joined(separator: " ") == example.wording, "\(example.name)")
            #expect((rich?.blocks.map(name) ?? ["paragraph"]) == example.blocks, "\(example.name)")
            let speech = rich?.hasTable == true ? "Press." : nil
            let text = rich?.startsWithAction == false ? "Press.\n\n" + example.text : example.text
            #expect(throws: Never.self, "\(example.name)") {
                try GuideDocument.load(file(text, speech: speech, illustrations: rich?.pictures ?? []), id: "synthetic")
            }
        }
    }

    @Test func `a guide with a wrong text is not valid`() throws {
        for example in try Self.examples().invalid {
            #expect(throws: CocoaError.self, "\(example.name)") {
                try GuideDocument.load(file(example.text, speech: "Leave.", illustrations: example.text.contains("FirstAidCooling") ? ["FirstAidCooling"] : []), id: "synthetic")
            }
        }
    }

    @Test(arguments: [
        "_a_ **b**", "__a__ *b*", "+ a\n+ b\n\n**c**", "**a**\n\n---", "**a** &amp; b", "~~a~~ **b**", "**a**\n\n\nb", "**a** ", "**a** * b",
        "- a\n\n- b", "**a** https://example.com", "^[a](style: 'double')", "**a**\n\n![](Unknown)", "- a\n- b\n\n- c", "**a_b** c", "**a** a~b", "**«a»**b", "**a**\n\n![](FirstAidCooling)\n\n![](FirstAidCooling)",
        "**a**\n\n![](symbol:no.such.symbol) b", "![](FirstAidCooling)\n\na", "> [!TIP]\n> a\n\nb", "| a | b |\n| --- | --- |\n| a | b |", "**a** {unknown}",
    ])
    func `other syntax and a late first action are not valid`(text: String) throws {
        #expect(throws: CocoaError.self) { try GuideDocument.load(file(text, speech: "a", illustrations: text.contains("FirstAidCooling") ? ["FirstAidCooling"] : []), id: "synthetic") }
    }

    @Test func `a marked text has each picture of the step`() throws {
        #expect(throws: CocoaError.self) { try GuideDocument.load(file("**Cool** the burn.", illustrations: ["FirstAidCooling"]), id: "synthetic") }
        #expect(try guide("Cool the burn.", illustrations: ["FirstAidCooling"]).steps[0].illustrations.map(\.name) == ["FirstAidCooling"])
    }

    @Test func `a table needs its own speech`() throws {
        let text = "Press.\n\n| a | b |\n| --- | --- |\n| a | b |"
        #expect(throws: CocoaError.self) { try GuideDocument.load(file(text), id: "synthetic") }
        #expect(try guide(text, speech: "Press twice.").steps[0].speech == "Press twice.")
    }

    @Test func `one part of a text has one mark`() {
        for text in ["**^[a](style: 'underline')** b", "^[**a**](style: 'underline') b", "**a ^[b](style: 'underline')** c", "**a *b* c**"] {
            #expect(RichText(text) == nil, "\(text)")
        }
        #expect(RichText("**a** *b* ^[c](style: 'underline')")?.plain == "a b c")
    }

    @Test func `a value cannot become markup`() throws {
        let step = try #require(try guide("**Press.**\n\n{rate}. Count aloud.").steps.first)
        #expect(step.text == "Press.\n100. Count aloud.")
        #expect(step.rich?.blocks.map(name) == ["paragraph", "paragraph"])
    }

    @Test func `all bundled texts are valid and a text without markup stays as it is`() throws {
        for (id, data) in GuideLibrary.bundledFiles {
            let document = try GuideDocument.load(data, id: id, bundled: true)
            #expect(document.hasValidMarkup, "\(id)")
            for (index, step) in document.steps.enumerated() {
                let names = (step.illustrations ?? []).map(\.name)
                for text in [step.text] + (step.regional ?? [:]).values.map(\.text) {
                    for language in AppLanguage.allCases {
                        let source = try #require(text[language.rawValue])
                        if RichText.isMarked(source) {
                            let rich = try #require(document.rich(text, language), "\(id) \(index + 1) \(language)")
                            #expect(Set(rich.pictures).isSubset(of: names) && rich.symbols.allSatisfy { UIImage(systemName: $0) != nil })
                        } else if !source.contains("{") {
                            #expect(document.render(text, language) == source, "\(id) \(index + 1) \(language)")
                        }
                    }
                }
            }
            for step in Guide(document, .english).steps where step.rich == nil {
                #expect(step.lead == nil && !step.spoken.contains(RichText.pause))
            }
        }
    }

    @Test @MainActor func `the speech has a pause after each line and reads the title of a callout`() throws {
        var place = OpenGuide(guide: try guide("**Move** away.\n\n> [!DONT]\n> Do not use:\n>\n> - ice\n> - butter"))
        let parts = GuideReader.utterances(place.spoken)
        #expect(parts.map(\.speechString) == ["Move away.", "Do not do this", "Do not use:", "ice", "butter"])
        #expect(parts.dropLast().allSatisfy { $0.postUtteranceDelay > 0 } && parts.last?.postUtteranceDelay == 0)
        #expect(place.opening == "Move away.")
        #expect(place.guide.steps[0].rich?.blocks[1].label(AppLocale(language: .english, region: "GE"))
            == "Do not do this\nDo not use:\n1 of 2: ice\n2 of 2: butter")

        place = OpenGuide(guide: try guide("Leave now.\nCall for help."))
        #expect(GuideReader.utterances(place.spoken).map(\.speechString) == ["Leave now.\nCall for help."])
        #expect(place.opening == place.spoken)
    }

    @Test func `each row tells the columns of its cells`() throws {
        let rich = try #require(RichText("Press.\n\n| Person | Rate |\n| --- | --- |\n| Adult | {rate} |") { $0.replacing("{rate}", with: "100") })
        guard case let .table(table) = rich.blocks[1] else { Issue.record("No table"); return }
        #expect(table.label(row: 0) == "Person: Adult\nRate: 100")
    }

    @Test(arguments: AppLanguage.allCases)
    func `callout titles are in each language`(language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE"), english = AppLocale(language: .english, region: "GE")
        let kinds: [RichText.Callout] = [.warning, .dont, .tip, .note]
        #expect(Set(kinds.map { $0.title(app) }).count == kinds.count)
        for kind in kinds {
            #expect(UIImage(systemName: kind.symbol) != nil)
            if language != .english, kind != .tip { #expect(kind.title(app) != kind.title(english)) }
        }
    }

    @Test @MainActor func `a step with markup draws all its blocks`() throws {
        let text = "**Cool** the burn for {cooling} minutes.\n\n1. Open the ![](symbol:drop) tap.\n   - Use cool water.\n1. Wait.\n\n> [!WARNING]\n> Do not use ice.\n\n![](FirstAidCooling)\n\n| Person | Rate |\n| --- | --- |\n| Adult | {rate} |"
        let guide = try guide(text, speech: "Cool the burn.", illustrations: ["FirstAidCooling"])
        for size in [DynamicTypeSize.large, .accessibility5] {
            let blocks = guide.steps[0].rich?.blocks ?? []
            #expect(blocks.count == 5)
            for block in blocks {
                let view = RichBlockView(block: block, pictures: guide.steps[0].illustrations, language: .english, neutral: false)
                    .environment(\.dynamicTypeSize, size).frame(width: 320)
                let image = try #require(ImageRenderer(content: view).uiImage)
                #expect(image.size.width == 320 && image.size.height > 15)
            }
        }
    }
}
