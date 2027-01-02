import SwiftUI

extension Checklist.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .now: app.text("Do now", table: "Checklists")
        case .prepare: app.text("Prepare for a threat", table: "Checklists")
        case .pack: app.text("Pack", table: "Checklists")
        case .regular: app.text("Check regularly", table: "Checklists")
        case .own: app.text("Your lists", table: "Checklists")
        }
    }
}

extension AppLocale {
    /// The bundled lists have the same languages as the guides.
    func checklist(_ text: [String: String]) -> String { text[guides.language.rawValue] ?? text["en"] ?? "" }

    func detail(_ state: ChecklistState) -> String {
        guard let remaining = state.remaining else { return text("Unlock your plan to see the marks", table: "Checklists") }
        let count = remaining == 0 ? text("All items are marked", table: "Checklists") : text("Items left — \(remaining)", table: "Checklists")
        guard let checked = state.checked, let next = state.next else { return count }
        return count + "\n" + text("Last check — \(timestamp(checked))", table: "Checklists") + "\n"
            + (state.isDue(at: .now) ? text("Time to check again", table: "Checklists") : nextCheck(next))
    }

    func nextCheck(_ date: Date) -> String {
        text("Next check — \(date.formatted(.dateTime.day().month().year().locale(locale)))", table: "Checklists")
    }
}

/// The way from Now to all lists. With an unlocked plan, it shows the number of overdue checks.
struct ChecklistsLink: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session

    var body: some View {
        let due = session.household?.dueChecks(ChecklistCatalog.current(), at: .now).count ?? 0
        NavigationLink { ChecklistsView() } label: {
            DetailLabel(title: app.text("Checklists", table: "Checklists"),
                        detail: due > 0 ? app.text("Time to check again — \(due)", table: "Checklists")
                            : app.text("Leaving home, emergency bag, power cut, storm and other lists", table: "Checklists"), symbol: "checklist", color: .green)
        }.accessibilityIdentifier("now.checklists")
    }
}

/// A direct way to one list. It has no row if the list lost the support of its guides.
struct ChecklistLink: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let id: String
    let identifier: String

    var body: some View {
        // A guide update can withdraw a guide while this row is on the screen.
        let _ = PackageStore.shared.guideRevision
        if let list = ChecklistCatalog.find(id, in: session.household) {
            let state = ChecklistState(list: list, plan: session.household, publicMarks: ChecklistStore.shared.marks[id] ?? [:])
            NavigationLink { ChecklistView(id: id) } label: {
                DetailLabel(title: app.checklist(list.title), detail: app.detail(state), symbol: list.symbol)
            }.accessibilityIdentifier(identifier)
        }
    }
}

