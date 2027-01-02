import Foundation

struct PublicSource: Identifiable, Equatable, Sendable {
    let id: String
    let publisher: String
    let region: String
    let feed: URL
    let page: URL
    let license: String
    let licensePage: URL
    let linkDomains: [String]
    let limit: Int

    var host: String { feed.host() ?? "" }

    func link(_ text: String?) -> URL? {
        guard let text, let url = URL(string: text), url.scheme == "https", url.user() == nil, let host = url.host()?.lowercased(),
              linkDomains.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else { return nil }
        return url
    }
}

struct SourceValidators: Codable, Equatable {
    var tag: String?
    var modified: String?
}

struct SourceCopy<Value: Codable & Sendable>: Codable, Sendable {
    var value: Value
    var validators: SourceValidators
    var updated: Date
}

enum SourceError: Error, Equatable {
    case noConsent, noConnection, noAnswer, security, redirected, refused(Int), tooLarge, unreadable, notSaved, cancelled

    init(_ error: any Error) {
        self = switch error {
        case let error as SourceError: error
        case is CancellationError: .cancelled
        default:
            if (error as? URLError)?.code == .cancelled { .cancelled } else {
                switch ProbeFailure(error) {
                case .offline: .noConnection
                case .security: .security
                default: .noAnswer
                }
            }
        }
    }
}

@Observable @MainActor
final class SourceConsents {
    static let shared = SourceConsents()

    struct Consent: Codable, Equatable {
        let publisher: String
        let host: String
    }

    private var given: [String: Consent]
    @ObservationIgnored private let file: LocalFile<[String: Consent]>

    init(file: LocalFile<[String: Consent]> = LocalFile("PublicSources")) {
        self.file = file
        given = (try? file.read()) ?? [:]
    }

    func allows(_ source: PublicSource) -> Bool {
        given[source.id] == Consent(publisher: source.publisher, host: source.host)
    }

    func allow(_ source: PublicSource) throws {
        var next = given
        next[source.id] = Consent(publisher: source.publisher, host: source.host)
        try file.write(next)
        given = next
    }

    func withdraw(_ source: PublicSource) throws {
        given[source.id] = nil
        do { try file.write(given) } catch {
            try file.delete()
        }
    }
}

struct SourceClient: Sendable {
    var timeout: TimeInterval = 20
    var total: TimeInterval = 180

    @MainActor func update<Value>(
        _ source: PublicSource, copy: SourceCopy<Value>?, consents: SourceConsents,
        read: @escaping @Sendable (Data, Value?) throws -> Value
    ) async throws(SourceError) -> SourceCopy<Value> {
        guard consents.allows(source) else { throw .noConsent }
        let next: SourceCopy<Value>
        do { next = try await load(source, copy, read) } catch { throw SourceError(error) }
        guard !Task.isCancelled else { throw .cancelled }
        guard consents.allows(source) else { throw .noConsent }
        return next
    }

    @concurrent private func load<Value>(
        _ source: PublicSource, _ copy: SourceCopy<Value>?, _ read: @Sendable (Data, Value?) throws -> Value
    ) async throws -> SourceCopy<Value> {
        let setup = URLSessionConfiguration.ephemeral
        setup.timeoutIntervalForRequest = timeout
        setup.timeoutIntervalForResource = total
        setup.httpShouldSetCookies = false
        setup.httpCookieAcceptPolicy = .never
        setup.httpCookieStorage = nil
        setup.urlCredentialStorage = nil
        setup.urlCache = nil
        setup.httpAdditionalHeaders = ["User-Agent": "PublicSourceReader", "Accept-Language": "*"]
        let session = URLSession(configuration: setup, delegate: SourceDelegate(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }

        var request = URLRequest(url: source.feed, cachePolicy: .reloadIgnoringLocalCacheData)
        if let tag = copy?.validators.tag { request.setValue(tag, forHTTPHeaderField: "If-None-Match") }
        if let modified = copy?.validators.modified { request.setValue(modified, forHTTPHeaderField: "If-Modified-Since") }
        let (bytes, answer) = try await session.bytes(for: request)
        guard let response = answer as? HTTPURLResponse else { throw SourceError.noAnswer }
        if response.statusCode == 304, var copy {
            copy.updated = .now
            return copy
        }
        guard response.statusCode == 200 else {
            throw [301, 302, 303, 307, 308].contains(response.statusCode) ? SourceError.redirected : .refused(response.statusCode)
        }
        guard response.expectedContentLength <= Int64(source.limit) else { throw SourceError.tooLarge }
        var data = Data()
        data.reserveCapacity(max(0, Int(response.expectedContentLength)))
        for try await byte in bytes {
            guard data.count < source.limit else { throw SourceError.tooLarge }
            data.append(byte)
        }
        let value: Value
        do { value = try read(data, copy?.value) } catch { throw SourceError.unreadable }
        return SourceCopy(value: value, validators: SourceValidators(tag: response.value(forHTTPHeaderField: "ETag"),
                                                                     modified: response.value(forHTTPHeaderField: "Last-Modified")), updated: .now)
    }
}

private final class SourceDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_: URLSession, task: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse,
                    newRequest: URLRequest) async -> URLRequest? {
        guard let old = task.originalRequest?.url, let new = newRequest.url,
              new.scheme == old.scheme, new.host() == old.host(), new.port == old.port else { return nil }
        return newRequest
    }
}
