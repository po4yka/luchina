import AppIntents
#if DEBUG && targetEnvironment(simulator)
import notify
#endif

/// The functions that the system can open. All of them are public, so they also work with a locked plan.
/// A saved shortcut keeps the raw value, so do not change it.
enum PublicFunction: String, AppEnum {
    case urgent, light, compass, water, hospital, phrases, fridge, departure

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("Function", table: "System"))
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .urgent: DisplayRepresentation(title: LocalizedStringResource("Urgent guides", table: "System"), image: .init(systemName: "cross.case.fill")),
        .light: DisplayRepresentation(title: LocalizedStringResource("Light", table: "System"), image: .init(systemName: "flashlight.on.fill")),
        .compass: DisplayRepresentation(title: LocalizedStringResource("Compass", table: "System"), image: .init(systemName: "safari")),
        .water: DisplayRepresentation(title: LocalizedStringResource("Water", table: "System"), image: .init(systemName: "drop.fill")),
        .hospital: DisplayRepresentation(title: LocalizedStringResource("Hospital", table: "System"), image: .init(systemName: "cross.fill")),
        .phrases: DisplayRepresentation(title: LocalizedStringResource("Phrases", table: "System"), image: .init(systemName: "character.bubble")),
        .fridge: DisplayRepresentation(title: LocalizedStringResource("Fridge without power", table: "System"), image: .init(systemName: "refrigerator.fill")),
        .departure: DisplayRepresentation(title: LocalizedStringResource("Departure time for a walk", table: "System"), image: .init(systemName: "figure.walk.departure")),
    ]

    /// A widget can open the app only with a link. The app registers no scheme, so another app cannot use the link.
    var url: URL { URL(string: "luchina-function:/\(rawValue)")! }

    init?(url: URL) {
        guard let item = Self.allCases.first(where: { $0.url == url }) else { return nil }
        self = item
    }

    var symbol: String {
        switch self {
        case .urgent: "cross.case.fill"
        case .light: "flashlight.on.fill"
        case .compass: "safari"
        case .water: "drop.fill"
        case .hospital: "cross.fill"
        case .phrases: "character.bubble"
        case .fridge: "refrigerator.fill"
        case .departure: "figure.walk.departure"
        }
    }
}

/// A screen that the system asked for.
enum SystemRequest: Equatable {
    case function(PublicFunction)
    /// The ID of a guide.
    case guide(String)
}

/// Keeps the last request until a screen can show it. The system can start the app for a request.
@Observable @MainActor
final class FunctionRequests {
    static let shared = FunctionRequests()
    @ObservationIgnored private var received = ContinuousClock.now
    var next: SystemRequest? {
        didSet { received = .now }
    }

    // A shortcut can arrive while the previous sheet still closes. Keep it for the
    // foreground transition, but never open it after a long stay in the background.
    func takeIfActive(_ active: Bool, now: ContinuousClock.Instant = .now) -> SystemRequest? {
        guard active, let target = next else { return nil }
        defer { next = nil }
        return received.duration(to: now) < .seconds(30) ? target : nil
    }

    #if DEBUG && targetEnvironment(simulator)
    /// `XCUIApplication.open` starts the app again, so an interface test sends a request to the running app with this notification.
    func listenToTests() {
        for item in PublicFunction.allCases {
            var token: Int32 = 0
            notify_register_dispatch("luchina.function.\(item.rawValue)", &token, .main) { _ in
                MainActor.assumeIsolated { FunctionRequests.shared.next = .function(item) }
            }
        }
        for id in ["burns", "cpr-adult"] {
            var token: Int32 = 0
            notify_register_dispatch("luchina.guide.\(id)", &token, .main) { _ in
                MainActor.assumeIsolated { FunctionRequests.shared.next = .guide(id) }
            }
        }
    }
    #endif
}

struct OpenFunctionIntent: AppIntent {
    static let title = LocalizedStringResource("Open a function", table: "System")
    static let description = IntentDescription(LocalizedStringResource("Opens a public function of Luchina. It does not read the family plan.", table: "System"))
    static let supportedModes: IntentModes = .foreground(.immediate)

    @Parameter(title: LocalizedStringResource("Function", table: "System")) var target: PublicFunction

    init() {}
    init(_ target: PublicFunction) { self.target = target }

    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$target)", table: "System") }

    @MainActor func perform() async throws -> some IntentResult {
        FunctionRequests.shared.next = .function(target)
        return .result()
    }
}
