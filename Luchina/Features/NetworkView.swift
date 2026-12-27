import SwiftUI

extension Connectivity {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .allRespond: app.text("All checked sites answered", table: "Connectivity")
        case .someRespond: app.text("Only some sites answered without an error", table: "Connectivity")
        case .noneRespond: app.text("No site answered", table: "Connectivity")
        case .noPath: app.text("No network connection", table: "Connectivity")
        case .signInPossible: app.text("A sign-in page is possible", table: "Connectivity")
        case .namesFail: app.text("Site names were not found", table: "Connectivity")
        case .securityFails: app.text("Secure connections fail", table: "Connectivity")
        case .inconclusive: app.text("The result is not clear", table: "Connectivity")
        }
    }

    func limits(_ app: AppLocale) -> String {
        switch self {
        case .allRespond: app.text("Other sites, apps and calls can still fail.", table: "Connectivity")
        case .someRespond: app.text("The check does not show why the other sites have a problem.", table: "Connectivity")
        case .noneRespond: app.text("The sites or this connection can have a problem. The check cannot show the cause.", table: "Connectivity")
        case .noPath: app.text("iOS reports no usable connection for this app. Calls and SMS can still work.", table: "Connectivity")
        case .signInPossible: app.text("A known page came back with other content. The check cannot confirm that this network needs a sign-in.", table: "Connectivity")
        case .namesFail: app.text("iOS found no address for the site names. The check cannot show which part of the network has the problem.", table: "Connectivity")
        case .securityFails: app.text("The check cannot tell if the reason is the date on this iPhone, this network or the sites.", table: "Connectivity")
        case .inconclusive: app.text("The observations are not complete or do not agree.", table: "Connectivity")
        }
    }

    var symbol: String {
        switch self {
        case .allRespond: "checkmark.circle.fill"
        case .noPath: "wifi.slash"
        case .signInPossible: "person.badge.key.fill"
        case .inconclusive: "questionmark.circle.fill"
        default: "exclamationmark.circle.fill"
        }
    }
}

extension NextStep {
    func text(_ app: AppLocale) -> String {
        switch self {
        case .sendUpdates: app.text("Send your family the updates that matter now. The connection can change.", table: "Connectivity")
        case .useWorkingSites: app.text("Use the services that answer. Save the information that you need.", table: "Connectivity")
        case .callOrText: app.text("You reported that calls or SMS work. Use them to contact your family.", table: "Connectivity")
        case .checkRadios: app.text("Check airplane mode, Wi-Fi and mobile data. Then check again.", table: "Connectivity")
        case .openSignIn: app.text("Open the Wi-Fi settings and look for a sign-in request from this network. Do not enter passwords of other services.", table: "Connectivity")
        case .tryAnotherNetwork: app.text("Try another Wi-Fi network or mobile data. Then check again.", table: "Connectivity")
        case .onlyPlan: app.text("You reported that calls and SMS do not work. Follow your family plan.", table: "Connectivity")
        case .checkClock: app.text("Check the date and time on this iPhone. Do not ignore certificate warnings and do not enter passwords.", table: "Connectivity")
        case .followPlan: app.text("Try a call or an SMS. If they do not work, follow your family plan.", table: "Connectivity")
        case .`repeat`: app.text("Check again in a few minutes.", table: "Connectivity")
        }
    }
}

extension SiteResult {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .responded: app.text("Answered", table: "Connectivity")
        case .errorAnswer: app.text("Answered with an error", table: "Connectivity")
        case .nameNotFound: app.text("Name not found", table: "Connectivity")
        case .noConnection: app.text("No connection", table: "Connectivity")
        case .notSecure: app.text("Secure connection failed", table: "Connectivity")
        case .tooSlow: app.text("No answer in time", table: "Connectivity")
        case .offline: app.text("No active connection")
        case .unclear: app.text("Not clear", table: "Connectivity")
        }
    }
}

/// One observation with its evidence. The row opens to show the details.
private struct Observation: View {
    @Environment(\.appLocale) private var app
    let title: String
    let value: String
    let good: Bool?
    let time: Date
    let evidence: String
    let limits: String
    let action: String
    let id: String

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                part(app.text("Evidence", table: "Connectivity"), evidence)
                part(app.text("What stays unknown", table: "Connectivity"), limits)
                part(app.text("What to do", table: "Connectivity"), action)
            }.frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            DetailLabel(title: title, detail: value + " · " + app.timestamp(time),
                        symbol: good == true ? "checkmark.circle.fill" : good == false ? "exclamationmark.circle.fill" : "questionmark.circle.fill",
                        color: good == true ? .green : good == false ? .orange : .secondary)
        }.accessibilityIdentifier(id)
    }

    private func part(_ name: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.footnote).foregroundStyle(.secondary)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }.accessibilityElement(children: .combine)
    }
}

