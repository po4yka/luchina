import SwiftUI

/// A checklist on A4 paper. It has boxes for a pen, or the marks from the app.
@MainActor
struct ChecklistPaper {
    struct Selection: Equatable {
        var language: AppLanguage
        var marks = false
        var own = false
    }

    struct Line: Equatable {
        let box: String
        let text: String
    }

    let state: ChecklistState
    let selection: Selection
    let app: AppLocale
    let date: Date

    init(state: ChecklistState, selection: Selection, app: AppLocale, date: Date = .now) {
        var localized = app
        localized.language = selection.language
        self.state = state
        self.selection = selection
        self.app = localized
        self.date = date
    }

    /// The bundled text has fewer languages than the interface.
    static func languages(_ list: Checklist) -> [AppLanguage] { AppLanguage.allCases.filter { list.title[$0.rawValue] != nil } }

    private func text(_ text: [String: String]) -> String { text[selection.language.rawValue] ?? text["en"] ?? "" }

    var title: String { text(state.list.title) }
    var heading: String { title + " · " + date.formatted(.dateTime.day().month().year().locale(app.locale)) }
    var note: String { text(state.list.note.text) }

    var groups: [(title: String, lines: [Line])] {
        var result = state.list.groups.map { group in (title: text(group.title), lines: group.items.map { line(text($0.text), state.mark($0)) }) }
        // The own items are the whole content of a list of the user.
        if state.list.kind == .own || selection.own, !state.own.isEmpty {
            result.append((title: state.list.kind == .own ? "" : app.text("Your items", table: "Checklists"), lines: state.own.map { line($0.text, $0.mark) }))
        }
        return result
    }

    private func line(_ text: String, _ mark: ChecklistMark?) -> Line {
        switch selection.marks ? mark : nil {
        case .done: Line(box: "☑", text: text)
        case .skipped: Line(box: "–", text: text + " (" + app.text("Not needed", table: "Checklists") + ")")
        case nil: Line(box: "☐", text: text)
        }
    }

    private var document: NSAttributedString {
        let result = NSMutableAttributedString()
        func add(_ value: String, _ size: CGFloat, bold: Bool = false, before: CGFloat = 0, indent: CGFloat = 0) {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacing = 5
            style.paragraphSpacingBefore = before
            style.headIndent = indent
            style.tabStops = indent > 0 ? [NSTextTab(textAlignment: .left, location: indent)] : []
            result.append(NSAttributedString(string: value + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular), .foregroundColor: UIColor.black, .paragraphStyle: style,
            ]))
        }
        add(heading, 18, bold: true)
        if !note.isEmpty { add(note, 12, bold: state.list.hasUrgentNote) }
        for group in groups {
            if !group.title.isEmpty { add(group.title, 14, bold: true, before: 8) }
            for line in group.lines { add(line.box + "\t" + line.text, 12, indent: 22) }
        }
        add(app.text("A mark is your own note. The app cannot check it and does not confirm that you are ready.", table: "Checklists"), 10, before: 10)
        return result
    }

    func pdf() -> Data {
        let area = PaperPlan.page.insetBy(dx: 48, dy: 48)
        let settings = UIGraphicsPDFRendererFormat()
        // The name of a list of the user can be private, so the file properties do not have it.
        settings.documentInfo = [kCGPDFContextTitle as String: app.text("Checklists", table: "Checklists")]
        let storage = NSTextStorage(attributedString: document)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        // The layout manager does not keep its text storage.
        return withExtendedLifetime(storage) {
            UIGraphicsPDFRenderer(bounds: PaperPlan.page, format: settings).pdfData { context in
                var drawn = 0
                repeat {
                    context.beginPage()
                    UIColor.white.setFill()
                    context.fill(PaperPlan.page)
                    let container = NSTextContainer(size: area.size)
                    container.lineFragmentPadding = 0
                    layout.addTextContainer(container)
                    let range = layout.glyphRange(for: container)
                    guard range.length > 0 else { return }
                    layout.drawGlyphs(forGlyphRange: range, at: area.origin)
                    drawn = NSMaxRange(range)
                } while drawn < layout.numberOfGlyphs
            }
        }
    }
}

struct ChecklistPaperView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: String
    @State private var selection: ChecklistPaper.Selection
    @State private var document: Document?

    /// The open PDF. It keeps its own privacy, because a lock changes the selection.
    private struct Document: Hashable {
        let data: Data
        let title: String
        let isPrivate: Bool
    }

    init(id: String, app: AppLocale) {
        self.id = id
        _selection = State(initialValue: ChecklistPaper.Selection(language: app.guides.language))
    }

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        Group {
            if let list = ChecklistCatalog.find(id, in: session.household) {
                form(ChecklistState(list: list, plan: session.household, publicMarks: ChecklistStore.shared.marks[id] ?? [:]))
            } else {
                ContentUnavailableView(app.text("This checklist is not available", table: "Checklists"), systemImage: "checklist")
            }
        }
        .navigationTitle(app.text("Print or share PDF", table: "Family"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .navigationDestination(item: $document) { open in
            if open.isPrivate { PrivatePaper { PaperPreview(data: open.data, title: open.title) } } else { PaperPreview(data: open.data, title: open.title) }
        }
    }

    private func form(_ state: ChecklistState) -> some View {
        let languages = state.list.kind == .own ? [] : ChecklistPaper.languages(state.list)
        var chosen = selection
        if state.list.kind == .own { chosen.language = app.language } else if !languages.contains(chosen.language) { chosen.language = .english }
        // A locked plan has nothing to print.
        if session.household == nil { chosen.own = false }
        if !state.canMark { chosen.marks = false }
        let isPrivate = state.list.kind == .own || chosen.own || chosen.marks && !state.list.isPublic
        return Form {
            Section {
                if languages.count > 1 {
                    Picker(app.text("Language"), selection: Binding(get: { chosen.language }, set: { selection.language = $0 })) {
                        ForEach(languages, id: \.self) { Text($0.nativeName).tag($0) }
                    }
                }
                if state.canMark {
                    Toggle(app.text("Print the marks", table: "Checklists"), isOn: $selection.marks).accessibilityIdentifier("paper.marks")
                }
                if state.list.kind != .own, !state.own.isEmpty {
                    Toggle(app.text("Print your items", table: "Checklists"), isOn: $selection.own).accessibilityIdentifier("paper.own")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.text("Without the marks, the paper has empty boxes for a pen.", table: "Checklists"))
                    Text(app.text("The PDF is not encrypted. Anyone who gets the file or the paper can read it.", table: "Family"))
                }
            }
            Section {
                Button(app.text("Preview", table: "Family"), systemImage: "doc.text.magnifyingglass") {
                    let paper = ChecklistPaper(state: state, selection: chosen, app: app)
                    document = Document(data: paper.pdf(), title: state.list.kind == .own ? app.text("Checklists", table: "Checklists") : paper.title, isPrivate: isPrivate)
                }
                    .accessibilityIdentifier("paper.preview")
            }
        }
    }
}

private struct PrivatePaper<Paper: View>: View {
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder let paper: Paper

    var body: some View {
        Group {
            if session.household == nil { PrivacyCover() } else { paper.overlay { if session.hidden { PrivacyCover() } } }
        }
        .onChange(of: session.household == nil, initial: true) { _, locked in if locked { dismiss() } }
    }
}
