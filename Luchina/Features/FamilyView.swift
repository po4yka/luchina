import MessageUI
import SwiftUI

extension CheckIn {
    func textDetails(_ app: AppLocale) -> String {
        [place, app.timestamp(created)]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

struct FamilyView: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    @State private var edit = false
    @State private var checkIn: StatusKind?
    @State private var message: CheckIn?

    var body: some View {
        List {
            Section(app.text("Family plan")) {
                DetailLabel(title: plan.city.isEmpty ? app.text("Household") : plan.city,
                            detail: app.text("People — \(plan.people) · Pets — \(plan.pets)"), symbol: "person.2.fill", color: .purple)
                DetailLabel(title: app.text("Check-in time"), detail: plan.window.isEmpty ? app.text("Not set") : plan.window,
                            symbol: "clock.fill", color: .orange)
                DetailLabel(title: app.text("Contact in another region"), detail: plan.contact.isEmpty ? app.text("No contact") : plan.contact,
                            symbol: "person.crop.circle.fill")
                if let phone = plan.internationalPhone { LabeledContent(app.text("Phone"), value: phone) }
                if app.homeTimeZone != nil {
                    TimelineView(.everyMinute) { tick in
                        if let time = app.homeTimestamp(tick.date) { LabeledContent(app.text("Time at home"), value: time) }
                    }
                }
                if !plan.fallback.isEmpty {
                    DetailLabel(title: app.text("No news for \(plan.hours) h"), detail: plan.fallback, symbol: "bell.fill", color: .indigo)
                }
                Button(app.text("Edit plan"), systemImage: "pencil") { edit = true }
            }
            Section(app.text("Meeting points")) { PointList(plan: plan) }
            Section {
                Menu {
                    ForEach([StatusKind.safe, .help, .moving]) { kind in
                        Button(kind.title(app), systemImage: kind.symbol) { checkIn = kind }
                    }
                } label: {
                    Label(app.text("Add status"), systemImage: "plus.circle.fill")
                }
                ForEach(plan.history.reversed()) { event in
                    VStack(alignment: .leading, spacing: 4) {
                        DetailLabel(title: event.kind.title(app), detail: event.textDetails(app),
                                    symbol: event.kind.symbol, color: event.kind.color)
                        if MFMessageComposeViewController.canSendText() {
                            Button(app.text("Prepare SMS"), systemImage: "message") { message = event }
                                .buttonStyle(.bordered).accessibilityHint(event.text(app))
                        }
                    }
                }
            } header: {
                Text(app.text("My updates"))
            } footer: {
                Text(MFMessageComposeViewController.canSendText()
                    ? app.text("The SMS includes your status, location and time in plain text. Choose the recipient and confirm before sending. The app cannot verify delivery.")
                    : app.text("SMS is unavailable on this device. Only this iPhone shows these entries."))
            }
        }
        .sheet(isPresented: $edit) { PlanEditor(draft: plan) }
        .sheet(item: $checkIn) { CheckInEditor(kind: $0) }
        .sheet(item: $message) { event in MessageComposer(text: event.text(app)) }
    }
}

private struct PlanEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: Household
    var body: some View {
        let phone = draft.internationalPhone ?? ""
        Editor(title: app.text("Family plan"), valid: phone.isEmpty || phone.internationalPhone != nil, save: {
            session.update { $0 = draft; $0.internationalPhone = phone.internationalPhone }
        }) {
            Section(app.text("Household members")) {
                EntryField(title: app.text("City"), prompt: app.text("City name"), text: $draft.city)
                Stepper(app.text("People — \(draft.people)"), value: $draft.people, in: 1 ... 99)
                Stepper(app.text("Pets — \(draft.pets)"), value: $draft.pets, in: 0 ... 99)
            }
            Section(app.text("Communication")) {
                EntryField(title: app.text("Check-in time"), prompt: app.text("Time and time zone"), text: $draft.window)
                EntryField(title: app.text("Contact in another region"), prompt: app.text("Name and phone number"), text: $draft.contact)
                EntryField(title: app.text("International phone (optional)"), prompt: app.text("Start with + and the country code"), text: Binding(
                    get: { draft.internationalPhone ?? "" }, set: { draft.internationalPhone = $0 },
                ), keyboard: .phonePad)
                if !phone.isEmpty, phone.internationalPhone == nil {
                    Text(app.text("Start with + and the country code")).foregroundStyle(.secondary)
                }
            }
            Section(app.text("If there is no news")) {
                Stepper(app.text("Wait \(draft.hours) h"), value: $draft.hours, in: 1 ... 168)
                EntryField(title: app.text("What to do next"), prompt: app.text("Your plan"), text: $draft.fallback)
            }
        }
    }
}

struct CheckInEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let kind: StatusKind
    @State private var place = ""
    var body: some View {
        Editor(title: app.text("My status"), valid: kind != .moving || !place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               save: {
                   session.update { $0.history.append(CheckIn(kind: kind, place: place, created: .now)) }
               }) {
            if kind == .help { EmergencyCall() }
            Section {
                Label { Text(kind.title(app)).font(.headline) } icon: {
                    Image(systemName: kind.symbol).foregroundStyle(kind.color)
                }
                EntryField(title: kind == .moving ? app.text("Destination") : app.text("Your location"),
                           prompt: kind == .moving ? app.text("Enter a meeting point") : app.text("Optional"), text: $place)
            } footer: {
                Text(app.text("This entry stays on this iPhone. It does not notify anyone. You can send an SMS from Family."))
            }
            if let points = session.household?.points, !points.isEmpty {
                Section(app.text("Meeting points")) {
                    ForEach(points) { point in
                        Button {
                            place = point.name
                        } label: {
                            HStack {
                                Text(point.name).foregroundStyle(.primary)
                                Spacer()
                                if place == point.name { Image(systemName: "checkmark") }
                            }
                        }.accessibilityAddTraits(place == point.name ? .isSelected : [])
                    }
                }
            }
        }
    }
}

private struct MessageComposer: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let text: String
    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }
    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.body = text
        return controller
    }

    func updateUIViewController(_: MFMessageComposeViewController, context _: Context) {}

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }
        func messageComposeViewController(_: MFMessageComposeViewController, didFinishWith _: MessageComposeResult) {
            Task { @MainActor [dismiss] in dismiss() }
        }
    }
}
