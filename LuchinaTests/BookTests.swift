import Foundation
@testable import Luchina
import Testing
import WebKit

private final class BookMarker {}

private func fixture(_ name: String = "book") throws -> URL { try #require(Bundle(for: BookMarker.self).url(forResource: name, withExtension: "zim")) }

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

    /// The manuals of DevDocs have no text index, so a user finds a page only by its title.
    @Test func findsManualPagesByTitle() async throws {
        let reader = try #require(await BookReader.open(fixture("manual")))
        #expect(!reader.searchesText)
        for (query, title) in [("os.path", "os.path"), ("sample-rebase", "sample-rebase"), ("sample rebase", "sample-rebase"), ("SAMPLE", "sample-commit"), ("sample rebase --onto main", "sample-rebase"), ("path", "pathlib.Path"), ("C++", "C++")] {
            let hits = try #require(await reader.search(query))
            #expect(hits.titles.map(\.title).contains(title) && !hits.failed, "\(query): \(hits)")
        }
        #expect(await reader.search("unknown words") == BookHits())
        // The user sees which words the titles match.
        #expect(await reader.search("sample rebase --onto main")?.fewer == "sample rebase")
        #expect(await reader.search("sample rebase")?.fewer == nil)
        // The longest search with no result.
        let start = ContinuousClock.now
        #expect(await reader.search(String(repeating: "z ", count: 100)) == BookHits())
        #expect(ContinuousClock.now - start < .seconds(2))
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
    /// A busy CI computer needed 16 seconds to start the process of a web page. The wait stops as soon as the condition is true.
    private func wait(_ limit: Duration = .seconds(60), _ condition: () async -> Bool) async throws {
        let end = ContinuousClock.now + limit
        while await !condition() {
            try #require(ContinuousClock.now < end)
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    private func value(_ view: WKWebView, _ script: String) async -> String? {
        try? await view.evaluateJavaScript(script, in: nil, contentWorld: .defaultClient) as? String
    }

    /// A link to a passage must open the page also if the text is not there.
    @Test func opensAPageWithAPassage() async throws {
        let html = "<!doctype html><html><head><title>Page</title></head><body>" + String(repeating: "<p>line</p>", count: 300) + "<p>The ferry leaves at noon.</p></body></html>"
        for (passage, isFound) in [("The ferry leaves", true), ("Not on this page", false)] {
            let browser = BookBrowser(resolve: { $0 }, load: { BookPage(path: $0, type: "text/html", data: Data(html.utf8)) })
            browser.view.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
            // A web view scrolls to a found text only in a window.
            let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
            let window = UIWindow(windowScene: scene)
            window.addSubview(browser.view)
            window.isHidden = false
            defer { window.isHidden = true }
            browser.open("page", passage: passage)
            if isFound { try await wait { browser.view.scrollView.contentOffset.y > 1000 } } else {
                try await wait { await self.value(browser.view, "document.readyState") == "complete" && !browser.view.isLoading }
                try await Task.sleep(for: .milliseconds(500))
                #expect(browser.view.scrollView.contentOffset.y <= 0)
            }
            #expect(!browser.pageFailed)
        }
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

    /// The appearance of a white page, a page with its own dark colors and a page without colors. The style sheets of `linked` and `linkedLight` arrive after the document, as in ArchWiki.
    @Test func invertsOnlyLightPagesInTheDarkAppearance() async throws {
        let pages = ["light": "<body style='background: #fff'>x", "own": "<style>@media (prefers-color-scheme: dark) { body { background: #111; color: #eee } }</style>x",
                     "plain": "x", "wide": "<body style='background: oklch(20% 0 0); color: white'>x", "display": "<body style='background: color(display-p3 0.1 0.1 0); color: white'>x",
                     "scheme": "<meta name='color-scheme' content='light dark'><style>:root { color-scheme: light dark }</style>x",
                     "linked": "<link rel='stylesheet' href='own.css'>x", "linkedLight": "<link rel='stylesheet' href='light.css'>x"]
        let browser = BookBrowser(isManual: true, resolve: { $0 }, load: { path in
            if path.hasSuffix(".css") {
                try? await Task.sleep(for: .milliseconds(300))
                return BookPage(path: path, type: "text/css", data: Data(("body { background: #fff }" + (path == "own.css" ? "@media (prefers-color-scheme: dark) { body { background: #111; color: #eee } }" : "")).utf8))
            }
            return pages[path].map { BookPage(path: path, type: "text/html", data: Data("<!doctype html>\($0)<img>".utf8)) }
        })
        let filter = "String(document.readyState == 'complete' && location.pathname) + getComputedStyle(document.documentElement).filter.includes('invert')"
        // A web view gets the appearance only in a window.
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.addSubview(browser.view)
        window.isHidden = false
        for style in [UIUserInterfaceStyle.dark, .light] {
            browser.view.overrideUserInterfaceStyle = style
            for path in pages.keys.sorted() {
                browser.open(path)
                let inverted = style == .dark && ["light", "plain", "linkedLight"].contains(path)
                try await wait { await value(browser.view, filter) == "/\(path)\(inverted)" }
            }
        }
        // The appearance changes while a page is open.
        browser.view.overrideUserInterfaceStyle = .dark
        browser.open("own")
        try await wait { await value(browser.view, filter) == "/ownfalse" }
        browser.open("light")
        try await wait { await value(browser.view, filter) == "/lighttrue" }
        browser.view.overrideUserInterfaceStyle = .light
        try await wait { await value(browser.view, filter) == "/lightfalse" }
    }

    /// The text, a picture with black lines on a transparent background and a page of text must stay visible.
    @Test(arguments: [true, false]) func showsEachPartInTheDarkAppearance(isManual: Bool) async throws {
        let lines = "<svg xmlns='http://www.w3.org/2000/svg' width='200' height='200'><path d='M0 100 H200' stroke='black' stroke-width='60'/></svg>"
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        let png = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200), format: format).pngData { $0.fill(CGRect(x: 0, y: 70, width: 200, height: 60)) }
        let text = "<div style='font: 90px/200px sans-serif'>MMM</div>"
        let pages: [String: (String, String)] = [
            "png": ("text/html", "<img src='a.png'>"), "svg": ("text/html", "<img src='a.svg'>"), "drawn": ("text/html", lines), "text": ("text/html", text),
            "scheme": ("text/html", "<meta name='color-scheme' content='light dark'>" + text), "plain": ("text/plain", String(repeating: "MMMMMMMMMMMMMMMMMMMMMMMMMMMM\n", count: 12)),
        ]
        let browser = BookBrowser(isManual: isManual, resolve: { $0 }, load: { path in
            switch path {
            case "a.png": BookPage(path: path, type: "image/png", data: png)
            case "a.svg": BookPage(path: path, type: "image/svg+xml", data: Data(lines.utf8))
            default: pages[path].map { BookPage(path: path, type: $0.0, data: Data(($0.0 == "text/html" ? "<!doctype html><style>body { margin: 0 }</style>" + $0.1 : $0.1).utf8)) }
            }
        })
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        browser.view.frame = CGRect(x: 0, y: 0, width: 200, height: 400)
        browser.view.scrollView.contentInsetAdjustmentBehavior = .never
        browser.view.overrideUserInterfaceStyle = .dark
        window.addSubview(browser.view)
        window.isHidden = false
        for path in pages.keys.sorted() {
            browser.open(path)
            try await wait { await value(browser.view, "document.readyState + location.pathname + [...document.images].every(item => item.complete && item.naturalWidth > 0)") == "complete/\(path)true" }
            var contrast = 0
            for _ in 0..<20 where contrast < 150 {
                contrast = try await contrastOfTheTop(browser.view)
                if contrast < 150 { try await Task.sleep(for: .milliseconds(100)) }
            }
            #expect(contrast >= 150, "\(path): \(contrast)")
        }
    }

    /// The difference between the lightest and the darkest point.
    private func contrastOfTheTop(_ view: WKWebView) async throws -> Int {
        let setup = WKSnapshotConfiguration()
        setup.rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let image = try #require(try await view.takeSnapshot(configuration: setup).cgImage)
        var points = [UInt8](repeating: 0, count: 100 * 100)
        let context = try #require(CGContext(data: &points, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 100, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0))
        context.draw(image, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        return Int(points.max() ?? 0) - Int(points.min() ?? 0)
    }

    @Test(arguments: [100, 300]) func showsCodeAndTablesOfAManual(size: Int) async throws {
        let reader = try #require(await BookReader.open(fixture("manual")))
        let browser = BookBrowser(resolve: reader.resolve, load: reader.page)
        browser.view.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
        browser.setTextSize(size)
        browser.open("sample-rebase")
        try await wait { await value(browser.view, "document.readyState + document.querySelector('h1')?.innerText + innerWidth") == "completesample-rebase390" }
        #expect(await value(browser.view, "getComputedStyle(document.querySelector('._container')).marginLeft") == "0px")
        // The code scrolls to the side in its own block, keeps its lines and has a font with a fixed width.
        #expect(await value(browser.view, "String((pre => pre.scrollWidth > pre.clientWidth && getComputedStyle(pre).overflowX == 'auto')(document.querySelector('pre')))") == "true")
        #expect(await value(browser.view, "String(document.querySelector('pre').getBoundingClientRect().right <= innerWidth)") == "true")
        #expect(await value(browser.view, "(() => { const c = document.createElement('canvas').getContext('2d'); c.font = getComputedStyle(document.querySelector('pre')).font; return String(c.measureText('iiii').width == c.measureText('MMMM').width) })()") == "true")
        #expect(await value(browser.view, "String((table => table.scrollWidth > table.clientWidth && table.getBoundingClientRect().right <= innerWidth)(document.querySelector('table')))") == "true")
        #expect(await value(browser.view, "getSelection().selectAllChildren(document.querySelector('pre')); getSelection().toString().split('\\n').slice(0, 2).join('|')")?.hasPrefix("git rebase --onto main topic|    # A long line") == true)
        // The script of the page did not run.
        #expect(await value(browser.view, "document.title") == "sample-rebase")
        // A link to a section of another page.
        _ = await value(browser.view, "document.querySelector('a[href$=\"#join\"]').click()")
        try await wait { await value(browser.view, "document.readyState + location.pathname + location.hash") == "complete/os.path#join" }
        try await wait { await value(browser.view, "String((top => top >= -1 && top < innerHeight)(document.getElementById('join').getBoundingClientRect().top))") == "true" }
        #expect(browser.canGoBack && browser.external == nil && !browser.pageFailed)
    }

    /// The pages of ArchWiki have long addresses in the text and tables without their own block.
    @Test(arguments: [100, 235]) func aManualPageIsNotWiderThanTheScreen(size: Int) async throws {
        let cells = (1 ... 12).map { "<td>Column_\($0)_with_a_long_name</td>" }.joined()
        let address = "https://example.com/" + String(repeating: "a", count: 200)
        let page = "<!doctype html><body><h1>Wide</h1><p>See <a href='\(address)'>\(address)</a> and <code>\(address)</code>.</p><ul><li style='white-space: nowrap'>A list entry of ArchWiki that does not permit a new line in its long title</li></ul><table id=outer><tr>\(cells)<td><table id=inner><tr><td>x</td></tr></table></td></tr></table></body>"
        let browser = BookBrowser(isManual: true, resolve: { $0 }, load: { BookPage(path: $0, type: "text/html", data: Data(page.utf8)) })
        browser.view.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
        browser.setTextSize(size)
        browser.open("wide")
        try await wait { await value(browser.view, "document.readyState + document.querySelector('h1')?.innerText + innerWidth") == "completeWide390" }
        try await wait { await value(browser.view, "String(document.scrollingElement.scrollWidth <= innerWidth)") == "true" }
        // The table is still a table and scrolls in its block. A table in a table has no block.
        #expect(await value(browser.view, "String((box => box.scrollWidth > box.clientWidth)(document.getElementById('outer').parentElement))") == "true")
        #expect(await value(browser.view, "getComputedStyle(document.getElementById('outer')).display + document.getElementById('inner').parentElement.localName") == "tabletd")
    }

    /// `docs/BOOKS.md` tells where to get a manual. The test prints the results of the search and the layout.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZIM_MANUAL"] != nil))
    func readsARealManual() async throws {
        let environment = ProcessInfo.processInfo.environment
        let path = try #require(environment["ZIM_MANUAL"])
        let reader = try #require(await BookReader.open(URL(filePath: path)))
        for query in (environment["ZIM_QUERIES"] ?? "git rebase --onto,os.path,Path,path,C++").split(separator: ",").map(String.init) {
            let hits = try #require(await reader.search(query))
            print("MANUAL \(query) | titles \(hits.titles.prefix(5).map(\.title)) | text \(hits.text.prefix(5).map(\.title))")
            #expect(!hits.failed)
        }
        let browser = BookBrowser(resolve: reader.resolve, load: reader.page)
        browser.view.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
        browser.open(reader.home)
        try await wait { await value(browser.view, "document.readyState + (document.querySelector('h1, p') != null)") == "completetrue" }
        #expect(await value(browser.view, "String(document.querySelector('h1, p').getBoundingClientRect().width > 250)") == "true")
    }

    /// `docs/BOOKS.md` tells how to make the packages. The test installs them with the key of `BOOK_KEY` and reads each book.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["BOOK_PACKAGES"] != nil))
    func readsTheFinishedPackages() async throws {
        let environment = ProcessInfo.processInfo.environment
        let output = URL(filePath: try #require(environment["BOOK_PACKAGES"]))
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = PackageFolder(root: root, trust: PackageTrust(keys: [try #require(environment["BOOK_KEY"])], server: nil))
        try folder.prepare()
        let catalog = try JSONDecoder().decode(PackageCatalog.self, from: Data(contentsOf: output.appending(path: "catalog.json")))
        for (id, package) in catalog.packages where id.hasPrefix("book.") {
            let manifest = try folder.stage(package, for: id)
            for file in manifest.files {
                let copy = URL.temporaryDirectory.appending(path: UUID().uuidString)
                try FileManager.default.copyItem(at: output.appending(path: "\(id)/\(manifest.version)/\(file.path)"), to: copy)
                try folder.receive(copy, id: id, version: manifest.version, path: file.path)
            }
            try folder.install(id)
        }
        let queries = ["book.manual-git.en": "git rebase --onto", "book.manual-python.en": "os.path", "book.manual-bash.en": "redirect output", "book.manual-linux.en": "systemd",
                       "book.wikivoyage.es": "aeropuertos de Madrid", "book.wikivoyage.pl": "lotnisko Warszawa", "book.wikivoyage.ro": "București", "book.wikivoyage.uk": "Київ метро",
                       "book.wikivoyage.ru": "аэропорт Тбилиси", "book.wikivoyage.en": "Berlin airport", "book.wikivoyage.de": "Flughafen Berlin",
                       "book.wikivoyage.fr": "aéroport de Paris", "book.wikivoyage.it": "aeroporto di Roma"]
        let books = folder.installed().packages.values.filter { $0.manifest.type == .book }
        #expect(!books.isEmpty && books.count == catalog.packages.keys.count { $0.hasPrefix("book.") })
        for book in books {
            #expect(book.bookTexts.map(\.path).sorted() == ["LICENSE.txt", "NOTICE.txt"])
            let file = try #require(book.book)
            let reader = try #require(await BookReader.open(file))
            #expect(reader.searchesText, "\(book.id)")
            let hits = try #require(await reader.search(queries[book.id] ?? "a"))
            #expect(!hits.failed && !(hits.titles + hits.text).isEmpty, "\(book.id)")
            print("PACKAGE \(book.id) | titles \(hits.titles.prefix(3).map(\.title)) | text \(hits.text.prefix(3).map(\.title))")
            let browser = BookBrowser(isManual: BookSet.isManual(book.id), resolve: reader.resolve, load: reader.page)
            browser.view.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
            for path in [reader.home] + (hits.titles + hits.text).prefix(4).map(\.path) {
                var target = try #require(await reader.resolve(path))
                // Some titles of Wikivoyage are a page that only sends the reader to a part of another page.
                if let html = await reader.page(target).map({ String(decoding: $0.data, as: UTF8.self) }), let next = html.firstMatch(of: /http-equiv="refresh" content="0;URL='([^'#]+)/)?.1 {
                    let url = try #require(URL(string: String(next), relativeTo: BookPages.url(target)))
                    target = try #require(await reader.resolve(BookPages.path(url.absoluteURL)))
                    print("PACKAGE \(book.id) | \(path) sends to \(target)")
                }
                let expected = target
                browser.open(path)
                try await wait { browser.page == expected && browser.view.estimatedProgress == 1 && !browser.view.isLoading }
                let width = await value(browser.view, "document.scrollingElement.scrollWidth + ' ' + innerWidth")
                print("PACKAGE \(book.id) | \(target) | width \(width ?? "-")")
                #expect(await value(browser.view, "String(document.body.innerText.trim().length > 50)") == "true", "\(book.id) \(target)")
                if BookSet.isManual(book.id) { #expect(await value(browser.view, "String(document.scrollingElement.scrollWidth <= innerWidth)") == "true", "\(book.id) \(target)") }
            }
            #expect(!browser.pageFailed)
        }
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
    @Test func showsOnlyShortTextsBesideTheBook() throws {
        let hash = String(repeating: "a", count: 64)
        let files = [("book.zim", 5_000_000), ("LICENSE.txt", 1000), ("huge.txt", 1_000_001)].map { #"{"path":"\#($0.0)","size":\#($0.1),"sha256":"\#(hash)"}"# }.joined(separator: ",")
        let json = #"{"format":1,"id":"book.manual-git.en","type":"book","version":1,"languages":["en"],"minimumApp":"0.1.0","name":{"en":"x"},"published":"2026-12-26","license":"x","attribution":"x","source":"https://example.com","size":6001001,"files":[\#(files)]}"#
        let package = InstalledPackage(manifest: try JSONDecoder().decode(PackageManifest.self, from: Data(json.utf8)), folder: URL(filePath: "/x"))
        #expect(package.bookTexts.map(\.path) == ["LICENSE.txt"])
        #expect(package.book?.lastPathComponent == "book.zim")
    }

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

    @Test func suggestsManualsOnlyOnRequestAndLast() throws {
        let books = try [book("book.manual-git.ru", 2), book("book.manual-python.ru", 5), book("book.wikipedia.ru.mini", 230), book("book.wikimed.ru", 140)]
        #expect(books.map { BookSet.isManual($0.id) } == [true, true, false, false])
        #expect(BookSet.suggestion(books, limit: 20000) == ["book.wikipedia.ru.mini", "book.wikimed.ru"])
        #expect(BookSet.suggestion(books, manuals: true, limit: 20000) == Set(books.map(\.id)))
        #expect(BookSet.suggestion(books, manuals: true, limit: 373) == ["book.wikipedia.ru.mini", "book.wikimed.ru", "book.manual-git.ru"])
        #expect(!BookSet.isManual("book.manual"))
        // A manual does not replace a larger edition of a book, and the books that the user selected stay.
        let editions = try books + [book("book.wikipedia.ru.maxi", 1000)]
        #expect(BookSet.suggestion(editions, manuals: true, limit: 1141) == ["book.wikipedia.ru.maxi", "book.wikimed.ru"])
        #expect(BookSet.addManuals(to: ["book.wikimed.ru"], from: editions, limit: 20000) == ["book.wikimed.ru", "book.manual-git.ru", "book.manual-python.ru"])
    }
}
