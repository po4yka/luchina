import SwiftUI

/// Answers a question with passages of guides and books. A generated text is an addition on request. `docs/ANSWERS.md` describes the limits.
struct AnswersView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var scenePhase
    // Setup has no session.
    @Environment(Session.self) private var session: Session?
    var store = PackageStore.shared
    @State var question = ""
    @State private var finder = AnswerFinder()
    @State private var host = AnswerModelHost()
    @State private var meaning = MeaningHost()
    /// A guide of the result covers this screen, and then the model must be closed.
    @State private var isVisible = false
    @State private var speech = SpeechInput()
    @State private var writing: Writing?
    @State private var asking: Task<Void, Never>?
    /// The question of the result on the screen.
    @State private var asked: String?
    @State private var showsUrgent = false
    /// The number of the question, because two urgent questions in sequence are two results.
    @State private var number = 0
    @FocusState private var isEditing: Bool

    /// The text belongs to one result.
    private enum Writing {
        case running
        case done(GeneratedAnswer)
        case failed(any Error)
    }

    private var packages: [InstalledPackage] { store.installed.values.sorted { $0.id < $1.id } }
    private var model: InstalledPackage? { AnswerModels.installed(store.installed.values) }

    var body: some View {
        ScrollViewReader { proxy in
            // With large text, the question and its note fill the screen. The user must see the help without a scroll.
            list.onChange(of: finder.result?.isUrgent == true ? number : 0) {
                // An optional identity compiles, but it is not equal to the identity of a row.
                if $1 > 0, let result = finder.result { proxy.scrollTo(result.help(app.resources.contacts), anchor: .bottom) }
            }
        }
    }

    private var list: some View {
        List {
            Section {
                TextField(app.text("Your question", table: "Answers"), text: $question, axis: .vertical)
                    .lineLimit(1 ... 5)
                    .focused($isEditing)
                    .submitLabel(.search)
                    .onSubmit(ask)
                    .onChange(of: question) {
                        // A field with several lines gives a line feed for the Return key.
                        let isReturn = question.contains("\n")
                        if isReturn { question = question.replacing("\n", with: " ").trimmed }
                        // The app uses only this part, so the user must see where it ends.
                        if question.count > BookReader.queryLimit { question = String(question.prefix(BookReader.queryLimit)) }
                        if isReturn { ask() }
                        if let asked, asked != question.trimmed { clear() }
                    }
                    .accessibilityIdentifier("answers.question")
                // The user checks the text and starts the search.
                SpeechRows(store: store, input: speech, language: app.language.rawValue, starts: { isEditing = false; stopWriting() }) { question = $0 }
                Button(app.text("Find an answer", table: "Answers"), systemImage: "text.magnifyingglass", action: ask)
                    .disabled(question.trimmed.isEmpty)
                    .accessibilityIdentifier("answers.ask")
            } footer: {
                Text(app.text("The app searches the visible guides and your books on this iPhone. It does not use your plan and does not save the question.", table: "Answers"))
            }
            if let result = finder.result {
                if result.isUrgent, result.urgent != nil || !GuideSearch.animalQuery(result.question, language: app.language.rawValue) { urgent(result.urgent) }
                if result.isUrgent && result.needsReview { Section { reviewNotice } }
                danger(result.danger, isUrgent: result.isUrgent)
            }
            if finder.isSearching {
                ProgressView(app.text("Searching…", table: "Answers")).frame(maxWidth: .infinity)
            } else if let result = finder.result {
                if !result.evidence.isEmpty { generated(result) }
                passages(result)
            }
        }
        .discreetExit(!question.trimmed.isEmpty, identifier: "search.quickClose") { clearQuestion() }
        .navigationTitle(app.text("Answers", table: "Answers"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .speechInput(speech, language: app.language.rawValue)
        .onChange(of: showsUrgent) { if $1 { speech.cancel(); stopWriting() } }
        .onChange(of: session?.urgent) { if $1 == true { stopWriting() } }
        .onChange(of: scenePhase) { prepare() }
        .task {
            isVisible = true
            finder.prepareSubjects(for: app)
            prepare()
            if finder.result == nil, !question.trimmed.isEmpty { ask() } }
        // The books can need some seconds, so the urgent part has its own announcement for each question.
        .onChange(of: finder.result?.isUrgent == true ? number : 0) { if $1 > 0 { announce(app.text("Do this first", table: "Answers")) } }
        .urgentGuides(isPresented: $showsUrgent)
        .onDisappear {
            stopWriting()
            isVisible = false
            meaning.release()
            // The task of the screen asks again when the user returns.
            if finder.isSearching { clear() }
        }
        // A signed update can withdraw a guide or remove a book of the result.
        .onChange(of: store.guideRevision) { askAgain() }
        .onChange(of: store.installed) { prepare(); askAgain() }
    }

    private func clearQuestion() {
        speech.cancel()
        stopWriting()
        clear()
        question = ""
    }

    private func clear() {
        asking?.cancel()
        finder.clear()
        asked = nil
        writing = nil
        host.release()
    }

    /// The same question with the new guides and books. The user can still write another one.
    private func askAgain() {
        guard asked != nil else { return }
        let wasEditing = isEditing
        ask()
        isEditing = wasEditing
    }

    /// The model opens before the first question, so that the question does not wait for it.
    private func prepare() {
        let isUseful = isVisible && scenePhase != .background && GuidePhrases.bundled[app.language.rawValue] != nil
        meaning.prepare(isUseful ? packages.first { $0.manifest.type == .search } : nil)
    }

    private func ask() {
        guard !question.trimmed.isEmpty else { return }
        number += 1
        isEditing = false
        clear()
        asked = question.trimmed
        prepare()
        let meaning = meaning
        asking = Task {
            await finder.ask(question, app: app, packages: packages, meaning: MeaningSource(question: { await meaning.values($0) }, passages: { await meaning.values($0, passages: $1) }))
            guard let result = finder.result, !Task.isCancelled else { return }
            if !result.isUrgent { announce(headline(result)) }
        }
    }

    private func announce(_ text: String) { AccessibilityNotification.Announcement(text).post() }

    private func headline(_ result: AnswerFinder.Result) -> String {
        result.isEnough ? app.text("Best passages", table: "Answers") : app.text("No answer found", table: "Answers")
    }

    private func urgent(_ guide: Guide?) -> some View {
        Section(app.text("Do this first", table: "Answers")) {
            if guide?.isAnimal != true { EmergencyCall().accessibilityIdentifier("answers.urgent") }
            if let guide {
                NavigationLink(value: SearchTarget.guide(guide)) {
                    DetailLabel(title: guide.title, detail: guide.stepSummary(app), symbol: guide.icon, color: .red)
                }
                .id(AnswerFinder.Result.firstGuide)
                .accessibilityIdentifier("answers.urgent.guide")
            }
        }
    }

    /// A question in other words can be an emergency that the app does not find.
    private func danger(_ guides: [Guide], isUrgent: Bool) -> some View {
        Section(isUrgent ? app.text("Urgent guides", table: "Experience") : app.text("In danger now?", table: "Answers")) {
            ForEach(guides, id: \.id) { guide in
                NavigationLink(value: SearchTarget.guide(guide)) { Label(guide.title, systemImage: guide.icon) }
                    .accessibilityIdentifier("answers.danger")
            }
            Button(isUrgent ? app.text("All urgent guides", table: "Answers") : app.text("Urgent guides", table: "Experience"), systemImage: "list.bullet") { showsUrgent = true }
                .accessibilityIdentifier("answers.danger.all")
        }
    }

    private var reviewNotice: some View {
        DetailLabel(title: model == nil ? app.text("Read the complete source", table: "Answers") : app.text("The app does not write its own text about this", table: "Answers"),
                    detail: app.text("The question can be about health or safety. Read the complete source. The app never calculates a dose.", table: "Answers"),
                    symbol: "hand.raised", color: .orange)
            .accessibilityIdentifier("answers.review")
    }

    // MARK: Passages

    @ViewBuilder private func passages(_ result: AnswerFinder.Result) -> some View {
        if !result.isEnough {
            Section {
                DetailLabel(title: app.text("No answer found", table: "Answers"),
                            detail: result.passages.isEmpty ? app.text("The app found no text about this. Try other words.", table: "Answers")
                                : app.text("These passages are the nearest ones. They do not contain all parts of your question.", table: "Answers"),
                            symbol: "questionmark.circle", color: .secondary)
                    .accessibilityIdentifier("answers.none")
            }
            if !result.guides.isEmpty {
                Section(app.text("These guides may be near your question", table: "Answers")) {
                    ForEach(result.guides, id: \.id) { guide in
                        NavigationLink(value: SearchTarget.guide(guide)) { Label(guide.title, systemImage: guide.icon) }
                            .accessibilityIdentifier("answers.guide")
                    }
                }
            }
        }
        Section {
            if !result.isUrgent && result.needsReview { reviewNotice }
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
            ForEach(result.slow, id: \.id) { book in
                DetailLabel(title: app.text("The search in this book took too long", table: "Answers"), detail: book.manifest.title(app), symbol: "clock.badge.exclamationmark", color: .orange)
                    .accessibilityIdentifier("answers.slow")
            }
        } header: {
            if !result.passages.isEmpty { Text(result.isEnough ? app.text("Best passages", table: "Answers") : app.text("Nearest passages", table: "Answers")) }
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
                    note(pause.reason(app), "answers.paused")
                } else {
                    switch writing {
                    case nil:
                        Button(app.text("Write a short answer", table: "Answers"), systemImage: "text.badge.plus") { write(result, model) }
                            .disabled(speech.state != .idle)
                            .accessibilityIdentifier("answers.write")
                    case .running:
                        ProgressView(app.text("Writing on this iPhone…", table: "Answers"))
                        Button(app.text("Stop", table: "Answers"), systemImage: "stop.fill") { stopWriting() }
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

    /// Also before a recording: the models for speech and for text do not have to share the memory.
    private func stopWriting() {
        if case .running = writing { asking?.cancel(); writing = nil }
        host.release()
    }

    private func write(_ result: AnswerFinder.Result, _ model: InstalledPackage) {
        writing = .running
        // The search is complete, and a language model needs the memory.
        meaning.release()
        asking = Task {
            let evidence = result.evidence
            do {
                let text = try await host.write(AnswerPrompt(question: result.question, passages: evidence.map(\.text)), with: model)
                guard !Task.isCancelled else { return }
                let answer = GeneratedAnswer(text, question: result.question, evidence: evidence, language: app.language.rawValue)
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
    @Environment(\.dynamicTypeSize) private var typeSize
    let passage: AnswerPassage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // A step of a guide must not lose its condition.
            if case let .step(guide, _) = passage.target, guide.digitalSection != nil {
                // A later action can be dangerous without the safety plan in the first steps.
                Text(guide.title)
            } else {
                Text(passage.spoken).lineLimit(passage.isGuide || typeSize.isAccessibilitySize ? nil : 8)
            }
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
            guide.hasChoices ? guide.title : app.text("Guide · \(guide.title) · Step \(index + 1) of \(guide.steps.count)", table: "Answers")
        case let .passage(package, _, _):
            app.text("Book · \(package.manifest.title(app)) · \(app.day(package.manifest.published))", table: "Search") + " · " + ([title, section].filter { !$0.isEmpty }.joined(separator: " · "))
        default: title
        }
    }
}

extension AnswerModelHost.Pause {
    func reason(_ app: AppLocale) -> String {
        switch self {
        case .lowPower: app.text("The language model is off in low power mode.", table: "Answers")
        case .heat: app.text("The language model is off because the iPhone is too warm.", table: "Answers")
        case .background: app.text("The language model stopped. The passages below still work.", table: "Answers")
        }
    }
}
