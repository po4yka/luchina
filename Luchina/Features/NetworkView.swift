import Network
import SwiftUI

@MainActor @Observable
final class NetworkCheck {
    private(set) var running = false
    private(set) var checkedAt: Date?
    private(set) var interface = "Нет данных"
    private(set) var local: Bool?
    private(set) var foreign: Bool?
    var calls: Bool?

    var summary: String {
        switch diagnose(local: local, foreign: foreign, calls: calls) {
        case .bothReachable: "Оба сайта ответили"
        case .localOnly: "Ответил только грузинский сайт. Возможны ограничения"
        case .foreignOnly: "Ответил только международный сайт"
        case .callsOnly: "Сайты не ответили. По вашим данным звонки проходят"
        case .possibleOutage: "Возможен обрыв связи. Сверьтесь с семейным планом"
        case .inconclusive: "Недостаточно данных для вывода"
        }
    }

    func run() async {
        guard !running else { return }
        running = true
        defer { running = false }
        checkedAt = nil
        local = nil
        foreign = nil
        calls = nil
        interface = "Проверяем…"
        let monitor = NWPathMonitor()
        defer { monitor.cancel() }
        for await path in monitor {
            guard !Task.isCancelled else { return }
            if path.status != .satisfied {
                interface = "Нет активного подключения"
            } else if path.isUltraConstrained {
                interface = "Сверхограниченная сеть. Запросы пропущены"
            } else {
                interface = path.usesInterfaceType(.wifi) ? "Wi-Fi" :
                    path.usesInterfaceType(.cellular) ? "Сотовая сеть" : "Другое подключение"
                local = await probe("https://www.tsu.ge/")
                guard !Task.isCancelled else { return }
                foreign = await probe("https://www.apple.com/")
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
    @Environment(NetworkCheck.self) private var network
    @State private var task: Task<Void, Never>?

    var body: some View {
        @Bindable var network = network
        Form {
            Section {
                Button {
                    task = Task { await network.run() }
                } label: {
                    if network.running {
                        HStack { ProgressView(); Text("Проверяем сеть…") }
                    } else {
                        Label("Проверить сеть", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }.disabled(network.running)
            } footer: {
                Text("По нажатию приложение проверит подключение и отправит запросы HTTPS к www.tsu.ge и www.apple.com. Сайты увидят ваш IP-адрес.")
            }
            Section("Наблюдения") {
                LabeledContent("Подключение", value: network.interface)
                LabeledContent("tsu.ge", value: result(network.local))
                LabeledContent("apple.com", value: result(network.foreign))
                Picker("Звонки проходят?", selection: $network.calls) {
                    Text("Не знаю").tag(nil as Bool?)
                    Text("Да").tag(true as Bool?)
                    Text("Нет").tag(false as Bool?)
                }
            }
            if let date = network.checkedAt {
                Section {
                    Text(network.summary).font(.headline)
                    Text(date, format: .dateTime.day().month().hour().minute()).foregroundStyle(.secondary)
                } footer: {
                    Text("Уверенность ограничена. Две проверки не определяют причину сбоя или доступность других сервисов. При необходимости попробуйте звонок или SMS.")
                }
            }
        }
        .navigationTitle("Связь")
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onDisappear { task?.cancel() }
    }

    private func result(_ value: Bool?) -> String {
        value.map { $0 ? "Ответил" : "Нет ответа" } ?? "Нет данных"
    }
}
