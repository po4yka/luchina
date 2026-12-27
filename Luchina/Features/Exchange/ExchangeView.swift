import SwiftUI

/// The iPhones that this iPhone trusts, and the plans that wait for a decision.
struct ExchangeView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var guest: Member?
    @State private var scanning = false

    var body: some View {
        if let plan = session.household {
            List {
                if !plan.openOffers.isEmpty {
                    Section(app.text("Plans to check", table: "Exchange")) { OfferLinks(plan: plan) }
                }
                Section {
                    ForEach(plan.exchange?.peers ?? []) { peer in
                        NavigationLink { PeerView(id: peer.id) } label: { PeerLabel(peer: peer) }
                            .accessibilityIdentifier("exchange.peer")
                    }
                    if plan.exchange?.peers.isEmpty != false {
                        Text(app.text("No trusted iPhones. Meet the other person to add their iPhone.", table: "Exchange")).foregroundStyle(.secondary)
                    }
                } header: {
                    Text(app.text("Trusted iPhones", table: "Exchange"))
                } footer: {
                    Text(app.text("Trusted iPhones exchange statuses, messages and the plan without internet. They cannot read your supplies, medicines, photos or documents.", table: "Exchange"))
                }
                if plan.exchange?.active.isEmpty == false { NearbySection() }
                CarryingSection()
                if plan.exchange != nil {
                    Section { NavigationLink(app.text("Large files", table: "Sharing")) { FilesView() }.accessibilityIdentifier("exchange.files") }
                }
                Section {
                    if plan.me == nil {
                        OwnerPicker(plan: plan)
                    } else {
                        Menu {
                            ForEach(plan.members.filter { $0.id != plan.me }) { member in
                                Button(plan.name(of: member.id, app)) { guest = member }
                            }
                        } label: {
                            Label(app.text("Invite a member", table: "Exchange"), systemImage: "qrcode").menuRow()
                        }.disabled(plan.members.count < 2).accessibilityIdentifier("exchange.invite")
                        Button(app.text("Scan a code", table: "Exchange"), systemImage: "qrcode.viewfinder") { scanning = true }
                            .accessibilityIdentifier("exchange.scan")
                    }
                } footer: {
                    Text(app.text("One person adds the other as a member of the plan and shows an invitation. The other person scans it and shows an answer. Do this only in person.", table: "Exchange"))
                }
            }
            .navigationTitle(app.text("Trusted iPhones", table: "Exchange"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(item: $guest) { InviteView(guest: $0) }
            .sheet(isPresented: $scanning) { ScanView() }
        }
    }
}

struct OfferLinks: View {
    @Environment(\.appLocale) private var app
    let plan: Household

    var body: some View {
        ForEach(plan.openOffers) { offer in
            let person = plan.exchange?.peer(offer.peer)?.person ?? ""
            NavigationLink { OfferView(offer: offer) } label: {
                DetailLabel(title: app.text("Plan from \(person)", table: "Exchange"),
                            detail: plan.relation(to: offer.agreement) == .conflict
                                ? app.text("Both plans changed. Select the parts to keep.", table: "Exchange")
                                : app.text("A newer version. Your plan has not changed.", table: "Exchange"),
                            symbol: "doc.badge.ellipsis", color: .orange)
            }.accessibilityIdentifier("exchange.offer")
        }
    }
}

struct PeerLabel: View {
    @Environment(\.appLocale) private var app
    let peer: Peer

    var body: some View {
        DetailLabel(title: peer.person, detail: detail, symbol: peer.removed == nil ? "iphone.badge.checkmark" : "iphone.slash",
                    color: peer.removed == nil ? .green : .gray)
    }

    private var detail: String {
        if let removed = peer.removed { return app.text("Removed \(app.timestamp(removed))", table: "Exchange") }
        return peer.lastContact.map { app.text("Last exchange \(app.timestamp($0))", table: "Exchange") } ?? app.text("No exchange yet", table: "Exchange")
    }
}

struct PeerView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    let id: UUID
    @State private var removing = false
    @State private var sendingPlan = false
    @State private var showsCodes = false
    @State private var problem: String?

    var body: some View {
        if let plan = session.household, let exchange = plan.exchange, let peer = exchange.peer(id) {
            List {
                Section {
                    PeerLabel(peer: peer)
                    LabeledContent(app.text("Member", table: "Family"), value: plan.name(of: peer.member, app))
                    LabeledContent(app.text("Trusted since", table: "Exchange"), value: app.timestamp(peer.trusted))
                }
                if peer.removed == nil {
                    Section {
                        NavigationLink { ThreadView(id: id) } label: { Label(app.text("Messages", table: "Exchange"), systemImage: "bubble.left.and.bubble.right") }
                            .accessibilityIdentifier("peer.messages")
                        Button(app.text("Send the plan", table: "Exchange"), systemImage: "doc.badge.arrow.up") { sendingPlan = true }
                            .accessibilityIdentifier("peer.plan")
                            .confirmationDialog(app.text("Send the plan to \(peer.person)?", table: "Exchange"), isPresented: $sendingPlan, titleVisibility: .visible) {
                                Button(app.text("Send", table: "Exchange")) { sendPlan() }.accessibilityIdentifier("peer.plan.confirm")
                            } message: {
                                Text(app.text("The plan includes members, phone numbers, contacts, meeting points, contact times and rules.", table: "Exchange"))
                            }
                        ForEach(exchange.deliveries(of: plan.revision.id).filter { $0.peer == id }) { DeliveryLabel(item: $0) }
                        Button(app.text("Show codes", table: "Exchange"), systemImage: "qrcode") { showsCodes = true }
                            .accessibilityIdentifier("peer.codes")
                    } footer: {
                        Text(app.text("Codes work without Bluetooth and Wi-Fi. They contain a receipt and everything that waits for this iPhone.", table: "Exchange"))
                    }
                    NearbySection()
                    CarrierSection(id: id)
                }
                let waiting = exchange.pending(for: id).filter { $0.withdrawn != true }
                if !waiting.isEmpty {
                    Section(app.text("Waiting for a receipt", table: "Exchange")) {
                        ForEach(waiting) { DeliveryLabel(item: $0, prefix: $0.kind.title(app)) }
                    }
                }
                if peer.removed == nil {
                    Section {
                        Button(app.text("Remove this iPhone", table: "Exchange"), systemImage: "trash", role: .destructive) { removing = true }
                            .accessibilityIdentifier("peer.remove")
                            .confirmationDialog(app.text("Remove this iPhone", table: "Exchange"), isPresented: $removing, titleVisibility: .visible) {
                                Button(app.text("Remove", table: "Exchange"), role: .destructive) { remove() }.accessibilityIdentifier("peer.remove.confirm")
                            } message: {
                                Text(removal)
                            }
                    } footer: { Text(removal) }
                }
            }
            .navigationTitle(peer.person)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $showsCodes) { BundleView(peer: id) }
            .exchangeAlert($problem)
        }
    }

    private var removal: String {
        app.text("New data is no longer exchanged with it. It keeps the copies that it already has. Tell the other members to remove it too.", table: "Exchange")
    }

    private func sendPlan() {
        do {
            try session.exchange { try $0.sendPlan(to: id) }
            nearby.start()
            nearby.flush()
        } catch { problem = error.exchangeText(app) }
    }

    private func remove() {
        do { try session.exchange { $0.removePeer(id) } } catch { problem = error.exchangeText(app) }
    }
}

