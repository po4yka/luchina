import SwiftUI

/// The recovery code, the copies of my plan on family iPhones and the copies that this iPhone keeps.
struct FamilyRecoveryView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    @State private var showsCode = false
    @State private var renewing = false
    @State private var documents = false
    @State private var belongings = false
    @State private var preparing: UUID?
    @State private var failed = false
    @State private var giving: KeptCopy?
    /// The new iPhone that gets a kept copy back.
    @State private var target: UUID?
    @State private var deleting: KeptCopy?
    @State private var exported: BackupDocument?

    var body: some View {
        if let plan = session.household {
            let recovery = plan.recovery ?? FamilyRecovery()
            let peers = plan.exchange?.active ?? []
            List {
                codeSection(recovery)
                mySection(plan, recovery, peers)
                if !peers.isEmpty { NearbySection() }
                othersSection(recovery, peers)
                Section(app.text("Lost iPhone", table: "Recovery")) {
                    NavigationLink { GetPlanView() } label: {
                        Label(app.text("Get my plan back", table: "Recovery"), systemImage: "arrow.down.doc")
                    }.accessibilityIdentifier("recovery.get")
                }
            }
            .navigationTitle(app.text("Recovery", table: "Recovery"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $showsCode) { CodeSheet() }
            .fileExporter(isPresented: Binding(get: { exported != nil }, set: { if !$0 { exported = nil } }), document: exported,
                          contentType: .data, defaultFilename: "Luchina.luchina") { if case .failure = $0 { failed = true } }
            .alert(app.text("This did not work. Nothing changed.", table: "Recovery"), isPresented: $failed) {
                Button(app.text("OK")) { session.error = nil }
            }
        }
    }

    private func codeSection(_ recovery: FamilyRecovery) -> some View {
        Section {
            if let code = recovery.code {
                LabeledContent(app.text("Code created", table: "Recovery"), value: app.timestamp(code.created))
                Button(app.text("Show the code", table: "Recovery"), systemImage: "eye") { showsCode = true }.accessibilityIdentifier("recovery.show")
                Button(app.text("Create a new code", table: "Recovery"), systemImage: "arrow.clockwise") { renewing = true }
                    .confirmationDialog(app.text("Create a new code", table: "Recovery"), isPresented: $renewing, titleVisibility: .visible) {
                        Button(app.text("Create a new code", table: "Recovery"), role: .destructive, action: createCode)
                    } message: {
                        Text(app.text("The new code opens only new copies. Send a new copy to each iPhone. Keep the old paper until then.", table: "Recovery"))
                    }
            } else {
                Button(app.text("Create a code", table: "Recovery"), systemImage: "key", action: createCode).accessibilityIdentifier("recovery.create")
            }
        } header: {
            Text(app.text("Recovery code", table: "Recovery"))
        } footer: {
            Text(app.text("Write the code on paper and keep it away from this iPhone. Do not give it to the person who keeps the copy. Without the code, nobody can open the copy, also not you.", table: "Recovery"))
        }
    }

    private func mySection(_ plan: Household, _ recovery: FamilyRecovery, _ peers: [Peer]) -> some View {
        Section {
            if peers.isEmpty {
                NavigationLink { ExchangeView() } label: {
                    Label(app.text("First trust an iPhone of your family", table: "Recovery"), systemImage: "iphone.badge.checkmark")
                }
            }
            if let items = plan.documents, !items.isEmpty, !peers.isEmpty {
                Toggle(app.text("Include documents", table: "Recovery") + " · " + app.bytes(Int64(items.reduce(0) { $0 + $1.size })), isOn: $documents)
            }
            if let record = plan.belongings, !record.isEmpty, !peers.isEmpty {
                Toggle(app.text("Include the record of belongings", table: "Belongings") + " · " + app.bytes(Int64(record.photos.reduce(0) { $0 + $1.size })), isOn: $belongings)
                    .accessibilityIdentifier("recovery.belongings")
                if plan.rooms != nil { Text(app.text("Room plans are part of the home. Each copy includes them.", table: "Belongings")).font(.footnote).foregroundStyle(.secondary) }
            }
            ForEach(peers) { peer in
                let helper = recovery.helpers.first { $0.id == peer.id }
                DetailLabel(title: peer.person, detail: detail(helper, plan, recovery), symbol: helper == nil ? "iphone" : "checkmark.shield",
                            color: helper.map { $0.code == recovery.code?.created } == true ? .green : .orange)
                if nearby.copies.returning[peer.id] == nil, let state = nearby.copies.states[peer.id] {
                    Text(title(state)).font(.subheadline).accessibilityIdentifier("recovery.state")
                }
                if preparing == peer.id { ProgressView().accessibilityLabel(app.text("Send a copy to \(peer.person)", table: "Recovery")) }
                Button(app.text("Send a copy to \(peer.person)", table: "Recovery"), systemImage: "square.and.arrow.up.on.square") { send(peer.id) }
                    .disabled(recovery.code == nil || preparing != nil).accessibilityIdentifier("recovery.send")
            }
            ForEach(recovery.helpers.filter { helper in !peers.contains { $0.id == helper.id } }) { helper in
                DetailLabel(title: helper.person, detail: app.text("You no longer exchange data with this iPhone. It can still have the closed copy from \(app.timestamp(helper.created)).", table: "Recovery"),
                            symbol: "iphone.slash", color: .gray)
            }
        } header: {
            Text(app.text("Copies of my plan", table: "Recovery"))
        } footer: {
            Text(app.text("The other iPhone keeps a closed copy of the complete plan. Its user cannot read it. A copy does not change by itself: send a new one after important changes.", table: "Recovery"))
        }
    }

    private func othersSection(_ recovery: FamilyRecovery, _ peers: [Peer]) -> some View {
        Section {
            ForEach(peers) { peer in
                Toggle(app.text("Keep copies for \(peer.person)", table: "Recovery"), isOn: Binding(
                    get: { recovery.accepts.contains(peer.id) },
                    set: { on in
                        failed = !session.update { plan in
                            plan.changeRecovery { if on { $0.accepts.insert(peer.id) } else { $0.accepts.remove(peer.id) } }
                        }
                    }
                )).accessibilityIdentifier("recovery.accept")
                if let part = nearby.copies.arriving[peer.id] {
                    ProgressView(value: part).accessibilityLabel(app.text("The copy arrives", table: "Recovery"))
                }
            }
            ForEach(recovery.kept.filter { !$0.mine }) { copy in
                DetailLabel(title: app.text("Copy of \(copy.person)", table: "Recovery"),
                            detail: app.timestamp(copy.created) + " · " + app.bytes(Int64(copy.size)), symbol: "lock.doc")
                    .accessibilityIdentifier("recovery.kept")
                giveMenu(copy, peers.filter { $0.id != copy.device })
                ForEach(Array(nearby.copies.returns(of: copy.id).enumerated()), id: \.offset) { _, state in
                    Text(title(state)).font(.subheadline).accessibilityIdentifier("recovery.giving")
                }
                Button(app.text("Delete this copy", table: "Recovery"), systemImage: "trash", role: .destructive) { deleting = copy }
                    .confirmationDialog(app.text("Delete this copy", table: "Recovery"), isPresented: Binding(
                        get: { deleting?.id == copy.id }, set: { if !$0 { deleting = nil } }
                    ), titleVisibility: .visible) {
                        Button(app.text("Delete this copy", table: "Recovery"), role: .destructive) {
                            failed = !session.update { plan in plan.changeRecovery { $0.kept.removeAll { $0.id == copy.id } } }
                        }
                    } message: {
                        Text(app.text("\(copy.person) can then not recover the plan from this iPhone.", table: "Recovery"))
                    }
            }
        } header: {
            Text(app.text("Copies for others", table: "Recovery"))
        } footer: {
            Text(app.text("If a person loses the iPhone, remove that iPhone from Trusted iPhones. The copy stays here. Then meet the person, trust the new iPhone and give the copy back.", table: "Recovery"))
        }
    }

    private func giveMenu(_ copy: KeptCopy, _ peers: [Peer]) -> some View {
        Menu {
            ForEach(peers) { peer in Button(app.text("iPhone of", table: "Exchange") + " " + peer.person) { giving = copy; target = peer.id } }
            Button(app.text("Save as a file", table: "Recovery"), systemImage: "folder") {
                do { exported = try BackupDocument(data: session.file(copy.id)) } catch { failed = true }
            }
        } label: {
            Label(app.text("Give the copy back", table: "Recovery"), systemImage: "arrow.up.forward.app").menuRow()
        }
        .accessibilityIdentifier("recovery.give")
        .confirmationDialog(app.text("Is \(copy.person) with you?", table: "Recovery"), isPresented: Binding(
            get: { giving?.id == copy.id }, set: { if !$0 { giving = nil } }
        ), titleVisibility: .visible) {
            Button(app.text("Give the copy back", table: "Recovery")) { give(copy) }.accessibilityIdentifier("recovery.give.confirm")
        } message: {
            Text(app.text("Give the copy only if you see this person and the new iPhone. Do not ask for the code and do not enter it here.", table: "Recovery"))
        }
    }

    private func detail(_ helper: RecoveryHelper?, _ plan: Household, _ recovery: FamilyRecovery) -> String {
        guard let helper else { return app.text("No copy", table: "Recovery") }
        var text = app.text("Last confirmed copy: \(app.timestamp(helper.created))", table: "Recovery")
        if !helper.documents { text += " · " + app.text("without documents", table: "Recovery") }
        if plan.belongings?.isEmpty == false, helper.belongings != true { text += " · " + app.text("without the record of belongings", table: "Belongings") }
        if helper.code != recovery.code?.created { text += " · " + app.text("opens only with an earlier code", table: "Recovery") }
        return text
    }

    private func title(_ state: CopyExchange.State) -> String {
        switch state {
        case .waiting: app.text("Ready. Connect the iPhones nearby.", table: "Recovery")
        case let .moving(part): app.text("Sending — \(Int(part * 100)) percent", table: "Recovery")
        case .stored: app.text("The other iPhone saved the copy.", table: "Recovery")
        case .refused(.notWanted): app.text("The other iPhone did not accept the copy. Its user must turn on copies for you or open Get my plan back.", table: "Recovery")
        case .refused(.older): app.text("The other iPhone already has a newer copy.", table: "Recovery")
        case .refused(.damaged): app.text("The copy arrived damaged. Send it again and check the date on both iPhones.", table: "Recovery")
        case .refused(.notSaved): app.text("The other iPhone could not save the copy. Check its free storage.", table: "Recovery")
        }
    }

    private func createCode() {
        if session.update({ plan in plan.changeRecovery { $0.code = RecoveryCode() } }) { showsCode = true } else { failed = true }
    }

    private func send(_ peer: UUID) {
        preparing = peer
        Task {
            defer { preparing = nil }
            do {
                try await nearby.copies.prepare(for: peer, documents: documents, belongings: belongings, app: app)
                connect()
            } catch is CancellationError {} catch { failed = true }
        }
    }

    private func give(_ copy: KeptCopy) {
        guard let target else { return }
        do {
            try nearby.copies.giveBack(copy, to: target)
            connect()
        } catch { failed = true }
    }

    private func connect() {
        if nearby.running { nearby.flush() } else { nearby.start() }
    }
}

