import SwiftUI

extension Tool {
    static let alerts = Tool(
        id: "alerts",
        symbol: "exclamationmark.bubble.fill",
        title: { $0.text("Official warnings", table: "Alerts") },
        detail: { $0.text("Weather warnings for Finland. You start each update.", table: "Alerts") },
        guides: ["verify-alert", "alert-updates"],
        terms: { $0.text("alerts storm wind rain heat frost forecast", table: "Alerts") },
        screen: { AnyView(AlertsView()) }
    )
}

extension SourceError {
    func text(_ app: AppLocale) -> String {
        switch self {
        case .noConsent: app.text("Requests are off", table: "Alerts")
        case .noConnection: app.text("This iPhone has no connection.", table: "Alerts")
        case .noAnswer, .cancelled: app.text("The source did not send a complete answer. Try again later.", table: "Alerts")
        case .security: app.text("The secure connection failed. Check the date and time on this iPhone.", table: "Alerts")
        case .redirected, .unreadable: app.text("The answer is not a list of warnings. This network can need a sign-in, or the source changed its format.", table: "Alerts")
        case let .refused(status): app.text("The source refused the request. Code: \(String(status))", table: "Alerts")
        case .tooLarge: app.text("The answer is too large. The app did not use it.", table: "Alerts")
        case .notSaved: app.text("The iPhone could not save the change. Check the free storage.", table: "Alerts")
        }
    }
}

extension AlertSeverity {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .extreme: app.text("Extreme severity", table: "Alerts")
        case .severe: app.text("High severity", table: "Alerts")
        case .moderate: app.text("Moderate severity", table: "Alerts")
        case .minor: app.text("Minor severity", table: "Alerts")
        case .unknown: app.text("Severity is not known", table: "Alerts")
        }
    }
}

extension AlertState {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .inEffect: app.text("In effect", table: "Alerts")
        case .later: app.text("Starts later", table: "Alerts")
        case .cancelled: app.text("Cancelled by the publisher", table: "Alerts")
        case .expired: app.text("The period of validity ended", table: "Alerts")
        }
    }

    var symbol: String {
        switch self {
        case .inEffect: "exclamationmark.triangle.fill"
        case .later: "clock"
        case .cancelled: "xmark.circle"
        case .expired: "clock.badge.xmark"
        }
    }

    var color: Color {
        switch self {
        case .inEffect: .orange
        case .later: .blue
        case .cancelled, .expired: .secondary
        }
    }

    var hasEnded: Bool {
        switch self {
        case .inEffect, .later: false
        case .cancelled, .expired: true
        }
    }
}

extension AlertInfo {
    var title: String { headline ?? event }
    var start: Date { Date(timeIntervalSince1970: TimeInterval(onset)) }
    var end: Date { Date(timeIntervalSince1970: TimeInterval(expires)) }
}

