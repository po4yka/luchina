import SwiftUI

struct CompareLink: View {
    @Environment(\.appLocale) private var app
    @Environment(\.savedDocument) private var document
    let text: String
    let result: String
    let source: String
    let target: String
    let trace: TranslationTrace?
    var canOpen = true

    var body: some View {
        if let trace {
            Text(trace.title(app)).font(.caption).foregroundStyle(.secondary)
            if let english = trace.intermediate {
                Text(TranslatedText.spoken(english, language: "en")).font(.callout).textSelection(.enabled)
                TranslationChecks(source: text, result: english)
                TranslationChecks(source: english, result: result)
            }
        }
        if canOpen {
            NavigationLink {
                TranslationComparison(original: text, translation: result, source: source, target: target, trace: trace).closes(withDocument: document)
            } label: {
                Label(app.text("Compare with the original", table: "Travel"), systemImage: "rectangle.split.2x1")
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("translation.compare")
        }
    }
}

private extension TranslationTrace {
    func title(_ app: AppLocale) -> String {
        dictionary ? app.text("Phrasebook", table: "Phrasebook") + " · KA" : route.name
    }
}

struct TranslationComparison: View {
    @Environment(\.appLocale) private var app
    @Environment(\.savedDocument) private var document
    @Environment(Session.self) private var session: Session?
    let original: String
    let translation: String
    let source: String
    let target: String
    let trace: TranslationTrace?
    @State private var direct = [TranslationRoute]()
    @State private var reverse = [TranslationRoute]()
    @State private var checking = true
    @State private var second: RoutedTranslation?
    @State private var back: RoutedTranslation?
    @State private var request: Request?
    @State private var failed: Bool?

    private struct Request: Equatable {
        let route: TranslationRoute
        let reverse: Bool
    }

    private var revision: String {
        let choices = TranslationChoices.shared
        return choices.revision(source, target) + choices.revision(target, source)
            + (choices.preference(source, target, second: true)?.rawValue ?? "")
    }

    var body: some View {
        List {
            Section {
                Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                Text(app.text("Matching translations can still be wrong.", table: "Travel")).font(.callout)
                    .accessibilityIdentifier("comparison.warning")
            }
            Section(language(source)) { line(original, source) }
            section(translation, trace, target, original)
            if let second {
                section(second.text, second.trace, target, original)
                TranslationChecks(source: translation, result: second.text)
            }
            options(false)
            if let back { section(back.text, back.trace, source, original) }
            options(true)
            NavigationLink(app.text("Translation", table: "Translation")) {
                TranslationView(text: original, source: source, target: target).closes(withDocument: document)
            }
        }
        .navigationTitle(app.text("Compare with the original", table: "Travel"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task(id: revision) {
            checking = true
            let a = await Translator.status(source, target)
            let b = await Translator.status(target, source)
            guard !Task.isCancelled else { return }
            direct = TranslationRoute.allCases.filter { $0 != trace?.route && $0.ready(source, target, apple: a) }
            reverse = TranslationRoute.allCases.filter { $0.ready(target, source, apple: b) }
            checking = false
        }
        .task(id: request) {
            guard let request else { return }
            do {
                let value = request.reverse ? try await request.route.allParts(translation, target, source)
                                          : try await request.route.allParts(original, source, target)
                try Task.checkCancellation()
                if request.reverse { back = value } else { second = value }
            } catch {
                guard !Task.isCancelled else { return }
                failed = request.reverse
            }
            self.request = nil
        }
        .onDisappear { request = nil }
        .onChange(of: session?.urgent) { if $1 == true { request = nil } }
    }

    private func language(_ code: String) -> String { app.currentLocale.localizedString(forLanguageCode: code) ?? code }

    private func line(_ text: String, _ code: String) -> some View {
        Text(TranslatedText.spoken(text, language: code)).font(.title3).textSelection(.enabled)
            .environment(\.layoutDirection, PhraseCard.direction(of: code))
    }

    private func section(_ text: String, _ trace: TranslationTrace?, _ code: String, _ reference: String) -> some View {
        Section {
            if let english = trace?.intermediate {
                Text(language("en")).font(.caption)
                line(english, "en")
                TranslationChecks(source: reference, result: english)
                TranslationChecks(source: english, result: text)
            }
            line(text, code)
            TranslationChecks(source: reference, result: text)
        } header: {
            Text([language(code), trace?.title(app)].compactMap(\.self).joined(separator: " · "))
        }
    }

    private func options(_ backwards: Bool) -> some View {
        let routes = backwards ? reverse : direct
        let from = backwards ? target : source
        let to = backwards ? source : target
        let preferred = TranslationChoices.shared.preference(from, to, second: !backwards)
        let first = preferred.flatMap { routes.contains($0) ? $0 : nil } ?? routes.first
        return Section {
            if checking { ProgressView() }
            else if routes.isEmpty { Text(app.text("Missing", table: "Travel")).foregroundStyle(.secondary) }
            else {
                ForEach(routes.sorted { $0 == first && $1 != first }, id: \.self) { route in
                    Button(route.name, systemImage: first == route ? "star.fill" : "translate") {
                        failed = nil
                        if backwards { back = nil } else { second = nil }
                        request = Request(route: route, reverse: backwards)
                    }.disabled(request != nil)
                }
            }
            if request?.reverse == backwards {
                ProgressView()
                Button(app.text("Cancel"), role: .cancel) { request = nil }
            }
            if failed == backwards { Text(app.text("The translation did not work. Try a shorter text or use the phrasebook.", table: "Translation")) }
            TranslatorLink(source: from, target: to)
        } header: {
            Text(backwards ? app.text("Back translation", table: "Travel") : app.text("Second translator", table: "Travel"))
        }
    }
}
