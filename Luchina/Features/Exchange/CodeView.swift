import CoreImage.CIFilterBuiltins
import SwiftUI

#if DEBUG && targetEnvironment(simulator)
/// A simulator has no camera. Two simulators exchange the text of the codes through a file on the Mac.
enum CodeSimulation {
    static let file = UserDefaults.standard.string(forKey: "simulateCodes").map { URL(filePath: $0) }

    static func write(_ data: Data) {
        guard let file, let codes = writeCodes(data: data) else { return }
        // Leave out every third frame, as a camera can do.
        let frames = (1 ... codes.frames() * 3 + 9).compactMap { index in
            let frame = codes.nextFrame()
            return index % 3 == 1 && codes.frames() > 1 ? nil : frame
        }
        try? Data(frames.joined(separator: "\n").utf8).write(to: file)
    }

    static var frames: [String] {
        file.flatMap { try? String(contentsOf: $0, encoding: .utf8) }?.components(separatedBy: "\n") ?? []
    }
}
#endif

/// One QR code, or a series that repeats until the other iPhone has all parts.
struct CodeView: View {
    @Environment(\.appLocale) private var app
    let data: Data
    @State private var frame: String?
    @State private var parts: UInt32 = 1

    var body: some View {
        VStack(spacing: 8) {
            if let frame, let image = Self.image(frame) {
                Image(decorative: image, scale: 1).interpolation(.none).resizable().scaledToFit()
                    .padding(12).background(.white, in: .rect(cornerRadius: 12))
                    .accessibilityElement().accessibilityLabel(app.text("Code for the other iPhone", table: "Exchange"))
                    .accessibilityIdentifier("code.image")
            } else {
                Text(app.text("Too much data for codes. Use Connect nearby.", table: "Exchange"))
            }
            if parts > 1 {
                Text(app.text("Hold the camera on the code until all \(Int(parts)) parts are read.", table: "Exchange"))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .task(id: data) {
            guard let codes = writeCodes(data: data) else { frame = nil; return }
            #if DEBUG && targetEnvironment(simulator)
            CodeSimulation.write(data)
            #endif
            parts = codes.frames()
            repeat {
                frame = codes.nextFrame()
                try? await Task.sleep(for: .milliseconds(150))
            } while parts > 1 && !Task.isCancelled
        }
    }

    private static let context = CIContext()

    private static func image(_ text: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "L"
        guard let output = filter.outputImage else { return nil }
        return context.createCGImage(output, from: output.extent)
    }
}

/// The waiting events and the receipt for one iPhone.
struct BundleView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let peer: UUID
    /// Encryption is random, so new data would make the other iPhone start again.
    @State private var data: Data?
    @State private var scanning = false

    var body: some View {
        PrivateSheet(title: session.household?.exchange?.peer(peer)?.person ?? "") {
            Section {
                if let data { CodeView(data: data) }
            } footer: {
                Text(app.text("The other person opens Trusted iPhones and taps Scan a code. Then scan the code from their iPhone. Only that code shows that your data arrived.", table: "Exchange"))
            }
            Section {
                Button(app.text("Scan their code", table: "Exchange"), systemImage: "qrcode.viewfinder") { scanning = true }
                    .accessibilityIdentifier("exchange.scan")
                ForEach(session.household?.exchange?.outgoing.filter { $0.peer == peer && $0.withdrawn != true }.suffix(5) ?? []) {
                    DeliveryLabel(item: $0, prefix: $0.kind.title(app))
                }
            }
        }
        .onAppear { if data == nil { data = try? session.household?.bundle(for: peer) } }
        .sheet(isPresented: $scanning) { ScanView() }
    }
}

/// A sheet with private data. It closes when the plan locks.
struct PrivateSheet<Content: View>: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationStack {
            List { content() }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(app.text("Close"), systemImage: "xmark") { dismiss() }.accessibilityIdentifier("sheet.close")
                    }
                    ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
                }
        }
        .overlay { if phase != .active || session.hidden || session.household == nil { PrivacyCover() } }
        .onChange(of: session.household == nil) { _, locked in if locked { dismiss() } }
    }
}

