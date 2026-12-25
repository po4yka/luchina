import AVFoundation
import SwiftUI

struct Guide: Identifiable {
    let title: String
    let icon: String
    let keywords: String
    let steps: [String]
    var id: String { title }
    var source: URL?

    static func catalog(_ app: AppLocale) -> [Guide] {
        var cards: [Guide] = []
        if let emergency = emergencyGuide(app) { cards.append(emergency) }
        return cards + [
            Guide(title: app.text("Agree on a meeting point"), icon: "mappin.and.ellipse", keywords: app.text("family contact offline no internet"),
                  steps: [
                      app.text("In Family, add a meeting point and a landmark. Agree on a second meeting point."),
                      app.text("Write down your check-in time. Include the time zone and a contact in another region."),
                      app.text("Decide how long to wait and what to do if someone misses a check-in. Give everyone a copy of the plan."),
                  ]),
            Guide(title: app.text("Share your status"), icon: "message.fill", keywords: app.text("sms message family check-in text"),
                  steps: [
                      app.text("In Now, choose your status. Add a location if you want and save the entry. Only you can see it."),
                      app.text("In Family, tap Prepare SMS. Check the text, select a recipient and confirm."),
                      app.text("Wait for a reply to confirm receipt. The app cannot verify delivery."),
                  ]),
        ]
    }

    private static func emergencyGuide(_ app: AppLocale) -> Guide? {
        guard let source = app.resources.emergencySource, let number = app.resources.emergencyNumber else { return nil }
        let steps: [String]
        switch app.resources {
        case .general: return nil
        case .georgia:
            steps = [
                app.text("In Georgia, call 112 if you need urgent help from police, rescue or medical services. Mobile calls require network coverage."),
                app.text("Explain what happened. Speak clearly and answer the operator’s questions."),
            ]
        case .russia:
            steps = [
                app.text("In Russia, call 112 in an emergency."),
                app.text("Give your name. Describe what happened and where. Answer the operator’s questions."),
            ]
        }
        return Guide(title: app.text("Emergency call · \(app.regionName(app.region))"), icon: "phone.fill",
                     keywords: number + " " + app.text("fire accident police ambulance rescue help injury bleeding breathing gas"),
                     steps: steps, source: source)
    }

    static func matching(_ text: String, in app: AppLocale) -> [Guide] {
        let terms = text.lowercased().split { !$0.isLetter && !$0.isNumber }
        return catalog(app).filter { card in
            let content = ([card.title, card.keywords] + card.steps).joined(separator: " ").lowercased()
            return terms.allSatisfy { content.contains($0) }
        }
    }
}

struct KnowledgeView: View {
    @Environment(\.appLocale) private var app
    @State private var query = ""
    var body: some View {
        List {
            EmergencyCall()
            Section(app.text("Offline guides")) {
                let cards = Guide.matching(query, in: app)
                if cards.isEmpty {
                    ContentUnavailableView(app.text("No results"), systemImage: "magnifyingglass",
                                           description: Text(app.text("Try another word. This set has no medical instructions.")))
                }
                ForEach(cards) { guide in
                    NavigationLink {
                        GuideView(guide: guide)
                    } label: {
                        DetailLabel(title: guide.title, detail: app.text("Steps — \(guide.steps.count)"), symbol: guide.icon,
                                    color: guide.source != nil ? .red : .blue)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: Text(app.text("Search guides")))
    }
}

struct EmergencyCall: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        if let number = app.resources.emergencyNumber, let url = URL(string: "tel:\(number)") {
            Link(destination: url) {
                Label {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(app.text("Call \(number)")).font(.headline).foregroundStyle(.red)
                        Text(app.text("Emergency services · \(app.regionName(app.region))")).font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
                    }
                } icon: {
                    Image(systemName: "phone.fill").foregroundStyle(.red)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .multilineTextAlignment(.leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(app.text("Call \(number) · \(app.regionName(app.region))"))
        } else {
            DetailLabel(title: app.regionName(app.region), detail: app.text("No verified emergency number for this region. Only general guides are available."), symbol: "info.circle", color: .secondary)
        }
    }
}

private struct GuideView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let guide: Guide
    @State private var step = 0
    @State private var speaker = AVSpeechSynthesizer()
    @AccessibilityFocusState private var reading: Bool

    var body: some View {
        List {
            EmergencyCall()
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text(guide.title).font(.headline).foregroundStyle(.secondary)
                    ProgressView(value: Double(step + 1), total: Double(guide.steps.count))
                        .accessibilityHidden(true)
                    Text(guide.steps[step]).font(.title2.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(app.text("Step \(step + 1) of \(guide.steps.count). \(guide.steps[step])"))
                        .accessibilityFocused($reading)
                }
                .padding(.vertical, 8)
                Button(app.text("Read aloud"), systemImage: "speaker.wave.2.fill") {
                    speaker.stopSpeaking(at: .immediate)
                    let speech = AVSpeechUtterance(string: guide.steps[step])
                    speech.voice = AVSpeechSynthesisVoice(language: app.language.voice)
                    speaker.speak(speech)
                }
            } footer: {
                if let source = guide.source {
                    VStack(alignment: .leading, spacing: 4) {
                        Link(app.text("Source · \(app.regionName(app.region)) (online)"), destination: source)
                            .frame(minHeight: 44)
                        Text(app.text("Checked on 2026-12-25. Luchina summary · MIT."))
                    }
                } else {
                    Text(app.text("Luchina guide · MIT · 2026-12-25"))
                }
            }
        }
        .id(step)
        .navigationTitle(app.text("Step \(step + 1) of \(guide.steps.count)"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            GlassEffectContainer {
                HStack {
                    if step > 0 {
                        Button(app.text("Back"), systemImage: "chevron.backward") { step -= 1 }
                            .labelStyle(.iconOnly).buttonStyle(.glass)
                            .accessibilityLabel(app.text("Previous step"))
                    }
                    Spacer()
                    Button(step == guide.steps.count - 1 ? app.text("Done") : app.text("Next")) {
                        if step == guide.steps.count - 1 { dismiss() } else { step += 1 }
                    }.buttonStyle(.glassProminent)
                }
            }
            .controlSize(.large)
            .padding(.horizontal).padding(.vertical, 8)
        }
        .onChange(of: step) {
            speaker.stopSpeaking(at: .immediate)
            reading = true
        }
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
    }
}
