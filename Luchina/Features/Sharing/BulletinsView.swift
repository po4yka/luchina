import SwiftUI
import UniformTypeIdentifiers

extension Bulletin {
    /// The language of the text. English is the fallback.
    func language(_ app: AppLocale) -> String { title[app.language.rawValue] == nil ? "en" : app.language.rawValue }
    func title(_ app: AppLocale) -> String { title[language(app)] ?? "" }
    func text(_ app: AppLocale) -> String { text[language(app)] ?? "" }
}

struct BulletinsView: View {
    @Environment(\.appLocale) private var app
    private var store: BulletinStore { .shared }
    @State private var importing = false
    @State private var result: String?

    var body: some View {
        List {
            Section { BulletinNotice() }
            Section {
                ForEach(store.items) { item in
                    NavigationLink { BulletinView(item: item) } label: {
                        DetailLabel(title: item.bulletin.title(app), detail: item.bulletin.published + " · " + item.bulletin.source,
                                    symbol: item.bulletin.isExpired() ? "clock.badge.xmark" : "checkmark.seal", color: item.bulletin.isExpired() ? .orange : .green)
                    }.accessibilityIdentifier("bulletin.\(item.id)").swipeRemoval { store.remove(item.id) }
                }
                if store.items.isEmpty { Text(app.text("No bulletins", table: "Sharing")).foregroundStyle(.secondary).accessibilityIdentifier("bulletins.empty") }
            }
            Section {
                Button(app.text("Add a bulletin from a file", table: "Sharing"), systemImage: "doc.badge.plus") { importing = true }
                    .disabled(store.keys.isEmpty).accessibilityIdentifier("bulletins.add")
                    .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { if case let .success(url) = $0 { add(url) } }
                if let result { Text(result).accessibilityIdentifier("bulletins.result") }
            } footer: {
                Text(store.keys.isEmpty
                    ? app.text("This version of the app has no trusted signing key and refuses every bulletin.", table: "Sharing")
                    : app.text("Luchina accepts only bulletins with a trusted signature. Share nearby gives them to other iPhones until they expire.", table: "Sharing"))
            }
        }
        .navigationTitle(app.text("Bulletins", table: "Sharing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onAppear { store.refresh() }
    }

    private func add(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            try store.add(handle.read(upToCount: SignedBulletin.sizeLimit + 1) ?? Data())
            result = app.text("The bulletin is saved.", table: "Sharing")
        } catch { result = error.shareText(app) }
    }
}

private struct BulletinNotice: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        DetailLabel(title: app.text("Not an urgent guide", table: "Sharing"),
                    detail: app.text("A bulletin is a message from its source on its date. It can be out of date. In an emergency, tap Urgent.", table: "Sharing"),
                    symbol: "info.circle", color: .orange).accessibilityIdentifier("bulletin.notice")
    }
}

private struct BulletinView: View {
    @Environment(\.appLocale) private var app
    let item: BulletinStore.Item

    var body: some View {
        let bulletin = item.bulletin
        let language = Locale(identifier: bulletin.language(app))
        List {
            Section { BulletinNotice() }
            if bulletin.isExpired() {
                Section {
                    Label(app.text("This bulletin expired. Do not rely on it.", table: "Sharing"), systemImage: "clock.badge.xmark")
                        .foregroundStyle(.orange).accessibilityIdentifier("bulletin.expired")
                }
            }
            Section {
                Text(bulletin.title(app)).font(.headline).environment(\.locale, language)
                Text(bulletin.text(app)).textSelection(.enabled).environment(\.locale, language).accessibilityIdentifier("bulletin.text")
            }
            Section {
                LabeledContent(app.text("Source", table: "Sharing"), value: bulletin.source)
                Text(bulletin.link.absoluteString).font(.subheadline).foregroundStyle(.secondary).textSelection(.enabled)
                LabeledContent(app.text("Published", table: "Sharing"), value: bulletin.published)
                LabeledContent(app.text("Valid until", table: "Sharing"), value: bulletin.expires)
                Label(app.text("The signature is correct", table: "Sharing"), systemImage: "checkmark.seal").accessibilityIdentifier("bulletin.signed")
            } footer: {
                Text(app.text("The signature shows who published the text. It does not show that the text is correct.", table: "Sharing"))
            }
            if !bulletin.isExpired() {
                Section { ShareLink(app.text("Give this bulletin as a file", table: "Sharing"), item: item.file).accessibilityIdentifier("bulletin.share") }
            }
        }
        .navigationTitle(bulletin.title(app))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}
