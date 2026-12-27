import SwiftUI

/// Support lines below the emergency numbers. The color and the header keep them apart from an emergency call.
struct HelplineSection: View {
    @Environment(\.appLocale) private var app
    let guide: String

    var body: some View {
        if RegionalCatalog.bundled?.helplineGuides.contains(guide) == true {
            let lines = app.resources.helplines(for: guide)
            Section {
                if lines.isEmpty {
                    DetailLabel(title: app.regionName(app.region), detail: app.text("No verified helpline for this region.", table: "Helplines"), symbol: "info.circle", color: .secondary)
                        .accessibilityIdentifier("guide.helpline.none")
                }
                ForEach(lines) { line in
                    if let url = URL(string: "tel:\(line.digits)") {
                        Link(destination: url) {
                            DetailLabel(title: app.text("Call \(line.number)"), detail: line.details(app), symbol: "phone")
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(app.text("Call the helpline \(line.spoken) · \(line.details(app)) · \(app.regionName(app.region))", table: "Helplines"))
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