struct InviteView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let guest: Member
    @State private var invitation: Invitation?
    @State private var data: Data?
    @State private var scanning = false
    @State private var answered = false
    @State private var problem: String?

    var body: some View {
        PrivateSheet(title: app.text("Invitation", table: "Exchange")) {
            Section {
                if let data { CodeView(data: data) }
                if let problem { Text(problem) }
            } header: {
                Text(session.household?.name(of: guest.id, app) ?? "")
            } footer: {
                Text(app.text("1. The other person taps Scan a code in Trusted iPhones. 2. They check the names and accept. 3. You scan the answer from their screen. The invitation is valid for 10 minutes.", table: "Exchange"))
            }
            Section {
                Button(app.text("Scan the answer", table: "Exchange"), systemImage: "qrcode.viewfinder") { scanning = true }
                    .disabled(invitation == nil || answered).accessibilityIdentifier("invite.scan")
            }
        }
        .onAppear(perform: start)
        .sheet(isPresented: $scanning) { if answered { dismiss() } } content: { ScanView(invitation: invitation) { answered = true } }
    }

    private func start() {
        guard invitation == nil else { return }
        do {
            // Save the plan first. Then its IDs and the keys are permanent.
            let value = try session.exchange { plan in
                try plan.prepareExchange()
                return try Invitation(from: plan, guest: guest.id, app: app)
            }
            guard let keys = session.household?.exchange?.keys else { throw ExchangeError.notSaved }
            data = try value.signed(keys)
            invitation = value
        } catch { problem = error.exchangeText(app) }
    }
}

/// Reads an invitation, an answer or data from a trusted iPhone.
struct ScanView: View {
    private enum Step {
        case scanning, invited(Invitation), answered(InvitationAnswer), trusted(DeviceCard, Data?), stored(Household.OpenedBundle, Data)
    }

    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    /// The invitation that this iPhone shows now.
    var invitation: Invitation?
    /// The invitation has its answer now and must not accept another one.
    var onTrust: () -> Void = {}
    @State private var step = Step.scanning
    @State private var reader = readCodes()
    @State private var progress: CodeProgress?
    @State private var problem: String?
    /// A complete series was refused. Its next frame must not remove the explanation.
    @State private var refused = false
    /// A new camera view reads the same code again.
    @State private var attempt = 0

