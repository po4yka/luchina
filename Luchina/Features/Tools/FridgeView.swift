import SwiftUI

extension Tool {
    static let fridge = Tool(
        id: "fridge",
        symbol: "refrigerator.fill",
        title: { $0.text("Fridge without power", table: "Fridge") },
        detail: { $0.text("Time limits for a fridge and a freezer", table: "Fridge") },
        guides: ["fridge-without-power", "food-after-power-cut"],
        screen: { AnyView(FridgeView()) }
    )
}

struct FridgeSource: Identifiable {
    let publisher: String
    let title: String
    let url: String
    /// The country that also shows this source. Without a country, each region shows it.
    var region: String?
    var id: String { url }

    static let checked = "2026-12-31"
    static let all = [
        FridgeSource(publisher: "US FDA", title: "Food and Water Safety During Power Outages and Floods",
                     url: "https://www.fda.gov/food/buy-store-serve-safe-food/food-and-water-safety-during-power-outages-and-floods"),
        FridgeSource(publisher: "US CDC", title: "Keep Food Safe After a Disaster or Emergency",
                     url: "https://www.cdc.gov/food-safety/foods/keep-food-safe-after-emergency.html"),
        FridgeSource(publisher: "Food Standards Scotland", title: "Power cuts",
                     url: "https://www.foodstandards.gov.scot/consumer-advice/food-safety/food-safety-in-the-kitchen/power-cuts", region: "GB"),
        FridgeSource(publisher: "МОЗ України", title: "Як безпечно зберігати їжу, коли вимкнули світло",
                     url: "https://moz.gov.ua/uk/yak-bezpechno-zberigati-yizhu-koli-vimknuli-svitlo", region: "UA"),
        FridgeSource(publisher: "FSANZ", title: "Food safety in an emergency",
                     url: "https://www.foodstandards.gov.au/consumer/prevention-of-foodborne-illness/food-safety-in-an-emergency", region: "AU"),
    ]

    static func shown(in region: String) -> [Self] { all.filter { $0.region == nil || $0.region == region } }
}

