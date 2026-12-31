import CoreImage.CIFilterBuiltins
import UIKit

enum PaperFormat: CaseIterable {
    case a4, wallet

    func title(_ app: AppLocale) -> String {
        switch self {
        case .a4: app.text("A4 plan", table: "Family")
        case .wallet: app.text("Wallet card", table: "Family")
        }
    }
}

/// Only selected values reach the document.
struct PaperSelection: Equatable {
    var regions: Set<String>
    var members: Set<UUID>
    var contacts: Set<UUID>
    var points: Set<UUID>
    /// The exact position is sensitive on paper.
    var coordinates = false
    var code = false
    var windows: Set<UUID>
    var rules = true
    var duties = false
    var radioSlots = Set<UUID>()
    var messageRules: String?
    var language: AppLanguage

    init(_ plan: Household, app: AppLocale, communication: Bool = false) {
        regions = [app.region]
        members = Set(plan.members.map(\.id))
        contacts = Set(plan.contacts.map(\.id))
        points = Set(plan.points.map(\.id))
        windows = Set(plan.windows.map(\.id))
        language = app.language
        if communication {
            members.removeAll()
            contacts.removeAll()
            points.removeAll()
            windows.removeAll()
            rules = false
            messageRules = ""
        }
    }
}

@MainActor
struct PaperPlan {
    static let page = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    /// 85.6 × 54 mm, the size of a bank card.
    static let card = CGSize(width: 242.6, height: 153.1)

    let plan: Household
    let selection: PaperSelection
    let format: PaperFormat
    let app: AppLocale
    let date: Date

    init(plan: Household, selection: PaperSelection, format: PaperFormat, app: AppLocale, date: Date = .now) {
        self.plan = plan
        self.selection = selection
        self.format = format
        var localized = app
        localized.language = selection.language
        self.app = localized
        self.date = date
    }

    struct Block: Equatable {
        let title: String
        let lines: [String]
    }

    var documentTitle: String {
        selection.messageRules == nil ? app.text("Family plan") : app.text("Contact card", table: "Communication")
    }

    var heading: String {
        let day = date.formatted(.dateTime.day().month().year().locale(app.locale))
        if selection.messageRules != nil { return documentTitle + " · " + day }
        return documentTitle + " · " + day + " · " + app.text("Plan version \(plan.revision.number)", table: "Family")
    }

    var blocks: [Block] {
        var blocks: [Block] = []
        func add(_ title: String, _ lines: [String]) {
            if !lines.isEmpty { blocks.append(Block(title: title, lines: lines)) }
        }
        for code in selection.regions.sorted() {
            var region = app
            region.region = code
            let contacts = region.resources.contacts
            add(app.text("Local numbers", table: "Family") + " · " + app.regionName(code),
                contacts.isEmpty ? [app.text("No verified emergency number for this region. Only general guides are available.")]
                    : contacts.map { $0.service.title(app) + ": " + $0.number })
        }
        add(app.text("Contacts", table: "Family"), plan.members.filter { selection.members.contains($0.id) && !$0.phone.isEmpty }.map { member in
            plan.name(of: member.id, app) + ": " + member.phone
        } + plan.contacts.filter { selection.contacts.contains($0.id) }.map { contact in
            [contact.name, contact.phone].filter { !$0.trimmed.isEmpty }.joined(separator: ": ") +
                (contact.anotherRegion ? " · " + app.text("Contact in another region") : "")
        })
        add(app.text("Meeting points"), plan.points.filter { selection.points.contains($0.id) }
            .sorted { order($0) < order($1) }.map { point in
                var line = [point.kind?.title(app), point.name].compactMap(\.self).joined(separator: ": ")
                if selection.coordinates, let latitude = point.latitude, let longitude = point.longitude {
                    line += " (" + degrees(latitude) + " / " + degrees(longitude) + ")"
                }
                return line
            })
        add(app.text("Contact times", table: "Family"), plan.windows.filter { selection.windows.contains($0.id) }.flatMap(lines))
        if let rules = selection.messageRules {
            add(app.text("Radio schedule", table: "Communication"), plan.communication.sessions
                .filter { selection.radioSlots.contains($0.id) }.map { $0.details(app) })
            let instructions = [app.text("Repeat the message back. Record the time and any reply.", table: "Communication"), rules.trimmed]
            add(app.text("Message rules", table: "Communication"), instructions.filter { !$0.isEmpty })
        }
        if selection.rules {
            add(app.text("If there is no news"), plan.rules.sorted { $0.hours < $1.hours }.map {
                app.text("Wait \($0.hours) h after the contact time.", table: "Family") + " " + $0.action
            })
        }
        if selection.duties {
            add(app.text("Responsibilities", table: "Family"), plan.members.filter { selection.members.contains($0.id) && !$0.duties.trimmed.isEmpty }.map {
                plan.name(of: $0.id, app) + ": " + $0.duties
            })
        }
        return blocks
    }

    /// The text of the QR code: the selected contacts and meeting points, also readable without the app.
    /// A longer text makes a code that a camera cannot read on a wallet card, so the last lines stay out.
    var codeText: String? { codeLines.text }
    var codeIsComplete: Bool { codeLines.complete }
    static let codeLimit = 600

    private var codeLines: (text: String?, complete: Bool) {
        guard selection.code else { return (nil, true) }
        let titles = [app.text("Contacts", table: "Family"), app.text("Meeting points")]
        var result = ""
        for line in blocks.filter({ titles.contains($0.title) }).flatMap(\.lines) {
            guard (result + line).utf8.count < Self.codeLimit else { return (result.isEmpty ? nil : result, false) }
            result += (result.isEmpty ? "" : "\n") + line
        }
        return (result.isEmpty ? nil : result, true)
    }