extension EventKind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .status: app.text("Status", table: "Family")
        case .message: app.text("Message", table: "Family")
        case .plan: app.text("Family plan")
        case .withdrawn: app.text("Unknown", table: "Family")
        }
    }
}

/// Starts and stops the search and shows what each radio does.
struct NearbySection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            if nearby.running {
                ForEach(session.household?.exchange?.active ?? []) { peer in
                    let state = nearby.peers[peer.id] ?? .searching
                    LabeledContent(peer.person, value: title(state)).accessibilityIdentifier("nearby.\(state)")
                }
                ForEach(CarrierKind.allCases) { kind in
                    if let state = nearby.carriers[kind] { LabeledContent(kind == .wifi ? "Wi-Fi" : "Bluetooth", value: title(state)) }
                }
                if nearby.carriers.values.contains(.refused) {
                    Button(app.text("Open iPhone settings", table: "Exchange"), systemImage: "gear") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                Button(app.text("Stop", table: "Exchange"), systemImage: "stop.circle") { nearby.stop() }.accessibilityIdentifier("nearby.stop")
            } else {
                Button(app.text("Connect nearby", table: "Exchange"), systemImage: "antenna.radiowaves.left.and.right") { nearby.start() }
                    .accessibilityIdentifier("nearby.start")
            }
        } header: {
            Text(app.text("Nearby", table: "Exchange"))
        } footer: {
            Text(nearby.carriers.values.contains(.refused)
                ? app.text("Without this permission, the other radio, codes and SMS still work.", table: "Exchange")
                : app.text("Tap Connect nearby on both iPhones and keep the app open. Turn on Bluetooth or Wi-Fi. Internet is not necessary. iOS asks for access the first time.", table: "Exchange"))
        }
    }

    private func title(_ state: Nearby.PeerState) -> String {
        switch state {
        case .searching: app.text("Searching…", table: "Exchange")
        case .connected: app.text("Connected", table: "Exchange")
        case .notFound: app.text("Not found, still searching", table: "Exchange")
        }
    }

    private func title(_ state: CarrierState) -> String {
        switch state {
        case .starting: app.text("Starting…", table: "Exchange")
        case .searching: app.text("On", table: "Exchange")
        case .off: app.text("Off", table: "Exchange")
        case .refused: app.text("No permission", table: "Exchange")
        case .unavailable: app.text("Not available", table: "Exchange")
        }
    }
}

