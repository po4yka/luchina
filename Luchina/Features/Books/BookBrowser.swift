import Network
import SwiftUI
import WebKit

/// Gives the pages of a book to the web view. The headers permit only content from the same book and no scripts.
@MainActor final class BookPages: NSObject, WKURLSchemeHandler {
    static let scheme = "book"
    static let policy = "default-src 'none'; img-src book: data:; media-src book: data:; font-src book: data:; style-src book: 'unsafe-inline'; form-action 'none'; base-uri 'none'"

    private let load: @Sendable (String) async -> BookPage?
    private var active: Set<ObjectIdentifier> = []

    init(load: @escaping @Sendable (String) async -> BookPage?) { self.load = load }

    static func url(_ path: String) -> URL? {
        var parts = URLComponents()
        (parts.scheme, parts.host, parts.path) = (scheme, "page", "/" + path)
        return parts.url
    }

    static func path(_ url: URL) -> String { String(url.path(percentEncoded: false).dropFirst()) }

    func webView(_: WKWebView, start task: any WKURLSchemeTask) {
        let id = ObjectIdentifier(task)
        active.insert(id)
        Task {
            let page: BookPage? = if let url = task.request.url { await load(Self.path(url)) } else { nil }
            // The web view raises an exception if a stopped task gets an answer.
            guard active.remove(id) != nil else { return }
            guard let page, let url = task.request.url, let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: [
                "Content-Type": page.type.hasPrefix("text/") && !page.type.contains("charset") ? page.type + "; charset=utf-8" : page.type,
                "Content-Length": String(page.data.count),
                "Content-Security-Policy": Self.policy,
                "X-Content-Type-Options": "nosniff",
                "X-DNS-Prefetch-Control": "off",
                "Referrer-Policy": "no-referrer",
            ]) else { return task.didFailWithError(URLError(.fileDoesNotExist)) }
            task.didReceive(response)
            task.didReceive(page.data)
            task.didFinish()
        }
    }

    func webView(_: WKWebView, stop task: any WKURLSchemeTask) { active.remove(ObjectIdentifier(task)) }
}

private final class OutsideLinks: NSObject, WKScriptMessageHandler {
    private let show: (URL) -> Void
    init(show: @escaping (URL) -> Void) { self.show = show }
    func userContentController(_: WKUserContentController, didReceive message: WKScriptMessage) {
        if let text = message.body as? String, let url = URL(string: text) { show(url) }
    }
}

/// Shows untrusted pages without a network, scripts or saved data.
@MainActor @Observable final class BookBrowser: NSObject, WKNavigationDelegate {
    private(set) var canGoBack = false
    private(set) var canGoForward = false
    var pageFailed = false
    /// An address outside the book that the user selected. The app does not open it.
    var external: URL?

    /// WebKit connects to a site for `preconnect` before it asks the navigation delegate, and it does not use the proxy.
    private static let rules = Task { @MainActor in
        try await WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "books", encodedContentRuleList: #"[{"trigger":{"url-filter":"^https?:"},"action":{"type":"block"}},{"trigger":{"url-filter":"^wss?:"},"action":{"type":"block"}}]"#)
    }

    /// WebKit also connects to the site of a link when the user taps it, before it asks the navigation delegate. A closed shadow tree hides its links, so the script cancels each tap and then does only what is permitted.
    /// A long press on a link would start to drag its address.
    private static let links = """
    addEventListener('dragstart', event => event.preventDefault(), true)
    addEventListener('click', event => {
        event.preventDefault()
        const item = event.composedPath().find(node => ['a', 'area', 'summary'].includes(node.localName))
        if (item?.localName == 'summary') {
            if (item.parentNode?.localName == 'details') item.parentNode.open = !item.parentNode.open
            return
        }
        const address = item?.href?.baseVal ?? item?.href
        if (!address) return
        const url = new URL(address, document.baseURI).href
        if (url.startsWith('book:')) location.href = url
        else webkit.messageHandlers.outside.postMessage(url)
    }, true)
    """

    /// A page of DevDocs keeps an empty column of 256 points for a list that its script would show. On an iPhone this leaves no space for the text.
    private static let layout = """
    const style = document.createElement('style')
    style.textContent = `
        pre { overflow-x: auto !important; max-width: 100% }
        devdocs-navbar ~ ._container { margin-left: 0 !important }`
    document.head?.append(style)
    """

