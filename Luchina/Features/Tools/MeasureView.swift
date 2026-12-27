import CoreMotion
import SwiftUI

extension Tool {
    static let measure = Tool(
        id: "measure",
        symbol: "angle",
        title: { $0.text("Height and slope", table: "Measure") },
        detail: { $0.text("Estimate a height or an angle", table: "Measure") },
        isAvailable: { TiltSensor.isAvailable },
        screen: { AnyView(MeasureView()) }
    )
}

/// Measures the angle between the long edge of the iPhone and the horizon.
@MainActor @Observable
final class TiltSensor {
    private(set) var degrees: Double?
    @ObservationIgnored private let manager = CMMotionManager()

    static let isAvailable = SensorSimulation.mode != nil || CMMotionManager().isDeviceMotionAvailable

    /// Gravity is −1 g along the long edge when the iPhone stands upright. The angle is positive if the top points up.
    nonisolated static func degrees(gravityY: Double) -> Double {
        asin(max(-1, min(1, -gravityY))) * 180 / .pi
    }

    func start() {
        if SensorSimulation.mode != nil { degrees = 12.3; return }
        manager.deviceMotionUpdateInterval = 0.1
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            let angle = motion.map { Self.degrees(gravityY: $0.gravity.y) }
            MainActor.assumeIsolated {
                // An update can arrive after stop().
                guard let self, self.manager.isDeviceMotionActive else { return }
                self.degrees = angle
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        degrees = nil
    }
}

struct MeasureView: View {
    @Environment(\.appLocale) private var app
    @State private var sensor = TiltSensor()
    @State private var slope = false
    @State private var distance = ""
    @State private var base: Double?
    @State private var top: Double?

    var body: some View {
        Form {
            Picker(app.text("Measurement", table: "Measure"), selection: $slope) {
                Text(app.text("Height", table: "Measure")).tag(false)
                Text(app.text("Slope", table: "Measure")).tag(true)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("measure.mode")
            if slope { slopeSection } else { heightSections }
            if !slope { Section { VisualizationDisclosure(scene: .height) } }
        }
        .navigationTitle(app.text("Height and slope", table: "Measure"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible(start: sensor.start, stop: sensor.stop)
        .keepsAwake(while: sensor.degrees != nil)
    }

    private func angle(_ degrees: Double?) -> String {
        degrees.map { app.decimal($0, fraction: 1 ... 1) + "°" } ?? "–"
    }

    private var slopeSection: some View {
        Section {
            Text(angle(sensor.degrees.map(abs))).font(.largeTitle.bold().monospacedDigit())
                .accessibilityIdentifier("measure.slope")
            if let degrees = sensor.degrees {
                // The core gives no value above 80°, which is 567 %.
                LabeledContent(app.text("Rise per horizontal distance", table: "Measure"),
                               value: slopePercent(degrees: degrees).map { app.decimal($0) + " %" } ?? "> 567 %")
            }
            LabeledContent(app.text("Possible error", table: "Measure"), value: "±1°")
        } footer: {
            Text(app.text("Put the long edge of the iPhone on the surface and point its top up the slope. A case or a rough surface increases the error. Do not use the angle to decide that a slope is safe.", table: "Measure"))
        }
    }

    @ViewBuilder private var heightSections: some View {
        Section {
            EntryField(title: app.text("Distance to the object, m", table: "Measure"), prompt: "20", text: $distance,
                       keyboard: .decimalPad, fieldID: "measure.distance")
            LabeledContent(app.text("Current angle", table: "Measure")) { Text(angle(sensor.degrees)).monospacedDigit() }
            sight(app.text("Record the base", table: "Measure"), value: $base, id: "measure.base")
            sight(app.text("Record the top", table: "Measure"), value: $top, id: "measure.top")
        } footer: {
            Text(app.text("Measure the horizontal distance. Look along the long edge of the iPhone, with its top toward the object. Aim at the base and record it. Stay in the same place, aim at the top and record it.", table: "Measure"))
        }
        if let base, let top, !distance.isEmpty {
            Section {
                if let height = objectHeight(distance: distance.number(in: app.locale) ?? 0, base: base, top: top) {
                    LabeledContent(app.text("Estimated height", table: "Measure"),
                                   value: app.text("\(app.decimal(height.metres, fraction: 1 ... 1)) m", table: "Measure"))
                        .font(.headline)
                    LabeledContent(app.text("Possible range", table: "Measure"),
                                   value: app.text("\(app.decimal(height.low, fraction: 1 ... 1))–\(app.decimal(height.high, fraction: 1 ... 1)) m", table: "Measure"))
                } else {
                    Label(app.text("Could not estimate the height. Enter a distance above zero. The top must be higher than the base. Move back if an angle is steeper than 80°.", table: "Measure"),
                          systemImage: "exclamationmark.triangle")
                }
            } footer: {
                Text(app.text("The range assumes an error of 5 percent in the distance and 1° in each angle.", table: "Measure"))
            }
        }
    }

    private func sight(_ title: String, value: Binding<Double?>, id: String) -> some View {
        Button { value.wrappedValue = sensor.degrees } label: {
            LabeledContent(title) { Text(angle(value.wrappedValue)).monospacedDigit() }.frame(minHeight: 44)
        }
        .disabled(sensor.degrees == nil)
        .accessibilityIdentifier(id)
    }
}