    var body: some View {
        PrivateSheet(title: app.text("Scan a code", table: "Exchange")) {
            switch step {
            case .scanning:
                Section {
                    CodeCamera(read: read).id(attempt).frame(minHeight: 300).listRowInsets(EdgeInsets())
                    if let progress, progress.total > 1 {
                        ProgressView(value: Double(progress.found), total: Double(progress.total)) {
                            Text(app.text("Parts — \(Int(progress.found)) of \(Int(progress.total))", table: "Exchange"))
                        }
                    }
                    #if DEBUG && targetEnvironment(simulator)
                    if CodeSimulation.file != nil {
                        Button("Simulate the camera") { CodeSimulation.frames.forEach(read) }.accessibilityIdentifier("scan.simulate")
                    }
                    #endif
                } footer: {
                    Text(app.text("You can take the camera away and continue. The app keeps the parts that it read.", table: "Exchange"))
                }
                if let problem {
                    Section {
                        Label(problem, systemImage: "exclamationmark.triangle").accessibilityIdentifier("scan.problem")
                        if refused {
                            Button(app.text("Scan again", table: "Exchange"), systemImage: "arrow.clockwise") {
                                self.problem = nil
                                refused = false
                                reader = readCodes()
                                attempt += 1
                            }.accessibilityIdentifier("scan.again")
                        }
                    }
                }
            case let .invited(invitation):
                Section {
                    LabeledContent(app.text("iPhone of", table: "Exchange"), value: invitation.card.person)
                    if session.household?.members.contains(where: { $0.id == invitation.host }) == true {
                        LabeledContent(app.text("Member", table: "Family"), value: session.household?.name(of: invitation.host, app) ?? "")
                    }
                    LabeledContent(app.text("You in their plan", table: "Exchange"), value: invitation.guestName)
                    Button(app.text("Trust this iPhone", table: "Exchange"), systemImage: "checkmark.shield") { accept(invitation) }
                        .accessibilityIdentifier("scan.trust")
                    Button(app.text("Cancel"), role: .cancel) { dismiss() }
                } footer: { Text(warning) }
            case let .answered(answer):
                Section {
                    LabeledContent(app.text("iPhone of", table: "Exchange"), value: answer.card.person)
                    LabeledContent(app.text("Member", table: "Family"), value: invitation?.guestName ?? "")
                    Button(app.text("Trust this iPhone", table: "Exchange"), systemImage: "checkmark.shield") { confirm(answer) }
                        .accessibilityIdentifier("scan.trust")
                    Button(app.text("Cancel"), role: .cancel) { dismiss() }
                } footer: { Text(warning) }
            case let .trusted(card, answer):
                Section {
                    Label(app.text("You trust the iPhone of \(card.person).", table: "Exchange"), systemImage: "checkmark.circle.fill")
                        .accessibilityIdentifier("scan.trusted")
                    if let answer { CodeView(data: answer) }
                } footer: {
                    Text(answer == nil
                        ? app.text("You can now send a status, a message or the plan.", table: "Exchange")
                        : app.text("Show this answer to \(card.person). The exchange starts after they scan it.", table: "Exchange"))
                }
                Section { Button(app.text("Done", table: "Exchange")) { dismiss() }.accessibilityIdentifier("scan.done") }
            case let .stored(bundle, receipt):
                let peer = bundle.sender
                Section {
                    if bundle.refused.isEmpty {
                        Label(app.text("The data from \(person(peer)) is saved.", table: "Exchange"), systemImage: "tray.and.arrow.down.fill")
                            .accessibilityIdentifier("scan.stored")
                    } else {
                        let kinds = Set(bundle.refused.map { $0?.title(app) ?? app.text("Unknown", table: "Family") }).sorted().joined(separator: ", ")
                        Label(app.text("Not accepted from \(person(peer)): \(kinds). Update the app on both iPhones and try again.", table: "Exchange"), systemImage: "exclamationmark.triangle")
                            .accessibilityIdentifier("scan.refused")
                    }
                    CodeView(data: receipt)
                } footer: {
                    Text(app.text("Show this code to \(person(peer)). It contains your receipt and your waiting data.", table: "Exchange"))
                }
                Section { Button(app.text("Done", table: "Exchange")) { dismiss() }.accessibilityIdentifier("scan.done") }
            }
            if case .scanning = step {} else if let problem { Section { Text(problem) } }
        }
    }

    private var warning: String {
        app.text("Accept only if this person is with you and you see the code on their screen. A trusted iPhone gets what you send to it.", table: "Exchange")
    }

    private func person(_ id: UUID) -> String { session.household?.exchange?.peer(id)?.person ?? "" }

    private func read(_ text: String) {
        guard case .scanning = step, !refused else { return }
        guard let next = reader.read(text: text) else {
            problem = app.text("This is not a Luchina code.", table: "Exchange")
            return
        }
        problem = nil
        progress = next
        guard let data = next.data else { return }
        do { step = try open(data) } catch {
            problem = error.exchangeText(app)
            progress = nil
            refused = true
        }
    }

    private func open(_ data: Data) throws -> Step {
        if let value = try Invitation.read(data) {
            guard value.card.device != session.household?.thisDevice else { throw ExchangeError.ownCode }
            return .invited(value)
        }
        if let value = try InvitationAnswer.read(data, for: invitation) { return .answered(value) }
        let bundle = try session.openBundle(data)
        guard let receipt = try session.household?.bundle(for: bundle.sender) else { throw ExchangeError.notSaved }
        return .stored(bundle, receipt)
    }

    private func accept(_ invitation: Invitation) {
        do {
            let answer = try session.exchange { plan in
                try plan.trust(invitation.card, member: invitation.host, knowsMeAs: invitation.guest)
                return try InvitationAnswer(to: invitation, from: plan, app: app)
            }
            guard let keys = session.household?.exchange?.keys else { throw ExchangeError.notSaved }
            step = try .trusted(invitation.card, answer.signed(keys))
        } catch { problem = error.exchangeText(app) }
    }

    private func confirm(_ answer: InvitationAnswer) {
        do {
            guard let invitation else { throw ExchangeError.expired }
            try session.exchange { try $0.trust(answer.card, member: invitation.guest, knowsMeAs: invitation.host) }
            step = .trusted(answer.card, nil)
            onTrust()
        } catch { problem = error.exchangeText(app) }
    }
}