    /// A long address or a wide table of a manual would make the full page wider than the iPhone. An address wraps, and a table scrolls in its own block and stays a table for VoiceOver.
    private static let wide = """
    const fit = document.createElement('style')
    fit.textContent = `
        body { overflow-wrap: break-word }
        :is(a, code, kbd, samp, dt):not(table *, pre *) { overflow-wrap: anywhere }
        li:not(table *, pre *) { white-space: normal !important }
        .luchina-wide { overflow-x: auto; max-width: 100% }`
    document.head?.append(fit)
    for (const table of document.querySelectorAll('table')) {
        if (table.parentElement.closest('table')) continue
        const box = document.createElement('div')
        box.className = 'luchina-wide'
        table.replaceWith(box)
        box.append(table)
    }
    """

    /// Most manuals have only light colors. In the dark appearance such a page gets inverted colors, and its pictures keep their own colors on a white background, because black lines on a transparent background would be invisible. A page with its own dark colors does not change.
    /// Other books stay light: a label that lies on a picture, as on the maps of Wikipedia, would become white on a light picture.
    private static let dark = """
    const colors = document.createElement('style')
    colors.textContent = `
        @media screen and (prefers-color-scheme: dark) {
            html.luchina-light { color-scheme: only light; background: white; filter: invert(1) hue-rotate(180deg) }
            html.luchina-light :is(img, video) { background: white; filter: invert(1) hue-rotate(180deg) }
        }`
    document.head?.append(colors)
    const invert = () => {
        const root = document.documentElement
        root.classList.remove('luchina-light')
        const colors = [document.body, root].filter(Boolean).map(item => getComputedStyle(item).backgroundColor)
        // Other forms such as `oklch()` have other numbers. Such a page keeps its colors.
        if (!colors.every(color => /^rgba?\\(/.test(color))) return
        const color = colors.map(color => color.match(/[\\d.]+/g).map(Number)).find(([, , , alpha = 1]) => alpha > 0.5)
        const isLight = color ? color[0] + color[1] + color[2] > 382 : !getComputedStyle(root).colorScheme.includes('dark')
        root.classList.toggle('luchina-light', isLight)
    }
    matchMedia('(prefers-color-scheme: dark)').addEventListener('change', invert)
    // The style sheets of the page can arrive after this script.
    addEventListener('load', invert)
    invert()
    """

    private static let types: Set = ["text/html", "application/xhtml+xml", "text/plain", "application/pdf"]

    @ObservationIgnored let view: WKWebView
    var page: String? { view.url.map(BookPages.path) }
    @ObservationIgnored private var isBlocked = false
    @ObservationIgnored private let resolve: @Sendable (String) async -> String?
    @ObservationIgnored private var observers: [NSKeyValueObservation] = []
    @ObservationIgnored private var decision = 0
    @ObservationIgnored private var redirected = false
    @ObservationIgnored private var restarted = false
    /// The text to show after the next load.
    @ObservationIgnored private var passage: String?
    @ObservationIgnored private let isManual: Bool

