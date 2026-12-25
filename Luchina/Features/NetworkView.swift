import Network
import SwiftUI

@MainActor @Observable
final class NetworkCheck {
    private(set) var running = false
    private(set) var checkedAt: Date?
    private(set) var interface: String.LocalizationValue = "No data"
    private(set) var local: Bool?
    private(set) var foreign: Bool?
    var calls: Bool?

    func summary(_ app: AppLocale) -> String {
        switch diagnose(local: local, foreign: foreign, calls: calls) {
        case .bothReachable: app.text("Both sites responded")
        case .localOnly: app.text("Only \(app.resources.firstHost) responded")
        case .foreignOnly: app.text("Only \(app.resources.secondHost) responded")
        case .callsOnly: app.text("Neither site responded. You reported that calls work")
        case .possibleOutage: app.text("Possible outage. Check your family plan")
        case .inconclusive: app.text("Not enough evidence")
        }
    }

    func run(_ resources: RegionalResources) async {
        guard !running else { return }
        running = true
        defer { running = false }
        checkedAt = nil
        local = nil
        foreign = nil
        calls = nil
        interface = "Checking connection…"
        let monitor = NWPathMonitor()
        defer { monitor.cancel() }
        for await path in monitor {
            guard !Task.isCancelled else { return }
            if path.status != .satisfied {
                interface = "No active connection"
            } else if path.isUltraConstrained {
                interface = "Ultra-constrained network. No requests sent"
            } else {
                interface = path.usesInterfaceType(.wifi) ? "Wi-Fi" :
                    path.usesInterfaceType(.cellular) ? "Cellular" : "Other connection"
                local = await probe("https://\(resources.firstHost)/")
                guard !Task.isCancelled else { return }
                foreign = await probe("https://\(resources.secondHost)/")
            }
            if !Task.isCancelled { checkedAt = .now }
            break
        }
    }

    private func probe(_ address: String) async -> Bool? {
        guard let url = URL(string: address) else { return nil }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5)
        request.httpMethod = "HEAD"
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForResource = 7
        configuration.httpShouldSetCookies = false
        let session = URLSession(configuration: configuration, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, http.url?.host == url.host else { return nil }
            return (200 ..< 400).contains(http.statusCode) ? true : nil
        } catch let error as URLError {
            switch error.code {
            case .timedOut, .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
                return false
            default: return nil
            }
        } catch { return nil }
    }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse,
                    newRequest _: URLRequest) async -> URLRequest? { nil }
}

struct NetworkView: View {
    @Environment(\.appLocale) private var app
    @Environment(NetworkCheck.self) private var network
    @State private var task: Task<Void, Never>?

    var body: some View {
        @Bindable var network = network
        Form {
            Section {
                if network.running {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(app.text("Checking network…"))
                    }.frame(minHeight: 44)
                } else {
                    if let date = network.checkedAt {
                        DetailLabel(title: network.summary(app), detail: app.timestamp(date),
                                    symbol: "antenna.radiowaves.left.and.right", color: .indigo)
                    }
                    Button(network.checkedAt == nil ? app.text("Check network") : app.text("Check again"),
                           systemImage: network.checkedAt == nil ? "antenna.radiowaves.left.and.right" : "arrow.clockwise")
                    {
                        task = Task { await network.run(app.resources) }
                    }
                }
            } footer: {
                Text(app.text("The check sends HTTPS requests to \(app.resources.firstHost) and \(app.resources.secondHost). The sites will see your IP address."))
            }

            Section(app.text("Connection")) {
                LabeledContent(app.text("Network"), value: app.text(network.interface))
                site(app.resources.firstHost, result: network.local)
                site(app.resources.secondHost, result: network.foreign)
            }

            Section {
                Picker(app.text("Do calls work?"), selection: $network.calls) {
                    Text(app.text("Unknown")).tag(nil as Bool?)
                    Text(app.text("Yes")).tag(true as Bool?)
                    Text(app.text("No")).tag(false as Bool?)
                }.disabled(network.running)
            } header: {
                Text(app.text("Your observations"))
            } footer: {
                Text(app.text("Two checks cannot identify the cause of an outage or test other services. Try a call or SMS if necessary."))
            }
        }
        .navigationTitle(app.text("Communication"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onDisappear { task?.cancel() }
    }

    private func site(_ host: String, result: Bool?) -> some View {
        LabeledContent(host) {
            if let result {
                Label {
                    Text(result ? app.text("Responded") : app.text("No response"))
                } icon: {
                    Image(systemName: result ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .foregroundStyle(result ? Color.green : .orange)
                }.labelStyle(.titleAndIcon)
            } else {
                Text(app.text("No data"))
            }
        }
    }
}