    private var codeImage: UIImage? {
        guard let codeText else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(codeText.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage, let image = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: image)
    }

    private func order(_ point: MeetingPoint) -> Int {
        point.kind.flatMap { MeetingPoint.Kind.allCases.firstIndex(of: $0) } ?? MeetingPoint.Kind.allCases.count
    }

    private func degrees(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1 ... 6)).locale(app.locale)) + "°"
    }

    private func lines(_ window: ContactWindow) -> [String] {
        let end = (window.hour * 60 + window.minute + window.minutes) % 1440
        let group = window.group.flatMap { id in plan.groups.first { $0.id == id }?.name }
        let main = [app.clock(window) + "–" + app.clock(hour: end / 60, minute: end % 60) + " " + window.zone,
                    app.weekdays(window), window.name, group, window.method]
            .compactMap(\.self).filter { !$0.trimmed.isEmpty }.joined(separator: " · ")
        return [main] + plan.otherZones(for: window, selected: selection.members).compactMap { zone in
            let times = app.localTimes(window, in: zone, from: date)
            return times.isEmpty ? nil : "= " + zone.identifier + ": " + times.joined(separator: "; ")
        }
    }

    private var text: NSAttributedString {
        let size: CGFloat = format == .a4 ? 12 : 7.5
        let style = NSMutableParagraphStyle()
        style.paragraphSpacing = size * 0.3
        style.lineBreakMode = .byWordWrapping
        let header = style.mutableCopy() as? NSMutableParagraphStyle ?? style
        header.paragraphSpacingBefore = size * 0.7
        func part(_ value: String, bold: Bool, scale: CGFloat = 1, _ style: NSParagraphStyle) -> NSAttributedString {
            NSAttributedString(string: value + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: size * scale, weight: bold ? .bold : .regular),
                .foregroundColor: UIColor.black, .paragraphStyle: style,
            ])
        }
        let result = NSMutableAttributedString()
        result.append(part(heading, bold: true, scale: format == .a4 ? 1.5 : 1, style))
        for block in blocks {
            result.append(part(block.title, bold: true, scale: format == .a4 ? 1.15 : 1, header))
            for line in block.lines { result.append(part(line, bold: false, style)) }
        }
        return result
    }

    /// The text boxes of one sheet of A4 paper.
    private var boxes: [CGRect] {
        if format == .a4 { return [Self.page.insetBy(dx: 48, dy: 48)] }
        let left = (Self.page.width - Self.card.width * 2) / 2
        return (0 ..< 8).map { index in
            CGRect(x: left + CGFloat(index % 2) * Self.card.width, y: 100 + CGFloat(index / 2) * Self.card.height,
                   width: Self.card.width, height: Self.card.height)
        }
    }

    func pdf() -> Data {
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        storage.addLayoutManager(layout)
        let inset: CGFloat = format == .a4 ? 0 : 10
        let settings = UIGraphicsPDFRendererFormat()
        settings.documentInfo = [kCGPDFContextTitle as String: documentTitle]
        // The layout manager does not keep its text storage.
        return withExtendedLifetime(storage) { UIGraphicsPDFRenderer(bounds: Self.page, format: settings).pdfData { context in
            var drawn = 0
            repeat {
                context.beginPage()
                UIColor.white.setFill()
                context.fill(Self.page)
                if format == .wallet { drawCardNote() }
                for box in boxes {
                    let area = box.insetBy(dx: inset, dy: inset)
                    let container = NSTextContainer(size: area.size)
                    container.lineFragmentPadding = 0
                    layout.addTextContainer(container)
                    let range = layout.glyphRange(for: container)
                    guard range.length > 0 else { return }
                    if format == .wallet {
                        UIColor.gray.setStroke()
                        UIBezierPath(rect: box).stroke()
                    }
                    layout.drawGlyphs(forGlyphRange: range, at: area.origin)
                    drawn = NSMaxRange(range)
                    guard drawn >= layout.numberOfGlyphs else { continue }
                    if let codeImage { draw(codeImage, after: layout.usedRect(for: container).height, in: box, context) }
                    return
                }
            } while drawn < layout.numberOfGlyphs
        } }
    }

    /// The next empty place: below the text on A4, and the next card in the wallet format.
    private func draw(_ code: UIImage, after height: CGFloat, in box: CGRect, _ context: UIGraphicsPDFRendererContext) {
        let side: CGFloat = 130
        var place = CGRect(x: box.minX, y: box.minY + height + 16, width: side, height: side)
        if format == .wallet {
            let index = (boxes.firstIndex(of: box) ?? 0) + 1
            if index == boxes.count { context.beginPage() }
            let next = boxes[index % boxes.count]
            UIColor.gray.setStroke()
            UIBezierPath(rect: next).stroke()
            place = CGRect(x: next.midX - side / 2, y: next.midY - side / 2, width: side, height: side)
        } else if place.maxY > box.maxY {
            context.beginPage()
            place.origin.y = box.minY
        }
        context.cgContext.interpolationQuality = .none
        code.draw(in: place)
    }

    private func drawCardNote() {
        let note = app.text("Print at actual size. Cut along the lines.", table: "Family")
        (note as NSString).draw(in: CGRect(x: 48, y: 56, width: Self.page.width - 96, height: 40),
                                withAttributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.black])
    }
}