    init(isManual: Bool = false, resolve: @escaping @Sendable (String) async -> String?, load: @escaping @Sendable (String) async -> BookPage?) {
        self.isManual = isManual
        self.resolve = resolve
        let setup = WKWebViewConfiguration()
        // Nothing about the reading stays on the disk.
        setup.websiteDataStore = .nonPersistent()
        // One more barrier: a request that the page policy does not cover goes to a closed port of this iPhone.
        setup.websiteDataStore.proxyConfigurations = [ProxyConfiguration(httpCONNECTProxy: .hostPort(host: "127.0.0.1", port: 9))]
        setup.defaultWebpagePreferences.allowsContentJavaScript = false
        // This check can ask a server about an address.
        setup.preferences.isFraudulentWebsiteWarningEnabled = false
        setup.mediaTypesRequiringUserActionForPlayback = .all
        setup.setURLSchemeHandler(BookPages(load: load), forURLScheme: BookPages.scheme)
        view = WKWebView(frame: .zero, configuration: setup)
        super.init()
        // A preview of a link would open the address.
        view.allowsLinkPreview = false
        view.navigationDelegate = self
        view.configuration.userContentController.add(OutsideLinks { [weak self] in self?.external = $0 }, contentWorld: .defaultClient, name: "outside")
        setTextSize(100)
        view.accessibilityIdentifier = "book.page"
        // A link to a section of the same page calls no navigation delegate. WebKit changes these values on the main thread.
        observers = [\.canGoBack, \WKWebView.canGoForward].map { value in
            view.observe(value) { [weak self] _, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    (self.canGoBack, self.canGoForward) = (self.view.canGoBack, self.view.canGoForward)
                }
            }
        }
    }

    /// Selects the passage and scrolls to it. If the page does not have this text, it stays at its start.
    func open(_ path: String, passage: String? = nil) {
        guard let url = BookPages.url(path) else { return }
        self.passage = passage
        if isBlocked { view.load(URLRequest(url: url)); return }
        Task {
            guard let rules = try? await Self.rules.value else { pageFailed = true; return }
            view.configuration.userContentController.add(rules)
            isBlocked = true
            view.load(URLRequest(url: url))
        }
    }

    /// The scripts of the app run even though the scripts of a page do not. `-webkit-text-size-adjust` is not suitable, because it increases text in `em` and `rem` units again at each level. A page without a viewport has the width of a desktop.
    func setTextSize(_ percent: Int) {
        let script = """
        if (!document.querySelector('meta[name=viewport]')) {
            const viewport = document.createElement('meta')
            viewport.name = 'viewport'
            viewport.content = 'width=device-width'
            document.head?.append(viewport)
        }
        if (document.body) document.body.style.zoom = '\(percent)%'
        """
        let content = view.configuration.userContentController
        content.removeAllUserScripts()
        content.addUserScript(WKUserScript(source: Self.links, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .defaultClient))
        content.addUserScript(WKUserScript(source: Self.layout, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .defaultClient))
        for script in isManual ? [Self.wide, Self.dark] : [] {
            content.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .defaultClient))
        }
        content.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .defaultClient))
        view.evaluateJavaScript(script, in: nil, in: .defaultClient)
    }

    func webView(_: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .cancel }
        guard url.scheme == BookPages.scheme else { return .cancel }
        guard action.targetFrame?.isMainFrame ?? true else { return .cancel }
        decision += 1
        let (current, isRedirect) = (decision, redirected)
        redirected = false
        let found = await resolve(BookPages.path(url))
        // The user selected another page during the wait.
        guard current == decision else { return .cancel }
        // A damaged book can send a redirect to itself.
        guard let path = found, !isRedirect || path == BookPages.path(url) else {
            pageFailed = true
            return .cancel
        }
        if path == BookPages.path(url), action.targetFrame != nil { return .allow }
        // The relative links of a page need its own address and not the address of the redirect.
        var target = BookPages.url(path).flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
        target?.percentEncodedFragment = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedFragment
        if let target = target?.url {
            redirected = true
            view.load(URLRequest(url: target))
        }
        return .cancel
    }

    func webView(_: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        // The web view can also convert Office files and web archives. A book does not need them.
        let type = response.response.mimeType ?? ""
        if response.canShowMIMEType, type.hasPrefix("image/") || Self.types.contains(type) { return .allow }
        pageFailed = true
        return .cancel
    }

    func webView(_ view: WKWebView, didFinish _: WKNavigation?) {
        guard let passage else { return }
        self.passage = nil
        // The app adds spaces and signs between the parts of a page, for example between the cells of a table, so compare only the other characters.
        let script = """
        const plain = text => text.replace(/\\[\\d+\\]|[\\s\\u00ad\\u200b-\\u200f\\u202a-\\u202e\\u2060-\\u206f\\ufeff^]/g, '')
        const wanted = plain(passage)
        let found = document.body
        if (!found || !plain(found.textContent).includes(wanted)) return
        for (let next = found; next; next = [...found.children].find(node => plain(node.textContent).includes(wanted))) found = next
        getSelection().selectAllChildren(found)
        found.scrollIntoView({ block: 'start' })
        """
        Task { _ = try? await view.callAsyncJavaScript(script, arguments: ["passage": passage], in: nil, contentWorld: .defaultClient) }
    }

    func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation?, withError error: any Error) { fail(error) }
    func webView(_: WKWebView, didFail _: WKNavigation?, withError error: any Error) { fail(error) }

    /// The system can end the process of the page to get memory. A page that ends it again is not usable.
    func webViewWebContentProcessDidTerminate(_ view: WKWebView) {
        if restarted { pageFailed = true } else { view.reload() }
        restarted = true
    }

    private func fail(_ error: any Error) {
        // A newer page or `decidePolicyFor` stops an earlier one. Only the handler of the book reports a missing page.
        if (error as? URLError)?.code == .fileDoesNotExist { pageFailed = true }
    }
}

struct BookPageView: UIViewRepresentable {
    let browser: BookBrowser

    func makeUIView(context _: Context) -> WKWebView { browser.view }
    func updateUIView(_: WKWebView, context _: Context) {}
}
