import SwiftUI

/// The home plan on A4 paper: the drawing, then the same data as text.
@MainActor
struct HomePaper {
    struct Selection: Equatable {
        var language: AppLanguage
        var ways = true
        var shutoffs = true
        var notes = true
        var meeting = true
    }

    let plan: Household
    let selection: Selection
    let app: AppLocale
    let date: Date

    init(plan: Household, selection: Selection, app: AppLocale, date: Date = .now) {
        var localized = app
        localized.language = selection.language
        // Values that the user did not select do not reach the document.
        var plan = plan
        plan.updateHome { home in
            for index in home.places.indices {
                if !selection.ways { home.places[index].ways = [] }
                // The way stays, but the words of the user do not.
                guard !selection.notes else { continue }
                for way in home.places[index].ways.indices {
                    let known = home.places[index].ways[way].opening != nil
                    home.places[index].ways[way].note = known ? "" : localized.text("Another way out", table: "Home")
                }
            }
            if !selection.shutoffs { home.marks.removeAll { [.gas, .water, .electricity].contains($0.kind) } }
            if !selection.notes { for index in home.marks.indices { home.marks[index].note = "" } }
            if !selection.meeting { home.meeting = nil }
        }
        self.plan = plan
        self.selection = selection
        self.app = localized
        self.date = date
    }

    var heading: String { app.text("Home plan", table: "Home") + " · " + date.formatted(.dateTime.day().month().year().locale(app.locale)) }

    var blocks: [PaperPlan.Block] {
        let home = plan.homePlan
        let lines = (plan.rooms ?? []).enumerated().map { index, room -> String in
            let title = "\(index + 1) · " + room.title(app)
            // Without the ways on the paper, a missing way is not a statement about the plan.
            guard selection.ways, let place = home.place(of: room.id) else { return title }
            var parts: [String] = []
            let ways = place.wayNames(in: room, app)
            if !ways.isEmpty { parts.append(app.text("Ways out", table: "Home") + ": " + ways.joined(separator: "; ")) }
            if let missing = place.missingWays(app) { parts.append(missing) }
            return title + " — " + parts.joined(separator: ". ")
        }
        var blocks = [PaperPlan.Block(title: app.text("Rooms", table: "Home"), lines: lines)]
        if !home.marks.isEmpty {
            blocks.append(PaperPlan.Block(title: app.text("Exits, extinguisher and shutoffs", table: "Home"), lines: home.marks.map { $0.kind.title(app) + ": " + plan.location(of: $0, app) }))
        }
        if let point = plan.homeMeeting { blocks.append(PaperPlan.Block(title: app.text("Meeting point"), lines: [point.name])) }
        blocks.append(PaperPlan.Block(title: app.text("About this plan", table: "Home"), lines: [
            app.text("The household marked the ways out. No one calculated a route, and the app does not know if a way is safe.", table: "Home"),
        ]))
        return blocks
    }

    private var text: NSAttributedString {
        let result = NSMutableAttributedString()
        func add(_ value: String, _ size: CGFloat, bold: Bool, before: CGFloat = 0) {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacing = 4
            style.paragraphSpacingBefore = before
            result.append(NSAttributedString(string: value + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular), .foregroundColor: UIColor.black, .paragraphStyle: style,
            ]))
        }
        for block in blocks {
            add(block.title, 14, bold: true, before: 8)
            for line in block.lines { add(line, 12, bold: false) }
        }
        return result
    }

    func pdf() -> Data {
        let page = PaperPlan.page
        let area = page.insetBy(dx: 48, dy: 48)
        let settings = UIGraphicsPDFRendererFormat()
        settings.documentInfo = [kCGPDFContextTitle as String: app.text("Home plan", table: "Home")]
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        // The layout manager does not keep its text storage.
        return withExtendedLifetime(storage) {
            UIGraphicsPDFRenderer(bounds: page, format: settings).pdfData { context in
                var top = area.minY
                var drawn = 0
                repeat {
                    context.beginPage()
                    UIColor.white.setFill()
                    context.fill(page)
                    if drawn == 0 {
                        let title = NSAttributedString(string: heading, attributes: [.font: UIFont.systemFont(ofSize: 18, weight: .bold), .foregroundColor: UIColor.black])
                        let height = title.boundingRect(with: CGSize(width: area.width, height: 200), options: [.usesLineFragmentOrigin], context: nil).height.rounded(.up)
                        title.draw(with: CGRect(x: area.minX, y: area.minY, width: area.width, height: height), options: [.usesLineFragmentOrigin], context: nil)
                        let picture = CGRect(x: area.minX, y: area.minY + height + 8, width: area.width, height: 400)
                        var drawing = HomeDrawing(plan, colors: .print)
                        drawing.textSize = 12
                        drawing.locale = app.locale
                        drawing.draw(in: picture, context.cgContext)
                        top = picture.maxY + 12
                    } else {
                        top = area.minY
                    }
                    let container = NSTextContainer(size: CGSize(width: area.width, height: area.maxY - top))
                    container.lineFragmentPadding = 0
                    layout.addTextContainer(container)
                    let range = layout.glyphRange(for: container)
                    guard range.length > 0 else { return }
                    layout.drawGlyphs(forGlyphRange: range, at: CGPoint(x: area.minX, y: top))
                    drawn = NSMaxRange(range)
                } while drawn < layout.numberOfGlyphs
            }
        }
    }
}

struct HomePaperView: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    @State private var selection: HomePaper.Selection
    @State private var preview = false

    init(plan: Household, app: AppLocale) {
        self.plan = plan
        _selection = State(initialValue: HomePaper.Selection(language: app.language))
    }

    var body: some View {
        Form {
            Section {
                Picker(app.text("Language"), selection: $selection.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { Text($0.nativeName).tag($0) }
                }
                Toggle(app.text("Ways out", table: "Home"), isOn: $selection.ways)
                Toggle(app.text("Gas, water and electricity shutoffs", table: "Home"), isOn: $selection.shutoffs).accessibilityIdentifier("paper.shutoffs")
                Toggle(app.text("Notes", table: "Home"), isOn: $selection.notes)
                Toggle(app.text("Meeting point"), isOn: $selection.meeting)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.text("The plan shows how to get into your home and where the shutoffs are. Give it only to people you trust.", table: "Home"))
                    Text(app.text("The PDF is not encrypted. Anyone who gets the file or the paper can read it.", table: "Family"))
                }
            }
            Section {
                Button(app.text("Preview", table: "Family"), systemImage: "doc.text.magnifyingglass") { preview = true }.accessibilityIdentifier("paper.preview")
            }
        }
        .navigationTitle(app.text("Print or share PDF", table: "Family"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $preview) {
            PaperPreview(data: HomePaper(plan: plan, selection: selection, app: app).pdf(), title: app.text("Home plan", table: "Home"))
        }
    }
}
