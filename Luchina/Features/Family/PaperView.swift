import CoreTransferable
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

/// Holds the PDF in memory. The share sheet writes its own copy, see `removeSharedFiles`.
private struct PaperFile: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { $0.data }.suggestedFileName("Luchina.pdf")
    }
}

struct PaperView: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    @State private var format = PaperFormat.a4
    @State private var selection: PaperSelection
    @State private var preview = false

    init(plan: Household, app: AppLocale) {
        self.plan = plan
        _selection = State(initialValue: PaperSelection(plan, app: app))
    }

    /// Without a selected contact or meeting point, the paper has no code.
    private var canPrintCode: Bool {
        var selection = selection
        selection.code = true
        return PaperPlan(plan: plan, selection: selection, format: format, app: app).codeText != nil
    }

    var body: some View {
        Form {
            Section {
                Picker(app.text("Format", table: "Family"), selection: $format) {
                    ForEach(PaperFormat.allCases, id: \.self) { Text($0.title(app)).tag($0) }
                }.accessibilityIdentifier("paper.format")
                Picker(app.text("Language"), selection: $selection.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { Text($0.nativeName).tag($0) }
                }
            }
            Section(app.text("Local numbers", table: "Family")) {
                ForEach(Array(Set([app.region, app.homeRegion])).sorted(), id: \.self) { code in
                    toggle(app.regionName(code), code, \.regions)
                }
            }
            Section(app.text("Household members")) {
                ForEach(plan.members) { toggle(plan.name(of: $0.id, app), $0.id, \.members) }
            }
            if !plan.contacts.isEmpty {
                Section(app.text("Trusted contacts", table: "Family")) {
                    ForEach(plan.contacts) { toggle($0.name.isEmpty ? $0.phone : $0.name, $0.id, \.contacts) }
                }
            }
            if !plan.points.isEmpty {
                Section(app.text("Meeting points")) {
                    ForEach(plan.points) { toggle($0.name, $0.id, \.points) }
                    Toggle(app.text("Coordinates in degrees"), isOn: $selection.coordinates)
                }
            }
            if !plan.windowNote.trimmed.isEmpty {
                Section {
                    DetailLabel(title: app.text("Contact time from an earlier version", table: "Family"),
                                detail: plan.windowNote, symbol: "clock.badge.exclamationmark", color: .orange)
                } footer: {
                    Text(app.text("The PDF does not contain this text. Add a contact time first.", table: "Family"))
                }
            }
            if !plan.windows.isEmpty {
                Section(app.text("Contact times", table: "Family")) {
                    ForEach(plan.windows) { window in
                        toggle([app.clock(window), window.name].filter { !$0.isEmpty }.joined(separator: " · "), window.id, \.windows)
                    }
                }
            }
            Section {
                Toggle(app.text("If there is no news"), isOn: $selection.rules)
                Toggle(app.text("Responsibilities", table: "Family"), isOn: $selection.duties)
                if canPrintCode {
                    Toggle(app.text("QR code with contacts and meeting points", table: "Documents"), isOn: $selection.code)
                        .accessibilityIdentifier("paper.code")
                }
                let paper = PaperPlan(plan: plan, selection: selection, format: format, app: app)
                if !paper.codeIsComplete {
                    Label(app.text("The code has no space for all selected lines. Select fewer contacts or meeting points.", table: "Documents"), systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("paper.code.cut")
                }
                if let text = paper.codeText {
                    DetailLabel(title: app.text("Any phone reads this text from the code", table: "Documents"), detail: text, symbol: "qrcode")
                        .accessibilityIdentifier("paper.code.text")
                }
            } footer: {
                Text(app.text("The PDF is not encrypted. Anyone who gets the file or the paper can read it.", table: "Family"))
            }
            Section {
                Button(app.text("Preview", table: "Family"), systemImage: "doc.text.magnifyingglass") { preview = true }
                    .accessibilityIdentifier("paper.preview")
            }
        }
        .navigationTitle(app.text("Print or share PDF", table: "Family"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $preview) {
            PaperPreview(data: PaperPlan(plan: plan, selection: selection, format: format, app: app).pdf(), title: app.text("Family plan"))
        }
    }

    private func toggle<ID: Hashable>(_ title: String, _ id: ID, _ path: WritableKeyPath<PaperSelection, Set<ID>>) -> some View {
        Toggle(title, isOn: Binding(
            get: { selection[keyPath: path].contains(id) },
            set: { on in
                if on { selection[keyPath: path].insert(id) } else { selection[keyPath: path].remove(id) }
            }
        ))
    }
}

/// The print and share controls for one open PDF.
struct PaperPreview: View {
    @Environment(\.appLocale) private var app
    @State var data: Data
    /// The name in the share sheet.
    let title: String
    var warning: String?
    @State private var failed = false

    var body: some View {
        PDFPage(data: data)
            .safeAreaInset(edge: .top) {
                if let warning {
                    Label(warning, systemImage: "lock.open").font(.footnote).padding(10).frame(maxWidth: .infinity, alignment: .leading).background(.bar)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle(app.text("Preview", table: "Family"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button(app.text("Print", table: "Family"), systemImage: "printer") { printPaper() }
                        .accessibilityIdentifier("paper.print")
                    Spacer()
                    ShareLink(item: PaperFile(data: data), preview: SharePreview(title)) {
                        Label(app.text("Share", table: "Family"), systemImage: "square.and.arrow.up")
                    }.accessibilityIdentifier("paper.share")
                }
            }
            // The tab bar covers the bottom toolbar.
            .toolbarVisibility(.hidden, for: .tabBar)
            .alert(app.text("Printing is not available.", table: "Family"), isPresented: $failed) { Button(app.text("OK")) {} }
            .onDisappear { removeSharedFiles() }
    }

    private func printPaper() {
        guard UIPrintInteractionController.isPrintingAvailable, UIPrintInteractionController.canPrint(data) else {
            failed = true
            return
        }
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo.printInfo()
        // The job name can appear on a shared printer.
        info.jobName = "Luchina"
        info.outputType = .general
        controller.printInfo = info
        controller.printingItem = data
        controller.present(animated: true) { controller, _, _ in controller.printingItem = nil }
    }
}

/// The system presents these panels outside the SwiftUI tree, so a lock does not remove them.
/// The share sheet can open its own print panel or a message, so remove each presented panel, not only known types.
@MainActor func closePaperPanels() {
    UIPrintInteractionController.shared.dismiss(animated: false)
    for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
        for window in scene.windows where window.rootViewController?.presentedViewController != nil {
            window.rootViewController?.dismiss(animated: false)
        }
    }
}

/// The share sheet leaves an open copy of each shared file in the temporary folder of the app.
func removeSharedFiles(in folder: URL = FileManager.default.temporaryDirectory) {
    let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
    for file in files { try? FileManager.default.removeItem(at: file) }
}

struct PDFPage: UIViewRepresentable {
    let data: Data

    func makeUIView(context _: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(data: data)
        view.accessibilityIdentifier = "paper.page"
        return view
    }

    func updateUIView(_: PDFView, context _: Context) {}
}
