import AVFoundation
import SwiftUI

struct Guide: Identifiable {
    let title: String
    let icon: String
    let keywords: String
    let steps: [String]
    var id: String { title }
    var source: URL?

    static func catalog(_ preferences: AppLocale) -> [Guide] {
        let app = preferences.guides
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
        let resources = app.resources
        guard let source = resources.emergencySource,
              let steps = resources.instructions?[app.language.rawValue] else { return nil }
        let contacts = resources.contacts.map { "\($0.number) \($0.service.title(app))" }
        let terms = app.text("fire accident police ambulance rescue help injury bleeding breathing gas")
        return Guide(title: app.text("Emergency call · \(app.regionName(app.region))"), icon: "phone.fill",
                     keywords: (contacts + [terms]).joined(separator: " "), steps: steps, source: source)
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
            Section {
                if app.guides.language != app.language {
                    LabeledContent(app.text("Guide language"), value: app.guides.language.nativeName)
                }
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
            } header: {
                Text(app.text("Offline guides"))
            }
        }
        .searchable(text: $query, prompt: Text(app.text("Search guides")))
    }
}

struct EmergencyCall: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        let contacts = app.resources.contacts
        if contacts.isEmpty {
            DetailLabel(title: app.regionName(app.region), detail: app.text("No verified emergency number for this region. Only general guides are available."), symbol: "info.circle", color: .secondary)
        }
        ForEach(contacts) { contact in
            if let url = URL(string: "tel:\(contact.number)") {
                Link(destination: url) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: "phone.fill").foregroundStyle(.red)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.text("Call \(contact.number)")).font(.headline).foregroundStyle(Color.primary)
                            Text("\(contact.service.title(app)) · \(app.regionName(app.region))")
                                .font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.text("Call \(contact.number) · \(contact.service.title(app)) · \(app.regionName(app.region))"))
            }
        }
    }
}

struct GuideView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let guide: Guide
    @State private var step = 0
    @State private var speaker = AVSpeechSynthesizer()
    @AccessibilityFocusState private var reading: Bool

    var body: some View {
        VStack(spacing: 0) {
            instructions
            stepControls
        }
        .id(step)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(app.text("Step \(step + 1) of \(guide.steps.count)"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: step) {
            speaker.stopSpeaking(at: .immediate)
            reading = true
        }
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
    }

    private var instructions: some View {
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
                    speech.voice = AVSpeechSynthesisVoice(language: app.guides.language.voice)
                    speaker.speak(speech)
                }
            } footer: {
                if let source = guide.source {
                    VStack(alignment: .leading, spacing: 4) {
                        Link(app.text("Source · \(app.regionName(app.region)) (online)"), destination: source)
                            .frame(minHeight: 44)
                        if let date = RegionalCatalog.bundled?.checked {
                            Text(app.text("Checked on \(date). Luchina summary · GPL-3.0-or-later."))
                        }
                    }
                } else {
                    Text(app.text("Luchina guide · GPL-3.0-or-later · 2026-12-25"))
                }
            }
        }
    }

    private var stepControls: some View {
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
}
