import SwiftUI

extension Tool {
    static let morse = Tool(
        id: "morse",
        symbol: "ellipsis.message",
        title: { $0.text("Morse code", table: "Morse") },
        detail: { $0.text("Send text by light and sound", table: "Morse") },
        screen: { AnyView(MorseView()) }
    )
}

/// Sends the same pulses to the light and the speaker.
@MainActor @Observable
final class MorseSignal {
    /// The dot gives at most two flashes per second. See SignalLight.Signal.sos.
    static let unit = Duration.milliseconds(250)

    let sound: SignalSound
    private var light: SignalLight?
    @ObservationIgnored private let setTorch: @MainActor (Bool) throws -> Void
    @ObservationIgnored private let sleep: @MainActor (Duration) async throws -> Void

    var isSending: Bool { light?.signal != nil }
    var lightFailed: Bool { light?.failed == true }

    init(setTorch: @escaping @MainActor (Bool) throws -> Void = SignalLight.setTorch,
         sound: SignalSound = SignalSound(),
         sleep: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0, tolerance: .zero) })
    {
        self.setTorch = setTorch
        self.sound = sound
        self.sleep = sleep
    }

    func start(_ pulses: [MorsePulse], usesLight: Bool, usesSound: Bool) {
        stop()
        light = nil
        guard !pulses.isEmpty, usesLight || usesSound else { return }
        if usesSound {
            sound.start(SignalSound.tone, audible: false)
            guard sound.isPlaying else { return }
        }
        let light = SignalLight(setLight: { [setTorch, sound] on in
            do {
                if usesLight { try setTorch(on) }
                sound.setAudible(on)
            } catch {
                sound.stop()
                throw error
            }
        }, sleep: sleep)
        self.light = light
        light.start(.repeating(pulses.map { .init(on: $0.on, duration: Self.unit * Int($0.units)) }))
    }

    func stop() {
        light?.stop()
        sound.stop()
    }
}

struct MorseView: View {
    @Environment(\.appLocale) private var app
    @State var signal = MorseSignal()
    @State private var text = ""
    @State private var usesLight = SignalLight.isAvailable
    @State private var usesSound = true
    @FocusState private var editing: Bool

    /// Shows the code point of a character that has no visible form.
    static func visible(_ character: String) -> String {
        guard let scalar = character.unicodeScalars.first, scalar.properties.isDefaultIgnorableCodePoint else { return character }
        return "U+" + String(scalar.value, radix: 16, uppercase: true)
    }

    var body: some View {
        // A keyboard can enter an accent as a separate character.
        let code = morse(text: text.precomposedStringWithCanonicalMapping)
        let unsupported = code.unsupported.map(Self.visible).joined(separator: " ")
        Form {
            SoundProblem(sound: signal.sound)
            if signal.lightFailed {
                Label(app.text("Could not control the light. Close other apps that use the camera, let the iPhone cool down and try again.", table: "Light"),
                      systemImage: "exclamationmark.triangle")
            }
            Section {
                EntryField(title: app.text("Text", table: "Morse"), prompt: "SOS", text: $text, fieldID: "morse.text")
                    .focused($editing)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.characters)
                    .disabled(signal.isSending)
                if !unsupported.isEmpty {
                    Label(app.text("No code for: \(unsupported). Change these characters to send the text.", table: "Morse"),
                          systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("morse.unsupported")
                }
                if !code.code.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(app.text("Code", table: "Morse")).font(.subheadline).foregroundStyle(.secondary)
                        Text(verbatim: code.code.replacing(".", with: "·").replacing("-", with: "−"))
                            .font(.title3.monospaced())
                            .textSelection(.enabled)
                            .accessibilityIdentifier("morse.code")
                    }.accessibilityElement(children: .combine)
                }
            } footer: {
                Text(app.text("Use Latin letters A–Z, É, digits and common punctuation. This is the international code.", table: "Morse"))
            }
            Section {
                if SignalLight.isAvailable {
                    Toggle(app.text("Light", table: "Morse"), isOn: $usesLight)
                }
                Toggle(app.text("Sound", table: "Morse"), isOn: $usesSound)
                    .accessibilityIdentifier("morse.sound")
            }.disabled(signal.isSending)
            Section {
                Button {
                    editing = false
                    if signal.isSending { signal.stop() } else { signal.start(code.pulses, usesLight: usesLight, usesSound: usesSound) }
                } label: {
                    Label(signal.isSending ? app.text("Stop", table: "Morse") : app.text("Send", table: "Morse"),
                          systemImage: signal.isSending ? "stop.fill" : "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .disabled(!signal.isSending && (code.pulses.isEmpty || !(usesLight || usesSound)))
                .accessibilityIdentifier("morse.send")
            } footer: {
                Text(app.text("The text repeats until you stop it. The signal stops when you leave this screen or the app. It does not send a message or call for help.", table: "Morse"))
            }
        }
        .navigationTitle(app.text("Morse code", table: "Morse"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .managesSound(signal.sound)
        .runsWhileVisible { signal.stop() }
        .keepsAwake(while: signal.isSending)
        // An interruption of the sound also stops the light. A second stop would hide a failure of the light.
        .onChange(of: signal.sound.isPlaying) {
            if !signal.sound.isPlaying, usesSound, signal.isSending { signal.stop() }
        }
    }
}