struct AlertsView: View {
    @Environment(\.appLocale) private var app
    @State private var deleting = false
    var alerts = OfficialAlerts.finland

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            List {
                Section { AlertsNotice() }
                if alerts.isAllowed { update } else { consent }
                if alerts.isUnreadable {
                    Section {
                        Label(app.text("The app cannot read the saved warnings. Update to get a new copy.", table: "Alerts"), systemImage: "exclamationmark.triangle.fill")
                            .accessibilityIdentifier("alerts.unreadable")
                    }
                }
                saved(alerts.list(at: context.date), at: context.date)
                about
            }
        }
        .navigationTitle(app.text("Official warnings", table: "Alerts"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onAppear { alerts.load() }
        .confirmationDialog(app.text("Delete saved warnings", table: "Alerts"), isPresented: $deleting, titleVisibility: .visible) {
            Button(app.text("Delete saved warnings", table: "Alerts"), role: .destructive) { alerts.delete() }
        } message: {
            Text(app.text("You need a connection to get them again.", table: "Alerts"))
        }
    }

    private func start(_ work: @escaping () async -> Void) {
        let before = alerts.copy?.updated
        Task {
            await work()
            if let error = alerts.error {
                AccessibilityNotification.Announcement(error.text(app)).post()
            } else if let updated = alerts.copy?.updated, updated != before {
                AccessibilityNotification.Announcement(app.text("Last successful update", table: "Alerts") + ": " + app.timestamp(updated)).post()
            }
        }
    }

    private var consent: some View {
        Section {
            LabeledContent(app.text("Publisher", table: "Alerts"), value: alerts.source.publisher)
            LabeledContent(app.text("Country", table: "Alerts"), value: app.regionName(alerts.source.region))
            LabeledContent(app.text("Address", table: "Alerts"), value: alerts.source.host).accessibilityIdentifier("alerts.host")
            Button(app.text("Allow and update", table: "Alerts"), systemImage: "arrow.clockwise") { start { await alerts.allowAndUpdate() } }
                .accessibilityIdentifier("alerts.allow")
            failure
        } header: {
            Text(app.text("Requests are off", table: "Alerts"))
        } footer: {
            Text(app.text("The publisher and the network can see your IP address and the time of each request. The app asks for all of the country and sends no location, plan data or cookies. It sends a request only after you tap.", table: "Alerts"))
        }
        .labelStyle(AlertLabelStyle())
    }

    private var update: some View {
        Section {
            Button { start { await alerts.update() } } label: {
                HStack {
                    Label(alerts.isUpdating ? app.text("Updating…", table: "Alerts") : app.text("Update now", table: "Alerts"), systemImage: "arrow.clockwise")
                    if alerts.isUpdating { Spacer(); ProgressView().accessibilityHidden(true) }
                }
            }
            .disabled(alerts.isUpdating).accessibilityIdentifier("alerts.update")
            failure
        } footer: {
            Text(alerts.source.host)
        }
        .labelStyle(AlertLabelStyle())
    }

    @ViewBuilder private var failure: some View {
        if let error = alerts.error {
            Label(error.text(app), systemImage: "exclamationmark.triangle.fill").accessibilityIdentifier("alerts.error")
        }
    }

    @ViewBuilder private func saved(_ list: [ListedAlert], at date: Date) -> some View {
        if let copy = alerts.copy {
            Section {
                LabeledContent(app.text("Last successful update", table: "Alerts"), value: app.timestamp(copy.updated)).accessibilityIdentifier("alerts.updated")
                LabeledContent(app.text("List published", table: "Alerts"), value: app.timestamp(Date(timeIntervalSince1970: TimeInterval(copy.value.issued))))
                if copy.value.damaged > 0 {
                    Label(app.text("Messages that the app could not read: \(Int(copy.value.damaged)). Look at the page of the publisher.", table: "Alerts"), systemImage: "exclamationmark.triangle.fill")
                        .accessibilityIdentifier("alerts.damaged")
                }
                if !list.contains(where: { !$0.state.hasEnded }) {
                    Label(app.text("The saved copy has no current warnings. It can be out of date.", table: "Alerts"), systemImage: "tray")
                        .accessibilityIdentifier("alerts.empty")
                }
            }
            group(app.text("In effect", table: "Alerts"), list.filter { $0.state == .inEffect }, at: date)
            group(app.text("Starts later", table: "Alerts"), list.filter { $0.state == .later }, at: date)
            group(app.text("Ended or cancelled", table: "Alerts"), list.filter(\.state.hasEnded), at: date)
        } else if !alerts.isUnreadable {
            Section {
                Label(app.text("No saved warnings. Update when you have a connection.", table: "Alerts"), systemImage: "tray").accessibilityIdentifier("alerts.none")
            }
        }
    }

    @ViewBuilder private func group(_ title: String, _ list: [ListedAlert], at date: Date) -> some View {
        if !list.isEmpty {
            Section(title) {
                ForEach(list) { item in
                    NavigationLink { AlertView(alerts: alerts, item: item) } label: { AlertRow(item: item, date: date) }
                        .accessibilityIdentifier("alert.\(item.alert.message.identifier)")
                }
            }
        }
    }

    private var about: some View {
        Section {
            Link(destination: alerts.source.page) { Label(app.text("Page of the publisher", table: "Alerts"), systemImage: "safari") }
            Link(destination: alerts.source.licensePage) { Label(alerts.source.license, systemImage: "doc.text") }
            if alerts.isAllowed {
                Button(app.text("Turn off requests", table: "Alerts"), systemImage: "hand.raised") { alerts.stop() }.accessibilityIdentifier("alerts.stop")
            }
            if alerts.copy != nil || alerts.isUnreadable {
                Button(app.text("Delete saved warnings", table: "Alerts"), systemImage: "trash", role: .destructive) { deleting = true }
                    .accessibilityIdentifier("alerts.delete")
            }
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(app.text("Source: \(alerts.source.publisher), \(alerts.source.license). The app shows one language and leaves out the map shapes.", table: "Alerts"))
                Text(app.text("Luchina has no official source of warnings for other countries yet. A link opens the browser.", table: "Alerts"))
            }
        }
        .labelStyle(AlertLabelStyle())
    }
}

private struct AlertLabelStyle: LabelStyle {
    @Environment(\.dynamicTypeSize) private var textSize

    func makeBody(configuration: Configuration) -> some View {
        if textSize.isAccessibilitySize { configuration.title } else { Label(configuration) }
    }
}

private struct AlertsNotice: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        DetailLabel(title: app.text("No warning here does not mean that there is no danger", table: "Alerts"),
                    detail: app.text("This is not an emergency alert system. The saved copy can be out of date. Follow the local services. In an emergency, tap Urgent.", table: "Alerts"),
                    symbol: "info.circle", color: .orange).accessibilityIdentifier("alerts.notice")
    }
}

private struct AlertRow: View {
    @Environment(\.appLocale) private var app
    let item: ListedAlert
    let date: Date

    private func time(_ info: AlertInfo) -> [String] {
        switch item.state {
        case .later: [app.text("From \(app.timestamp(info.start))", table: "Alerts")]
        case .inEffect, .expired: [app.text("Until \(app.timestamp(info.end))", table: "Alerts")]
        case .cancelled: []
        }
    }

