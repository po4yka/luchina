import DeviceDiscoveryUI
import SwiftUI
import UniformTypeIdentifiers
import WiFiAware

/// Large files between trusted iPhones. The screen exists only with an open plan.
struct FilesView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    @State private var peer: UUID?
    @State private var choosing = false
    @State private var saving: ReceivedFiles.Item?
    @State private var removing: ReceivedFiles.Item?

    var body: some View {
        if let exchange = session.household?.exchange {
            let transfer = nearby.files
            let selected = transfer.peer ?? peer ?? exchange.active.first?.id
            List {
                if exchange.active.isEmpty {
                    Section { Text(app.text("No trusted iPhones. Meet the other person to add their iPhone.", table: "Exchange")).foregroundStyle(.secondary) }
                } else {
                    Section {
                        Picker(app.text("Trusted iPhone", table: "Sharing"), selection: Binding(get: { selected }, set: { peer = $0 })) {
                            ForEach(exchange.active) { Text($0.person).tag(Optional($0.id)) }
                        }.disabled(transfer.isRunning).accessibilityIdentifier("files.peer")
                        if transfer.isRunning || transfer.state != .off { FileState(transfer: transfer, person: selected.flatMap { exchange.peer($0)?.person } ?? "") }
                        if transfer.isRunning {
                            Button(app.text("Stop", table: "Exchange"), systemImage: "stop.circle") {
                                transfer.stop()
                                transfer.refresh()
                            }.accessibilityIdentifier("files.stop")
                        } else if let selected {
                            Button(app.text("Choose a file to send", table: "Sharing"), systemImage: "arrow.up.doc") { choose(selected) }.accessibilityIdentifier("files.send")
                                .fileImporter(isPresented: $choosing, allowedContentTypes: [.data]) { if case let .success(url) = $0 { transfer.send(url, to: selected) } }
                            Button(app.text("Receive a file", table: "Sharing"), systemImage: "arrow.down.doc") { transfer.receive(from: selected) }.accessibilityIdentifier("files.receive")
                        }
                        if let refused = transfer.networkProblem { NetworkProblem(refused: refused) }
                    } footer: {
                        Text(app.text("One person sends and the other one receives at the same time. Keep the app open on both iPhones. After an interruption, select the same file again. The transfer continues from the received part.", table: "Sharing"))
                    }
                }
                Section {
                    ForEach(transfer.items) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            let complete = transfer.files.isComplete(item.offer)
                            DetailLabel(title: item.offer.name, detail: detail(item, complete, exchange), symbol: complete ? "doc" : "doc.badge.clock")
                            if complete {
                                Button(app.text("Save a copy to a folder or a drive", table: "Sharing"), systemImage: "externaldrive") { saving = item }
                                    .buttonStyle(.borderless).accessibilityIdentifier("files.save")
                            }
                            Button(app.text("Remove"), systemImage: "trash", role: .destructive) { removing = item }
                                .buttonStyle(.borderless).disabled(transfer.isRunning).accessibilityIdentifier("files.remove")
                        }
                    }
                    if transfer.items.isEmpty { Text(app.text("No received files", table: "Sharing")).foregroundStyle(.secondary) }
                } header: { Text(app.text("Received files", table: "Sharing")) } footer: {
                    Text(app.text("Received files are too large for the encrypted plan and its backup. iOS protects them while the iPhone is locked. Save a copy, then remove them here.", table: "Sharing"))
                }
                // The pairing and the transfer cannot use the same Wi-Fi Aware service at the same time.
                if ShareRoute.supportsAware { AwareSection().disabled(transfer.isRunning) }
            }
            .navigationTitle(app.text("Large files", table: "Sharing"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .onAppear { transfer.refresh() }
            .sheet(item: $saving) { item in FileExporter(url: transfer.files.file(item.offer)) { saving = nil }.ignoresSafeArea() }
            .confirmationDialog(app.text("Remove"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { item in
                Button(app.text("Remove"), role: .destructive) { transfer.remove(item.id) }.accessibilityIdentifier("files.remove.confirm")
            } message: { Text($0.offer.name) }
        }
    }

    private func choose(_ peer: UUID) {
        #if DEBUG && targetEnvironment(simulator)
        // The system dialog cannot select a file from the Mac.
        if let path = UserDefaults.standard.string(forKey: "simulateFile") { return nearby.files.send(URL(filePath: path), to: peer) }
        #endif
        choosing = true
    }

    private func detail(_ item: ReceivedFiles.Item, _ complete: Bool, _ exchange: Exchange) -> String {
        let person = exchange.peer(item.device)?.person ?? app.text("Unknown", table: "Family")
        let size = complete ? app.bytes(item.offer.size) : app.bytes(nearby.files.files.received(item.offer)) + " / " + app.bytes(item.offer.size)
        return [person, size, app.timestamp(item.date)].joined(separator: " · ")
    }
}

private struct FileState: View {
    @Environment(\.appLocale) private var app
    let transfer: FileTransfer
    let person: String

    var body: some View {
        switch transfer.state {
        case .off: EmptyView()
        case let .preparing(name): ProgressView { Text(app.text("Checking \(name)", table: "Sharing")) }
        case let .offering(offer, sent, connected):
            DetailLabel(title: offer.name, detail: connected ? app.text("Connected", table: "Exchange") : app.text("Waiting for \(person)", table: "Sharing"), symbol: "arrow.up.doc")
                .accessibilityIdentifier(connected ? "files.connected" : "files.waiting")
            bar(sent, offer.size)
            // The other iPhone checks the file later, so this is not a receipt.
            if sent == offer.size { Text(app.text("The complete file was sent. The other iPhone still checks it.", table: "Sharing")).accessibilityIdentifier("files.sent") }
        case .searching: Label(app.text("Searching for \(person)", table: "Sharing"), systemImage: "magnifyingglass").accessibilityIdentifier("files.searching")
        case let .offered(offer):
            DetailLabel(title: offer.name, detail: app.bytes(offer.size), symbol: "arrow.down.doc")
            let part = transfer.files.received(offer)
            Button(part > 0 ? app.text("Continue from \(app.bytes(part))", table: "Sharing") : app.text("Receive this file", table: "Sharing"), systemImage: "arrow.down.circle") { transfer.accept() }
                .accessibilityIdentifier("files.accept")
        case let .receiving(offer, bytes):
            DetailLabel(title: offer.name, detail: app.text("Receiving", table: "Sharing"), symbol: "arrow.down.doc").accessibilityIdentifier("files.receiving")
            bar(bytes, offer.size)
        case let .lost(offer, bytes):
            DetailLabel(title: offer.name, detail: app.text("The connection ended. Searching for \(person)", table: "Sharing"), symbol: "wifi.exclamationmark", color: .orange).accessibilityIdentifier("files.lost")
            bar(bytes, offer.size)
        case let .checking(offer): ProgressView { Text(app.text("Checking \(offer.name)", table: "Sharing")) }
        case let .received(offer):
            Label(app.text("The complete file is here: \(offer.name)", table: "Sharing"), systemImage: "checkmark.circle.fill").accessibilityIdentifier("files.received")
        case let .failed(reason): Label(reason.shareText(app), systemImage: "exclamationmark.triangle").accessibilityIdentifier("files.failed")
        }
    }

    private func bar(_ bytes: Int64, _ size: Int64) -> some View {
        ProgressView(value: Double(min(bytes, size)), total: Double(size)) { Text(app.bytes(bytes) + " / " + app.bytes(size)) }.accessibilityIdentifier("files.progress")
    }
}

/// iOS must pair two iPhones before they can use Wi-Fi Aware. The pairing gives no trust in Luchina.
private struct AwareSection: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        if let publish = WAPublishableService.allServices[ShareRoute.awareService], let subscribe = WASubscribableService.allServices[ShareRoute.awareService] {
            Section {
                DevicePairingView(.wifiAware(.connecting(to: publish, from: .userSpecifiedDevices))) {
                    Label(app.text("Show this iPhone for pairing", table: "Sharing"), systemImage: "iphone.radiowaves.left.and.right")
                } fallback: { Text(app.text("Not available", table: "Exchange")) }
                DevicePicker(.wifiAware(.connecting(to: .userSpecifiedDevices, from: subscribe))) { _ in } label: {
                    Label(app.text("Pair with an iPhone nearby", table: "Sharing"), systemImage: "plus")
                } fallback: { Text(app.text("Not available", table: "Exchange")) }
            } header: { Text("Wi-Fi Aware") } footer: {
                Text(app.text("Pair the two iPhones once for a fast direct connection without a router. iOS shows the names of the iPhones during the pairing. Without pairing, the local Wi-Fi network works.", table: "Sharing"))
            }
        }
    }
}