struct NetworkView: View {
    @Environment(\.appLocale) private var app
    @Environment(NetworkCheck.self) private var network
    @State private var services = ServiceReports.shared
    @State private var task: Task<Void, Never>?
    @State private var failed = false

    var body: some View {
        // A report of the user becomes old while the screen is open.
        TimelineView(.everyMinute) { tick in content(at: max(tick.date, .now)) }
            .navigationTitle(app.text("Communication"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .saveFailureAlert($failed)
            .onDisappear { task?.cancel() }
    }

    private func content(at date: Date) -> some View {
        let hosts = app.resources.probeHosts.joined(separator: ", ")
        return Form {
            Section {
                if network.running {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(app.text("Checking network…"))
                    }.frame(minHeight: 44)
                    Button(app.text("Cancel"), systemImage: "xmark") { task?.cancel() }.accessibilityIdentifier("network.cancel")
                } else {
                    if let report = network.report { conclusion(report, at: date) }
                    Button(network.report == nil ? app.text("Check network") : app.text("Check again"),
                           systemImage: network.report == nil ? "antenna.radiowaves.left.and.right" : "arrow.clockwise")
                    {
                        task = Task { await network.run(app.resources) }
                    }.accessibilityIdentifier("network.check")
                }
            } footer: {
                Text(app.text("The check starts only when you tap. It sends one request to captive.apple.com and to each of these sites: \(hosts). They see your IP address and the time. Your network can see the site names.", table: "Connectivity"))
            }

            if let report = network.report {
                Section(app.text("Connection")) { connection(report) }
                sites(report, regional: true)
                sites(report, regional: false)
            }

            Section {
                ForEach(ReportedService.allCases) { service in reportRow(service, at: date) }
            } header: {
                Text(app.text("Your observations"))
            } footer: {
                Text(app.text("The app cannot test calls, SMS or card payments. Your report is current for two hours. It stays on this iPhone.", table: "Connectivity"))
            }
        }
    }

    @ViewBuilder private func conclusion(_ report: NetworkReport, at date: Date) -> some View {
        let result = report.conclusion
        DetailLabel(title: result.title(app), detail: app.timestamp(report.time), symbol: result.symbol, color: result == .allRespond ? .green : .indigo)
            .accessibilityIdentifier("network.result")
        Text(result.limits(app))
        Label(step(result, at: date), systemImage: "arrow.forward.circle.fill").accessibilityIdentifier("network.step")
    }

    private func step(_ result: Connectivity, at date: Date) -> String {
        nextStep(result: result, calls: services.works(.calls, at: date), sms: services.works(.sms, at: date)).text(app)
    }

    @ViewBuilder private func connection(_ report: NetworkReport) -> some View {
        let nothing = app.text("No action is necessary.", table: "Connectivity")
        Observation(title: app.text("Network"), value: name(report.path), good: report.path.state == .available ? true : report.path.state == .missing ? false : nil,
                    time: report.time, evidence: app.text("iOS reported this state.", table: "Connectivity"),
                    limits: app.text("A connection to a network does not prove internet access. With a VPN, the results describe the VPN.", table: "Connectivity"),
                    action: report.path.state == .missing ? NextStep.checkRadios.text(app) : nothing, id: "network.path")
        if report.path.state == .available {
            Observation(title: app.text("Sign-in page", table: "Connectivity"), value: signInTitle(report.signIn),
                        good: report.signIn == .expected ? true : report.signIn == .different ? false : nil, time: report.time,
                        evidence: signInEvidence(report.signIn),
                        limits: app.text("This page cannot prove that a sign-in is necessary or complete.", table: "Connectivity"),
                        action: report.signIn == .different ? NextStep.openSignIn.text(app) : nothing, id: "network.signin")
            let names = report.sites.compactMap(\.stages.name)
            Observation(title: app.text("Site names (DNS)", table: "Connectivity"), value: count(names, of: report.sites.count), good: state(report.sites.map(\.stages.name)), time: report.time,
                        evidence: app.text("iOS searched for the address of each site.", table: "Connectivity") + list(report.sites, \.name),
                        limits: app.text("iOS can use a saved address, so a later search can fail.", table: "Connectivity"),
                        action: names.contains(false) ? NextStep.tryAnotherNetwork.text(app) : nothing, id: "network.dns")
            let secure = report.sites.compactMap(\.stages.secure)
            Observation(title: app.text("Secure connections (TLS)", table: "Connectivity"), value: count(secure, of: report.sites.count), good: state(report.sites.map(\.stages.secure)), time: report.time,
                        evidence: app.text("iOS checked the certificate of each site that it could connect to.", table: "Connectivity") + list(report.sites, \.secure),
                        limits: app.text("A secure connection does not show that the information on a site is correct.", table: "Connectivity"),
                        action: secure.contains(false) ? NextStep.checkClock.text(app) : nothing, id: "network.tls")
        }
    }

    @ViewBuilder private func sites(_ report: NetworkReport, regional: Bool) -> some View {
        let sites = report.sites.filter { $0.target.regional == regional }
        if !sites.isEmpty {
            Section(regional ? app.text("Sites selected for your country", table: "Connectivity") : app.text("International sites", table: "Connectivity")) {
                ForEach(sites) { site in
                    let seconds = app.decimal(site.seconds, fraction: 1 ... 1)
                    Observation(title: site.target.host, value: site.result.title(app), good: site.result == .responded ? true : site.result == .unclear ? nil : false, time: site.time,
                                evidence: site.status.map { app.text("HTTP status \(String($0)) after \(seconds) s.", table: "Connectivity") }
                                    ?? app.text("No HTTP answer. The attempt ended after \(seconds) s.", table: "Connectivity"),
                                limits: site.result == .responded
                                    ? app.text("The answer does not show where the server is or if the complete site works.", table: "Connectivity")
                                    : app.text("The site, this network or the path between them can have a problem.", table: "Connectivity"),
                                action: site.result == .responded ? app.text("No action is necessary.", table: "Connectivity")
                                    : app.text("Compare this result with the other sites. Then check again.", table: "Connectivity"),
                                id: "network.site." + site.target.url.absoluteString)
                }
            }
        }
    }

    /// No value if the evidence of a site is missing.
    private func state(_ values: [Bool?]) -> Bool? { values.contains(false) ? false : values.isEmpty || values.contains(nil) ? nil : true }

    private func list(_ sites: [SiteCheck], _ stage: KeyPath<ProbeStages, Bool?>) -> String {
        sites.map { "\n" + $0.target.host + ": " + ($0.stages[keyPath: stage].map { $0 ? app.text("Yes") : app.text("No") } ?? app.text("No data")) }.joined()
    }

    private func count(_ values: [Bool], of all: Int) -> String {
        values.isEmpty ? app.text("No data") : app.text("\(String(values.count(where: \.self))) of \(String(all)) confirmed", table: "Connectivity")
    }

    private func name(_ path: PathInfo) -> String {
        switch path.state {
        case .missing: app.text("No active connection")
        case .ultraConstrained: app.text("Ultra-constrained network. No requests sent")
        case .available:
            switch path.interface {
            case .wifi: "Wi-Fi"
            case .cellular: app.text("Cellular")
            case .other: app.text("Other connection")
            }
        }
    }

    private func signInTitle(_ result: SignInCheck) -> String {
        switch result {
        case .expected: app.text("Not found", table: "Connectivity")
        case .different: app.text("Possible", table: "Connectivity")
        case .noAnswer: app.text("No data")
        }
    }

    private func signInEvidence(_ result: SignInCheck) -> String {
        switch result {
        case .expected: app.text("captive.apple.com returned the expected page.", table: "Connectivity")
        case .different: app.text("captive.apple.com returned another page or a redirect.", table: "Connectivity")
        case .noAnswer: app.text("captive.apple.com returned no usable answer.", table: "Connectivity")
        }
    }

    private func question(_ service: ReportedService) -> String {
        switch service {
        case .calls: app.text("Do calls work?")
        case .sms: app.text("Does SMS work?", table: "Connectivity")
        case .cards: app.text("Do card payments work?", table: "Connectivity")
        }
    }

    private func reportRow(_ service: ReportedService, at date: Date) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            // An old report leaves the selection empty, so the user can give the same answer again.
            Picker(question(service), selection: Binding(get: { services.works(service, at: date) }, set: { failed = !services.set(service, works: $0) })) {
                Text(app.text("Unknown")).tag(nil as Bool?)
                Text(app.text("Yes")).tag(true as Bool?)
                Text(app.text("No")).tag(false as Bool?)
            }.accessibilityIdentifier("network.report.\(service)")
            if let report = services.reports[service] {
                let answer = (report.works ? app.text("Yes") : app.text("No")) + " · " + app.timestamp(report.time)
                Text(services.isCurrent(service, at: date) ? app.text("Your report: \(answer)", table: "Connectivity") : app.text("Old report: \(answer)", table: "Connectivity"))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
