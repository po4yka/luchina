import SwiftUI

enum Mode: String, CaseIterable {
    case normal = "Обычный", preparing = "Подготовка", offline = "Нет интернета"
    case blackout = "Нет электричества", evacuating = "Эвакуация"

    var next: (String, SectionTab) {
        switch self {
        case .normal: ("Оцените запасы семьи", .stocks)
        case .preparing: ("Сверьте план на ближайшие сутки", .family)
        case .offline: ("Проверьте время следующего сеанса связи", .family)
        case .blackout: ("Проверьте воду и запас энергии", .stocks)
        case .evacuating: ("Уточните место встречи", .map)
        }
    }
}

extension StatusKind: Identifiable {
    var id: Self { self }
}

struct NowView: View {
    @Environment(Session.self) private var session
    @Environment(NetworkCheck.self) private var network
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var tab: SectionTab
    @Binding var mode: Mode
    @State private var status: StatusKind?
    @State private var battery = UIDevice.current.batteryLevel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                banner
                VStack(alignment: .leading, spacing: 12) {
                    Text("Мой статус").font(.title3.bold())
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                    layout {
                        statusButton(.safe, "hand.thumbsup.fill", .accentColor)
                        statusButton(.help, "hand.raised.fill", .red)
                    }
                    if let latest = session.household?.history.last {
                        Text("На этом iPhone · \(latest.text)").font(.footnote)
                    } else {
                        Text(session.error ?? "Статус сохраняется на телефоне. Для отправки выберите SMS в разделе «Семья».")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                VStack(spacing: 0) {
                    NavigationLink { NetworkView() } label: {
                        row("Связь", network.checkedAt == nil ? "Проверить сеть" : network.summary,
                            "antenna.radiowaves.left.and.right")
                    }
                    Divider().padding(.leading, 58)
                    Button { tab = .stocks } label: {
                        TimelineView(.everyMinute) { time in
                            row("Запасы", summary(at: time.date), "shippingbox.fill")
                        }
                    }
                    Divider().padding(.leading, 58)
                    Button { tab = .family } label: {
                        row("Семейный план", session.household?.points.first?.name ?? "Указать место встречи", "person.2.fill")
                    }
                }
                .buttonStyle(.plain)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
            }.padding(.horizontal, 20).padding(.vertical, 12)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            battery = UIDevice.current.batteryLevel
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in
            battery = UIDevice.current.batteryLevel
        }
        .onDisappear { UIDevice.current.isBatteryMonitoringEnabled = false }
        .sheet(item: $status) { CheckInEditor(kind: $0) }
    }

    private var banner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Лучина", systemImage: "flame.fill").font(.headline)
                Spacer()
                Label(battery < 0 ? "Нет данных" : battery.formatted(.percent.precision(.fractionLength(0))),
                      systemImage: "battery.75percent").font(.subheadline)
            }
            Menu {
                Picker("Режим", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            } label: {
                HStack {
                    Text(mode.rawValue).font(.title.bold()).multilineTextAlignment(.leading)
                    Image(systemName: "chevron.up.chevron.down").font(.body.bold())
                }.frame(minHeight: 44)
            }.accessibilityLabel("Режим: \(mode.rawValue)")
            Button { tab = mode.next.1 } label: {
                HStack {
                    Text(mode.next.0).multilineTextAlignment(.leading)
                    Image(systemName: "arrow.right")
                }.font(.subheadline.weight(.semibold)).frame(minHeight: 44)
            }
        }
        .padding(22).foregroundStyle(.white)
        .background { Ridge().clipShape(.rect(cornerRadius: 28)) }
    }

    private func statusButton(_ kind: StatusKind, _ icon: String, _ tint: Color) -> some View {
        Button {
            Task {
                if session.household == nil { await session.unlock() }
                if session.household != nil { status = kind }
            }
        } label: {
            VStack(spacing: 10) {
                Image(systemName: icon).font(.title2)
                Text(kind.title).font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 82).padding(8)
                .foregroundStyle(tint).background(tint.opacity(0.11), in: .rect(cornerRadius: 22))
        }
    }

    private func summary(at date: Date) -> String {
        guard let report = session.household?.report(at: date) else { return "Открыть расчёт" }
        if let days = report.minimum { return "На \(days) полн. дн." }
        return "Заполнено \(report.known.count) из \(Category.allCases.count)"
    }

    private func row(_ title: String, _ detail: String, _ icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).frame(width: 30).foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }.multilineTextAlignment(.leading).padding(16).contentShape(Rectangle())
    }
}

private struct Ridge: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            let sun = CGPoint(x: w * 0.82, y: h * 0.51)
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [Color(red: 0.06, green: 0.2, blue: 0.26),
                                                                 Color(red: 0.15, green: 0.46, blue: 0.51)]),
                                               startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
            for radius in [52.0, 38, 25] {
                let circle = CGRect(x: sun.x - radius, y: sun.y - radius, width: 2 * radius, height: 2 * radius)
                context.fill(Path(ellipseIn: circle), with: .color(.orange.opacity(radius == 25 ? 1 : 0.15)))
            }
            for (index, heights) in [[0.7, 0.58, 0.71, 0.51, 0.65, 0.45], [0.6, 0.7, 0.62, 0.76, 0.55, 0.71],
                                     [0.8, 0.76, 0.82, 0.75, 0.8, 0.6]].enumerated()
            {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: h))
                for (i, y) in heights.enumerated() { line.addLine(to: CGPoint(x: w * CGFloat(i) / 5, y: h * y)) }
                line.addLine(to: CGPoint(x: w, y: h))
                context.fill(line, with: .color(Color(red: 0.03, green: 0.16, blue: 0.21).opacity(0.38 + Double(index) * 0.22)))
            }
        }.accessibilityHidden(true)
    }
}
