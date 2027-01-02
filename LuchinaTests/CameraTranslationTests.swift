@testable import Luchina
import SwiftUI
import Testing

@MainActor
struct CameraTranslationTests {
    private func plan(_ target: String = "ru") throws -> CameraPlan {
        CameraPlan(source: "ka", target: target, engine: try #require(CameraOCR.engine("ka")), route: nil)
    }

    private func image(_ text: String = "") throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 960, height: 640)
        return try #require(UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            (text as NSString).draw(at: CGPoint(x: 70, y: 50), withAttributes: [.font: UIFont.systemFont(ofSize: 96), .foregroundColor: UIColor.black])
        }.cgImage)
    }

    @Test func signsRequireCompleteMatchesAndKeepNumbers() async throws {
        let georgian = try plan()
        #expect(try await georgian.translate("ყავა 3,50 ₾")?.text == "Кофе 3,50 ₾")
        #expect(try await georgian.translate("გამგზავრება 15:30")?.text == "Отправление 15:30")
        #expect(try await georgian.translate("არ შეხვიდეთ შენობაში")?.text == "Не входите в здание")
        #expect(try await georgian.translate("წყალი 2 არ") == nil)
        #expect(try await georgian.translate("ყავა 3,50 C") == nil)
        #expect(try await georgian.translate("პური2C0") == nil)
        #expect(try await georgian.translate("არ არის წყალი") == nil)
        #expect(try await plan("en").translate("რძე")?.text == "Milk")
        #expect(try await plan("de").translate("რძე") == nil)
        #expect(CameraOCR.engine("invalid") == nil)
    }

    @Test func georgianImageHasTopLeftBoxesAndTranslations() async throws {
        let reader = CameraReader(plan: try plan(), mode: .photo)
        reader.photo(CameraReaderView.example())
        await reader.waitForResult()
        #expect(reader.status == .ready)
        #expect(reader.lines.map(\.original.text) == ["თბილისი", "ბაქანი 12", "გასასვლელი"])
        #expect(reader.lines.map(\.translation?.text) == ["Тбилиси", "Платформа 12", "Выход"])
        #expect(reader.lines.allSatisfy { $0.translation?.trace.dictionary == true })
        for line in reader.lines {
            #expect((0.05...0.12).contains(line.original.box.minX))
            #expect(abs(line.original.box.midY - (0.17 + CGFloat(line.id) * 0.29)) < 0.07)
        }
    }

    @Test func visionUsesSameCoordinates() async throws {
        let engine = try #require(CameraOCR.engine("en"))
        let lines = try await engine.read(image("EXIT"))
        let exit = try #require(lines.first { $0.text.uppercased() == "EXIT" })
        #expect(exit.box.maxY < 0.4)
        #expect(exit.box.minX < 0.2)
    }

    @Test func motionFreezeResumeAndClose() async throws {
        let reader = CameraReader(plan: try plan("en"), mode: .live)
        let sign = CameraFrame(try #require(CameraReaderView.example()))
        let blank = CameraFrame(try image())
        reader.receive(sign)
        await reader.waitForResult()
        #expect(reader.lines.first?.translation?.text == "Tbilisi")
        reader.receive(blank)
        #expect(reader.lines.isEmpty)
        reader.resume()
        reader.receive(sign)
        reader.freeze()
        reader.receive(blank)
        await reader.waitForResult()
        #expect(reader.mode == .frozen)
        #expect(reader.lines.first?.translation?.text == "Tbilisi")
        reader.resume()
        #expect(reader.lines.isEmpty && reader.frame == nil)
        reader.receive(sign)
        reader.close()
        reader.receive(sign)
        #expect(reader.mode == .closed && reader.lines.isEmpty && reader.frame == nil)
    }

    @Test func lateResultsAndEmptyImages() async throws {
        let reader = CameraReader(plan: try plan(), mode: .live)
        reader.receive(CameraFrame(try #require(CameraReaderView.example())))
        reader.receive(CameraFrame(try image()))
        await reader.waitForResult()
        #expect(reader.lines.isEmpty)
        reader.freeze()
        await reader.waitForResult()
        #expect(reader.status == .empty)
        let photo = CameraReader(plan: try plan(), mode: .photo)
        photo.photo(nil)
        #expect(photo.mode == .badPhoto)
        #expect(photo.frame == nil)
    }

    @Test func largeTextFitsInEveryInterface() async throws {
        func list(_ view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            return view.subviews.lazy.compactMap { list($0) }.first
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            let reader = CameraReader(plan: try plan(), mode: .photo)
            reader.photo(CameraReaderView.example())
            await reader.waitForResult()
            for screen in [AnyView(CameraTranslationView()), AnyView(CameraReaderView(reader: reader, photo: nil))] {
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