private struct CodeSheet: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session

    var body: some View {
        PrivateSheet(title: app.text("Recovery code", table: "Recovery")) {
            Section {
                if let code = session.household?.recovery?.code {
                    Text(code.text).font(.title2.monospaced()).privacySensitive().fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(code.text.map(String.init).joined(separator: " ")).accessibilityIdentifier("recovery.code")
                }
            } footer: {
                Text(app.text("Write the code on paper and keep it away from this iPhone. Do not give it to the person who keeps the copy. Without the code, nobody can open the copy, also not you.", table: "Recovery"))
            }
        }
    }
}

/// The new iPhone gets the copy from the helper and opens it with the code.
struct GetPlanView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    @Environment(Nearby.self) private var nearby
    @State private var scanning = false
    @State private var code = ""
    @State private var content: PlanBackup.Content?
    @State private var checking = false
    @State private var problem: UUID?

    var body: some View {
        if let plan = session.household {
            List {
                Section {
                    Text(app.text("1. Meet the person whose iPhone keeps your copy.", table: "Recovery"))
                    Text(app.text("2. That person invites you in Trusted iPhones. Scan the invitation here and show the answer.", table: "Recovery"))
                    Text(app.text("3. That person opens Recovery with a family iPhone and gives the copy back to this iPhone.", table: "Recovery"))
                    Text(app.text("4. Enter the code from your paper.", table: "Recovery"))
                    Button(app.text("Scan a code", table: "Exchange"), systemImage: "qrcode.viewfinder") { scanning = true }
                        .accessibilityIdentifier("recovery.scan")
                } footer: {
                    Text(app.text("Do not show or tell your code to the other person.", table: "Recovery"))
                }
                if plan.exchange?.active.isEmpty == false { NearbySection() }
                ForEach(nearby.copies.arriving.sorted { $0.key.uuidString < $1.key.uuidString }, id: \.key) { _, part in
                    Section { ProgressView(value: part) { Text(app.text("The copy arrives", table: "Recovery")) } }
                }
                ForEach(plan.recovery?.kept.filter(\.mine) ?? []) { copy in
                    let helper = plan.exchange?.peer(copy.device)?.person ?? app.text("Unknown", table: "Family")
                    Section {
                        DetailLabel(title: app.text("Copy of \(copy.person)", table: "Recovery"),
                                    detail: app.text("From the iPhone of \(helper)", table: "Recovery") + " · " +
                                        app.timestamp(copy.created) + " · " + app.bytes(Int64(copy.size)), symbol: "lock.doc")
                            .accessibilityIdentifier("recovery.arrived")
                        TextField(app.text("Recovery code", table: "Recovery"), text: $code, axis: .vertical)
                            .font(.body.monospaced()).textInputAutocapitalization(.characters).autocorrectionDisabled().privacySensitive()
                            .accessibilityIdentifier("recovery.entry")
                        Button(app.text("Open the copy", table: "Recovery"), systemImage: "lock.open") { open(copy) }
                            .disabled(RecoveryCode(code) == nil || checking).accessibilityIdentifier("recovery.open")
                        Button(app.text("Delete this copy", table: "Recovery"), systemImage: "trash", role: .destructive) {
                            session.update { plan in plan.changeRecovery { $0.kept.removeAll { $0.id == copy.id } } }
                        }
                        if checking { ProgressView() }
                        if problem == copy.id {
                            Label(app.text("The code does not open this copy. Check each character and the name of the person. Nothing changed.", table: "Recovery"), systemImage: "exclamationmark.triangle")
                                .accessibilityIdentifier("recovery.problem")
                        }
                    } footer: {
                        Text(app.text("The code has 32 characters: digits and the letters A to F.", table: "Recovery"))
                    }
                }
                if let content {
                    RestoreSection(content: content) { done in
                        self.content = nil
                        code = ""
                        if done { dismiss() }
                    }
                }
            }
            .navigationTitle(app.text("Get my plan back", table: "Recovery"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $scanning) { ScanView() }
            .onAppear { nearby.copies.waitsForMine = true }
            .onDisappear {
                nearby.copies.waitsForMine = false
                content = nil
                code = ""
            }
        }
    }

    private func open(_ copy: KeptCopy) {
        checking = true
        problem = nil
        content = nil
        Task {
            defer { checking = false }
            do {
                let result = try await PlanBackup.openCopy(session.file(copy.id), code: code)
                guard session.household != nil else { return }
                content = result
            } catch { problem = copy.id }
        }
    }
}
