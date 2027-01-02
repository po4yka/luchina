import SwiftUI
import UniformTypeIdentifiers

extension Tool {
    static let link = Tool(
        id: "link",
        symbol: "link",
        title: { $0.text("Link check", table: "Link") },
        detail: { $0.text("See where a link leads without opening it", table: "Link") },
        guides: ["suspicious-link"],
        terms: { $0.text("link, address, URL, site, QR code, phishing, fraud, scam, domain", table: "Link") },
        screen: { AnyView(LinkView()) }
    )
}

extension LinkSign {
    func text(_ app: AppLocale) -> String {
        func list(_ letters: [String]) -> String { letters.joined(separator: ", ") }
        return switch self {
        case let .imitation(official):
            app.text("The address looks like \(official), but it is a different site.", table: "Link")
        case let .mixedScripts(letters):
            app.text("One name mixes letters of different alphabets. It can imitate another name. Look at: \(list(letters))", table: "Link")
        case let .latinLookalike(letters):
            app.text("The name looks like Latin letters, but it uses letters of another alphabet. Look at: \(list(letters))", table: "Link")
        case .userInfo:
            app.text("The address has an @ sign. The text before it is not the site. The real site comes after it.", table: "Link")
        case .ipAddress:
            app.text("The address has numbers in place of a name. Public services rarely use such links.", table: "Link")
        case .shortener:
            app.text("This service shortens links. The final site is hidden, and the app did not open the link to find it.", table: "Link")
        case let .sharedHosting(service):
            app.text("Anyone can make a page on \(service). The name before it does not show who made the page.", table: "Link")
        case .plainHttp:
            app.text("The link uses http without encryption. Other people on the network can read or change the page.", table: "Link")
        case let .unusualPort(port):
            app.text("The link uses the unusual port \(String(port)). Public sites rarely do this.", table: "Link")
        }
    }
}

struct LinkView: View {
    private static let official = RegionalCatalog.bundled?.officialHosts ?? []

    @Environment(\.appLocale) private var app
    @State var text = ""
    @State private var scanning = false

