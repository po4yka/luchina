import SwiftUI

extension PlanPart {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .people: app.text("People and contact times", table: "Exchange")
        case .contacts: app.text("Trusted contacts", table: "Family")
        case .points: app.text("Meeting points")
        case .rules: app.text("Rules after a missed contact", table: "Exchange")
        }
    }
}

extension Agreement {
    /// Each line has all values, so that every difference is visible.
    func lines(_ part: PlanPart, _ app: AppLocale) -> [String] {
        func join(_ values: String?...) -> String { values.compactMap(\.self).filter { !$0.trimmed.isEmpty }.joined(separator: " · ") }
        func name(_ id: UUID?) -> String? {
            guard let id else { return nil }
            let number = (members.firstIndex { $0.id == id } ?? 0) + 1
            return members.first { $0.id == id }.map { $0.name.trimmed.isEmpty ? app.text("Person \(number)", table: "Family") : $0.name }
        }
        switch part {
        case .people:
            return [join(app.text("City"), city)].filter { _ in !city.trimmed.isEmpty } + members.map { member in
                join(name(member.id), member.role?.title(app), member.language.map(app.languageName), member.zone, member.phone, member.duties)
            } + pets.enumerated().map { index, pet in
                join(pet.name.trimmed.isEmpty ? app.text("Pet \(index + 1)", table: "Family") : pet.name, name(pet.caregiver), pet.note)
            } + groups.map { group in
                join(group.name, group.members.compactMap(name).joined(separator: ", "))
            } + windows.map { window in
                join(window.name, app.clock(window), window.zone, app.text("\(window.minutes) min", table: "Exchange"),
                     window.weekdays.count == 7 ? nil : window.weekdays.sorted().map { app.locale.calendar.shortWeekdaySymbols[$0 - 1] }.joined(separator: " "),
                     groups.first { $0.id == window.group }?.name, window.method)
            } + (windowNote.trimmed.isEmpty ? [] : [windowNote])
        case .contacts:
            return contacts.map { join($0.name, $0.phone, $0.note, $0.anotherRegion ? app.text("Another region", table: "Exchange") : nil) }
        case .points:
            return points.map { point in
                join(point.name, point.kind?.title(app), point.latitude.flatMap { latitude in
                    point.longitude.map { String(format: "%.5f, %.5f", locale: Locale(identifier: "en_US_POSIX"), latitude, $0) }
                })
            }
        case .rules:
            return rules.sorted { $0.hours < $1.hours }.map { join(app.text("After \($0.hours) h", table: "Exchange"), $0.action) }
        }
    }
}

/// Shows the differences between two plans. Nothing changes before the user saves.
struct OfferView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let offer: PlanOffer
    /// True takes the part from the other plan.
    @State private var choices: [PlanPart: Bool] = [:]
    @State private var problem: String?

    var body: some View {
        if let plan = session.household {
            let mine = Agreement(plan)
            let parts = PlanPart.allCases.filter { !mine.matches(offer.agreement, in: $0) }
            let conflict = plan.relation(to: offer.agreement) == .conflict
            let person = plan.exchange?.peer(offer.peer)?.person ?? ""
            List {
                Section {
                    LabeledContent(app.text("From", table: "Exchange"), value: person)
                    LabeledContent(app.text("Received", table: "Family"), value: app.timestamp(offer.received))
                    LabeledContent(app.text("My plan", table: "Exchange"), value: version(mine.revision))
                    LabeledContent(app.text("Other plan", table: "Exchange"), value: version(offer.agreement.revision))
                } footer: {
                    Text(conflict
                        ? app.text("Both plans changed separately. Select one side for each part. Then send your plan, so that both iPhones have the same one.", table: "Exchange")
                        : app.text("The other plan was made from your plan. Check the changes before you save.", table: "Exchange"))
                }
                ForEach(parts) { part in
                    Section(part.title(app)) {
                        difference(app.text("Only in my plan", table: "Exchange"), mine.lines(part, app), offer.agreement.lines(part, app))
                        difference(app.text("Only in the other plan", table: "Exchange"), offer.agreement.lines(part, app), mine.lines(part, app))
                        if part == .people, !plan.canTakePeople(from: offer) {
                            Text(ExchangeError.planWithoutMe.text(app)).foregroundStyle(.secondary)
                        }
                        if part == .people {
                            ForEach(leaving(plan)) { peer in
                                Text(app.text("The other version ends the trust in the iPhone of \(peer.person).", table: "Exchange")).foregroundStyle(.secondary)
                            }
                        }
                        Picker(app.text("Keep", table: "Exchange"), selection: $choices[part]) {
                            if choices[part] == nil { Text(app.text("Select", table: "Exchange")).tag(Bool?.none) }
                            Text(app.text("My version", table: "Exchange")).tag(Bool?.some(false))
                            if part != .people || plan.canTakePeople(from: offer) {
                                Text(app.text("Other version", table: "Exchange")).tag(Bool?.some(true))
                            }
                        }.accessibilityIdentifier("offer.\(part)")
                    }
                }
                Section {
                    Button(app.text("Save the selected plan", table: "Exchange"), systemImage: "checkmark") { save(parts) }
                        .disabled(parts.contains { choices[$0] == nil }).accessibilityIdentifier("offer.save")
                }
            }
            .onAppear {
                guard choices.isEmpty, !conflict else { return }
                for part in parts where part != .people || plan.canTakePeople(from: offer) { choices[part] = true }
            }
            .navigationTitle(app.text("Plan from \(person)", table: "Exchange"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .exchangeAlert($problem)
        }
    }

    private func leaving(_ plan: Household) -> [Peer] {
        plan.exchange?.active.filter { peer in
            plan.members.contains { $0.id == peer.member } && !offer.agreement.members.contains { $0.id == peer.member }
        } ?? []
    }

    private func version(_ revision: PlanRevision) -> String {
        app.text("Plan version \(revision.number)", table: "Family") + (revision.date.map { " · " + app.timestamp($0) } ?? "")
    }

    @ViewBuilder private func difference(_ title: String, _ lines: [String], _ other: [String]) -> some View {
        // The same lines in another order, or two people with changed IDs, are also a difference.
        let hidden = lines.allSatisfy(other.contains) && other.allSatisfy(lines.contains)
        let only = hidden ? lines : lines.filter { !other.contains($0) }
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            ForEach(Array(only.enumerated()), id: \.offset) { Text($0.element) }
            if only.isEmpty { Text(lines.isEmpty ? app.text("Not set") : app.text("No other lines", table: "Exchange")) }
        }.accessibilityElement(children: .combine)
    }

    private func save(_ parts: [PlanPart]) {
        do {
            try session.exchange { try $0.resolve(offer, taking: Set(parts.filter { choices[$0] == true })) }
            dismiss()
        } catch { problem = error.exchangeText(app) }
    }
}