struct ThreadView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    let id: UUID
    @State private var text = ""
    @State private var problem: String?

    var body: some View {
        if let exchange = session.household?.exchange, let peer = exchange.peer(id) {
            List {
                Section {
                    ForEach(exchange.thread(with: id)) { message in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(message.received == nil ? app.text("Me", table: "Exchange") : peer.person).font(.subheadline.bold())
                            Text(message.text).textSelection(.enabled).accessibilityIdentifier("message.text")
                            if let received = message.received {
                                Text(app.text("Written \(app.timestamp(message.created)) · Received \(app.timestamp(received))", table: "Exchange"))
                                    .font(.subheadline).foregroundStyle(.secondary)
                            } else {
                                ForEach(exchange.deliveries(of: message.id)) { DeliveryLabel(item: $0) }
                            }
                        }
                    }
                    if !exchange.messages.contains(where: { $0.peer == id }) {
                        Text(app.text("No messages", table: "Exchange")).foregroundStyle(.secondary)
                    }
                }
                if peer.removed == nil {
                    Section {
                        EntryField(title: app.text("Message", table: "Family"), prompt: app.text("Required"), text: $text, fieldID: "message.entry")
                        Button(app.text("Send", table: "Exchange"), systemImage: "paperplane") { send() }
                            .disabled(text.trimmed.isEmpty || text.trimmed.count > Exchange.messageLimit)
                            .accessibilityIdentifier("message.send")
                    } footer: {
                        Text(text.trimmed.count > Exchange.messageLimit
                            ? app.text("The limit is \(Exchange.messageLimit) characters.", table: "Exchange")
                            : app.text("The message stays saved until the other iPhone is near and confirms it.", table: "Exchange"))
                    }
                    NearbySection()
                    CarrierSection(id: id)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(peer.person)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .exchangeAlert($problem)
        }
    }

    private func send() {
        do {
            try session.exchange { try $0.sendMessage(text, to: id) }
            text = ""
            nearby.start()
            nearby.flush()
        } catch { problem = error.exchangeText(app) }
    }
}
