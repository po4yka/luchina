import Network
import SwiftUI
import Synchronization

struct ProbeTarget: Equatable {
    let url: URL
    /// The site was selected for the current country. This says nothing about the place of its server.
    let regional: Bool
    var host: String { url.host() ?? "" }
}

struct CheckTargets {
    /// Apple uses this page to find networks with a sign-in. It must have no encryption, because a router can change only such a page.
    let signIn: URL
    let sites: [ProbeTarget]
}

extension RegionalResources {
    var checkTargets: CheckTargets? {
        guard let signIn = URL(string: "http://captive.apple.com/hotspot-detect.html") else { return nil }
        #if DEBUG && targetEnvironment(simulator)
        // An interface test uses only its local server.
        if let address = UserDefaults.standard.string(forKey: "probeServer") {
            guard let page = URL(string: address + "/signin"), let one = URL(string: address + "/one"), let two = URL(string: address + "/two") else { return nil }
            return CheckTargets(signIn: page, sites: [ProbeTarget(url: one, regional: true), ProbeTarget(url: two, regional: false)])
        }
        #endif
        let hosts = (probes ?? []).map { ($0, true) } + Self.internationalProbes.map { ($0, false) }
        return CheckTargets(signIn: signIn, sites: hosts.compactMap { host, regional in
            URL(string: "https://\(host)/").map { ProbeTarget(url: $0, regional: regional) }
        })
    }

    var probeHosts: [String] { (probes ?? []) + Self.internationalProbes }
}

struct PathInfo: Equatable {
    enum Interface { case wifi, cellular, other }

    let state: NetworkPath
    let interface: Interface

    /// The first path that iOS reports.
    static func current() async -> PathInfo? {
        let monitor = NWPathMonitor()
        defer { monitor.cancel() }
        for await path in monitor {
            let state: NetworkPath = path.status == .unsatisfied ? .missing : path.isUltraConstrained ? .ultraConstrained : .available
            return PathInfo(state: state, interface: path.usesInterfaceType(.wifi) ? .wifi : path.usesInterfaceType(.cellular) ? .cellular : .other)
        }
        return nil
    }
}

struct SiteCheck: Equatable, Identifiable {
    let target: ProbeTarget
    let time: Date
    let seconds: Double
    let status: Int?
    let result: SiteResult
    let stages: ProbeStages
    var id: URL { target.url }
}

/// The complete result of one check. A canceled check has none.
struct NetworkReport: Equatable {
    let time: Date
    let path: PathInfo
    let signIn: SignInCheck
    let sites: [SiteCheck]

    var conclusion: Connectivity { diagnose(path: path.state, signIn: signIn, sites: sites.map(\.result)) }
}

/// Runs only after a tap. It never changes the mode.
@MainActor @Observable
final class NetworkCheck {
    static let timeout: TimeInterval = 5
    static let total: TimeInterval = 7
    private nonisolated static let pageLimit = 4096

    private(set) var running = false
    private(set) var report: NetworkReport?
    var checkedAt: Date? { report?.time }

    func summary(_ app: AppLocale) -> String { report?.conclusion.title(app) ?? app.text("No data") }

    func run(_ resources: RegionalResources) async {
        guard let targets = resources.checkTargets else { return }
        await run(targets)
    }

    func run(_ targets: CheckTargets, timeout: TimeInterval = timeout, total: TimeInterval = total,
             path observe: @Sendable () async -> PathInfo? = PathInfo.current) async {
        guard !running else { return }
        running = true
        defer { running = false }
        report = nil
        guard let path = await observe(), !Task.isCancelled else { return }
        guard path.state == .available else {
            report = NetworkReport(time: .now, path: path, signIn: .noAnswer, sites: [])
            return
        }
        // All requests start together, so a slow network needs the time of one request.
        async let signIn = Self.signIn(targets.signIn, timeout, total)
        let sites = await withTaskGroup(of: (Int, SiteCheck).self) { group in
            for (index, target) in targets.sites.enumerated() {
                group.addTask { await (index, Self.probe(target, timeout, total)) }
            }
            var results: [(Int, SiteCheck)] = []
            for await result in group { results.append(result) }
            return results.sorted { $0.0 < $1.0 }.map(\.1)
        }
        let answer = await signIn
        guard !Task.isCancelled else { return }
        report = NetworkReport(time: .now, path: path, signIn: answer, sites: sites)
    }

    private nonisolated static func session(_ timeout: TimeInterval, _ total: TimeInterval, _ delegate: ProbeDelegate) -> URLSession {
        let setup = URLSessionConfiguration.ephemeral
        setup.timeoutIntervalForRequest = timeout
        setup.timeoutIntervalForResource = total
        setup.httpShouldSetCookies = false
        setup.httpCookieAcceptPolicy = .never
        setup.urlCache = nil
        // The default values contain the name of the app and the languages of the user.
        setup.httpAdditionalHeaders = ["User-Agent": "NetworkCheck", "Accept-Language": "*"]
        return URLSession(configuration: setup, delegate: delegate, delegateQueue: nil)
    }