    var body: some View {
        if let info = item.alert.message.info(for: app.language, at: date) {
            DetailLabel(title: info.title, detail: ([item.state.title(app), info.severity.title(app)] + time(info)
                    + (item.alert.inLatestFeed || item.state.hasEnded ? [] : [app.text("Not in the latest list", table: "Alerts")])).joined(separator: " · "),
                symbol: item.state.symbol, color: item.state.color)
        }
    }
}

private struct AlertView: View {
    @Environment(\.appLocale) private var app
    let alerts: SourceStore<AlertBook>
    let item: ListedAlert

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let current = alerts.list(at: context.date).first { $0.id == item.id }
            let message = (current ?? item).alert.message
            List {
                Section { AlertsNotice() }
                Section {
                    if let current {
                        Label(title(current.state), systemImage: current.state.symbol).font(.headline).accessibilityIdentifier("alert.state")
                        if !current.alert.inLatestFeed, !current.state.hasEnded {
                            Label(app.text("The latest list does not have this message. The publisher may have changed or removed it.", table: "Alerts"), systemImage: "questionmark.circle")
                        }
                    } else {
                        Label(app.text("A newer message replaced this one. Go back to the list.", table: "Alerts"), systemImage: "arrow.triangle.2.circlepath").font(.headline)
                            .accessibilityIdentifier("alert.state")
                    }
                    if message.kind == .update { Text(app.text("This message replaces an earlier one.", table: "Alerts")) }
                }
                ForEach(Array(message.infos(for: app.language).enumerated()), id: \.offset) { _, info in
                    AlertInfoSection(info: info, publisher: alerts.source.publisher, hasEnded: info.end <= context.date && current?.state.hasEnded == false)
                }
                Section {
                    LabeledContent(app.text("Publisher", table: "Alerts"), value: alerts.source.publisher)
                    LabeledContent(app.text("Published", table: "Alerts"), value: app.timestamp(Date(timeIntervalSince1970: TimeInterval(message.sent))))
                    if let copy = alerts.copy {
                        LabeledContent(app.text("Last successful update", table: "Alerts"), value: app.timestamp(copy.updated))
                    }
                    if let page = alerts.source.link(message.infos(for: app.language).first?.web) {
                        Link(destination: page) { Label(app.text("Page of the publisher", table: "Alerts"), systemImage: "safari") }
                    }
                    if let link = alerts.source.link(message.link) {
                        Link(destination: link) { Label(app.text("Original message (XML)", table: "Alerts"), systemImage: "doc.plaintext") }
                            .accessibilityIdentifier("alert.original")
                    }
                } footer: {
                    Text(app.text("The text above is from the publisher. Luchina did not check it. The times on this screen use the time zone of this iPhone. The text can use the local time of the area.", table: "Alerts"))
                }
                guides(message)
            }
        }
        .navigationTitle(app.text("Warning", table: "Alerts"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private func title(_ state: AlertState) -> String {
        guard case let .cancelled(sent) = state else { return state.title(app) }
        return state.title(app) + " · " + app.timestamp(Date(timeIntervalSince1970: TimeInterval(sent)))
    }

    @ViewBuilder private func guides(_ message: AlertMessage) -> some View {
        let _ = PackageStore.shared.guideRevision
        let ids = Set(message.infos.compactMap(\.code).compactMap { AlertGuides.all[$0] })
        let guides = Guide.catalog(app).filter { ids.contains($0.id) }
        if !guides.isEmpty {
            Section {
                ForEach(guides) { guide in
                    NavigationLink { GuideView(guide: guide) } label: { Label(guide.title, systemImage: guide.icon) }.accessibilityIdentifier("alert.guide.\(guide.id)")
                }
            } header: {
                Text(app.text("Guide in Luchina", table: "Alerts"))
            } footer: {
                Text(app.text("The guide is not part of the message.", table: "Alerts"))
            }
        }
    }
}

private struct AlertInfoSection: View {
    @Environment(\.appLocale) private var app
    let info: AlertInfo
    let publisher: String
    let hasEnded: Bool

    var body: some View {
        Section {
            if hasEnded { Label(AlertState.expired.title(app), systemImage: AlertState.expired.symbol) }
            text(info.title).font(.headline).accessibilityIdentifier("alert.headline")
            ForEach(Array([info.description, info.impacts, info.instruction].compactMap(\.self).enumerated()), id: \.offset) { text($1) }
            Text(info.severity.title(app))
            LabeledContent(app.text("Starts", table: "Alerts"), value: app.timestamp(info.start))
            LabeledContent(app.text("Ends", table: "Alerts"), value: app.timestamp(info.end)).accessibilityIdentifier("alert.end")
            if !info.areas.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(app.text("Area", table: "Alerts"))
                    text(info.areas.joined(separator: "\n")).foregroundStyle(.secondary)
                }.accessibilityElement(children: .combine)
            }
        } header: {
            Text(publisher)
        }
    }

    private func text(_ value: String) -> some View {
        var text = AttributedString(value)
        text.languageIdentifier = info.language
        return Text(text).typesettingLanguage(.init(identifier: info.language)).textSelection(.enabled)
    }
}
