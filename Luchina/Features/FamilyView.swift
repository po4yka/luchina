import MessageUI
import SwiftUI

struct FamilyView: View {
    let plan: Household
    @State private var edit = false
    @State private var checkIn: StatusKind?
    @State private var message: CheckIn?

    var body: some View {
        List {
            Section("Грузия · \(plan.city.isEmpty ? "Город не задан" : plan.city)") {
                LabeledContent("Люди", value: "\(plan.people)")
                LabeledContent("Питомцы", value: "\(plan.pets)")
                LabeledContent("Когда на связи", value: plan.window.isEmpty ? "Не задано" : plan.window)
                LabeledContent("Контакт в другом регионе", value: plan.contact.isEmpty ? "Не задан" : plan.contact)
                if !plan.fallback.isEmpty {
                    Text("Нет вестей \(plan.hours) ч. — \(plan.fallback)")
                }
                Button("Изменить план", systemImage: "pencil") { edit = true }
            }
            Section("Встреча") {
                PointList(plan: plan)
            }
            Section {
                Menu("Добавить статус", systemImage: "plus.circle") {
                    ForEach([StatusKind.safe, .help, .moving]) { kind in
                        Button(kind.title) { checkIn = kind }
                    }
                }
                ForEach(plan.history.reversed()) { event in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(event.text)
                        if MFMessageComposeViewController.canSendText() {
                            Button("Подготовить SMS", systemImage: "message") { message = event }
                        }
                    }
                }
            } header: {
                Text("Мои отметки на этом iPhone")
            } footer: {
                Text(MFMessageComposeViewController.canSendText()
                    ? "SMS содержит статус, место и время открытым текстом. Получателя и отправку выбираете вы. Доставка не проверяется."
                    : "На этом устройстве отправка SMS недоступна. Отметки видны только здесь.")
            }
        }
        .sheet(isPresented: $edit) { PlanEditor(draft: plan) }
        .sheet(item: $checkIn) { CheckInEditor(kind: $0) }
        .sheet(item: $message) { event in MessageComposer(text: event.text) }
    }
}

private struct PlanEditor: View {
    @Environment(Session.self) private var session
    @State var draft: Household
    var body: some View {
        Editor(title: "Семейный план", save: { session.update { $0 = draft } }) {
            Section("Грузия") {
                TextField("Город", text: $draft.city)
                Stepper("Люди: \(draft.people)", value: $draft.people, in: 1 ... 99)
                Stepper("Питомцы: \(draft.pets)", value: $draft.pets, in: 0 ... 99)
            }
            Section("Связь") {
                TextField("Время и часовой пояс", text: $draft.window)
                TextField("Контакт в другом регионе", text: $draft.contact)
                Stepper("Нет вестей, ч: \(draft.hours)", value: $draft.hours, in: 1 ... 168)
                TextField("Что делать дальше", text: $draft.fallback, axis: .vertical)
            }
        }
    }
}

struct CheckInEditor: View {
    @Environment(Session.self) private var session
    let kind: StatusKind
    @State private var place = ""
    var body: some View {
        Editor(title: kind.title, valid: kind != .moving || !place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               save: {
                   session.update { $0.history.append(CheckIn(kind: kind, place: place, created: .now)) }
               }) {
            if kind == .help { EmergencyCall() }
            Section {
                TextField(kind == .moving ? "Куда идёте" : "Где вы (необязательно)", text: $place)
                ForEach(session.household?.points ?? []) { point in
                    Button(point.name) { place = point.name }
                }
            } footer: {
                Text("Запись останется на этом iPhone. Никто не получит уведомление. Для SMS откройте «Семья» после сохранения.")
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