    private nonisolated static func signIn(_ url: URL, _ timeout: TimeInterval, _ total: TimeInterval) async -> SignInCheck {
        let session = session(timeout, total, ProbeDelegate())
        defer { session.invalidateAndCancel() }
        do {
            let (bytes, response) = try await session.bytes(for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
            var page = Data()
            // A router can send a page of any size.
            for try await byte in bytes.prefix(pageLimit) { page.append(byte) }
            let status = (response as? HTTPURLResponse).map { UInt16(clamping: $0.statusCode) }
            return signInCheck(status: status, expected: String(decoding: page, as: UTF8.self).contains("<TITLE>Success</TITLE>"))
        } catch { return .noAnswer }
    }

    private nonisolated static func probe(_ target: ProbeTarget, _ timeout: TimeInterval, _ total: TimeInterval) async -> SiteCheck {
        let delegate = ProbeDelegate()
        let session = session(timeout, total, delegate)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: target.url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = "HEAD"
        let start = ContinuousClock.now
        var status: Int?
        var failure: ProbeFailure?
        do {
            status = try await (session.data(for: request).1 as? HTTPURLResponse)?.statusCode
        } catch { failure = ProbeFailure(error) }
        let stages = delegate.stages.withLock { $0 }
        let evidence = ProbeEvidence(status: status.map { UInt16(clamping: $0) }, failure: failure, lookupPending: stages.lookupPending,
                                     nameFound: stages.nameFound, secured: stages.secured)
        return SiteCheck(target: target, time: .now, seconds: (ContinuousClock.now - start) / .seconds(1), status: status,
                         result: siteResult(evidence: evidence), stages: probeStages(evidence: evidence))
    }
}

extension ProbeFailure {
    init(_ error: any Error) {
        self = switch (error as? URLError)?.code {
        case .cannotFindHost, .dnsLookupFailed: .name
        case .timedOut: .timedOut
        case .cannotConnectToHost, .networkConnectionLost: .connection
        case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff, .callIsActive: .offline
        case .secureConnectionFailed, .serverCertificateHasBadDate, .serverCertificateUntrusted, .serverCertificateHasUnknownRoot,
             .serverCertificateNotYetValid, .clientCertificateRejected, .clientCertificateRequired: .security
        default: .other
        }
    }
}

/// Refuses redirects and keeps the stages that iOS measured.
private final class ProbeDelegate: NSObject, URLSessionTaskDelegate {
    struct Stages {
        var lookupPending = false
        var nameFound = false
        var secured = false
    }

    let stages = Mutex(Stages())

    func urlSession(_: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse,
                    newRequest _: URLRequest) async -> URLRequest? { nil }

    func urlSession(_: URLSession, task _: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
        guard let last = metrics.transactionMetrics.last else { return }
        stages.withLock {
            $0 = Stages(lookupPending: last.domainLookupStartDate != nil && last.domainLookupEndDate == nil,
                        nameFound: last.domainLookupEndDate != nil && last.connectStartDate != nil, secured: last.secureConnectionEndDate != nil)
        }
    }
}

/// What the user saw. The app cannot test these services.
enum ReportedService: String, Codable, CaseIterable, Identifiable {
    case calls, sms, cards
    var id: Self { self }
}

@Observable @MainActor
final class ServiceReports {
    static let shared = ServiceReports()

    struct Report: Codable, Equatable {
        let works: Bool
        let time: Date
    }

    /// Only the last report for each service.
    private(set) var reports: [ReportedService: Report] = [:]
    @ObservationIgnored private let file: LocalFile<[ReportedService: Report]>

    init(file: LocalFile<[ReportedService: Report]> = LocalFile("ServiceReports")) {
        self.file = file
        reports = (try? file.read()) ?? [:]
    }

    func isCurrent(_ service: ReportedService, at date: Date) -> Bool {
        reports[service].map { reportIsCurrent(ageSeconds: Int64(date.timeIntervalSince($0.time).rounded(.down))) } ?? false
    }

    /// No value without a current report.
    func works(_ service: ReportedService, at date: Date) -> Bool? { isCurrent(service, at: date) ? reports[service]?.works : nil }

    func set(_ service: ReportedService, works: Bool?, at date: Date = .now) -> Bool {
        // Another read keeps the reports of a file that was not readable before. A damaged file loses only reports that become old in two hours.
        var next = (try? file.read()) ?? reports
        next[service] = works.map { Report(works: $0, time: date) }
        do {
            try file.write(next)
            reports = next
            return true
        } catch { return false }
    }
}
