import AVFoundation
import SwiftUI

struct Guide: Identifiable {
    let title: String
    let icon: String
    let keywords: String
    let steps: [String]
    var id: String { title }
    var source: URL?

    static let catalog = [
        Guide(title: "Вызов помощи в Грузии", icon: "phone.fill",
              keywords: "112 пожар огонь травма авария кровь кровотечение скорая полиция спасатели дыхание газ",
              steps: [
                  "Если срочно нужны спасатели, полиция или скорая помощь, позвоните 112. Для звонка с мобильного нужна зона покрытия оператора.",
                  "Скажите, что случилось. Говорите чётко и отвечайте на вопросы оператора.",
              ], source: URL(string: "https://112.gov.ge/?lang=en&page_id=1715")),
        Guide(title: "Как договориться о встрече", icon: "mappin.and.ellipse", keywords: "семья связь нет интернета",
              steps: [
                  "В разделе «Семья» укажите место встречи и заметный ориентир. Договоритесь о запасной точке.",
                  "Запишите, когда выходите на связь. Укажите часовой пояс и контакт в другом регионе.",
                  "Решите вместе, сколько времени ждать ответа и что делать дальше. Передайте копию плана каждому.",
              ]),
        Guide(title: "Как сообщить свой статус", icon: "message.fill", keywords: "sms смс сообщение близкие",
              steps: [
                  "На экране «Сейчас» выберите статус, при желании укажите место и сохраните запись. Пока её видите только вы.",
                  "В разделе «Семья» нажмите «Подготовить SMS». Проверьте текст, выберите получателя и подтвердите отправку.",
                  "Чтобы узнать, дошло ли сообщение, дождитесь ответа. Приложение не проверяет доставку.",
              ]),
    ]

    static func matching(_ text: String) -> [Guide] {
        let terms = text.lowercased().split { !$0.isLetter && !$0.isNumber }
        return catalog.filter { card in
            let content = ([card.title, card.keywords] + card.steps).joined(separator: " ").lowercased()
            return terms.allSatisfy { content.contains($0) }
        }
    }
}

struct KnowledgeView: View {
    @State private var query = ""
    var body: some View {
        List {
            EmergencyCall()
            Section("Карточки без интернета") {
                let cards = Guide.matching(query)
                if cards.isEmpty {
                    ContentUnavailableView("Карточка не найдена", systemImage: "magnifyingglass",
                                           description: Text("Попробуйте другое слово. Медицинских инструкций в этом наборе нет."))
                }
                ForEach(cards) { guide in
                    NavigationLink {
                        GuideView(guide: guide)
                    } label: {
                        Label(guide.title, systemImage: guide.icon).font(.headline).padding(.vertical, 10)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Поиск по карточкам")
    }
}

struct EmergencyCall: View {
    var body: some View {
        Link(destination: URL(string: "tel:112")!) {
            Label("Грузия · Позвонить 112", systemImage: "phone.fill")
                .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
        }.tint(.red)
    }
}

private struct GuideView: View {
    let guide: Guide
    @State private var step = 0
    @State private var speaker = AVSpeechSynthesizer()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                EmergencyCall()
                ProgressView(value: Double(step + 1), total: Double(guide.steps.count))
                Text("Шаг \(step + 1) из \(guide.steps.count)").font(.headline)
                Text(guide.steps[step]).font(.title2.weight(.medium))
                Button("Прочитать вслух", systemImage: "speaker.wave.2.fill") {
                    speaker.stopSpeaking(at: .immediate)
                    let speech = AVSpeechUtterance(string: guide.steps[step])
                    speech.voice = AVSpeechSynthesisVoice(language: "ru-RU")
                    speaker.speak(speech)
                }.frame(minHeight: 44)
                HStack {
                    Button("Назад") { step -= 1 }.disabled(step == 0)
                    Spacer()
                    Button("Далее") { step += 1 }.disabled(step == guide.steps.count - 1)
                        .buttonStyle(.borderedProminent)
                }.controlSize(.large)
                Divider()
                if let source = guide.source {
                    Link("Источник · 112 Грузии (онлайн)", destination: source)
                    Text("Сведения сверены 25.12.2026. Изложение «Лучины» · MIT.").font(.footnote)
                } else {
                    Text("Руководство «Лучины» · MIT · 25.12.2026").font(.footnote)
                }
            }.padding(22)
        }
        .navigationTitle(guide.title).navigationBarTitleDisplayMode(.inline)
        .onChange(of: step) { speaker.stopSpeaking(at: .immediate) }
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
    }
}
