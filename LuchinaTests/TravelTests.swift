import Foundation
import SwiftUI
@testable import Luchina
import Testing

@Suite @MainActor struct TravelTests {
    private func package(_ id: String, _ type: String, _ languages: [String], _ files: [String], regions: [String] = []) throws -> PackageManifest {
        let data = TestPackage(id: id, type: type, files: Dictionary(uniqueKeysWithValues: files.map { ($0, Data([1])) }),
                               changes: ["languages": languages, "regions": regions]).manifest
        return try PackageManifest.read(data, app: "9.0.0")
    }

    @Test func confinesModelsToTheirDeclaredDirectionAndScript() throws {
        let files = ["weights.bin", "vocabulary.json"]
        let pair = try package("opus.ka-ru", "translation", ["ka", "ru"], files)
        #expect(pair.type == .translation)
        #expect(throws: PackageError.invalid) { try package("opus.ka-ru", "translation", ["ru", "ka"], files) }
        #expect(throws: PackageError.invalid) { try package("opus.ka-ru", "translation", ["ka", "ru"], ["weights.bin"]) }
        #expect(throws: PackageError.invalid) { try package("ocr.ka", "ocr", ["ka"], ["hye.traineddata"]) }
        #expect(throws: PackageError.invalid) { try package("language-id.tinylid", "languageID", [], ["tinylid.bin"]) }
        for (language, script) in PackageManifest.scripts {
            let manifest = try package("ocr." + language, "ocr", [language], [script + ".traineddata"])
            #expect(manifest.type == .ocr)
        }
    }

    @Test func rejectsAChangedTranslatorIndexOrDirection() throws {
        for model in TravelModel.allCases {
            let data = TestPackage(id: model.id, type: "translation", files: [:]).manifest
            var fields = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
            fields["languages"] = model.languages
            fields["memory"] = model.memory
            fields["size"] = model.size
            fields["redistribution"] = false
            let license = model == .translategemma ? 8431 : 11347
            var files = [
                PackageManifest.File(path: "weights.bin", size: Int64(model.weights.size), sha256: model.weights.digest),
                PackageManifest.File(path: "index.json", size: Int64(model.index.size), sha256: model.index.digest),
                PackageManifest.File(path: "LICENSE", size: Int64(license), sha256: String(repeating: "a", count: 64))
            ]
            if model != .madlad {
                files.append(.init(path: "Notice", size: model == .tbilisi ? 1416 : 97, sha256: String(repeating: "b", count: 64)))
            }
            fields["files"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(files))
            func read() throws -> PackageManifest {
                try PackageManifest.read(JSONSerialization.data(withJSONObject: fields), app: "0.10.0")
            }
            let package = try read()
            #expect(!AnswerModels.canDownload(package, memory: 2 << 30))
            #expect(AnswerModels.canDownload(package, memory: 6 << 30))
            fields["languages"] = ["ru", "ka"]
            #expect(throws: PackageError.invalid) { try read() }
            fields["languages"] = model.languages
            files[1] = .init(path: "index.json", size: Int64(model.index.size), sha256: model.weights.digest)
            fields["files"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(files))
            #expect(throws: PackageError.invalid) { try read() }
        }
    }

    @Test func destinationAndLanguageAreIndependent() throws {
        #expect(TravelPlan.suggestion("GE") == "ka")
        let basic = TravelPlan(region: "GE", source: "ka", target: "ru", level: .basic)
        let trip = TravelPlan(region: "GE", source: "ka", target: "ru", level: .travel)
        let stay = TravelPlan(region: "GE", source: "ka", target: "ru", level: .residence)
        let map = try package("map.georgia", "map", [], ["map.pmtiles"], regions: ["GE"])
        let other = try package("map.armenia", "map", [], ["map.pmtiles"], regions: ["AM"])
        let local = try package("speech.ka-hy", "speech", ["ka", "hy"], ["model.tzf", "vad.onnx"])
        let mine = try package("speech.en-ru-uk", "speech", ["en", "ru", "uk"], ["model.tzf", "vad.onnx"])
        let opus = try package("opus.ka-ru", "translation", ["ka", "ru"], ["weights.bin", "vocabulary.json"])
        #expect(!basic.suggested(map) && trip.suggested(map) && !stay.includes(other))
        #expect(basic.suggested(local) && !trip.suggested(mine) && stay.suggested(mine))
        #expect(basic.suggested(opus) && !TravelPlan(region: "GE", source: "ka", target: "en", level: .travel).includes(opus))
        #expect(!Translator.hasPackage("ru", "ka"))
        #expect(Translator.hasPackage("ka", "en"))
    }

