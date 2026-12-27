import CoreLocation
import MessageUI
import SwiftUI

/// Sends one saved report after a confirmation, and shows what happened to it.
struct SendReportView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    let id: UUID
    @State private var target: Peer?
    @State private var codes: Peer?
    @State private var problem: String?

    private var person: String { target?.person ?? "" }

    var body: some View {
        PrivateSheet(title: app.text("Send the status", table: "Exchange")) {
            if let plan = session.household, let report = plan.history.first(where: { $0.id == id }) {
                Section {
                    ReportLabel(plan: plan, report: report)
                    if let location = report.location { LabeledContent(app.text("Location", table: "Exchange"), value: location.text) }
                }
                let exchange = plan.exchange
                Section {
                    ForEach(exchange?.active.filter { $0.member != report.member } ?? []) { peer in
                        if let item = exchange?.deliveries(of: id).first(where: { $0.peer == peer.id && $0.withdrawn != true }) {
                            DeliveryLabel(item: item, prefix: peer.person)
                            if item.state != .received {
                                Button(app.text("Show codes", table: "Exchange"), systemImage: "qrcode") { codes = peer }
                            }
                        } else {
                            Button(app.text("Send to \(peer.person)", table: "Exchange"), systemImage: "iphone") { Probe.log("question opens"); Probe.watch(); target = peer }
                                .accessibilityIdentifier("send.peer")
                        }
                    }
                    if exchange?.active.isEmpty != false {
                        Text(app.text("No trusted iPhones. You can add one in Family.", table: "Exchange")).foregroundStyle(.secondary)
                    }
                } header: {
                    Text(app.text("Trusted iPhones", table: "Exchange"))
                } footer: {
                    Text(app.text("The status is received only after the other iPhone confirms it. A receipt does not mean that the person read it.", table: "Exchange"))
                }
                if exchange?.active.isEmpty == false { NearbySection() }
                if report.member == nil || report.member == plan.me { SMSSection(plan: plan, report: report) }
            }
        }
        .confirmationDialog(app.text("Send this status to \(person)?", table: "Exchange"),
                            isPresented: Binding(get: { target != nil }, set: { if !$0 { Probe.log("question closes " + Thread.callStackSymbols.prefix(45).map { $0.split(separator: " ").dropFirst().prefix(1).joined() + " " + $0.split(separator: " ").dropFirst(3).joined(separator: " ").prefix(70) }.joined(separator: " | ")); target = nil } }), titleVisibility: .visible, presenting: target) { peer in
            Button(app.text("Send", table: "Exchange")) { send(to: peer.id) }.accessibilityIdentifier("send.confirm")
        }
        .sheet(item: $codes) { BundleView(peer: $0.id) }
        .exchangeAlert($problem)
    }

    private func send(to peer: UUID) {
        do {
            try session.exchange { try $0.sendReport(id, to: peer) }
            nearby.start()
            nearby.flush()
        } catch { problem = error.exchangeText(app) }
    }
}

/// The user selects the recipient and the language. The system composer sends the text only after a confirmation.
private struct SMSSection: View {
    private struct Recipient: Hashable {
        let id: UUID
        let name: String
        let phone: String
        let language: AppLanguage?
    }

    @Environment(\.appLocale) private var app
    let plan: Household
    let report: CheckIn
    @State private var recipient: Recipient?
    @State private var language: AppLanguage?
    @State private var composing = false

    private var recipients: [Recipient] {
        plan.members.filter { $0.id != plan.me && !$0.phone.isEmpty }.map { member in
            Recipient(id: member.id, name: plan.name(of: member.id, app), phone: member.phone, language: member.language.flatMap(AppLanguage.init))
        } + plan.contacts.filter { !$0.phone.isEmpty }.map { Recipient(id: $0.id, name: $0.name.isEmpty ? $0.phone : $0.name, phone: $0.phone, language: nil) }
    }

    private var text: String { report.text(app.with(language ?? app.language)) }

    var body: some View {
        Section {
            Picker(app.text("Recipient", table: "Exchange"), selection: $recipient) {
                Text(app.text("Select in Messages", table: "Exchange")).tag(Recipient?.none)
                ForEach(recipients, id: \.self) { Text($0.name).tag(Recipient?.some($0)) }
            }.accessibilityIdentifier("sms.recipient")
                .onChange(of: recipient) { _, next in language = next?.language }
            Picker(app.text("Language of the text", table: "Exchange"), selection: Binding(get: { language ?? app.language }, set: { language = $0 })) {
                ForEach(AppLanguage.allCases, id: \.self) { Text($0.nativeName).tag($0) }
            }.accessibilityIdentifier("sms.language")
            Text(text).textSelection(.enabled).accessibilityIdentifier("sms.text")
            if MFMessageComposeViewController.canSendText() {
                Button(app.text("Prepare SMS"), systemImage: "message") { composing = true }.accessibilityIdentifier("sms.prepare")
            }
        } header: {
            Text(verbatim: "SMS")
        } footer: {
            Text(MFMessageComposeViewController.canSendText()
                ? app.text("The SMS includes your status, location and time in plain text. Choose the recipient and confirm before sending. The app cannot verify delivery.")
                : app.text("SMS is unavailable on this device. You can send a status to a trusted iPhone.", table: "Exchange"))
        }
        .sheet(isPresented: $composing) { MessageComposer(text: text, recipients: recipient.map { [$0.phone] } ?? []) }
    }
}

extension AppLocale {
    /// Text for a person who reads another language.
    func with(_ language: AppLanguage) -> Self {
        guard language != self.language else { return self }
        var value = self
        value.language = language
        value.formatRegion = nil
        return value
    }
}

/// Reads one position after the user taps the button. Nothing is read in the background.
struct LocationField: View {
    @Environment(\.appLocale) private var app
    @Binding var location: GeoPoint?
    @State private var reading = false
    @State private var failed = false

    var body: some View {
        Section {
            if let location {
                LabeledContent(app.text("Location", table: "Exchange"), value: location.text + " ±" + String(Int(location.accuracy)) + " " + app.text("m", table: "Exchange"))
                Button(app.text("Remove the location", table: "Exchange"), systemImage: "location.slash", role: .destructive) { self.location = nil }
            } else {
                Button(app.text("Add my location", table: "Exchange"), systemImage: "location") { reading = true }
                    .disabled(reading).accessibilityIdentifier("status.location")
                if reading { ProgressView() }
            }
        } footer: {
            Text(failed
                ? app.text("The location is not available. You can enter a place as text.", table: "Exchange")
                : app.text("Optional. The app reads the location once and saves it with this status.", table: "Exchange"))
        }
        .task(id: reading) {
            guard reading else { return }
            let value = await Self.read()
            guard !Task.isCancelled else { return }
            location = value
            failed = value == nil
            reading = false
        }
    }

    static func read() async -> GeoPoint? {
        let permission = CLServiceSession(authorization: .whenInUse)
        defer { permission.invalidate() }
        return await withTaskGroup(of: GeoPoint?.self) { group in
            group.addTask {
                var iterator = CLLocationUpdate.liveUpdates().makeAsyncIterator()
                while let update = try? await iterator.next() {
                    if update.authorizationDenied || update.authorizationDeniedGlobally { return nil }
                    guard let place = update.location, place.horizontalAccuracy >= 0, place.timestamp.timeIntervalSinceNow > -60 else { continue }
                    return GeoPoint(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude,
                                    accuracy: place.horizontalAccuracy.rounded(.up), date: place.timestamp)
                }
                return nil
            }
            group.addTask { try? await Task.sleep(for: .seconds(30)); return nil }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }
}