struct FridgeView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.scenePhase) private var phase
    @AppStorage(PowerCut.key) private var stored: Data?
    @State private var entering = false
    @State private var entry = Date.now
    @State private var isInvalid = false
    @State private var clearing = false
    @State private var timer = LiveTimer(.fridge)

    private var cut: PowerCut? { PowerCut(stored: stored) }

    var body: some View {
        Form {
            Section {
                Label(app.text("This tool cannot tell if food is safe. Never taste food to check it. If you are not sure, throw it away.", table: "Fridge"),
                      systemImage: "exclamationmark.triangle.fill")
                    .accessibilityIdentifier("fridge.warning")
            }
            if let cut {
                answers
                TimelineView(.everyMinute) { _ in
                    let current = cut.advanced()
                    if current.needsCheck { check }
                    if let estimate = current.fridge { result(estimate, of: current, isFreezer: false) }
                    LiveTimerSection(timer: timer, state: timerState(current),
                                     note: app.text("The timer is only for the fridge, because iOS shows no timer longer than 8 hours. If the clock of the iPhone changes, open this screen.", table: "LiveTimer"))
                    if let estimate = current.freezer { result(estimate, of: current, isFreezer: true) }
                }
                times(cut)
            } else {
                begin
            }
            guides
            sources
        }
        .navigationTitle(app.text("Fridge without power", table: "Fridge"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onChange(of: phase, initial: true) {
            if phase != .inactive { update() }
            timer.refresh()
        }
        // Another answer, a clear entry or the return of the power also changes the lock screen.
        .onChange(of: stored, initial: true) { timer.correct(cut?.advanced().liveTimer(app)) }
        .onChange(of: app) { timer.correct(cut?.advanced().liveTimer(app)) }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemClockDidChange).receive(on: RunLoop.main)) { _ in update() }
    }

    /// After the limit, a new timer has no use.
    private func timerState(_ cut: PowerCut) -> LiveTimer.State? {
        cut.liveTimer(app).flatMap { $0.isOver() ? nil : $0 }
    }

    // MARK: Results

    private var check: some View {
        Section {
            Label(app.text("The iPhone restarted or its clock changed. Check the start time below.", table: "Fridge"),
                  systemImage: "clock.badge.exclamationmark")
                .accessibilityIdentifier("fridge.check")
            Button(app.text("The start time is correct", table: "Fridge")) { stored = cut?.confirmed().data }
                .frame(minHeight: 44)
                .accessibilityIdentifier("fridge.confirm")
        }
    }

    private func result(_ estimate: ColdEstimate, of cut: PowerCut, isFreezer: Bool) -> some View {
        Section(isFreezer ? app.text("Freezer", table: "Fridge") : app.text("Fridge", table: "Fridge")) {
            VStack(alignment: .leading, spacing: 4) {
                Label {
                    Text(title(estimate, isOver: cut.duration != nil)).font(.title3.bold())
                } icon: {
                    Image(systemName: symbol(estimate.status)).foregroundStyle(color(estimate.status))
                }
                if estimate.status == .within, cut.duration == nil {
                    Text(ShelterView.duration(estimate.left, app)).font(.largeTitle.bold())
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(isFreezer ? "fridge.freezer" : "fridge.fridge")
            LabeledContent(app.text("Limit if the door stayed closed", table: "Fridge"),
                           value: app.timestamp(cut.start.addingTimeInterval(estimate.limit)))
            ForEach(estimate.doubts, id: \.self) { doubt in
                Label(reason(doubt), systemImage: "questionmark.circle")
            }
            // The food guides use 48 hours in each region. Thus the shorter national time is a note and not a different limit.
            if isFreezer, app.region == "AU" {
                Label(app.text("In Australia, FSANZ gives about 24 hours for a closed freezer and no separate time for a full one. Use the shorter time.", table: "Fridge"),
                      systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("fridge.regional")
            }
            // An open door shortens the time, so no advice asks to open it before the limit without need.
            if estimate.status == .doubtful, cut.duration == nil {
                Text(app.text("Keep the door closed as much as possible. Check the temperature with a thermometer inside.", table: "Fridge"))
            }
            if estimate.status == .within, cut.duration == nil {
                Text(app.text("This applies only while the door stays closed. Open it as little as possible and use a thermometer.", table: "Fridge"))
                if !isFreezer {
                    Text(app.text("Before the time ends, move perishable food to a cooler with ice.", table: "Fridge"))
                }
            } else if !isFreezer || estimate.status == .passed || cut.duration != nil {
                Text(advice(estimate.status, isFreezer: isFreezer))
            }
        }
    }

    private func title(_ estimate: ColdEstimate, isOver: Bool) -> String {
        switch estimate.status {
        case .passed: app.text("The time limit has passed", table: "Fridge")
        case .doubtful: isOver ? app.text("Check the temperature now", table: "Fridge") : app.text("The time left is not known", table: "Fridge")
        case .within: isOver ? app.text("Check the temperature now", table: "Fridge") : app.text("Time left", table: "Fridge")
        }
    }

    private func symbol(_ status: ColdStatus) -> String {
        switch status {
        case .within: "timer"
        case .doubtful: "thermometer.medium"
        case .passed: "xmark.octagon.fill"
        }
    }

    private func color(_ status: ColdStatus) -> Color {
        switch status {
        case .within: .secondary
        case .doubtful: .orange
        case .passed: .red
        }
    }

    private func reason(_ doubt: ColdDoubt) -> String {
        switch doubt {
        case .doorOpened: app.text("The door was opened, so the food can warm up sooner.", table: "Fridge")
        case .doorUnknown: app.text("It is not known if the door stayed closed. The food can warm up sooner.", table: "Fridge")
        case .fillUnknown: app.text("The sources give no time for a freezer that is less than half full. This is the limit for a half full one, but the food can warm up sooner.", table: "Fridge")
        case .timeUnknown: app.text("The start time is not confirmed.", table: "Fridge")
        }
    }

    private func advice(_ status: ColdStatus, isFreezer: Bool) -> String {
        if isFreezer {
            return app.text("Check each package. Refreeze food only if it still has ice crystals or is at 4 °C (40 °F) or below. Throw away the rest, ice cream, frozen yoghurt and any food that you are not sure about.", table: "Fridge")
        }
        if status == .passed {
            return app.text("Throw away perishable food: meat, fish, eggs, milk, soft cheese, cut fruit and vegetables, and leftovers. The exception is food that ice or another cold source kept at 4 °C (40 °F) or below all the time.", table: "Fridge")
        }
        return app.text("Measure with a thermometer. Throw away perishable food that was above 4 °C (40 °F) for 2 hours or more, or if you do not know for how long.", table: "Fridge")
    }

    // MARK: Inputs

    private var begin: some View {
        Section {
            Button(app.text("The power went out now", table: "Fridge"), systemImage: "bolt.slash.fill") { save(PowerCut(start: .now)) }
                .font(.headline)
                .frame(minHeight: 44)
                .accessibilityIdentifier("fridge.start")
            timeEntry
        } footer: {
            hint
        }
    }

    private var hint: some View {
        Text(app.text("If you do not know the exact time, enter the earliest possible time. If the power went out more than once, enter the first time.", table: "Fridge"))
    }

    @ViewBuilder private var timeEntry: some View {
        if entering {
            DatePicker(app.text("Power went out", table: "Fridge"), selection: $entry, in: ...Date.now)
                .accessibilityIdentifier("fridge.time")
                .onChange(of: entry) { isInvalid = false }
            if isInvalid { invalid }
            Button(app.text("Use this time", table: "Fridge")) { save(cut.map { $0.moved(to: entry) } ?? PowerCut(start: entry)) }
                .frame(minHeight: 44)
                .accessibilityIdentifier("fridge.use")
            Button(app.text("Cancel")) { entering = false; isInvalid = false }
                .frame(minHeight: 44)
        } else {
            Button(cut == nil ? app.text("Enter an earlier time", table: "Fridge") : app.text("Change the start time", table: "Fridge")) {
                entry = cut?.advanced().start ?? .now
                isInvalid = false
                entering = true
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("fridge.enter")
        }
    }

    private var invalid: some View {
        Label(app.text("The time cannot be in the future or after the power came back.", table: "Fridge"), systemImage: "exclamationmark.triangle")
    }

    private var answers: some View {
        Section(app.text("Your answers", table: "Fridge")) {
            door(app.text("Fridge door", table: "Fridge"), \.fridgeDoor).accessibilityIdentifier("fridge.door")
            door(app.text("Freezer door", table: "Fridge"), \.freezerDoor).accessibilityIdentifier("fridge.freezerDoor")
            Picker(app.text("Freezer contents", table: "Fridge"), selection: binding(\.fill, .unknown)) {
                ForEach(PowerCut.Fill.allCases, id: \.self) { fill in
                    switch fill {
                    case .full: Text(app.text("Full", table: "Fridge")).tag(fill)
                    case .half: Text(app.text("Half full", table: "Fridge")).tag(fill)
                    case .unknown: Text(app.text("Less than half or unknown", table: "Fridge")).tag(fill)
                    }
                }
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("fridge.fill")
        }
    }

    private func door(_ title: String, _ path: WritableKeyPath<PowerCut, PowerCut.Door>) -> some View {
        Picker(title, selection: binding(path, .unknown)) {
            ForEach(PowerCut.Door.allCases, id: \.self) { door in
                switch door {
                case .closed: Text(app.text("Stayed closed", table: "Fridge")).tag(door)
                case .opened: Text(app.text("Was opened", table: "Fridge")).tag(door)
                case .unknown: Text(app.text("Unknown", table: "Fridge")).tag(door)
                }
            }
        }
        .pickerStyle(.navigationLink)
    }

    private func times(_ cut: PowerCut) -> some View {
        Section {
            LabeledContent(app.text("Power went out", table: "Fridge"), value: app.timestamp(cut.advanced().start))
                .accessibilityIdentifier("fridge.started")
            timeEntry
            Toggle(app.text("The power is back", table: "Fridge"), isOn: Binding {
                cut.duration != nil
            } set: { isBack in
                stored = cut.ended(at: isBack ? .now : nil)?.data ?? stored
            })
            .accessibilityIdentifier("fridge.back")
            if let end = cut.advanced().end {
                DatePicker(app.text("Power came back", table: "Fridge"), selection: Binding { end } set: { value in
                    stored = cut.ended(at: value)?.data ?? stored
                }, in: cut.advanced().start ... max(end, .now))
                    .accessibilityIdentifier("fridge.end")
            }
            Button(app.text("Clear the entry", table: "Fridge"), role: .destructive) { clearing = true }
                .frame(minHeight: 44)
                .accessibilityIdentifier("fridge.clear")
                .confirmationDialog(app.text("Clear the entry", table: "Fridge"), isPresented: $clearing, titleVisibility: .visible) {
                    Button(app.text("Clear the entry", table: "Fridge"), role: .destructive) { stored = nil }
                        .accessibilityIdentifier("fridge.clear.confirm")
                    Button(app.text("Cancel"), role: .cancel) {}
                } message: {
                    Text(app.text("The times and your answers will be deleted.", table: "Fridge"))
                }
        } footer: {
            hint
        }
    }

    // MARK: Guides and sources

    private var guides: some View {
        Group {
            Section {
                RelatedGuides(links: ["insulin-outage", "cold-medicines", "infant-feeding"])
            } header: {
                Text(app.text("Medicines and infant feeds", table: "Fridge"))
            } footer: {
                Text(app.text("These time limits are only for food. Do not use them for insulin, other medicines or infant feeds. Open the guide.", table: "Fridge"))
            }
            Section(app.text("Food guides", table: "Fridge")) {
                RelatedGuides(links: ["fridge-without-power", "food-after-power-cut"])
            }
        }
    }

    private var sources: some View {
        Section {
            ForEach(FridgeSource.shown(in: app.region)) { source in
                if let url = URL(string: source.url) {
                    Link("\(source.publisher) · \(source.title)", destination: url).frame(minHeight: 44)
                }
            }
        } header: {
            Text(app.text("Sources (online)", table: "Fridge"))
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(app.text("With the doors closed, the sources give about 4 hours for a fridge, 48 hours for a full freezer and 24 hours for a half full one. A freezer compartment inside a fridge can warm up sooner.", table: "Fridge"))
                Text(app.text("Checked on \(FridgeSource.checked). Not reviewed by a medical professional.", table: "Fridge"))
            }
        }
    }

    // MARK: Storage

    private func binding<Value>(_ path: WritableKeyPath<PowerCut, Value>, _ fallback: Value) -> Binding<Value> {
        Binding {
            cut?[keyPath: path] ?? fallback
        } set: { value in
            guard var changed = cut else { return }
            changed[keyPath: path] = value
            stored = changed.data
        }
    }

    private func save(_ value: PowerCut?) {
        guard let value else {
            isInvalid = true
            AccessibilityNotification.Announcement(app.text("The time cannot be in the future or after the power came back.", table: "Fridge")).post()
            return
        }
        isInvalid = false
        entering = false
        stored = value.data
    }

    /// Records the clocks, so a later restart adds as little as possible from the iPhone clock.
    private func update() {
        guard let cut else { return }
        stored = cut.advanced().data
    }
}
