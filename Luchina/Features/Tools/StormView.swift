import SwiftUI

extension Tool {
    static let storm = Tool(
        id: "storm",
        symbol: "cloud.bolt.fill",
        title: { $0.text("Distance to a storm", table: "Storm") },
        detail: { $0.text("Time between lightning and thunder", table: "Storm") },
        screen: { AnyView(StormView()) }
    )
}

struct StormView: View {
    /// The core rejects a longer delay.
    private static let limit = Duration.seconds(120)

    @Environment(\.appLocale) private var app
    @State private var flash: ContinuousClock.Instant?
    @State private var delay: Double?
    @State private var timedOut = false

    var body: some View {
        ScrollViewReader { proxy in
            Form {
                Section {
                    Label(app.text("No distance is safe. If you hear thunder, lightning can strike you. Go into a substantial building or a closed vehicle with a metal roof.", table: "Storm"),
                          systemImage: "exclamationmark.triangle.fill")
                        .accessibilityIdentifier("storm.warning")
                }
                Section {
                    Button {
                        if let flash {
                            let elapsed = (ContinuousClock.now - flash) / .seconds(1)
                            delay = elapsed
                            timedOut = stormDistance(seconds: elapsed) == nil
                            self.flash = nil
                        } else {
                            delay = nil
                            timedOut = false
                            flash = .now
                        }
                    } label: {
                        LargeActionLabel(title: flash == nil ? app.text("I see lightning", table: "Storm") : app.text("I hear thunder", table: "Storm"),
                                         symbol: flash == nil ? "bolt.fill" : "ear.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("storm.toggle")
                }
                Section {
                    if let flash {
                        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
                            LabeledContent(app.text("Delay", table: "Storm"), value: seconds((ContinuousClock.now - flash) / .seconds(1)))
                                .monospacedDigit()
                        }
                        Button(app.text("Cancel")) { self.flash = nil }
                    }
                    if let delay, let distance = stormDistance(seconds: delay) {
                        LabeledContent(app.text("Delay", table: "Storm"), value: seconds(delay))
                        LabeledContent(app.text("Estimated distance", table: "Storm"),
                                       value: app.text("about \(app.decimal(distance, fraction: 1 ... 1)) km", table: "Storm"))
                            .font(.headline)
                            .accessibilityIdentifier("storm.distance")
                            .id("distance")
                    }
                    if timedOut {
                        Text(app.text("No thunder was recorded in two minutes. This does not mean that the storm is far away.", table: "Storm"))
                    }
                } footer: {
                    Text(app.text("Tap when you see the flash and again when you hear its thunder. The estimate uses a speed of sound of 343 m/s. Temperature, wind and your reaction time change the result.", table: "Storm"))
                }
                Section {
                    let _ = PackageStore.shared.guideRevision
                    if let guide = Guide.catalog(app).first(where: { $0.id == "lightning" }) {
                        NavigationLink { GuideView(guide: guide) } label: {
                            Label(guide.title, systemImage: guide.icon)
                        }
                        .accessibilityIdentifier("storm.lightning")
                    }
                }
            }
            // With large text, the result is below the screen.
            .onChange(of: delay) { _, new in if new != nil { proxy.scrollTo("distance") } }
        }
        .navigationTitle(app.text("Distance to a storm", table: "Storm"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .runsWhileVisible { flash = nil }
        .keepsAwake(while: flash != nil)
        .task(id: flash) {
            guard flash != nil else { return }
            try? await Task.sleep(for: Self.limit)
            if !Task.isCancelled { flash = nil; timedOut = true }
        }
    }

    private func seconds(_ value: Double) -> String {
        app.text("\(app.decimal(value, fraction: 1 ... 1)) s", table: "Storm")
    }
}
