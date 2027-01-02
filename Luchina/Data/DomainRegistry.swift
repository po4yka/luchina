import Foundation

struct RegistryDirectory: Decodable {
    let publication: String
    let services: [[[String]]]

    static let bundled = Bundle.main.url(forResource: "RegistryServers", withExtension: "json")
        .flatMap { try? JSONDecoder().decode(Self.self, from: Data(contentsOf: $0)) }

    func request(for domain: String) -> RegistryRequest? {
        guard let ending = domain.split(separator: ".").last?.lowercased() else { return nil }
        for service in services where service.count == 2 && service[0].contains(ending) {
            guard let base = service[1].lazy.compactMap({ URL(string: $0) }).first(where: { $0.scheme == "https" && $0.host != nil })
            else { return nil }
            return RegistryRequest(domain: domain, url: base.appending(components: "domain", domain))
        }
        return nil
    }
}

struct RegistryRequest: Hashable {
    let domain: String
    let url: URL
    var host: String { url.host ?? "" }
}

struct DomainRecord: Equatable {
    var registered: Date?
    var expires: Date?
    var registrar: String?
}

enum RegistryAnswer: Equatable {
    case record(DomainRecord), missing, failed
}

extension RegistryRequest {
    static let limit = 262_144

    func send(_ setup: URLSessionConfiguration = .ephemeral) async -> RegistryAnswer {
        setup.timeoutIntervalForRequest = 10
        setup.timeoutIntervalForResource = 20
        setup.httpShouldSetCookies = false
        setup.httpCookieAcceptPolicy = .never
        setup.httpCookieStorage = nil
        setup.urlCredentialStorage = nil
        setup.urlCache = nil
        setup.httpAdditionalHeaders = ["User-Agent": "RDAP", "Accept-Language": "*", "Accept": "application/rdap+json"]
        let session = URLSession(configuration: setup, delegate: SameHostRedirects(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let (bytes, response) = try await session.bytes(for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
            switch (response as? HTTPURLResponse)?.statusCode {
            case 200: break
            case 404: return .missing
            default: return .failed
            }
            var data = Data()
            for try await byte in bytes {
                guard data.count < Self.limit else { return .failed }
                data.append(byte)
            }
            return DomainRecord(data, domain: domain).map(RegistryAnswer.record) ?? .failed
        } catch { return .failed }
    }
}

final class SameHostRedirects: NSObject, URLSessionTaskDelegate {
    static func allows(_ target: URL?, from source: URL?) -> Bool {
        target?.scheme == "https" && target?.host != nil && target?.host?.lowercased() == source?.host?.lowercased()
            && (target?.port ?? 443) == (source?.port ?? 443)
    }

    func urlSession(_: URLSession, task: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse,
                    newRequest request: URLRequest) async -> URLRequest?
    {
        Self.allows(request.url, from: task.originalRequest?.url) ? request : nil
    }
}

extension DomainRecord {
    private struct Answer: Decodable {
        struct Event: Decodable {
            let eventAction: String?
            let eventDate: String?
        }

        struct Entity: Decodable {
            let roles: [String]?
            let vcardArray: Card?
        }

        let ldhName: String
        let events: [Event]?
        let entities: [Entity]?
    }

    private struct Card: Decodable {
        var name: String?

        init(from decoder: Decoder) throws {
            guard var card = try? decoder.unkeyedContainer(), (try? card.decode(String.self)) == "vcard",
                  var lines = try? card.nestedUnkeyedContainer() else { return }
            while !lines.isAtEnd {
                guard var line = try? lines.nestedUnkeyedContainer() else { return }
                guard (try? line.decode(String.self)) == "fn", (try? line.superDecoder()) != nil,
                      (try? line.decode(String.self)) != nil, let text = try? line.decode(String.self) else { continue }
                name = String(text.trimmed.prefix(200))
                return
            }
        }
    }

    init?(_ data: Data, domain: String) {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data),
              answer.ldhName.trimmingCharacters(in: ["."]).caseInsensitiveCompare(domain) == .orderedSame else { return nil }
        func date(_ action: String) -> Date? {
            guard let text = answer.events?.first(where: { $0.eventAction == action })?.eventDate else { return nil }
            return (try? Date(text, strategy: .iso8601)) ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        }
        registered = date("registration")
        expires = date("expiration")
        registrar = answer.entities?.first { $0.roles?.contains("registrar") == true }?.vcardArray?.name.flatMap { $0.isEmpty ? nil : $0 }
    }
}
