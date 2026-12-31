import ImageIO
import SwiftUI

/// Only selected values reach the document.
struct ReportSelection: Equatable {
    var rooms: Set<UUID>
    var things: Set<UUID>
    var photos = true
    var plans = true
    var serials = true
    var purchases = true
    var prices = true
    /// A receipt can show a card number or an address.
    var receipts = false
    var notes = false
    var comparison: Bool
    var language: AppLanguage

    init(_ record: BelongingsRecord, app: AppLocale) {
        rooms = Set(record.rooms.map(\.id))
        things = Set(record.things.map(\.id))
        comparison = record.event != nil
        language = app.language
    }
}

/// The PDF of the record. It opens one photo at a time.
@MainActor
struct BelongingsReport {
    static let page = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    static let area = page.insetBy(dx: 48, dy: 54)

    struct Picture: Equatable {
        let photo: BelongingPhoto
        let caption: String
    }

    /// A room, a thing or the summary.
    struct Block: Equatable {
        let title: String
        var isRoom = false
        var lines: [String] = []
        /// At most two in one row.
        var rows: [[Picture?]] = []
        var plan: ScannedRoom?
    }

    let record: BelongingsRecord
    let selection: ReportSelection
    let app: AppLocale
    let date: Date
    let plans: [ScannedRoom]

    init(record: BelongingsRecord, plans: [ScannedRoom] = [], selection: ReportSelection, app: AppLocale, date: Date = .now) {
        self.plans = plans
        self.record = record
        self.selection = selection
        var localized = app
        localized.language = selection.language
        self.app = localized
        self.date = date
    }

    private var event: RecordedEvent? { selection.comparison ? record.event : nil }

    var title: String { app.text("Record of belongings", table: "Belongings") }

    var introduction: [String] {
        var lines = [app.text("Created \(app.timestamp(date))", table: "Belongings")]
        if let event {
            lines.append([app.text("Event", table: "Belongings") + ":", event.name.trimmed, app.day(event.day) ?? ""].filter { !$0.isEmpty }.joined(separator: " "))
        }
        lines.append(app.text("The user of the app wrote this record and selected the conditions. The app did not check the data, the dates of the photos or the damage.", table: "Belongings"))
        return lines
    }

    var things: [Belonging] { record.things.filter { selection.things.contains($0.id) } }

    var blocks: [Block] {
        var blocks: [Block] = []
        for room in record.rooms {
            let own = things.filter { $0.room == room.id }
            guard selection.rooms.contains(room.id) || !own.isEmpty else { continue }
            let included = selection.rooms.contains(room.id)
            let plan = included && selection.plans ? plans.first { $0.id == room.plan } : nil
            blocks.append(Block(title: room.name, isRoom: true, lines: plan.map { [$0.summary(app), $0.origin(app)] } ?? [], rows: included ? rows(room.photos) : [], plan: plan))
            blocks += own.map(block)
        }
        let loose = things.filter { $0.room == nil }
        if !loose.isEmpty {
            blocks.append(Block(title: app.text("Things without a room", table: "Belongings"), isRoom: true))
            blocks += loose.map(block)
        }
        if selection.prices, !things.isEmpty {
            let totals = BelongingTotals(things)
            var lines = totals.sums.map { app.price($0) }
            if totals.unpriced > 0 { lines.append(app.text("Things without a price", table: "Belongings") + ": " + String(totals.unpriced)) }
            blocks.append(Block(title: app.text("Sum of the entered prices", table: "Belongings"), isRoom: true, lines: lines))
        }
        return blocks
    }

    private func block(_ thing: Belonging) -> Block {
        var lines: [String] = []
        func add(_ title: String, _ value: String?) {
            if let value, !value.trimmed.isEmpty { lines.append(title + ": " + value) }
        }
        if event != nil {
            add(app.text("Condition", table: "Belongings"), thing.condition.title(app))
            add(app.text("What you see", table: "Belongings"), thing.damage)
        }
        if selection.serials { add(app.text("Serial number", table: "Belongings"), thing.serial) }
        if selection.purchases { add(app.text("Purchase date", table: "Belongings"), thing.purchased.flatMap(app.day)) }
        if selection.prices { add(app.text("Price", table: "Belongings"), thing.price.map(app.price) ?? app.text("No price", table: "Belongings")) }
        if selection.notes { add(app.text("Note", table: "Belongings"), thing.note) }
        return Block(title: thing.name, lines: lines, rows: rows(thing.photos))
    }

    /// With a comparison, the left side is before the event and the right side is after it.
    private func rows(_ photos: [BelongingPhoto]) -> [[Picture?]] {
        func pictures(_ role: BelongingPhoto.Role, _ title: String?) -> [Picture] {
            photos.filter { $0.role == role }.map { Picture(photo: $0, caption: [title, $0.dateText(app)].compactMap(\.self).joined(separator: " · ")) }
        }
        var rows: [[Picture?]] = []
        func grid(_ items: [Picture]) { rows += stride(from: 0, to: items.count, by: 2).map { Array(items[$0 ..< min($0 + 2, items.count)]) } }
        if selection.photos {
            if event == nil { grid(pictures(.before, nil)) } else {
                let (before, after) = (pictures(.before, app.text("Before", table: "Belongings")), pictures(.after, app.text("After", table: "Belongings")))
                if after.isEmpty { grid(before) } else {
                    for index in 0 ..< max(before.count, after.count) {
                        rows.append([index < before.count ? before[index] : nil, index < after.count ? after[index] : nil])
                    }
                }
            }
        }
        if selection.receipts { grid(pictures(.receipt, app.text("Receipt", table: "Belongings"))) }
        return rows
    }