    var body: some View {
        let findings = inspectLinks(text: text, official: Self.official)
        Form {
            Section {
                EntryField(title: app.text("Link or message", table: "Link"), prompt: "https://", text: $text, fieldID: "link.text")
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button(app.text("Scan a QR code", table: "Link"), systemImage: "qrcode.viewfinder") { scanning = true }
                    .accessibilityIdentifier("link.scan")
                PasteButton(supportedContentTypes: [.url, .plainText], payloadAction: paste)
                if !text.isEmpty {
                    Button(app.text("Delete the text", table: "Link"), systemImage: "xmark.circle") { text = "" }
                        .accessibilityIdentifier("link.clear")
                }
            } footer: {
                Text(app.text("The app reads the text on this iPhone. It does not open the link and sends nothing.", table: "Link"))
            }
            if findings.isEmpty, !text.trimmed.isEmpty {
                Section { Text(app.text("There is no link in this text.", table: "Link")).accessibilityIdentifier("link.none") }
            }
            ForEach(Array(findings.enumerated()), id: \.offset) { _, finding in
                Section { LinkFindingView(finding: finding) }
            }
            if !findings.isEmpty {
                Section {
                    Label(app.text("The app cannot confirm that a link is safe. If you did not expect it, do not open it. Contact the organization in another way.", table: "Link"),
                          systemImage: "info.circle")
                        .accessibilityIdentifier("link.limit")
                }
            }
            Section {
                let _ = PackageStore.shared.guideRevision
                if let guide = Guide.catalog(app).first(where: { $0.id == "suspicious-link" }) {
                    NavigationLink { GuideView(guide: guide) } label: { Label(guide.title, systemImage: guide.icon) }
                        .accessibilityIdentifier("link.guide")
                }
            }
        }
        .navigationTitle(app.text("Link check", table: "Link"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .sheet(isPresented: $scanning) {
            LinkScanner { code in
                text = code
                scanning = false
            }
        }
    }

    private func paste(_ providers: [NSItemProvider]) {
        guard let provider = providers.first else { return }
        if provider.canLoadObject(ofClass: String.self) {
            _ = provider.loadObject(ofClass: String.self) { value, _ in
                if let value { Task { @MainActor in text = value } }
            }
        } else {
            _ = provider.loadObject(ofClass: URL.self) { value, _ in
                if let value { Task { @MainActor in text = value.absoluteString } }
            }
        }
    }
}

private struct LinkScanner: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let read: (String) -> Void

    var body: some View {
        NavigationStack {
            CodeCamera(fallback: app.text("You can paste or type the link.", table: "Link"), read: read)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(app.text("Scan a QR code", table: "Link"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(app.text("Close"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("link.scan.close")
                    }
                    ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                }
        }
    }
}

private struct LinkFindingView: View {
    @Environment(\.appLocale) private var app
    let finding: LinkFinding

    var body: some View {
        switch finding {
        case let .site(site): LinkSiteView(site: site)
        case let .broken(address):
            warning(app.text("This address has an error, and the app cannot read it: \(address)", table: "Link"))
        case let .otherKind(scheme):
            warning(app.text("This is not a link to a site. Its type is “\(scheme)”. Such a code can start a call, write a message or join a Wi-Fi network. The app does not check it.", table: "Link"))
        case .moreLinks:
            warning(app.text("The app shows only the first 10 links.", table: "Link"))
        case .tooLong:
            warning(app.text("The text is too long. Paste only the link.", table: "Link"))
        }
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle").accessibilityIdentifier("link.problem")
    }
}

private struct LinkSiteView: View {
    @Environment(\.appLocale) private var app
    let site: LinkSite

    var body: some View {
        if let domain = site.domain {
            LinkValue(title: app.text("Domain", table: "Link"), value: domain, main: true).accessibilityIdentifier("link.domain")
            Text(app.text("The owner of the domain controls the site. The words before the domain can be anything, also the name of a bank.", table: "Link"))
                .font(.footnote).foregroundStyle(.secondary)
        }
        if site.domain != site.host {
            LinkValue(title: app.text("Full site name", table: "Link"), value: site.host, main: site.domain == nil)
                .accessibilityIdentifier("link.host")
        }
        if site.asciiHost != site.host {
            LinkValue(title: app.text("Technical form of the name", table: "Link"), value: site.asciiHost)
        }
        if let official = site.official {
            Label(app.text("The domain is the same as for \(official). This is a source of emergency or support contacts in the app.", table: "Link"),
                  systemImage: "building.columns")
                .accessibilityIdentifier("link.official")
        }
        ForEach(site.signs, id: \.self) { sign in
            Label(sign.text(app), systemImage: "exclamationmark.triangle.fill").accessibilityIdentifier("link.sign")
        }
        if site.signs.isEmpty {
            Text(app.text("The app found no warning signs in the address. The link can still be dangerous.", table: "Link"))
                .accessibilityIdentifier("link.noSigns")
        }
        if let domain = site.registered {
            NavigationLink { DomainRegistryView(domain: domain) } label: {
                Label(app.text("Registration of the domain", table: "Link"), systemImage: "calendar")
            }.accessibilityIdentifier("link.registry")
        }
    }
}

private struct LinkValue: View {
    let title: String
    let value: String
    var main = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Text(verbatim: value).font(main ? .title3.bold() : .body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct DomainRegistryView: View {
    @Environment(\.appLocale) private var app
    let domain: String
    var send: (RegistryRequest) async -> RegistryAnswer = { await $0.send() }
    @State private var attempt = 0
    @State private var waiting = false
    @State private var answer: RegistryAnswer?

    var body: some View {
        let request = RegistryDirectory.bundled?.request(for: domain)
        Form {
            Section {
                LinkValue(title: app.text("Domain", table: "Link"), value: domain, main: true).accessibilityIdentifier("registry.domain")
                if let request {
                    LinkValue(title: app.text("Registry server", table: "Link"), value: request.host).accessibilityIdentifier("registry.host")
                    Button(app.text("Ask the registry", table: "Link"), systemImage: "arrow.up.right") {
                        waiting = true
                        attempt += 1
                    }
                    .disabled(waiting)
                    .accessibilityIdentifier("registry.ask")
                } else {
                    Text(app.text("The list in the app has no registry server for this domain ending.", table: "Link"))
                        .accessibilityIdentifier("registry.none")
                }
            } footer: {
                if request != nil {
                    Text(app.text("The app sends the domain only after you tap the button. The registry and the network can see your IP address, the time and the domain. The app does not open the link.", table: "Link"))
                }
            }
            if waiting { ProgressView().frame(maxWidth: .infinity) }
            if let answer { Section { result(answer) } }
        }
        .navigationTitle(app.text("Registration of the domain", table: "Link"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task(id: attempt) {
            guard waiting, let request else { return }
            answer = nil
            let received = await send(request)
            guard !Task.isCancelled else { return }
            answer = received
            waiting = false
        }
        .onDisappear { waiting = false }
    }

    @ViewBuilder private func result(_ answer: RegistryAnswer) -> some View {
        switch answer {
        case let .record(record):
            LinkValue(title: app.text("Registered on", table: "Link"), value: record.registered.map(day) ?? app.text("No data"))
            LinkValue(title: app.text("Registered until", table: "Link"), value: record.expires.map(day) ?? app.text("No data"))
            LinkValue(title: app.text("Registrar", table: "Link"), value: record.registrar ?? app.text("No data"))
            Text(app.text("Fraud often uses domains that are only a few days or weeks old. An old domain can also be dangerous.", table: "Link"))
                .font(.footnote).foregroundStyle(.secondary)
        case .missing:
            Text(app.text("The registry has no record of this domain.", table: "Link")).accessibilityIdentifier("registry.missing")
        case .failed:
            Text(app.text("There is no usable answer from the registry. Check the connection and try again.", table: "Link"))
                .accessibilityIdentifier("registry.failed")
        }
    }

    private func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.wide).year().locale(app.locale))
    }
}
