import CoreLocation
import SwiftUI

extension Tool {
    static let compass = Tool(
        id: "compass",
        symbol: "safari",
        title: { $0.text("Compass", table: "Compass") },
        detail: { $0.text("Direction of north and your coordinates", table: "Compass") },
        isAvailable: { CompassSensor.isAvailable },
        screen: { AnyView(CompassView()) }
    )
}

/// The direction of the top of the screen, clockwise from north.
struct Bearing: Equatable {
    let degrees: Double
    let isTrue: Bool
    let accuracy: Double

    /// Core Location reports a negative value if a heading or its accuracy is invalid.
    init?(trueHeading: Double, magneticHeading: Double, accuracy: Double) {
        guard accuracy >= 0, magneticHeading >= 0 else { return nil }
        isTrue = trueHeading >= 0
        degrees = isTrue ? trueHeading : magneticHeading
        self.accuracy = accuracy
    }

    var isPoor: Bool { accuracy > 20 }

    /// 0 is north, 1 is northeast and 7 is northwest.
    var sector: Int { Int((degrees / 45).rounded()) % 8 }
}

@MainActor @Observable
final class CompassSensor: NSObject, @MainActor CLLocationManagerDelegate {
    private(set) var bearing: Bearing?
    private(set) var location: CLLocation?
    private(set) var isDenied = false
    private(set) var isRunning = false
    @ObservationIgnored private var manager: CLLocationManager?

    static var isAvailable: Bool { SensorSimulation.mode != nil || CLLocationManager.headingAvailable() }

    func start() {
        isRunning = true
        if let mode = SensorSimulation.mode {
            isDenied = mode == "denied"
            bearing = Bearing(trueHeading: isDenied ? -1 : 312, magneticHeading: 305, accuracy: isDenied ? 35 : 8)
            location = isDenied ? nil : CLLocation(coordinate: .init(latitude: 41.7151, longitude: 44.8271), altitude: 0,
                                                   horizontalAccuracy: 12, verticalAccuracy: -1, timestamp: .now)
            return
        }
        guard manager == nil else { return }
        let manager = CLLocationManager()
        self.manager = manager
        manager.desiredAccuracy = kCLLocationAccuracyBest
        // The screen can rotate. By default, Core Location measures from the top of an upright iPhone.
        manager.headingBody = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        // The system calls locationManagerDidChangeAuthorization after this assignment.
        manager.delegate = self
        // A magnetic heading needs no permission.
        manager.startUpdatingHeading()
    }

    func stop() {
        manager?.stopUpdatingHeading()
        manager?.stopUpdatingLocation()
        manager?.delegate = nil
        manager = nil
        bearing = nil
        isRunning = false
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isDenied = false
            manager.startUpdatingLocation()
        default:
            isDenied = true
            location = nil
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        bearing = Bearing(trueHeading: heading.trueHeading, magneticHeading: heading.magneticHeading, accuracy: heading.headingAccuracy)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last(where: { $0.horizontalAccuracy >= 0 }) else { return }
        location = last
        // Low power mode reduces the accuracy after the first good position. The updates continue, because the screen must not show an old position as the present one, and true north needs them.
        if !ProcessInfo.processInfo.isLowPowerModeEnabled {
            if manager.desiredAccuracy != kCLLocationAccuracyBest { manager.desiredAccuracy = kCLLocationAccuracyBest }
        } else if last.horizontalAccuracy <= 50, last.timestamp.timeIntervalSinceNow > -15 {
            manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // Core Location continues to look for a position, and the screen shows that it waits.
        // After a magnetic failure, the last direction is not valid.
        if (error as? CLError)?.code == .headingFailure { bearing = nil }
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}

struct CompassView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    @State private var sensor = CompassSensor()

    var body: some View {
        Form {
            Section {
                if let bearing = sensor.bearing {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 72, weight: .bold))
                            .foregroundStyle(.red)
                            .rotationEffect(.degrees(-bearing.degrees))
                            .padding(12)
                            .accessibilityHidden(true)
                        Text(verbatim: "\(app.decimal(bearing.degrees.rounded().truncatingRemainder(dividingBy: 360)))°")
                            .font(.largeTitle.bold().monospacedDigit())
                            .accessibilityIdentifier("compass.bearing")
                        Text(app.direction(bearing.sector)).font(.title.bold())
                        Text(bearing.isTrue ? app.text("From true north", table: "Compass") : app.text("From magnetic north", table: "Compass"))
                            .font(.headline)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    LabeledContent(app.text("Direction accuracy", table: "Compass"), value: "±\(app.decimal(bearing.accuracy))°")
                }
                if sensor.bearing?.isPoor != false {
                    Label(app.text("The compass is not accurate now. Move away from metal and magnets. Then move the iPhone in a figure eight.", table: "Compass"),
                          systemImage: "exclamationmark.triangle")
                }
            } footer: {
                Text(app.text("The arrow points to north. The number is the direction of the top of the screen. Hold the iPhone flat.", table: "Compass"))
            }
            Section {
                if let location = sensor.location {
                    LabeledContent(app.text("Latitude"), value: app.decimal(location.coordinate.latitude, fraction: 5 ... 5) + "°")
                    LabeledContent(app.text("Longitude"), value: app.decimal(location.coordinate.longitude, fraction: 5 ... 5) + "°")
                    LabeledContent(app.text("Position accuracy", table: "Compass"),
                                   value: app.text("±\(app.decimal(location.horizontalAccuracy)) m", table: "Compass"))
                    LabeledContent(app.text("Time of the position", table: "Compass"),
                                   value: location.timestamp.formatted(.dateTime.day().month().hour().minute().second().locale(app.locale)))
                } else if sensor.isDenied {
                    Text(app.text("Location access is off. The compass still shows magnetic north. Coordinates and true north need location access.", table: "Compass"))
                        .accessibilityIdentifier("compass.denied")
                    Button(app.text("Open iPhone settings", table: "Compass")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                } else {
                    Label(app.text("Looking for your position. This can take longer indoors. Do not leave a safe place for it.", table: "Compass"), systemImage: "location.magnifyingglass")
                }
            } footer: {
                Text(app.text("The app does not save or send the position. The position does not change your current country.", table: "Compass"))
            }
            Section { VisualizationDisclosure(scene: .compass) }
        }
        .navigationTitle(app.text("Compass", table: "Compass"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible(start: sensor.start, stop: sensor.stop)
        // The search for a position continues without a direction.
        .keepsAwake(while: sensor.isRunning)
    }
}

extension AppLocale {
    /// 0 is north, 1 is northeast and 7 is northwest.
    func direction(_ sector: Int) -> String {
        switch sector {
        case 1: text("Northeast", table: "Compass")
        case 2: text("East", table: "Compass")
        case 3: text("Southeast", table: "Compass")
        case 4: text("South", table: "Compass")
        case 5: text("Southwest", table: "Compass")
        case 6: text("West", table: "Compass")
        case 7: text("Northwest", table: "Compass")
        default: text("North", table: "Compass")
        }
    }
}