    var photoCount: Int { blocks.flatMap(\.rows).joined().compactMap(\.self).count }

    /// `read` gives the open JPEG. An unreadable photo stops the export, because a record without it would be wrong.
    func pdf(read: (BelongingPhoto) throws -> Data) async throws -> Data {
        let output = NSMutableData()
        var box = Self.page
        guard let consumer = CGDataConsumer(data: output),
              let context = CGContext(consumer: consumer, mediaBox: &box, [kCGPDFContextTitle: title] as CFDictionary) else { throw VaultError.corrupted }
        let writer = ReportWriter(context: context) { app.text("Page \($0)", table: "Belongings") }
        writer.text(title, size: 20, bold: true)
        for line in introduction { writer.text(line, size: 10) }
        for block in blocks {
            // A title must not stay alone at the end of a page.
            writer.reserve(block.rows.isEmpty && block.plan == nil ? 60 : 60 + ReportWriter.rowHeight)
            writer.space(block.isRoom ? 14 : 8)
            writer.text(block.title, size: block.isRoom ? 15 : 12, bold: true)
            for line in block.lines { writer.text(line, size: 10) }
            if let plan = block.plan {
                writer.row([(RoomSketch(room: plan).image(width: 900), app.text("Plan of the room from above", table: "Belongings"))])
            }
            for row in block.rows {
                var images: [(image: UIImage, caption: String)?] = []
                for picture in row {
                    try Task.checkCancellation()
                    guard let picture else { images.append(nil); continue }
                    guard let image = try await Self.smaller(read(picture.photo)) else { throw VaultError.corrupted }
                    images.append((image, picture.caption))
                }
                writer.row(images)
            }
        }
        writer.finish()
        return output as Data
    }

    /// The PDF keeps the compressed JPEG data. Without this step it would store all pixels.
    @concurrent private static func smaller(_ data: Data) async throws -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let jpeg = try LabelRecognition.jpeg(source, pixels: 1100, limit: BelongingPhoto.sizeLimit, qualities: [0.6, 0.4]),
              let provider = CGDataProvider(data: jpeg as CFData),
              let image = CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        return UIImage(cgImage: image)
    }
}

/// Writes from the top to the bottom and starts a new page if there is no space.
@MainActor private final class ReportWriter {
    static let rowHeight: CGFloat = 210
    private let context: CGContext
    private let footer: (Int) -> String
    private var y: CGFloat = 0
    private var number = 0

    init(context: CGContext, footer: @escaping (Int) -> String) {
        self.context = context
        self.footer = footer
        beginPage()
    }

    private func beginPage() {
        if number > 0 { context.endPDFPage() }
        number += 1
        y = BelongingsReport.area.minY
        context.beginPDFPage(nil)
        // UIKit draws from the top.
        context.translateBy(x: 0, y: BelongingsReport.page.height)
        context.scaleBy(x: 1, y: -1)
        draw(footer(number), size: 9, bold: false, in: CGRect(x: BelongingsReport.area.minX, y: BelongingsReport.area.maxY + 12, width: BelongingsReport.area.width, height: 16))
    }

    func finish() {
        context.endPDFPage()
        context.closePDF()
    }

    func space(_ height: CGFloat) { y += height }

    func reserve(_ height: CGFloat) { if y + height > BelongingsReport.area.maxY { beginPage() } }

    /// Each line of the user is a separate part, so a long note continues on the next page.
    func text(_ value: String, size: CGFloat, bold: Bool = false) {
        for line in value.split(whereSeparator: \.isNewline) {
            let height = measure(String(line), size, bold, BelongingsReport.area.width)
            reserve(height)
            draw(String(line), size: size, bold: bold, in: CGRect(x: BelongingsReport.area.minX, y: y, width: BelongingsReport.area.width, height: height))
            y += height + size * 0.3
        }
    }

    func row(_ images: [(image: UIImage, caption: String)?]) {
        reserve(Self.rowHeight)
        let width = (BelongingsReport.area.width - 16) / 2
        for (index, item) in images.enumerated() {
            guard let item else { continue }
            let x = BelongingsReport.area.minX + CGFloat(index) * (width + 16)
            let space = CGRect(x: x, y: y + 4, width: width, height: Self.rowHeight - 40)
            let scale = min(space.width / item.image.size.width, space.height / item.image.size.height)
            let size = CGSize(width: item.image.size.width * scale, height: item.image.size.height * scale)
            UIGraphicsPushContext(context)
            item.image.draw(in: CGRect(origin: space.origin, size: size))
            UIGraphicsPopContext()
            draw(item.caption, size: 9, bold: false, in: CGRect(x: x, y: space.maxY + 4, width: width, height: 28))
        }
        y += Self.rowHeight
    }

