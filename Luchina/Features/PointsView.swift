import SwiftUI

struct PointsView: View {
    let plan: Household
    var body: some View {
        List {
            Section {
                let places = plan.points.filter { $0.latitude != nil && $0.longitude != nil }
                if places.isEmpty {
                    ContentUnavailableView("Схема мест встречи", systemImage: "mappin.and.ellipse",
                                           description: Text("Добавьте точку с координатами. Текстовые ориентиры останутся в списке."))
                } else {
                    Diagram(points: places).frame(height: 245)
                }
            } footer: {
                Text("Офлайн-схема по введённым координатам. Север сверху. Дороги и маршруты не показаны.")
            }
            Section("Точки сбора") { PointList(plan: plan) }
        }
    }
}

private struct Diagram: View {
    let points: [MeetingPoint]
    var body: some View {
        let latitudes = points.compactMap(\.latitude)
        let longitudes = points.compactMap(\.longitude)
        let lat = ((latitudes.min() ?? 0) + (latitudes.max() ?? 0)) / 2
        let lon = ((longitudes.min() ?? 0) + (longitudes.max() ?? 0)) / 2
        let factor = cos(lat * .pi / 180)
        let width = ((longitudes.max() ?? 0) - (longitudes.min() ?? 0)) * factor
        let height = (latitudes.max() ?? 0) - (latitudes.min() ?? 0)
        GeometryReader { geo in
            let scale = min((geo.size.width - 46) / max(width, 0.0001), (geo.size.height - 46) / max(height, 0.0001))
            ZStack {
                Canvas { context, size in
                    var grid = Path()
                    for x in stride(from: 0.0, through: size.width, by: 24) {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    for y in stride(from: 0.0, through: size.height, by: 24) {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    context.stroke(grid, with: .color(.secondary.opacity(0.24)), lineWidth: 1)
                }
                ForEach(Array(points.enumerated()), id: \.element.id) { i, point in
                    Text("\(i + 1)").font(.headline).foregroundStyle(.white)
                        .frame(width: 34, height: 34).background(Color.accentColor, in: .circle)
                        .position(x: geo.size.width / 2 + ((point.longitude ?? lon) - lon) * factor * scale,
                                  y: geo.size.height / 2 - ((point.latitude ?? lat) - lat) * scale)
                }
            }
        }.accessibilityHidden(true)
    }
}

struct PointList: View {
    let plan: Household
    @State private var draft: MeetingPoint?
    var body: some View {
        ForEach(plan.points) { point in
            Button { draft = point } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(point.name).font(.headline)
                    if let lat = point.latitude, let lon = point.longitude {
                        let index = plan.points.filter { $0.latitude != nil }.firstIndex { $0.id == point.id } ?? 0
                        Text("№ \(index + 1) · \(lat.formatted(.number.precision(.fractionLength(1 ... 6)))) / \(lon.formatted(.number.precision(.fractionLength(1 ... 6))))")
                    }
                    Text(point.updated, format: .dateTime.day().month().year()).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        Button("Добавить точку", systemImage: "mappin.and.ellipse") { draft = MeetingPoint(name: "") }
            .sheet(item: $draft) { PointEditor(point: $0) }
    }
}

private struct PointEditor: View {
    @Environment(Session.self) private var session
    @State var point: MeetingPoint
    @State private var latitude = ""
    @State private var longitude = ""

    private var valid: Bool {
        guard !point.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if latitude.isEmpty && longitude.isEmpty { return true }
        guard let lat = latitude.number, let lon = longitude.number else { return false }
        return (-90 ... 90).contains(lat) && (-180 ... 180).contains(lon)
    }

    var body: some View {
        Editor(title: "Точка сбора", valid: valid, save: save) {
            TextField("Место и ориентир", text: $point.name)
            Section("Координаты в градусах (необязательно)") {
                TextField("Широта от −90 до 90", text: $latitude)
                TextField("Долгота от −180 до 180", text: $longitude)
            }.keyboardType(.numbersAndPunctuation)
        }.onAppear {
            latitude = point.latitude.map { String($0) } ?? ""
            longitude = point.longitude.map { String($0) } ?? ""
        }
    }

    private func save() -> Bool {
        point.latitude = latitude.number
        point.longitude = longitude.number
        point.updated = .now
        return session.update { plan in
            if let index = plan.points.firstIndex(where: { $0.id == point.id }) {
                plan.points[index] = point
            } else {
                plan.points.append(point)
            }
        }
    }
}

extension String {
    var number: Double? {
        guard let value = Double(trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")),
              value.isFinite else { return nil }
        return value
    }
}
