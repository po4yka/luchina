import SwiftUI

/// Shows the part of the sky in front of the user. Left and right on the chart agree with left and right outside.
struct SkyChart: View {
    nonisolated static let width = 120.0
    /// The figures help to find Polaris, Cassiopeia and the Southern Cross.
    static let figures: [[String]] = [
        ["Alkaid", "Mizar", "Alioth", "Megrez", "Phecda", "Merak", "Dubhe", "Megrez"],
        ["Caph", "Schedar", "Navi", "Ruchbah", "Segin"],
        ["Acrux", "Gacrux"],
        ["Mimosa", "Imai"],
    ]

    let objects: [SkyObject]
    /// The azimuth in the middle of the chart.
    let facing: Double
    let name: (SkyObject) -> String
    let sector: (Int) -> String

    /// From 0 to 1 in each direction, or nothing for an object at the side or behind the user.
    nonisolated static func point(azimuth: Double, altitude: Double, facing: Double) -> CGPoint? {
        let turn = (azimuth - facing + 540).truncatingRemainder(dividingBy: 360) - 180
        // Near the zenith, a large difference in azimuth is a small distance on the sky.
        let x = turn * cos(altitude * .pi / 180) / width + 0.5
        guard abs(turn) <= 90, (0 ... 1).contains(x) else { return nil }
        return CGPoint(x: x, y: 1 - altitude / 90)
    }

    var body: some View {
        Canvas { context, size in
            // Keep space for the directions below the horizon.
            let sky = CGSize(width: size.width, height: size.height - 24)
            func place(_ azimuth: Double, _ altitude: Double) -> CGPoint? {
                Self.point(azimuth: azimuth, altitude: altitude, facing: facing).map { CGPoint(x: $0.x * sky.width, y: $0.y * sky.height) }
            }
            var lines = Path()
            for figure in Self.figures {
                let points = figure.map { star in objects.first { $0.name == star }.flatMap { place($0.azimuth, $0.altitude) } }
                for case let (from?, to?) in zip(points, points.dropFirst()) {
                    lines.move(to: from)
                    lines.addLine(to: to)
                }
            }
            context.stroke(lines, with: .color(.white.opacity(0.5)), lineWidth: 1)
            context.stroke(Path { $0.move(to: CGPoint(x: 0, y: sky.height)); $0.addLine(to: CGPoint(x: sky.width, y: sky.height)) },
                           with: .color(.white), lineWidth: 1)
            for index in 0 ..< 8 {
                guard let point = place(Double(index) * 45, 0) else { continue }
                let label = context.resolve(Text(sector(index)).font(.system(size: 12, weight: index == 0 ? .heavy : .regular)).foregroundStyle(.white))
                let half = label.measure(in: size).width / 2
                context.draw(label, at: CGPoint(x: min(max(point.x, half), size.width - half), y: size.height - 11))
            }
            var used: [CGRect] = []
            for object in objects {
                guard let point = place(object.azimuth, object.altitude) else { continue }
                let radius = object.kind == .star ? min(max(3.5 - object.magnitude, 1.5), 5) : object.kind == .planet ? 5 : 9
                let dot = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: dot), with: .color(.white))
                guard object.kind != .star || object.magnitude < 1.5 || object.name == "Polaris" else { continue }
                let label = context.resolve(Text(name(object)).font(.system(size: 11)).foregroundStyle(.white))
                let extent = label.measure(in: size)
                let x = min(max(point.x, extent.width / 2), size.width - extent.width / 2)
                let y = point.y + radius + extent.height / 2 > sky.height ? point.y - radius - extent.height / 2 : point.y + radius + extent.height / 2
                let frame = CGRect(x: x - extent.width / 2, y: y - extent.height / 2, width: extent.width, height: extent.height)
                // The list below the chart has every name.
                guard !used.contains(where: frame.intersects) else { continue }
                used.append(frame)
                context.draw(label, at: CGPoint(x: x, y: y))
            }
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .background(.black)
    }
}

