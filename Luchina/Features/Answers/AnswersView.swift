import SwiftUI

/// Answers a question with passages of guides and books. A generated text is an addition on request. `docs/ANSWERS.md` describes the limits.
struct AnswersView: View {
    @Environment(\.appLocale) private var app
    var store = PackageStore.shared
    @State var question = ""
    @State private var finder = AnswerFinder()
    @State private var host = AnswerModelHost()
    @State private var writing: Writing?
    @State private var asking: Task<Void, Never>?
    /// The question of the result on the screen.
    @State private var asked: String?
    @FocusState private var isEditing: Bool

    /// The text belongs to one result.
    private enum Writing {
        case running
        case done(GeneratedAnswer)
        case failed(any Error)
    }

    private var packages: [InstalledPackage] { store.installed.values.sorted { $0.id < $1.id } }
    private var model: InstalledPackage? { packages.first { $0.manifest.type == .model && AnswerModels.isSupported($0.manifest) } ?? packages.first { $0.manifest.type == .model } }

    var body: some View {
        List {
            Section {
                TextField(app.text("Your question", table: "Answers"), text: $question, axis: .vertical)
                    .lineLimit(1 ... 5)
                    .focused($isEditing)
                    .submitLabel(.search)
                    .onSubmit(ask)
                    .onChange(of: question) {
                        // A field with several lines gives a line feed for the Return key.
                        if question.contains("\n") { question = question.replacing("\n", with: " ").trimmed; ask() }
                        // The app uses only this part, so the user must see where it ends.
                        if question.count > BookReader.queryLimit { question = String(question.prefix(BookReader.queryLimit)) }
                        if let asked, asked != question.trimmed { clear() }
                    }
                    .accessibilityIdentifier("answers.question")
                Button(app.text("Find an answer", table: "Answers"), systemImage: "text.magnifyingglass", action: ask)
                    .disabled(question.trimmed.isEmpty)
                    .accessibilityIdentifier("answers.ask")
            } footer: {
                Text(app.text("The app searches the visible guides and your books on this iPhone. It does not use your plan and does not save the question.", table: "Answers"))
            }
            if finder.isSearching { ProgressView(app.text("Searching…", table: "Answers")).frame(maxWidth: .infinity) }
            if let result = finder.result {
                if result.isUrgent { urgent(result.urgent) }
                if !result.evidence.isEmpty { generated(result) }
                passages(result)
            }
        }
        .navigationTitle(app.text("Answers", table: "Answers"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task { if finder.result == nil, !question.trimmed.isEmpty { ask() } }
        .onDisappear(perform: host.release)
        // A signed update can withdraw a guide or remove a book of the result.
        .onChange(of: store.guideRevision) { clear() }
        .onChange(of: store.installed) { clear() }
    }

    private func clear() {
        asking?.cancel()
        finder.clear()
        asked = nil
        writing = nil
        host.release()
    }

    private func ask() {
        guard !question.trimmed.isEmpty else { return }
        isEditing = false
        clear()
        asked = question.trimmed
        asking = Task {
            await finder.ask(question, app: app, packages: packages)
            guard let result = finder.result, !Task.isCancelled else { return }
            announce(headline(result))
        }
    }

    private func announce(_ text: String) { AccessibilityNotification.Announcement(text).post() }

    private func headline(_ result: AnswerFinder.Result) -> String {
        result.isUrgent ? app.text("Do this first", table: "Answers")
            : result.isEnough ? app.text("Best passages", table: "Answers") : app.text("No answer found", table: "Answers")
    }

    private func urgent(_ guide: Guide?) -> some View {
        Section(app.text("Do this first", table: "Answers")) {
            EmergencyCall().accessibilityIdentifier("answers.urgent")
            if let guide {
                NavigationLink(value: SearchTarget.guide(guide)) {
                    DetailLabel(title: guide.title, detail: app.text("Steps — \(guide.steps.count)"), symbol: guide.icon, color: .red)
                }
            }
        }
    }

    // MARK: Passages

    @ViewBuilder private func passages(_ result: AnswerFinder.Result) -> some View {
        Section {
            if !result.isEnough {
                DetailLabel(title: app.text("No answer found", table: "Answers"),
                            detail: result.passages.isEmpty ? app.text("The guides and your books have no text about this.", table: "Answers")
                                : app.text("These passages are the nearest ones. They do not contain all parts of your question.", table: "Answers"),
                            symbol: "questionmark.circle", color: .secondary)
                    .accessibilityIdentifier("answers.none")
            }
            if result.needsReview {
                DetailLabel(title: app.text("The app does not write its own text about this", table: "Answers"),
                            detail: app.text("The question can be about health or safety. Read the complete source. The app never calculates a dose.", table: "Answers"),
                            symbol: "hand.raised", color: .orange)
                    .accessibilityIdentifier("answers.review")
            }
            if result.passages.contains(where: { !$0.isGuide }) {
                Label(app.text("Luchina did not review the books. Do not use them as instructions in an emergency.", table: "Search"), systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline).accessibilityIdentifier("answers.books.note")
            }
            ForEach(result.passages) { passage in
                NavigationLink(value: passage.target) { PassageRow(passage: passage) }
                    .accessibilityIdentifier("answers.passage")
            }
            ForEach(result.damaged, id: \.id) { book in
                DetailLabel(title: app.text("The search in this book does not work", table: "Search"), detail: book.manifest.title(app), symbol: "exclamationmark.triangle.fill", color: .orange)
                    .accessibilityIdentifier("answers.damaged")
            }
        } header: {
            Text(result.isEnough ? app.text("Best passages", table: "Answers") : app.text("Nearest passages", table: "Answers"))
        } footer: {
            if !packages.contains(where: { $0.manifest.type == .book }) {
                Text(app.text("No book is installed, so the search has only the guides.", table: "Answers"))
            }
        }
    }

    // MARK: Generated text

    @ViewBuilder private func generated(_ result: AnswerFinder.Result) -> some View {
        if let model {
            Section {
                if !AnswerModels.isSupported(model.manifest) {
                    note(app.text("This iPhone does not have enough memory for the language model.", table: "Answers"), "answers.unsupported")
                } else if let pause = host.pause {
                    note(reason(pause), "answers.paused")
                } else {
                    switch writing {
                    case nil:
                        Button(app.text("Write a short answer", table: "Answers"), systemImage: "text.badge.plus") { write(result, model) }
                            .accessibilityIdentifier("answers.write")
                    case .running:
                        ProgressView(app.text("Writing on this iPhone…", table: "Answers"))
                        Button(app.text("Stop", table: "Answers"), systemImage: "stop.fill") { asking?.cancel(); host.release(); writing = nil }
                            .accessibilityIdentifier("answers.stop")
                    case let .done(answer):
                        statements(answer)
                    case let .failed(error):
                        note(error as? AnswerModelError == .unknownFormat
                            ? app.text("This version of the app cannot run this language model.", table: "Answers")
                            : app.text("The language model stopped. The passages below still work.", table: "Answers"), "answers.failed")
                        Button(app.text("Try again"), systemImage: "arrow.clockwise") { write(result, model) }
                    }
                }
            } header: {
                Text(app.text("Generated text", table: "Answers"))
            } footer: {
                Text(app.text("\(model.manifest.title(app)) writes this text. It can be wrong. Open the passage below each sentence to check it.", table: "Answers"))
            }
        }
    }

    @ViewBuilder private func statements(_ answer: GeneratedAnswer) -> some View {
        if answer.statements.isEmpty {
            note(app.text("The model found no answer that the passages support. Read the passages below.", table: "Answers"), "answers.unanswered")
        }
        ForEach(Array(answer.statements.enumerated()), id: \.offset) { _, statement in
            VStack(alignment: .leading, spacing: 6) {
                Label(app.text("Generated", table: "Answers"), systemImage: "sparkles").font(.footnote.bold()).foregroundStyle(.secondary)
                Text(statement.text).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("answers.statement")
            ForEach(statement.sources) { source in
                NavigationLink(value: source.target) { Label(source.origin(app), systemImage: "quote.opening").font(.subheadline) }
                    .accessibilityIdentifier("answers.source")
            }
        }
        if answer.removed > 0, !answer.statements.isEmpty {
            note(app.text("Sentences removed because no passage supports them — \(answer.removed)", table: "Answers"), "answers.removed")
        }
    }

    private func note(_ text: String, _ id: String) -> some View {
        Text(text).foregroundStyle(.secondary).accessibilityIdentifier(id)
    }

    private func reason(_ pause: AnswerModelHost.Pause) -> String {
        switch pause {
        case .lowPower: app.text("The language model is off in low power mode.", table: "Answers")
        case .heat: app.text("The language model is off because the iPhone is too warm.", table: "Answers")
        case .background: app.text("The language model stopped. The passages below still work.", table: "Answers")
        }
    }

    private func write(_ result: AnswerFinder.Result, _ model: InstalledPackage) {
        writing = .running
        asking = Task {
            let evidence = result.evidence
            do {
                let text = try await host.write(AnswerPrompt(question: result.question, passages: evidence.map(\.text)), with: model)
                guard !Task.isCancelled else { return }
                let answer = GeneratedAnswer(text, question: result.question, evidence: evidence)
                writing = .done(answer)
                announce(answer.statements.isEmpty ? app.text("The model found no answer that the passages support. Read the passages below.", table: "Answers")
                    : app.text("Generated text", table: "Answers"))
            } catch {
                // The user stopped it or asked again.
                guard !Task.isCancelled, case .running = writing else { return }
                writing = .failed(error)
                announce(app.text("The language model stopped. The passages below still work.", table: "Answers"))
            }
        }
    }
}

private struct PassageRow: View {
    @Environment(\.appLocale) private var app
    let passage: AnswerPassage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(passage.text).lineLimit(8)
            Label(passage.origin(app), systemImage: passage.isGuide ? "list.number" : "book.closed").font(.footnote).foregroundStyle(.secondary)
            if passage.isOld() {
                Label(app.text("This source is more than two years old. Its facts can be out of date.", table: "Answers"), systemImage: "clock.badge.exclamationmark").font(.footnote)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

extension AnswerPassage {
    /// The source as the user sees it.
    func origin(_ app: AppLocale) -> String {
        switch target {
        case let .step(guide, index):
            app.text("Guide · \(guide.title) · Step \(index + 1) of \(guide.steps.count)", table: "Answers")
        case let .passage(package, _, _):
            app.text("Book · \(package.manifest.title(app)) · \(app.day(package.manifest.published))", table: "Search") + " · " + ([title, section].filter { !$0.isEmpty }.joined(separator: " · "))
        default: title
        }
    }
}
