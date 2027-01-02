import SwiftUI
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareNotice { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        } receive: { [weak self] in
            try await self?.receive()
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    private func receive() async throws {
        let items = extensionContext?.inputItems as? [NSExtensionItem]
        let providers = items?.flatMap { $0.attachments ?? [] } ?? []
        guard providers.count == 1, let provider = providers.first, let inbox = NoticeInbox.shared,
              let type = provider.registeredTypeIdentifiers.compactMap({ UTType($0) }).first(where: { type in
                  [.pdf, .image, .audio].contains(where: type.conforms(to:))
              }) else { throw CocoaError(.fileReadUnknown) }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
                do {
                    guard let url else { throw CocoaError(.fileReadUnknown) }
                    let format = UTType(filenameExtension: url.pathExtension).flatMap { $0.conforms(to: type) ? $0 : nil } ?? type
                    try inbox.receive(url, as: format)
                    continuation.resume()
                } catch { continuation.resume(throwing: error) }
            }
        }
    }
}

private struct ShareNotice: View {
    let close: () -> Void
    let receive: () async throws -> Void
    @State private var working = false
    @State private var result: Bool?

    private func text(_ key: String.LocalizationValue) -> String {
        let language = NoticeInbox.shared.flatMap { try? String(contentsOf: $0.languageFile, encoding: .utf8) }
        let bundle = language.flatMap { Bundle.main.url(forResource: $0, withExtension: "lproj") }.flatMap(Bundle.init(url:)) ?? .main
        return String(localized: key, table: "NoticeImport", bundle: bundle)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "tray.and.arrow.down").font(.largeTitle).foregroundStyle(.tint)
                Text("Luchina").font(.title.bold())
                if let result {
                    Text(result ? text("Open Luchina to read the file.") : text("Cannot import the file. Check the format, size and inbox."))
                } else {
                    Text(text("The temporary copy is outside the locked plan. Open it in Luchina within 24 hours."))
                    Text("PDF ≤ 20 MB · 📷 ≤ 64 MB · 🎧 ≤ 128 MB").font(.footnote)
                    if working { ProgressView() }
                    else {
                        Button(text("Import file")) {
                            working = true
                            Task {
                                do { try await receive(); result = true } catch { result = false }
                                working = false
                            }
                        }.buttonStyle(.borderedProminent)
                    }
                }
                Button(text("Close"), action: close).disabled(working)
            }.padding(30).multilineTextAlignment(.center).controlSize(.large)
        }
    }
}