struct StarsView: View {
    /// The reason why the chart does not follow the iPhone.
    enum Compass: Equatable {
        case follows(Double), missing, inaccurate, magnetic, elsewhere

        init(_ bearing: Bearing?, isHereAndNow: Bool) {
            if !isHereAndNow { self = .elsewhere }
            else if let bearing { self = bearing.isPoor ? .inaccurate : bearing.isTrue ? .follows(bearing.degrees) : .magnetic }
            else { self = .missing }
        }
    }

    @Environment(\.appLocale) private var app
    let place: SkyPlace
    let zone: TimeZone
    /// Nothing means the time now.
    let selected: Date?
    @State private var sensor = CompassSensor()
    @State private var red: Bool?
    @State private var manualSector = 0

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let date = selected ?? context.date
            let sky = sky(latitude: place.latitude, longitude: place.longitude, time: date.timeIntervalSince1970)
            let red = red ?? (sky?.isDark == true)
            List {
                if let sky { content(sky, date, red) }
            }
            .foregroundStyle(.primary)
            // Red light keeps the eyes adapted to the dark.
            .colorMultiply(red ? Color(red: 1, green: 0.25, blue: 0.2) : .white)
            .scrollContentBackground(red ? .hidden : .automatic)
            .background(red ? Color.black : .clear)
            .toolbar(red ? .hidden : .automatic, for: .tabBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(app.text("Stars, planets and north", table: "Sky")).font(.headline).foregroundStyle(red ? Color.red : .primary)
                }
                ToolbarItem(placement: .topBarTrailing) { UrgentButton() }
            }
            .tint(red ? Color.red : nil)
            .preferredColorScheme(red ? .dark : nil)
            .statusBarHidden(red)
        }
        .navigationBarTitleDisplayMode(.inline)
        .runsWhileVisible(start: { if place.isHere { sensor.start() } }, stop: sensor.stop)
        .keepsAwake(while: sensor.isRunning)
    }

    @ViewBuilder private func content(_ sky: Sky, _ date: Date, _ red: Bool) -> some View {
        let compass = Compass(sensor.bearing, isHereAndNow: place.isHere && selected == nil)
        let objects = sky.isDark ? sky.objects : sky.objects.filter { $0.kind == .sun || $0.kind == .moon }
        Section {
            Toggle(app.text("Red display", table: "Sky"), isOn: Binding { red } set: { self.red = $0 })
                .accessibilityIdentifier("stars.red")
            LabeledContent(app.text("Time", table: "Sky"), value: SkyView.clock(date, nil, zone, app.locale))
        }
        Section {
            if selected != nil {
                Label(app.text("The selected time is not the time now. Do not use this direction now.", table: "Sky"), systemImage: "clock.badge.exclamationmark")
                    .accessibilityIdentifier("stars.selectedTime")
            }
            if let north = sky.north {
                Text(instruction(north)).font(.title3.bold()).accessibilityIdentifier("stars.north")
                Text(position(north.object))
                if north.object.kind != .sun {
                    Text(app.text("A fist at the end of a straight arm covers about 10° of the sky.", table: "Sky"))
                }
                if north.object.kind == .star || north.object.kind == .planet {
                    Text(app.text("If you are not sure that you see this object, do not use this direction.", table: "Sky"))
                }
            } else {
                Text(app.text("No object is easy to find now. Use the compass or wait until the Sun, the Moon or the stars are visible.", table: "Sky"))
                    .accessibilityIdentifier("stars.noReference")
            }
            if sky.objects.contains(where: { $0.kind == .sun }) {
                Label(app.text("Never look directly at the Sun.", table: "Sky"), systemImage: "exclamationmark.triangle")
            }
        } header: {
            Text(app.text("Find north without a compass", table: "Sky"))
        } footer: {
            Text(app.text("Correct only for the place \(app.decimal(place.latitude, fraction: 2 ... 2))°, \(app.decimal(place.longitude, fraction: 2 ... 2))° and the time above. Check the clock of the iPhone.", table: "Sky"))
        }
        Section {
            if case .follows = compass {
                Label(app.text("The chart follows the compass. Hold the iPhone flat and turn with it.", table: "Sky"), systemImage: "safari")
                    .accessibilityIdentifier("stars.follows")
                if let bearing = sensor.bearing {
                    LabeledContent(app.text("Direction accuracy", table: "Compass"), value: "±\(app.decimal(bearing.accuracy))°")
                }
            } else {
                Text(explanation(compass)).accessibilityIdentifier("stars.compass")
                Picker(app.text("You look toward", table: "Sky"), selection: $manualSector) {
                    ForEach(0 ..< 8, id: \.self) { Text(app.direction($0)).tag($0) }
                }.accessibilityIdentifier("stars.facing")
            }
            let facing = if case let .follows(degrees) = compass { degrees } else { Double(manualSector) * 45 }
            SkyChart(objects: objects, facing: facing, name: name, sector: app.direction)
                .accessibilityElement()
                .accessibilityLabel(app.text("Chart of the sky. The list below has the same objects.", table: "Sky"))
                .listRowInsets(EdgeInsets())
        }
        Section {
            if !sky.isDark {
                Text(app.text("The Sun is too high to see the stars. Select a later time to prepare for the night.", table: "Sky"))
                    .accessibilityIdentifier("stars.daylight")
            }
            ForEach(objects, id: \.name) { object in
                VStack(alignment: .leading, spacing: 3) {
                    Text(name(object)).font(.headline)
                    Text(position(object))
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("stars.object")
            }
        } header: {
            Text(app.text("Above the horizon", table: "Sky"))
        } footer: {
            Text(app.text("Clouds, light and buildings can hide an object. The first objects in each group are the brightest.", table: "Sky"))
        }
    }

    private func name(_ object: SkyObject) -> String {
        app.text(String.LocalizationValue(object.name), table: "Stars")
    }

    private func position(_ object: SkyObject) -> String {
        let sector = Int((object.azimuth / 45).rounded()) % 8
        return app.text("\(app.direction(sector)), azimuth \(app.decimal(object.azimuth))°, height \(app.decimal(object.altitude))°", table: "Sky")
    }

    private func instruction(_ north: NorthReference) -> String {
        let isSun = north.object.kind == .sun
        // The shadow points away from the Sun.
        let turn = isSun ? (north.turn > 0 ? north.turn - 180 : north.turn + 180) : north.turn
        let start = isSun
            ? app.text("Turn your back to the Sun, so that your shadow is in front of you.", table: "Sky")
            : app.text("Turn to this object: \(name(north.object)).", table: "Sky")
        let degrees = app.decimal(abs(turn))
        let end = if abs(turn) < 3 {
            app.text("North is straight ahead.", table: "Sky")
        } else if abs(turn) > 177 {
            app.text("North is behind you.", table: "Sky")
        } else if turn > 0 {
            app.text("North is \(degrees)° to your right.", table: "Sky")
        } else {
            app.text("North is \(degrees)° to your left.", table: "Sky")
        }
        return start + " " + end
    }

    private func explanation(_ compass: Compass) -> String {
        switch compass {
        case .elsewhere, .follows:
            app.text("The compass is not used for another place or time. Select a direction.", table: "Sky")
        case .missing:
            app.text("The compass is not available. Find north with the instructions above. Then select the direction where you look.", table: "Sky")
        case .inaccurate:
            app.text("The compass is not accurate now. Move away from metal and magnets, and move the iPhone in a figure eight. Until then, select the direction where you look.", table: "Sky")
        case .magnetic:
            app.text("The compass shows only magnetic north, which can differ from true north. Allow location access, or find north with the instructions above. Then select the direction where you look.", table: "Sky")
        }
    }
}