    private func attributes(_ size: CGFloat, _ bold: Bool) -> [NSAttributedString.Key: Any] {
        [.font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular), .foregroundColor: UIColor.black]
    }

    private func measure(_ text: String, _ size: CGFloat, _ bold: Bool, _ width: CGFloat) -> CGFloat {
        (text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin,
                                        attributes: attributes(size, bold), context: nil).height.rounded(.up)
    }

    private func draw(_ text: String, size: CGFloat, bold: Bool, in area: CGRect) {
        UIGraphicsPushContext(context)
        (text as NSString).draw(with: area, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attributes(size, bold), context: nil)
        UIGraphicsPopContext()
    }
}

/// The user selects the content, sees the PDF and only then can share it.
struct BelongingsReportView: View {
    private struct Preview: Hashable { let data: Data }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let plan: Household
    let record: BelongingsRecord
    @State private var selection: ReportSelection
    @State private var preview: Preview?
    @State private var work: Task<Void, Never>?
    @State private var failed = false

    init(plan: Household, record: BelongingsRecord, app: AppLocale) {
        self.plan = plan
        self.record = record
        _selection = State(initialValue: ReportSelection(record, app: app))
    }

    var body: some View {
        let report = BelongingsReport(record: record, plans: plan.rooms ?? [], selection: selection, app: app)
        Form {
            Section {
                Picker(app.text("Language"), selection: $selection.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { Text($0.nativeName).tag($0) }
                }
                Toggle(app.text("Photos", table: "Belongings"), isOn: $selection.photos).accessibilityIdentifier("report.photos")
                if record.rooms.contains(where: { $0.plan != nil }) {
                    Toggle(app.text("Room plans", table: "Belongings"), isOn: $selection.plans).accessibilityIdentifier("report.plans")
                }
                Toggle(app.text("Serial numbers", table: "Belongings"), isOn: $selection.serials)
                Toggle(app.text("Purchase dates", table: "Belongings"), isOn: $selection.purchases)
                Toggle(app.text("Prices", table: "Belongings"), isOn: $selection.prices).accessibilityIdentifier("report.prices")
                Toggle(app.text("Receipts", table: "Belongings"), isOn: $selection.receipts).accessibilityIdentifier("report.receipts")
                Toggle(app.text("Notes", table: "Belongings"), isOn: $selection.notes)
                if record.event != nil {
                    Toggle(app.text("Comparison after the event", table: "Belongings"), isOn: $selection.comparison).accessibilityIdentifier("report.comparison")
                }
            } header: {
                Text(app.text("Content of the PDF", table: "Belongings"))
            } footer: {
                Text(app.text("A receipt can show a card number or an address. Check it before you include it.", table: "Belongings"))
            }
            if !record.rooms.isEmpty {
                Section(app.text("General photos of rooms", table: "Belongings")) { ForEach(record.rooms) { toggle($0.name, $0.id, \.rooms) } }
            }
            if !record.things.isEmpty {
                Section(app.text("Things", table: "Belongings")) { ForEach(record.things) { toggle($0.name, $0.id, \.things) } }
            }
            Section {
                LabeledContent(app.text("Photos in the PDF", table: "Belongings"), value: String(report.photoCount))
                Button(app.text("Preview", table: "Family"), systemImage: "doc.text.magnifyingglass") { create(report) }
                    .disabled(work != nil || (selection.rooms.isEmpty && selection.things.isEmpty)).accessibilityIdentifier("report.preview")
                if work != nil { ProgressView() }
            } footer: {
                Text(warning + " " + app.text("An insurer can ask for other documents. The app cannot promise that an insurer accepts this record.", table: "Belongings"))
            }
        }
        .navigationTitle(app.text("Create a PDF", table: "Belongings"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .navigationDestination(item: $preview) { PaperPreview(data: $0.data, title: app.text("Record of belongings", table: "Belongings"), warning: warning) }
        .alert(app.text("The PDF was not created. A photo is not readable or there is not enough memory.", table: "Belongings"), isPresented: $failed) { Button(app.text("OK")) {} }
        .onDisappear { work?.cancel() }
    }

    private var warning: String {
        app.text("The PDF is not encrypted and leaves the protection of the app. Anyone who gets the file can read it.", table: "Belongings")
    }

    private func create(_ report: BelongingsReport) {
        work = Task {
            defer { work = nil }
            do {
                let data = try await report.pdf { try $0.open(session.file($0.id)) }
                guard !Task.isCancelled, session.household != nil else { return }
                preview = Preview(data: data)
            } catch is CancellationError {} catch { failed = session.household != nil }
        }
    }

    private func toggle(_ title: String, _ id: UUID, _ path: WritableKeyPath<ReportSelection, Set<UUID>>) -> some View {
        Toggle(title, isOn: Binding(
            get: { selection[keyPath: path].contains(id) },
            set: { if $0 { selection[keyPath: path].insert(id) } else { selection[keyPath: path].remove(id) } }
        ))
    }
}
