import SwiftUI

extension Tool {
    static let whistle = Tool(
        id: "whistle",
        symbol: "speaker.wave.3.fill",
        title: { $0.text("Whistle", table: "Whistle") },
        detail: { $0.text("Loud signal that attracts attention", table: "Whistle") },
        screen: { AnyView(WhistleView()) }
    )
}

struct WhistleView: View {
    @Environment(\.appLocale) private var app
    @AppStorage("whistleWarningAccepted") private var accepted = false
    @State var sound = SignalSound()
    @State private var warning = false

    var body: some View {
        Form {
            SoundProblem(sound: sound)
            Section {
                Button {
                    if sound.isPlaying { sound.stop() } else if accepted { sound.start(SignalSound.whistle) } else { warning = true }
                } label: {
                    LargeActionLabel(title: sound.isPlaying ? app.text("Stop the whistle", table: "Whistle") : app.text("Start the whistle", table: "Whistle"),
                                     symbol: sound.isPlaying ? "stop.fill" : "speaker.wave.3.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(sound.isPlaying ? .red : .blue)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .accessibilityIdentifier("whistle.toggle")
            }
            Section {
                LowVolumeWarning(sound: sound)
            } footer: {
                Text(app.text("Three blasts repeat until you stop them, also in silent mode. The sound stops when you leave this screen or the app. It does not send a message or call for help.", table: "Whistle"))
            }
            Section {
                Label(app.text("Do not hold the iPhone near your ear or another person's ear. The sound can damage hearing.", table: "Whistle"),
                      systemImage: "ear.trianglebadge.exclamationmark")
            }
        }
        .navigationTitle(app.text("Whistle", table: "Whistle"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton { sound.stop() } } }
        .managesSound(sound)
        .alert(app.text("The whistle is very loud", table: "Whistle"), isPresented: $warning) {
            Button(app.text("Start the whistle", table: "Whistle")) {
                accepted = true
                sound.start(SignalSound.whistle)
            }
            Button(app.text("Cancel"), role: .cancel) {}
        } message: {
            Text(app.text("Do not hold the iPhone near your ear or another person's ear. The sound can damage hearing.", table: "Whistle"))
        }
    }
}