    @Test func matchesOnlyCompleteSignsAndPreservesTheirNumber() {
        #expect(GeorgianSigns.match("გასასვლელი 012", target: "ru") == "Выход 012")
        #expect(GeorgianSigns.match("ᲗᲑᲘᲚᲘᲡᲘ", target: "en") == "Tbilisi")
        #expect(GeorgianSigns.match("არ შეხვიდეთ შენობაში.", target: "ru") == "Не входите в здание.")
        #expect(GeorgianSigns.match("არ შეხვიდეთ შენობაში დღეს", target: "ru") == nil)
        #expect(GeorgianSigns.match("თბილისი", target: "fr") == nil)
    }

    @Test func warnsOnChangedDetails() {
        #expect(TranslationChecks.differences("გასასვლელი 12, 15:30", "Выход 12, 15:30").isEmpty)
        #expect(TranslationChecks.differences("გასასვლელი 12", "Выход 21").contains("12"))
        #expect(TranslationChecks.differences("არ შეხვიდეთ", "Войдите").contains("არ"))
        #expect(TranslationChecks.differences("თბილისი", "Batumi").contains("თბილისი"))
        #expect(TranslationChecks.differences("12 კმ", "12 m").contains("კმ"))
        #expect(TranslationChecks.differences("23.04, 12:00", "23.04, 12:30").contains("12:00"))
        #expect(TranslationChecks.differences("50 ლარი", "50").contains("ლარი"))
        #expect(TranslationChecks.differences("12, 12", "12").contains("12"))
    }

    @Test func readsLegacyRecordingsAndKeepsBilingualTimeCodes() throws {
        var item = Announcement(id: UUID(), date: .now, language: "ka", duration: 5, text: "თბილისი")
        let old = try JSONEncoder().encode(item)
        #expect(try JSONDecoder().decode(Announcement.self, from: old).captions == nil)
        item.captions = [.init(start: 0.3, end: 1.2, text: item.text, translation: "Тбилиси")]
        item.target = "ru"
        item.candidates = ["ka", "hy"]
        #expect(try JSONDecoder().decode(Announcement.self, from: JSONEncoder().encode(item)) == item)
        #expect(SpeechModels.decoderLanguage("uz") == "uz-Latn")
        #expect(SpeechModels.decoderLanguage("no") == "no-Bokmål")
        #expect(AnnouncementDecoder.base("sr_latn") == "sr")
        #expect(AnnouncementDecoder.base("uz-Cyrl") == "uz")
    }

    @Test func rejectsUnreadableWeights() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let weights = folder.appending(path: "weights.bin")
        let vocab = folder.appending(path: "vocabulary.json")
        try Data([1]).write(to: weights)
        try Data(#"{"pieces":["</s>","<unk>","<pad>"],"scores":{"ა":-1},"unknown":1}"#.utf8).write(to: vocab)
        await #expect(throws: CocoaError.self) { try await Opus().translate("თბილისი", weights: weights, vocabulary: vocab) }
    }

    @Test func largeTripScreenFitsEachLanguage() throws {
        func list(_ view: UIView) -> UIScrollView? {
            if let view = view as? UIScrollView { return view }
            return view.subviews.lazy.compactMap { list($0) }.first
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: language == .english ? "AM" : "GE")
            let screens = [
                AnyView(TravelPreparation(region: "GE")),
                AnyView(GeorgiaTranslators(store: .shared)),
                AnyView(TranslatorsView(source: "ka", target: "ru")),
                AnyView(TranslationComparison(original: "გასასვლელი 12", translation: "Вход 12", source: "ka", target: "ru",
                                              trace: TranslationTrace(route: .viaGemma, intermediate: "Exit 12")))
            ]
            for screen in screens {
                let view = NavigationStack { screen }
                    .environment(Session()).environment(\.appLocale, app).environment(\.locale, app.currentLocale)
                    .dynamicTypeSize(.accessibility3)
                let host = UIHostingController(rootView: view)
                window.isHidden = true
                window.rootViewController = host
                window.isHidden = false
                window.layoutIfNeeded()
                host.view.layoutIfNeeded()
                let scroll = try #require(list(host.view))
                #expect(scroll.bounds.width > 0 && scroll.contentSize.width <= scroll.bounds.width + 1, "\(language)")
                #expect(scroll.contentSize.height > 0)
            }
        }
    }
}