struct ChecklistsView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var draft = ""
    @State private var failed = false

    var body: some View {
        let _ = PackageStore.shared.guideRevision
        let lists = ChecklistCatalog.current()
        List {
            ForEach(Checklist.Kind.allCases, id: \.self) { kind in
                let group = lists.filter { $0.kind == kind }
                if !group.isEmpty {
                    Section(kind.title(app)) {
                        ForEach(group) { ChecklistLink(id: $0.id, identifier: "checklist.\($0.id)") }
                        if kind == .regular { phone }
                    }
                }
            }
            own
            Section {} footer: {
                Text(app.text("A mark is your own note. The app cannot check it and does not confirm that you are ready.", table: "Checklists"))
            }
        }
        .navigationTitle(app.text("Checklists", table: "Checklists"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .alert(app.text("Could not save"), isPresented: $failed) {
            Button(app.text("OK")) { session.error = nil }
        } message: {
            Text(session.error.map(app.text) ?? app.text("Changes were not saved. Check available storage and try again."))
        }
        .onChange(of: session.household == nil) { _, locked in if locked { draft = "" } }
    }

    /// The steps of these two screens depend on the iPhone and the countries.
    @ViewBuilder private var phone: some View {
        NavigationLink { RehearsalView() } label: {
            DetailLabel(title: app.text("Offline rehearsal", table: "Experience"), detail: app.text("Try the app without a connection.", table: "Experience"), symbol: "wifi.slash")
        }.accessibilityIdentifier("checklist.rehearsal")
        NavigationLink { SatelliteView() } label: {
            DetailLabel(title: app.text("Satellite connection", table: "Satellite"),
                        detail: app.text("Check before a trip what works without mobile coverage.", table: "Satellite"), symbol: "antenna.radiowaves.left.and.right")
        }.accessibilityIdentifier("checklist.satellite")
    }

    private var own: some View {
        Section(Checklist.Kind.own.title(app)) {
            if let plan = session.household {
                let lists = plan.ownLists
                ForEach(lists) { ChecklistLink(id: $0.id, identifier: "checklist.own") }
                if lists.count < ChecklistRecord.listLimit {
                    TextField(app.text("Name of the new list", table: "Checklists"), text: $draft, axis: .vertical)
                        .accessibilityIdentifier("checklists.name")
                    Button(app.text("Create the list", table: "Checklists"), systemImage: "plus") {
                        let record = ChecklistRecord(id: ChecklistRecord.newID(), title: draft.trimmed)
                        if session.update({ $0[checklist: record.id] = record }) { draft = "" } else { failed = true }
                    }
                    .inactive(!ChecklistRecord.valid(title: draft.trimmed))
                    .accessibilityIdentifier("checklists.create")
                }
            } else {
                Button(app.text("Unlock your plan to see your lists", table: "Checklists"), systemImage: "lock.fill") { Task { await session.unlock(app) } }
                    .disabled(session.opening).accessibilityIdentifier("checklists.unlock")
                if let error = session.error { Text(app.text(error)) }
            }
        }
    }
}

/// One text of the user in its own window. An alert cannot show why a text is too long.
private struct ChecklistTextEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(Session.self) private var session
    let title: String
    let limit: Int
    @State var text: String
    @State private var failed = false
    /// The editor stays open with the text if this is false.
    let save: (String) -> Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(title, text: $text, axis: .vertical).accessibilityIdentifier("checklist.text")
                } footer: {
                    Text("\(text.trimmed.count) / \(limit)")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(app.text("Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(app.text("Save")) {
                        if save(text.trimmed) { dismiss() } else { failed = true }
                    }
                    .disabled(text.trimmed.isEmpty || text.trimmed.count > limit).accessibilityIdentifier("checklist.saveText")
                }
            }
            .alert(app.text("Could not save"), isPresented: $failed) {
                Button(app.text("OK")) { session.error = nil }
            } message: {
                Text(session.error.map(app.text) ?? app.text("Unlock your family plan and try again."))
            }
        }
        .overlay { if phase != .active || session.hidden || session.household == nil { PrivacyCover() } }
    }
}

struct ChecklistView: View {
    /// The text in the editor: the name of the list or one item of the user.
    private enum Editing: Identifiable {
        case title, item(UUID)
        var id: String { if case let .item(id) = self { id.uuidString } else { "title" } }
    }

    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var draft = ""
    @State private var clearing = false
    @State private var deleting = false
    @State private var editing: Editing?
    @State private var failed = false
    private var store: ChecklistStore { .shared }

    var body: some View {
        // The text of the user must not stay after a lock. The list of the user is not available then.
        screen.onChange(of: session.household == nil) { _, locked in
            if locked {
                draft = ""
                editing = nil
            }
        }
    }

