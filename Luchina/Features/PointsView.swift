import SwiftUI

struct PointsView: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    var body: some View {
        List {
            Section {
                let places = plan.points.filter { $0.latitude != nil && $0.longitude != nil }
                if places.isEmpty {
                    ContentUnavailableView {
                        Label(app.text("No points on the diagram"), systemImage: "map")
                    } description: {
                        Text(app.text("Add coordinates to at least one meeting point. The list also shows places without coordinates."))
                    }
                } else {
                    Diagram(points: places)
                        .aspectRatio(1.4, contentMode: .fit)
                        .listRowInsets(EdgeInsets())
                }
            } footer: {
                Text(app.text("Offline diagram of your coordinates. North is up. It does not show roads or routes."))
            }
            Section(app.text("Meeting points")) { PointList(plan: plan) }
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
                    for x in stride(from: 0.0, through: size.width, by: 32) {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    for y in stride(from: 0.0, through: size.height, by: 32) {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    context.stroke(grid, with: .color(.secondary.opacity(0.16)), lineWidth: 1)
                }
                ForEach(Array(points.enumerated()), id: \.element.id) { i, point in
                    Text("\(i + 1)").font(.headline).monospacedDigit()
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.blue, in: .circle)
                        .overlay { Circle().stroke(.background, lineWidth: 3) }
                        .position(x: geo.size.width / 2 + ((point.longitude ?? lon) - lon) * factor * scale,
                                  y: geo.size.height / 2 - ((point.latitude ?? lat) - lat) * scale)
                }
            }
            .background(Color(uiColor: .tertiarySystemGroupedBackground))
        }.accessibilityHidden(true)
    }
}

struct PointList: View {
    @Environment(\.appLocale) private var app
    let plan: Household
    @State private var draft: MeetingPoint?

    private var numbers: [UUID: Int] {
        let located = plan.points.filter { $0.latitude != nil && $0.longitude != nil }
        return Dictionary(uniqueKeysWithValues: located.enumerated().map { ($0.element.id, $0.offset + 1) })
    }

    var body: some View {
        let positions = numbers
        ForEach(plan.points) { point in
            Button { draft = point } label: {
                Label {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(point.name).font(.headline)
                        if let lat = point.latitude, let lon = point.longitude, let number = positions[point.id] {
                            Text("№ \(number) · \(lat.formatted(.number.precision(.fractionLength(1 ... 6)).locale(app.locale)))° / \(lon.formatted(.number.precision(.fractionLength(1 ... 6)).locale(app.locale)))°")
                                .font(.subheadline).monospacedDigit()
                        } else {
                            Text(app.text("No coordinates")).font(.subheadline)
                        }
                        Text(point.updated, format: .dateTime.day().month().year())
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                } icon: {
                    Image(systemName: positions[point.id] == nil ? "flag.fill" : "mappin.circle.fill")
                        .foregroundStyle(.blue)
                }
                .padding(.vertical, 4)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(app.text("Edit meeting point"))
        }
        Button(app.text("Add point"), systemImage: "plus.circle.fill") { draft = MeetingPoint(name: "") }
            .sheet(item: $draft) { PointEditor(point: $0) }
    }
}

private struct PointEditor: View {
    @Environment(\.appLocale) private var app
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
        Editor(title: app.text("Meeting point"), valid: valid, save: save) {
            EntryField(title: app.text("Meeting place"), prompt: app.text("Name or landmark"), text: $point.name)
            Section {
                EntryField(title: app.text("Latitude"), prompt: app.text("From −90 to 90"), text: $latitude, keyboard: .numbersAndPunctuation)
                EntryField(title: app.text("Longitude"), prompt: app.text("From −180 to 180"), text: $longitude, keyboard: .numbersAndPunctuation)
            } header: {
                Text(app.text("Coordinates in degrees"))
            } footer: {
                Text(app.text("The diagram needs both coordinates. You can leave both fields empty."))
            }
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
