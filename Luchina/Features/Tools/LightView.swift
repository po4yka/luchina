import SwiftUI

extension Tool {
    static let light = Tool(
        id: "light",
        symbol: "flashlight.on.fill",
        title: { $0.text("Flashlight", table: "Light") },
        detail: { $0.text("Steady light and SOS signal", table: "Light") },
        isAvailable: { SignalLight.isAvailable },
        screen: { AnyView(LightView()) }
    )
}

struct LightView: View {
    @Environment(\.appLocale) private var app
    @State private var light = SignalLight()
    @State private var showError = false

    var body: some View {
        Form {
            Section {
                toggle(app.text("Steady light", table: "Light"), symbol: "flashlight.on.fill", signal: .steady)
                    .accessibilityIdentifier("light.steady")
            } footer: {
                Text(app.text("The light turns off when you leave this screen or the app. The screen stays on while the light is on.", table: "Light"))
            }
            Section {
                toggle(app.text("SOS signal", table: "Light"), symbol: "light.beacon.max.fill", signal: .sos)
                    .accessibilityIdentifier("light.sos")
            } footer: {
                Text(app.text("The light repeats three short, three long and three short flashes until you stop it. It does not send a message or call for help.", table: "Light"))
            }
        }
        .navigationTitle(app.text("Flashlight", table: "Light"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .managesLight(light)
        .onChange(of: light.failed) { _, failed in
            if failed { showError = true }
        }
        .alert(app.text("Flashlight", table: "Light"), isPresented: $showError) {
            Button(app.text("OK")) {}
        } message: {
            Text(app.text("Could not control the light. Close other apps that use the camera, let the iPhone cool down and try again.", table: "Light"))
        }
    }

    private func toggle(_ title: String, symbol: String, signal: SignalLight.Signal) -> some View {
        Toggle(isOn: Binding {
            light.signal == signal
        } set: { on in
            if on { light.start(signal) } else { light.stop() }
            // A second failure in a row does not change the observed value.
            showError = light.failed
        }) {
            Label(title, systemImage: symbol)
        }
        .frame(minHeight: 44)
    }
}
