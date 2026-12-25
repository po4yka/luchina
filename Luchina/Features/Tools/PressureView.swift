import CoreMotion
import SwiftUI

extension Tool {
    static let pressure = Tool(
        id: "pressure",
        symbol: "barometer",
        title: { $0.text("Pressure", table: "Pressure") },
        detail: { $0.text("Air pressure, its change and altitude", table: "Pressure") },
        isAvailable: { PressureSensor.isAvailable },
        screen: { AnyView(PressureView()) }
    )
}

/// Keeps one reading for each 10 minutes of the last 24 hours. The readings have no position.
struct PressureLog {
    static let key = "pressureReadings"
    let defaults: UserDefaults

    func readings(at now: Date) -> [PressureReading] {
        // A clock change can put a reading in the future.
        (defaults.array(forKey: Self.key) as? [[Double]] ?? []).compactMap { entry in
            guard entry.count == 2, (0 ... 86400).contains(now.timeIntervalSince1970 - entry[0]) else { return nil }
            return PressureReading(time: entry[0], hpa: entry[1])
        }
    }

    func add(_ hpa: Double, at now: Date) {
        var readings = readings(at: now)
        if let last = readings.last, now.timeIntervalSince1970 - last.time < 600 { return }
        readings.append(PressureReading(time: now.timeIntervalSince1970, hpa: hpa))
        defaults.set(readings.map { [$0.time, $0.hpa] }, forKey: Self.key)
    }

    func clear() { defaults.removeObject(forKey: Self.key) }
}

@MainActor @Observable
final class PressureSensor {
    enum Problem {
        case denied, failed
    }

    private(set) var hpa: Double?
    private(set) var change: PressureChange?
    private(set) var problem: Problem?
    @ObservationIgnored private var altimeter: CMAltimeter?
    @ObservationIgnored private let log: PressureLog

    static var isAvailable: Bool { SensorSimulation.mode != nil || CMAltimeter.isRelativeAltitudeAvailable() }

    init(log: PressureLog = PressureLog(defaults: .standard)) {
        self.log = log
    }

    func start() {
        change = pressureChange(readings: log.readings(at: .now))
        if let mode = SensorSimulation.mode {
            if mode == "denied" { problem = .denied; return }
            log.clear()
            log.add(1012.4, at: .now.addingTimeInterval(-10800))
            record(1008.1, at: .now)
            return
        }
        guard altimeter == nil else { return }
        problem = nil
        if [.denied, .restricted].contains(CMAltimeter.authorizationStatus()) { problem = .denied; return }
        let altimeter = CMAltimeter()
        self.altimeter = altimeter
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
            let hpa = data.map { $0.pressure.doubleValue * 10 }
            MainActor.assumeIsolated {
                // An update can arrive after stop().
                guard let self, self.altimeter != nil else { return }
                if let hpa { self.record(hpa, at: .now) } else { self.fail() }
            }
        }
    }

    func stop() {
        altimeter?.stopRelativeAltitudeUpdates()
        altimeter = nil
        hpa = nil
    }

    func record(_ hpa: Double, at now: Date) {
        problem = nil
        self.hpa = hpa
        log.add(hpa, at: now)
        change = pressureChange(readings: log.readings(at: now) + [PressureReading(time: now.timeIntervalSince1970, hpa: hpa)])
    }

    func clear() {
        log.clear()
        change = nil
    }

    private func fail() {
        stop()
        problem = [.denied, .restricted].contains(CMAltimeter.authorizationStatus()) ? .denied : .failed
    }
}

struct PressureView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.openURL) private var openURL
    @State private var sensor = PressureSensor()
    @State private var seaLevel = ""

    var body: some View {
        Form {
            Section {
                if let hpa = sensor.hpa {
                    Text(app.text("\(app.decimal(hpa, fraction: 1 ... 1)) hPa", table: "Pressure"))
                        .font(.largeTitle.bold().monospacedDigit())
                        .accessibilityIdentifier("pressure.value")
                } else if sensor.problem == .denied {
                    Text(app.text("Motion & Fitness access is off, so the app cannot read the pressure. Recorded changes stay here. The other tools still work.", table: "Pressure"))
                        .accessibilityIdentifier("pressure.denied")
                    Button(app.text("Open iPhone settings", table: "Compass")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                } else if sensor.problem == .failed {
                    Label(app.text("Could not read the pressure. Close this screen and try again.", table: "Pressure"), systemImage: "exclamationmark.triangle")
                } else {
                    Text(app.text("Waiting for the sensor", table: "Pressure"))
                }
            }
            Section {
                if let change = sensor.change {
                    let difference = change.hpa.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)).locale(app.locale))
                    LabeledContent(app.text("Recorded change", table: "Pressure"), value: app.text("\(difference) hPa", table: "Pressure"))
                    LabeledContent(app.text("First reading", table: "Pressure"), value: app.timestamp(Date(timeIntervalSince1970: change.from)))
                    LabeledContent(app.text("Last reading", table: "Pressure"), value: app.timestamp(Date(timeIntervalSince1970: change.to)))
                    Text(meaning(change.trend)).accessibilityIdentifier("pressure.trend")
                    Button(app.text("Delete the readings", table: "Pressure"), role: .destructive) { sensor.clear() }
                } else {
                    Text(app.text("No change recorded yet. Keep this screen open for 10 minutes or open it again later.", table: "Pressure"))
                }
            } footer: {
                Text(app.text("The app records the pressure only while this screen is open. It compares the readings of the last 24 hours and keeps them on this iPhone. The pressure also changes when you go up or down.", table: "Pressure"))
            }
            Section {
                EntryField(title: app.text("Pressure at sea level, hPa", table: "Pressure"), prompt: app.decimal(1013.25, fraction: 0 ... 2),
                           text: $seaLevel, keyboard: .decimalPad, fieldID: "pressure.sea")
                if let hpa = sensor.hpa {
                    if let altitude = pressureAltitude(hpa: hpa, seaLevelHpa: seaLevel.isEmpty ? 1013.25 : seaLevel.number(in: app.locale) ?? 0) {
                        LabeledContent(app.text("Estimated altitude", table: "Pressure"),
                                       value: app.text("\(app.decimal(altitude)) m", table: "Pressure"))
                    } else {
                        Text(app.text("Enter a pressure from 870 to 1085 hPa.", table: "Pressure"))
                    }
                }
            } footer: {
                Text(app.text("Enter the value from a local weather report. An empty field uses the standard value, and the altitude can be wrong by more than 100 m. An error of 1 hPa changes the altitude by about 8 m.", table: "Pressure"))
            }
        }
        .navigationTitle(app.text("Pressure", table: "Pressure"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible(start: sensor.start, stop: sensor.stop)
        .keepsAwake(while: sensor.hpa != nil)
    }

    private func meaning(_ trend: PressureTrend) -> String {
        switch trend {
        case .falling: app.text("The pressure fell. The weather can change. This is not a forecast.", table: "Pressure")
        case .rising: app.text("The pressure rose. This is not a forecast.", table: "Pressure")
        case .steady: app.text("No clear change. This is not a forecast.", table: "Pressure")
        }
    }
}
