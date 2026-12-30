import SwiftUI

/// Support lines below the emergency numbers. The color and the header keep them apart from an emergency call.
struct HelplineSection: View {
    @Environment(\.appLocale) private var app
    let guide: String

    var body: some View {
        if GuideTopics.membership[guide]?.contains(.violence) == true || RegionalCatalog.bundled?.helplineGuides.contains(guide) == true {
            let lines = app.resources.helplines(for: guide)
            Section {
                if lines.isEmpty {
                    DetailLabel(title: app.regionName(app.region), detail: app.text("No verified helpline for this region.", table: "Helplines"), symbol: "info.circle", color: .secondary)
                        .accessibilityIdentifier("guide.helpline.none")
                }
                ForEach(lines) { line in
                    let details = line.details(app)
                    // VoiceOver makes a pause at a comma, but not at each line break.
                    let spokenDetails = details.replacingOccurrences(of: "\n", with: ", ")
                    if let url = URL(string: "tel:\(line.digits)") {
                        Link(destination: url) {
                            // A list wraps a `Label` around its icon at large text sizes and indents each line of the details.
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Image(systemName: "phone").foregroundStyle(.blue)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(app.text("Call \(line.number)")).foregroundStyle(Color.primary)
                                    Text(details).font(.subheadline).foregroundStyle(Color(uiColor: .secondaryLabel))
                                }
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(app.text("Call the helpline \(line.spoken) · \(spokenDetails) · \(app.regionName(app.region))", table: "Helplines"))
                        .accessibilityIdentifier("guide.helpline.\(line.digits)")
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Link(app.text("Source · \(line.host) (online)"), destination: line.source).frame(minHeight: 44)
                        Text(app.text("\(app.regionName(app.region)) · Checked on \(line.checked)", table: "Guides")).foregroundStyle(.secondary)
                    }
                    .font(.footnote)
                }
            } header: {
                Text(app.text("Helplines", table: "Helplines"))
            } footer: {
                if !lines.isEmpty { Text(app.text("These are not emergency numbers. If you are in danger, call the emergency services first.", table: "Helplines")) }
            }
        }
    }
}

/// These are instructions for a separate service. Do not open a message, dial or share a location.
struct TextServiceSection: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        Section {
            if let service = RegionalCatalog.bundled?.nonVoice?[app.region],
               let text = service.text[app.guides.language.rawValue] {
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.regionName(app.region)).font(.headline)
                    Text(verbatim: text).fixedSize(horizontal: false, vertical: true)
                    let host = service.source.host ?? ""
                    Link(app.text("Source · \(host) (online)"), destination: service.source)
                        .frame(minHeight: 44)
                    if let instructions = service.instructions {
                        let page = host + instructions.path()
                        Link(app.text("Source · \(page) (online)"), destination: instructions)
                            .frame(minHeight: 44)
                    }
                    Text(app.text("\(app.regionName(app.region)) · Checked on \(service.checked)", table: "Guides"))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("guide.textService.\(app.region)")
            } else {
                DetailLabel(title: app.regionName(app.region), detail: app.text("No verified text service for this region.", table: "GuideBrowser"),
                            symbol: "info.circle", color: .secondary)
                    .buttonStyle(.borderless)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("guide.textService.none")
            }
        } header: {
            Text(app.text("Help without speaking", table: "GuideBrowser"))
        }
    }
}
