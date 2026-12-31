import SwiftUI

/// Reads package photos for one form. It keeps the text and the codes until the form closes. It does not keep a photo.
@Observable @MainActor
final class SupplyScanner {
    enum State { case idle, reading, found, codeOnly, empty, failed }

    private(set) var state = State.idle
    private(set) var label = SupplyLabel([])
    private(set) var texts: [String] = []
    private(set) var codes: [String] = []
    /// The names of languages that this iPhone cannot read.
    private(set) var unreadable: [String] = []
    @ObservationIgnored private var reading = LabelReading()
    @ObservationIgnored private var work: Task<Void, Never>?

    /// Several codes can belong to several packages.
    var code: String? { codes.count == 1 ? codes[0] : nil }

    func load(_ source: PhotoInput.Source, app: AppLocale) {
        work?.cancel()
        state = .reading
        work = Task {
            let result: LabelReading?
            do {
                result = try await LabelRecognition.read(PhotoInput(source: source).load())
            } catch {
                result = nil
            }
            guard !Task.isCancelled else { return }
            finish(result)
            AccessibilityNotification.Announcement(status(app)).post()
        }
    }

    func finish(_ result: LabelReading?) {
        guard let result else { state = .failed; return }
        reading.add(result)
        label = SupplyLabel(reading.lines)
        texts = reading.lines.map(\.text)
        codes = reading.codes.compactMap(ProductCode.normalized).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
        state = result.isEmpty ? .empty : texts.isEmpty ? .codeOnly : .found
    }

    func reset() {
        work?.cancel()
        (state, label, texts, codes, reading) = (.idle, SupplyLabel([]), [], [], LabelReading())
    }

    func checkLanguages(_ app: AppLocale) async {
        var languages: Set<String> = [app.language.rawValue]
        if app.region != AppLocale.worldwide {
            let local = Locale.Language(identifier: Locale.Language(identifier: "und-\(app.region)").maximalIdentifier)
            if let code = local.languageCode?.identifier { languages.insert(code) }
        }
        let codes = await LabelRecognition.unreadable(languages)
        unreadable = codes.map { app.currentLocale.localizedString(forLanguageCode: $0) ?? $0 }
    }

    func status(_ app: AppLocale) -> String {
        switch state {
        case .idle: ""
        case .reading: app.text("Checking…")
        case .found: app.text("Check the suggestions next to each field. Compare them with the package.", table: "SupplyScan")
        case .codeOnly: app.text("The photo has a code but no readable text. Add another photo or enter the details manually.", table: "SupplyScan")
        case .empty: app.text("No text or codes found. Enter the details manually.")
        case .failed: app.text("Cannot read this photo. Try another or enter the details manually.")
        }
    }
}

struct SupplyScanSection: View {
    @Environment(\.appLocale) private var app
    let scanner: SupplyScanner
    let starts: Bool

    var body: some View {
        Section {
            PackagePhotoButtons(photoID: "supply.photo", showsAccess: true, startsCamera: starts) { scanner.load($0, app: app) }
                // A new photo would stop the reading of the last one.
                .disabled(scanner.state == .reading)
            if scanner.state == .reading {
                ProgressView(scanner.status(app))
            } else if scanner.state != .idle {
                Label(scanner.status(app), systemImage: scanner.state == .found ? "checklist" : "exclamationmark.triangle")
                    .accessibilityIdentifier("supply.status")
                Button(app.text("Clear the scan", table: "SupplyScan"), systemImage: "arrow.counterclockwise") { scanner.reset() }
                    .accessibilityIdentifier("supply.clear")
            }
            if scanner.codes.count > 1 {
                Label(app.text("The scan has several barcodes. To use one, clear the scan and photograph one package.", table: "SupplyScan"), systemImage: "barcode")
                    .accessibilityIdentifier("supply.codes")
            }
            if !scanner.unreadable.isEmpty {
                Label(app.text("Text recognition does not support: \(scanner.unreadable.formatted(.list(type: .and).locale(app.currentLocale))). Barcodes, digits and Latin letters can still work. Enter the other details manually.", table: "SupplyScan"),
                      systemImage: "character.bubble").font(.subheadline)
                    .accessibilityIdentifier("supply.language")
            }
        } footer: {
            Text(app.text("The iPhone reads the photo without internet and does not save it. A value changes only after you select it.", table: "SupplyScan"))
        }
        .task(id: app) { await scanner.checkLanguages(app) }
    }
}

/// A value from the label with its source. It does nothing until the user selects it.
struct Suggestion: View {
    let value: String
    let detail: String
    var symbol = "text.viewfinder"
    let id: String
    let select: () -> Void

    var body: some View {
        Button(action: select) { DetailLabel(title: value, detail: detail, symbol: symbol) }
            .accessibilityIdentifier(id)
    }
}

extension ExpirationDay {
    func text(_ app: AppLocale) -> String {
        date()?.formatted(.dateTime.day().month(.wide).year().locale(app.locale)) ?? ""
    }
}

extension LabelDate {
    func title(_ app: AppLocale) -> String {
        clear ? readings[0].text(app) : "“\(text)”"
    }

    func detail(_ app: AppLocale) -> String {
        if meaning == .production { return app.text("Production date. It does not show the expiration date.", table: "SupplyScan") }
        var parts: [String] = []
        if clear { parts.append(app.text("Expiration date on the label: \(text)", table: "SupplyScan")) }
        if readings.count > 1 || unsure { parts.append(app.text("This date has more than one meaning. Select the correct one.", table: "SupplyScan")) }
        else if meaning == .unknown { parts.append(app.text("The label text does not say if this is the expiration date.", table: "SupplyScan")) }
        if wholeMonth { parts.append(app.text("No day is printed. The last day of the month is suggested.", table: "SupplyScan")) }
        return parts.joined(separator: " ")
    }
}

/// The products that the user saved for barcodes.
struct SavedBarcodes: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var failed = false

    var body: some View {
        List {
            Section {
                Text(app.text("A scan of a saved barcode suggests this name and quantity. The expiration date is never saved with a barcode.", table: "SupplyScan"))
            }
            ForEach(session.household?.inventory.products ?? []) { product in
                Section {
                    DetailLabel(title: product.item.title(app), detail: product.detail(app), symbol: "barcode")
                    RemoveButton { failed = !session.update { $0.inventory.forget(product.code) } }
                }
            }
        }
        .saveFailureAlert($failed)
        .navigationTitle(app.text("Saved barcodes", table: "SupplyScan"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

extension KnownProduct {
    /// The category, the name and the quantity.
    func summary(_ app: AppLocale) -> String { item.group.title(app) + " · " + item.title(app) + " · " + app.quantity(amount) + " " + item.unit.title(app) }

    func detail(_ app: AppLocale) -> String { item.group.title(app) + " · " + app.quantity(amount) + " " + item.unit.title(app) + " · " + code }
}
