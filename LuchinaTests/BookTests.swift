import Foundation
@testable import Luchina
import Testing
import WebKit

private final class BookMarker {}

private func fixture() throws -> URL { try #require(Bundle(for: BookMarker.self).url(forResource: "book", withExtension: "zim")) }

private func damaged(_ change: (inout Data) -> Void) throws -> URL {
    var data = try Data(contentsOf: fixture())
    change(&data)
    let file = URL.temporaryDirectory.appending(path: UUID().uuidString + ".zim")
    try data.write(to: file)
    return file
}

/// Reads everything that the app reads. The result is not important, but the app must continue.
private func use(_ url: URL) async -> Bool {
    guard let reader = await BookReader.open(url) else { return false }
    _ = await reader.page(reader.home)
    for hit in await reader.search("озеро")?.titles ?? [] { _ = await reader.page(hit.path) }
    return true
}

@Suite struct BookReaderTests {
    @Test func readsPagesAndFollowsRedirects() async throws {
        let reader = try #require(await BookReader.open(fixture()))
        #expect(reader.home == "index")
        #expect(await reader.page("index")?.type == "text/html")
        #expect(await reader.resolve("Старое_название") == "Горное_озеро")
        #expect(await reader.page("Старое_название")?.path == "Горное_озеро")
        #expect(await reader.page("Нет_страницы") == nil)
        #expect(await reader.page("") == nil)
    }

    @Test func searchesTitlesAndTextInRussian() async throws {
        let reader = try #require(await BookReader.open(fixture()))
        #expect(reader.searchesText)
        // The start of a word in a title.
        #expect(await reader.search("ста")?.titles.map(\.title).contains("Старый маяк") == true)
        // Another form of a word that is only in the text.
        #expect(await reader.search("домик")?.text.map(\.title) == ["Горное озеро"])
        #expect(await reader.search("фонари")?.text.map(\.title) == ["Старый маяк"])
        // A page is in one list only.
        let both = try #require(await reader.search("озеро"))
        #expect(both.titles.map(\.path) == ["Горное_озеро"] && !both.text.map(\.path).contains("Горное_озеро"))
        for query in ["", "  ", "\u{0}", "\"", "AND OR NOT", "озеро*", String(repeating: "я ", count: 5000)] { #expect(await reader.search(query)?.failed == false, "\(query.prefix(20))") }
    }

    /// The offsets are the fields of the ZIM header.
    @Test(arguments: [0, 4, 24, 28, 32, 48, 56, 64, 72])
    func survivesADamagedHeader(_ offset: Int) async throws {
        let file = try damaged { $0.replaceSubrange(offset ..< offset + 4, with: [0xFF, 0xFF, 0xFF, 0x7F]) }
        defer { try? FileManager.default.removeItem(at: file) }
        let opened = await use(file)
        if [0, 48, 56].contains(offset) { #expect(!opened) }
    }

    @Test(arguments: [0, 1, 40, 80, 1000, 30000])
    func refusesAShortFile(_ size: Int) async throws {
        let file = try damaged { $0 = $0.prefix(size) }
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(await BookReader.open(file) == nil)
    }

    /// The marks are the starts of the title index and the text index.
    @Test func readsPagesWithADamagedIndex() async throws {
        let mark = Data("\u{0F}\u{0D}Xapian Glass".utf8)
        let file = try damaged { data in
            var from = data.startIndex
            var count = 0
            while let found = data.range(of: mark, in: from ..< data.endIndex) {
                data.replaceSubrange(found, with: Data(count: mark.count))
                (from, count) = (found.upperBound, count + 1)
            }
            #expect(count == 2)
        }
        defer { try? FileManager.default.removeItem(at: file) }
        let reader = try #require(await BookReader.open(file))
        #expect(await reader.search("домик")?.text == [])
        #expect(await reader.page("Горное_озеро") != nil)
    }

    @Test func refusesAMissingFile() async { #expect(await BookReader.open(URL(filePath: "/missing.zim")) == nil) }

    @Test func readsPagesAfterTheFileIsDeleted() async throws {
        let file = try damaged { _ in }
        let reader = try #require(await BookReader.open(file))
        try FileManager.default.removeItem(at: file)
        #expect(await reader.page("Горное_озеро") != nil)
        #expect(await reader.search("фонари") == BookHits(failed: true))
    }

    /// The files of openZIM have no license for a copy in this repository. `docs/BOOKS.md` shows how to run this test.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZIM_TEST_DATA"] != nil))
    func survivesTheOpenZIMFiles() async throws {
        let folder = URL(filePath: try #require(ProcessInfo.processInfo.environment["ZIM_TEST_DATA"]))
        let files = try #require(FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)).compactMap { $0 as? URL }.filter { $0.pathExtension == "zim" }
        var refused = 0
        for file in files {
            let opened = await use(file)
            if !opened { refused += 1 }
            if !file.lastPathComponent.hasPrefix("invalid") { #expect(opened, "\(file.lastPathComponent)") }
        }
        print("BOOKS files \(files.count) refused \(refused)")
        #expect(files.count > 60 && refused > 40)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZIM_BOOK"] != nil))
    func measuresALargeRussianBook() async throws {
        func memory() -> Int {
            var info = task_vm_info_data_t()
            var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
            withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { _ = task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
            return Int(info.phys_footprint) / 1024
        }
        let before = memory()
        let clock = ContinuousClock()
        var reader: BookReader?
        let opening = try await clock.measure { reader = await BookReader.open(URL(filePath: try #require(ProcessInfo.processInfo.environment["ZIM_BOOK"]))) }
        let book = try #require(reader)
        let opened = memory()
        var searches: [Duration] = []
        for query in ["Тбилиси", "музеев", "аптека", "вокзал", "казань", "тбил"] { searches.append(try await clock.measure { let hits = try #require(await book.search(query)); #expect(!hits.titles.isEmpty || !hits.text.isEmpty, "\(query)") }) }
        var pages = 0
        for query in ["город", "музей", "гора", "море", "храм"] { for hit in await book.search(query)?.text ?? [] where await book.page(hit.path) != nil { pages += 1 } }
        print("BOOKS open \(opening) memory KB \(before) \(opened) \(memory()) pages \(pages) slowest search \(searches.max() ?? .zero)")
        #expect(pages > 50)
    }
}

@MainActor @Suite struct BookBrowserTests {
    private func wait(_ limit: Duration = .seconds(15), _ condition: () async -> Bool) async throws {
        let end = ContinuousClock.now + limit
        while await !condition() {
            try #require(ContinuousClock.now < end)
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    private func value(_ view: WKWebView, _ script: String) async -> String? {
        try? await view.evaluateJavaScript(script, in: nil, contentWorld: .defaultClient) as? String
    }

    private static func hostile(_ server: String) -> String {
        // A script cannot see the link in a closed shadow tree. The tap goes to the element that has the tree.
        let hidden = "<span><template shadowrootmode='closed'><a href='\(server)/hidden'>x</a></template></span>"
        return """
        <!doctype html><html><head><meta charset="utf-8"><title>wait</title>
        <link rel="preconnect" href="\(server)"><link rel="dns-prefetch" href="\(server)"><link rel="prefetch" href="\(server)/prefetch"><link rel="preload" as="image" href="\(server)/preload">
        <link rel="stylesheet" href="\(server)/style"><link rel="icon" href="\(server)/icon"><base href="\(server)/">
        <style>@import url("\(server)/import"); @font-face { font-family: x; src: url("\(server)/font") } body { font-family: x; background: url("\(server)/background") }</style>
        <script src="\(server)/script"></script><script>document.title = "script"; fetch("\(server)/fetch"); new Image().src = "\(server)/image"; new WebSocket("\(server.replacingOccurrences(of: "http", with: "ws"))/socket")</script>
        <meta http-equiv="refresh" content="1;url=\(server)/refresh"></head>
        <body onload="location = '\(server)/onload'"><img src="\(server)/img"><img src="x" onerror="fetch('\(server)/onerror')"><video src="\(server)/video" autoplay></video><audio src="\(server)/audio" autoplay></audio>
        <iframe src="\(server)/frame"></iframe><iframe srcdoc="<img src='\(server)/srcdoc'>"></iframe><object data="\(server)/object"></object><embed src="\(server)/embed">
        <svg width="9" height="9"><image href="\(server)/svg" width="9" height="9"/></svg><a id="link" href="\(server)/link" ping="\(server)/ping">link</a>
        <details><summary id="summary">\(hidden)</summary></details><a id="inner" href="book://page/a#x">\(hidden)</a><div id="closed">\(hidden)</div>
        <math><mrow id="math" href="\(server)/math"><mi>x</mi></mrow></math>
        <form id="form" action="\(server)/form"><input name="a"></form><p>text</p></body></html>
        """
    }

    @Test func aPageMakesNoRequest() async throws {
        // The same page in a usual web view uses the network, so this server gets requests.
        let control = try PackageServer()
        let usual = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        usual.loadHTMLString(Self.hostile(control.address), baseURL: nil)
        try await wait { control.requests.count >= 5 }

        let server = try PackageServer()
        let html = Self.hostile(server.address)
        let browser = BookBrowser(resolve: { $0 == "a" ? "a" : nil }, load: { $0 == "a" ? BookPage(path: "a", type: "text/html", data: Data(html.utf8)) : nil })
        browser.open("a")
        try await wait { await value(browser.view, "document.readyState + document.querySelector('p')?.innerText") == "completetext" }
        _ = await value(browser.view, "document.getElementById('form').submit()")
        // The time of the refresh in the page.
        try await Task.sleep(for: .seconds(2))
        #expect(server.connections == 0, "\(server.requests)")
        #expect(await value(browser.view, "document.title") == "wait")
        #expect(await value(browser.view, "location.href") == "book://page/a")
        #expect(browser.external == nil)

        for id in ["summary span", "inner span", "closed span", "math"] { _ = await value(browser.view, "document.querySelector('#\(id)').dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true, composed: true }))") }
        try await Task.sleep(for: .milliseconds(500))
        #expect(server.connections == 0, "\(server.requests)")
        #expect(await value(browser.view, "String(document.querySelector('details').open)") == "true")
        #expect(await value(browser.view, "location.href") == "book://page/a#x")
        #expect(browser.external == nil)

        #expect(await value(browser.view, "String(document.getElementById('link').dispatchEvent(new DragEvent('dragstart', { bubbles: true, cancelable: true })))") == "false")

        _ = await value(browser.view, "document.getElementById('link').click()")
        try await wait { browser.external != nil }
        #expect(browser.external?.absoluteString == server.address + "/link")
        try await Task.sleep(for: .milliseconds(500))
        #expect(server.connections == 0, "\(server.requests)")
    }

    @Test(arguments: ["", "<meta name=viewport content='width=device-width'>"]) func increasesTheTextOnlyOnce(viewport: String) async throws {
        let html = "<!doctype html>\(viewport)<p style='font-size:1rem'><span>text</span></p><p style='font-size:1em'><span>text</span></p><p style='font-size:16px'><span>text</span></p>"
        let browser = BookBrowser(resolve: { $0 }, load: { BookPage(path: $0, type: "text/html", data: Data(html.utf8)) })
        browser.view.frame = CGRect(x: 0, y: 0, width: 390, height: 600)
        browser.open("a")
        try await wait { await value(browser.view, "document.readyState + document.querySelectorAll('span').length") == "complete3" }
        let widths = "[...document.querySelectorAll('span')].map(span => Math.round(span.getBoundingClientRect().width)).join(' ')"
        func measure() async throws -> [Double] { try #require(await value(browser.view, widths)).split(separator: " ").compactMap { Double($0) } }
        try await wait { await value(browser.view, "String(innerWidth)") == "390" }
        let usual = try await measure()
        browser.setTextSize(200)
        try await wait { ((try? await measure()) ?? usual) != usual }
        for (large, small) in zip(try await measure(), usual) { #expect(abs(large / small - 2) < 0.1, "\(small) \(large)") }
    }

    @Test(arguments: ["application/x-webarchive", "text/rtf", "text/xml", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"])
    func refusesOtherFormats(type: String) async throws {
        let browser = BookBrowser(resolve: { $0 }, load: { BookPage(path: $0, type: type, data: Data("x".utf8)) })
        browser.open("a")
        try await wait { browser.pageFailed }
    }

    @Test func showsTheContentOfTheBook() async throws {
        let reader = try #require(await BookReader.open(fixture()))
        let browser = BookBrowser(resolve: reader.resolve, load: reader.page)
        browser.setTextSize(200)
        browser.open("Старое_название#a")
        // `#` belongs to the path here, so this page does not exist.
        try await wait { browser.pageFailed }
        browser.pageFailed = false
        browser.open("Старое_название")
        try await wait { await value(browser.view, "document.querySelector('h1')?.innerText") == "Горное озеро" }
        try await wait { await value(browser.view, "String(document.images[0]?.naturalWidth)") == "20" }
        #expect(await value(browser.view, "decodeURIComponent(location.pathname)") == "/Горное_озеро")
        #expect(await value(browser.view, "getComputedStyle(document.querySelector('h1')).color") == "rgb(1, 2, 3)")
        #expect(await value(browser.view, "getComputedStyle(document.body).zoom") == "2")
        #expect(!browser.view.configuration.websiteDataStore.isPersistent)
        _ = await value(browser.view, "document.body.innerHTML = '<a href=\"./Нет_страницы\">x</a>'; document.querySelector('a').click()")
        try await wait { browser.pageFailed }
        #expect(await value(browser.view, "decodeURIComponent(location.pathname)") == "/Горное_озеро")
    }
}

@Suite struct BookSetTests {
    private func book(_ id: String, _ size: Int64) throws -> PackageManifest {
        let hash = String(repeating: "a", count: 64)
        let json = #"{"format":1,"id":"\#(id)","type":"book","version":1,"languages":["ru"],"minimumApp":"0.1.0","name":{"en":"x"},"published":"2026-12-26","license":"x","attribution":"x","source":"https://example.com","size":\#(size),"files":[{"path":"book.zim","size":\#(size),"sha256":"\#(hash)"}]}"#
        return try JSONDecoder().decode(PackageManifest.self, from: Data(json.utf8))
    }

    @Test func staysInTheLimitAndPrefersMoreTopics() throws {
        let books = try [book("book.wikipedia.ru.all", 18000), book("book.wikipedia.ru.mini", 230), book("book.wikivoyage.ru", 120), book("book.wikivoyage.ru.pictures", 590),
                         book("book.wikimed.ru", 140), book("book.wikimed.ru.pictures", 320), book("book.other.ru", 50)]
        #expect(BookSet.suggestion(books, limit: 40).isEmpty)
        #expect(BookSet.suggestion(books, limit: 150) == ["book.wikimed.ru"])
        #expect(BookSet.suggestion(books, limit: 540) == ["book.wikimed.ru", "book.wikivoyage.ru", "book.wikipedia.ru.mini", "book.other.ru"])
        #expect(BookSet.suggestion(books, limit: 800) == ["book.wikimed.ru.pictures", "book.wikivoyage.ru", "book.wikipedia.ru.mini", "book.other.ru"])
        #expect(BookSet.suggestion(books, limit: 20000) == ["book.wikimed.ru.pictures", "book.wikivoyage.ru.pictures", "book.wikipedia.ru.all", "book.other.ru"])
        #expect(BookSet.suggestion([], limit: 1).isEmpty)
        // The user has the small Wikipedia. The limit includes it, and the large edition is not suggested.
        #expect(BookSet.suggestion(books, owned: [books[1]], limit: 490) == ["book.wikimed.ru", "book.wikivoyage.ru"])
    }
}