    @ViewBuilder private var screen: some View {
        let _ = PackageStore.shared.guideRevision
        if let list = ChecklistCatalog.find(id, in: session.household) {
            content(ChecklistState(list: list, plan: session.household, publicMarks: store.marks[id] ?? [:]))
        } else if ChecklistRecord.isOwn(id), session.household == nil {
            List {
                unlock(app.text("Unlock your plan to see your lists", table: "Checklists"))
                if let error = session.error { Text(app.text(error)) }
            }
            .navigationTitle(app.text("Checklists", table: "Checklists"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        } else {
            ContentUnavailableView(app.text("This checklist is not available", table: "Checklists"), systemImage: "checklist")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        }
    }

    private func content(_ state: ChecklistState) -> some View {
        let list = state.list
        return List {
            Section {
                if list.isPublic, store.damaged {
                    Label(app.text("The saved marks are not readable. Clear all marks to start again.", table: "Checklists"), systemImage: "exclamationmark.triangle")
                        .accessibilityIdentifier("checklist.damaged")
                }
                if list.kind != .own {
                    Label(app.checklist(list.note.text), systemImage: list.hasUrgentNote ? "exclamationmark.triangle.fill" : "info.circle")
                        .foregroundStyle(list.hasUrgentNote ? .red : .primary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("checklist.note")
                }
                // The first guide of the note tells what to do without this list.
                if list.hasUrgentNote, let card = Guide.catalog(app).first(where: { $0.id == list.note.basis.first?.guide }) {
                    NavigationLink { GuideView(guide: card) } label: { Label(card.title, systemImage: card.icon) }
                        .accessibilityIdentifier("checklist.urgentGuide")
                }
                Text(app.detail(state)).foregroundStyle(.secondary).accessibilityIdentifier("checklist.state")
                if !state.canMark { unlock(app.text("Unlock your plan to mark items", table: "Checklists")) }
                if state.plan == nil, let error = session.error { Text(app.text(error)) }
            }
            ForEach(list.groups.indices, id: \.self) { index in
                Section(app.checklist(list.groups[index].title)) {
                    ForEach(list.groups[index].items) { item in
                        ChecklistRow(id: item.id, text: app.checklist(item.text), detail: fact(item.fact), mark: state.mark(item),
                                     enabled: state.canMark) { set($0, item: item.id, in: list) }
                    }
                }
            }
            own(state)
            if list.id == ChecklistCatalog.leavingHome, let plan = session.household {
                NavigationLink { PlanGate { _ in BatchList() } } label: {
                    Label(app.text("Items in your supplies — \(plan.inventory.batches.count { $0.amount > 0 })", table: "Experience"), systemImage: "shippingbox")
                }
            }
            if session.household != nil, list.items.contains(where: { $0.buy != nil }) { shopping(state) }
            if state.canMark { actions(state) }
            if let plan = session.household, !list.isPublic { repetition(plan) }
            Section {
                NavigationLink { ChecklistPaperView(id: id, app: app) } label: { Label(app.text("Print or share PDF", table: "Family"), systemImage: "printer") }
                    .accessibilityIdentifier("checklist.print")
            }
            if list.kind == .own { management } else { guides(list) }
        }
        .navigationTitle(app.checklist(list.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .alert(app.text("Could not save"), isPresented: $failed) {
            Button(app.text("OK")) { session.error = nil }
        } message: {
            Text((session.household == nil ? nil : session.error).map(app.text) ?? app.text("Changes were not saved. Check available storage and try again."))
        }
        .sheet(item: $editing) { target in editor(target, state) }
    }

    @ViewBuilder private func editor(_ target: Editing, _ state: ChecklistState) -> some View {
        switch target {
        case .title:
            ChecklistTextEditor(title: app.text("Name", table: "Home"), limit: ChecklistRecord.titleLimit, text: state.list.title["en"] ?? "") { text in
                change { $0.title = text }
            }
        case let .item(id):
            ChecklistTextEditor(title: app.text("Edit the item", table: "Checklists"), limit: OwnChecklistItem.limit, text: state.own.first { $0.id == id }?.text ?? "") { text in
                change { record in
                    guard let index = record.own.firstIndex(where: { $0.id == id }) else { return }
                    record.own[index].text = text
                }
            }
        }
    }

    private var management: some View {
        Section {
            Button(app.text("Rename the list", table: "Checklists"), systemImage: "pencil") { editing = .title }
                .accessibilityIdentifier("checklist.rename")
            Button(app.text("Delete the list", table: "Checklists"), systemImage: "trash", role: .destructive) { deleting = true }
                .foregroundStyle(.red).accessibilityIdentifier("checklist.delete")
                .confirmationDialog(app.text("Delete the list and its items?", table: "Checklists"), isPresented: $deleting, titleVisibility: .visible) {
                    Button(app.text("Delete the list", table: "Checklists"), role: .destructive) {
                        if session.update({ $0.removeChecklist(id) }) { dismiss() } else { failed = true }
                    }.accessibilityIdentifier("checklist.confirmDelete")
                }
        }
    }

    private func unlock(_ title: String) -> some View {
        Button(title, systemImage: "lock.fill") { Task { await session.unlock(app) } }
            .disabled(session.opening).accessibilityIdentifier("checklist.unlock")
    }

    private func fact(_ fact: Checklist.Fact?) -> String? {
        guard let fact, let plan = session.household else { return nil }
        let count = switch fact {
        case .contact: plan.contacts.count { $0.anotherRegion && $0.valid }
        case .point: plan.points.count
        }
        return count == 0 ? app.text("Not in the plan", table: "Checklists") : app.text("In the plan — \(count)", table: "Checklists")
    }

    private func own(_ state: ChecklistState) -> some View {
        Section {
            if session.household == nil {
                if state.canMark { unlock(app.text("Unlock your plan to see your items", table: "Checklists")) }
            } else {
                ForEach(state.own) { item in
                    ChecklistRow(id: "own", text: item.text, detail: nil, mark: item.mark, enabled: true, own: .init(
                        edit: { editing = .item(item.id) },
                        up: item.id == state.own.first?.id ? nil : { update { $0.move(item.id, by: -1) } },
                        down: item.id == state.own.last?.id ? nil : { update { $0.move(item.id, by: 1) } },
                        remove: { update { $0.own.removeAll { $0.id == item.id } } }
                    )) { mark in
                        update { record in
                            guard let index = record.own.firstIndex(where: { $0.id == item.id }) else { return }
                            record.own[index].mark = mark
                        }
                    }
                }
                if state.own.count < ChecklistRecord.itemLimit {
                    TextField(app.text("New item", table: "Checklists"), text: $draft, axis: .vertical)
                        .accessibilityIdentifier("checklist.new")
                    Button(app.text("Add the item", table: "Checklists"), systemImage: "plus") {
                        let text = draft.trimmed
                        if update({ $0.own.append(OwnChecklistItem(text: text)) }) { draft = "" }
                    }
                    .inactive(!OwnChecklistItem(text: draft.trimmed).valid)
                    .accessibilityIdentifier("checklist.add")
                }
            }
        } header: {
            if state.canMark { Text(app.text("Your items", table: "Checklists")) }
        } footer: {
            if state.list.isPublic {
                Text(app.text("The marks on the ready-made items are visible on this iPhone without unlocking the plan. Your own items stay in the plan.", table: "Checklists"))
            }
        }
    }

    private func shopping(_ state: ChecklistState) -> some View {
        let items = state.missing(app.checklist)
        return Section {
            Button(app.text("Add to the shopping list — \(items.count)", table: "Checklists"), systemImage: "cart.badge.plus") {
                if !session.update({ $0.inventory.purchases += items.map { Purchase(item: $0, amount: 1) } }) { failed = true }
            }
            .inactive(items.isEmpty).accessibilityIdentifier("checklist.shop")
            NavigationLink { PlanGate { _ in ShoppingView() } } label: { Label(app.text("Shopping list"), systemImage: "cart") }
                .accessibilityIdentifier("checklist.shopping")
        } footer: {
            Text(app.text("The app adds the things from items without a mark, one of each. First mark the items that you do not need. The supplies calculate water, food and power.", table: "Checklists"))
        }
    }

    private func repetition(_ plan: Household) -> some View {
        Section {
            Picker(app.text("Check again after", table: "Checklists"), selection: Binding(get: { plan[checklist: id].interval }, set: { days in update { $0.interval = days } })) {
                Text(app.text("As for the supplies — \(app.days(plan.inventory.reviewDays))", table: "Checklists")).tag(Int?.none)
                ForEach([30, 90, 180, 365], id: \.self) { Text(app.days($0)).tag(Int?.some($0)) }
            }
            .accessibilityIdentifier("checklist.interval")
            NavigationLink { PlanGate { _ in ReviewView() } } label: { Label(app.text("Review and reminders"), systemImage: "bell") }
                .accessibilityIdentifier("checklist.reminders")
        } footer: {
            Text(app.text("The time starts from the saved date of the check. A reminder does not show the name of the list.", table: "Checklists"))
        }
    }

    private func actions(_ state: ChecklistState) -> some View {
        Section {
            if !state.list.isPublic {
                Button(app.text("Save the date of the check", table: "Checklists"), systemImage: "calendar.badge.checkmark") { update { $0.checked = .now } }
                    .inactive(state.remaining != 0).accessibilityIdentifier("checklist.finish")
            }
            Button(app.text("Clear all marks", table: "Checklists"), systemImage: "arrow.counterclockwise") { clearing = true }
                .inactive(!state.hasMarks && !(state.list.isPublic && store.damaged)).accessibilityIdentifier("checklist.clear")
                .confirmationDialog(app.text("Clear all marks?", table: "Checklists"), isPresented: $clearing, titleVisibility: .visible) {
                    Button(app.text("Clear all marks", table: "Checklists"), role: .destructive) { clear(state) }.accessibilityIdentifier("checklist.confirmClear")
                } message: {
                    if state.plan == nil {
                        Text(app.text("The marks on your own items stay. Unlock the plan to clear them too.", table: "Checklists"))
                    }
                }
        } footer: {
            if !state.list.isPublic {
                Text(app.text("Mark each item as done or not needed before you save the date. Clear the marks to start the next check.", table: "Checklists"))
            }
        }
    }

    @ViewBuilder private func guides(_ list: Checklist) -> some View {
        let ids = list.guideIDs
        let cards = Guide.catalog(app).filter { ids.contains($0.id) }
        Section(app.text("Guides")) {
            ForEach(cards) { card in
                NavigationLink { GuideView(guide: card) } label: { Label(card.title, systemImage: card.icon) }
                    .accessibilityIdentifier("checklist.guide.\(card.id)")
            }
        }
    }

    private func set(_ mark: ChecklistMark?, item: String, in list: Checklist) {
        guard list.isPublic else { update { $0.marks[item] = mark }; return }
        do { try store.set(mark, item: item, in: list.id) } catch { failed = true }
    }

    private func clear(_ state: ChecklistState) {
        if state.list.isPublic {
            do { try store.clear(id) } catch { failed = true; return }
        }
        if state.plan != nil, state.plan?[checklist: id] != ChecklistRecord(id: id) { update { $0.clearMarks() } }
    }

    @discardableResult private func update(_ edit: (inout ChecklistRecord) -> Void) -> Bool {
        let saved = session.update { edit(&$0[checklist: id]) }
        if !saved { failed = true }
        return saved
    }

    /// The editor shows its own message after a failed save.
    private func change(_ edit: (inout ChecklistRecord) -> Void) -> Bool { session.update { edit(&$0[checklist: id]) } }
}

/// A tap marks the item as done. The menu has the other choices.
struct ChecklistRow: View {
    /// The actions on an item that the user wrote.
    struct Own {
        let edit: () -> Void
        let up: (() -> Void)?
        let down: (() -> Void)?
        let remove: () -> Void
    }

    @Environment(\.appLocale) private var app
    let id: String
    let text: String
    let detail: String?
    let mark: ChecklistMark?
    let enabled: Bool
    var skippable = true
    var own: Own?
    let set: (ChecklistMark?) -> Void
    @State private var asking = false

    private var symbol: String {
        switch mark {
        case .done: "checkmark.circle.fill"
        case .skipped: "minus.circle"
        case nil: "circle"
        }
    }

    private var value: String {
        switch mark {
        case .done: app.text("Done")
        case .skipped: app.text("Not needed", table: "Checklists")
        case nil: enabled ? app.text("Not marked", table: "Checklists") : app.text("Locked")
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Button { set(mark == nil ? .done : nil) } label: {
                Label {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(text).foregroundStyle(mark == nil ? .primary : .secondary)
                        if let detail { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
                        if mark == .skipped { Text(value).font(.subheadline).foregroundStyle(.secondary) }
                    }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: enabled ? symbol : "lock").foregroundStyle(mark == .done ? .green : .secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!enabled)
            .accessibilityLabel([text, detail].compactMap(\.self).joined(separator: ". "))
            .accessibilityValue(value)
            .accessibilityIdentifier("checklist.item.\(id)")
            if enabled, skippable {
                Menu {
                    Button(app.text("Done"), systemImage: "checkmark.circle") { set(.done) }
                    Button(app.text("Not needed", table: "Checklists"), systemImage: "minus.circle") { set(.skipped) }
                    if mark != nil { Button(app.text("Clear the mark", table: "Checklists"), systemImage: "circle") { set(nil) } }
                    if let own {
                        Button(app.text("Edit", table: "Home"), systemImage: "pencil", action: own.edit)
                        if let up = own.up { Button(app.text("Move up", table: "Home"), systemImage: "arrow.up", action: up) }
                        if let down = own.down { Button(app.text("Move down", table: "Home"), systemImage: "arrow.down", action: down) }
                        Button(app.text("Remove"), systemImage: "trash", role: .destructive) { asking = true }
                    }
                } label: {
                    Image(systemName: "ellipsis").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                }
                .accessibilityLabel(app.text("Options for “\(text)”", table: "Checklists"))
                .accessibilityIdentifier("checklist.menu.\(id)")
            }
        }
        .confirmationDialog(app.text("Remove from the plan?"), isPresented: $asking, titleVisibility: .visible) {
            Button(app.text("Remove"), role: .destructive) { own?.remove() }.accessibilityIdentifier("item.confirmRemove")
        }
    }
}

extension View {
    /// A form keeps the title of a disabled button black, so the button looks as if it works.
    func inactive(_ inactive: Bool) -> some View {
        disabled(inactive).foregroundStyle(inactive ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
    }
}

/// The marks outside the plan: the way to start again, also after damage of the file.
struct ClearPublicMarks: View {
    @Environment(\.appLocale) private var app
    let list: String
    @State private var failed = false
    private var store: ChecklistStore { .shared }

    var body: some View {
        if store.damaged {
            Label(app.text("The saved marks are not readable. Clear all marks to start again.", table: "Checklists"), systemImage: "exclamationmark.triangle")
        }
        if store.damaged || store.marks[list]?.isEmpty == false {
            Button(app.text("Clear all marks", table: "Checklists"), systemImage: "arrow.counterclockwise") {
                do { try store.clear(list) } catch { failed = true }
            }
            .accessibilityIdentifier("checklist.clear")
            .publicMarksAlert($failed)
        }
    }
}

extension View {
    func publicMarksAlert(_ failed: Binding<Bool>) -> some View { modifier(PublicMarksAlert(failed: failed)) }
}

private struct PublicMarksAlert: ViewModifier {
    @Environment(\.appLocale) private var app
    @Binding var failed: Bool

    func body(content: Content) -> some View {
        content.alert(app.text("Could not save"), isPresented: $failed) { Button(app.text("OK")) {} } message: {
            Text(app.text("Changes were not saved. Check available storage and try again."))
        }
    }
}
