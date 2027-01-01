import SwiftUI

extension Member.Role {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .coordinator: app.text("Coordinator", table: "Family")
        case .adult: app.text("Adult", table: "Family")
        case .child: app.text("Child", table: "Family")
        case .support: app.text("Needs support", table: "Family")
        }
    }
}

struct MembersView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var member: Member?
    @State private var pet: Pet?
    @State private var group: FamilyGroup?
    @State private var device: Device?
    @State private var failed = false

    var body: some View {
        if let plan = session.household {
            List {
                Section(app.text("Household members")) {
                    ForEach(plan.members) { item in
                        Button { member = item } label: {
                            DetailLabel(title: plan.name(of: item.id, app), detail: details(item, plan), symbol: "person.fill", color: .purple)
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("member.row")
                        .swipeRemoval(plan.canRemove(item) ? {
                            failed = !session.update { $0.removeMember(item.id) }
                        } : nil)
                    }
                    if plan.members.count < 99 {
                        Button(app.text("Add member", table: "Family"), systemImage: "plus.circle.fill") { member = Member() }
                            .accessibilityIdentifier("member.add")
                    }
                }
                Section(app.text("Pets", table: "Family")) {
                    ForEach(plan.pets) { item in
                        Button { pet = item } label: {
                            DetailLabel(title: plan.name(of: item.id, app),
                                        detail: item.caregiver.map { plan.name(of: $0, app) } ?? app.text("No caregiver", table: "Family"),
                                        symbol: "pawprint.fill", color: .brown)
                        }.buttonStyle(.plain)
                        .swipeRemoval { failed = !session.update { $0.removePet(item.id) } }
                    }
                    if plan.pets.count < 99 {
                        Button(app.text("Add pet", table: "Family"), systemImage: "plus.circle.fill") { pet = Pet() }
                            .accessibilityIdentifier("pet.add")
                    }
                }
                Section {
                    ForEach(plan.groups) { item in
                        Button { group = item } label: {
                            DetailLabel(title: item.name, detail: item.members.map { plan.name(of: $0, app) }.joined(separator: ", "),
                                        symbol: "person.3.fill", color: .blue)
                        }.buttonStyle(.plain)
                        .swipeRemoval { failed = !session.update { $0.removeGroup(item.id) } }
                    }
                    Button(app.text("Add group", table: "Family"), systemImage: "plus.circle.fill") { group = FamilyGroup() }
                        .accessibilityIdentifier("group.add")
                } header: {
                    Text(app.text("Groups", table: "Family"))
                } footer: {
                    Text(app.text("A contact time can apply to one group. If you remove the group, its contact times apply to all members.", table: "Family"))
                }
                Section {
                    ForEach(plan.devices.filter { $0.replaced == nil }) { item in
                        Button { device = item } label: {
                            DetailLabel(title: deviceName(item, plan),
                                        detail: item.owner.map { plan.name(of: $0, app) } ?? app.text("No owner", table: "Family"),
                                        symbol: "iphone", color: .gray)
                        }.buttonStyle(.plain).accessibilityIdentifier("device.row")
                    }
                } header: {
                    Text(app.text("iPhones", table: "Family"))
                } footer: {
                    Text(app.text("This list identifies iPhones in the plan. Family → Trusted iPhones connects them.", table: "Family"))
                }
            }
            .navigationTitle(app.text("Members, pets and groups", table: "Family"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $member) { MemberEditor(draft: $0, plan: plan) }
            .sheet(item: $pet) { PetEditor(draft: $0, plan: plan) }
            .sheet(item: $group) { GroupEditor(draft: $0, plan: plan) }
            .sheet(item: $device) { DeviceEditor(draft: $0, plan: plan) }
            .saveFailureAlert($failed)
        }
    }

    private func deviceName(_ item: Device, _ plan: Household) -> String {
        if item.id == plan.thisDevice { return app.text("This iPhone", table: "Family") + (item.name.isEmpty ? "" : " · " + item.name) }
        return item.name.isEmpty ? app.text("Another iPhone", table: "Family") : item.name
    }

    private func details(_ item: Member, _ plan: Household) -> String {
        let values = [
            item.role?.title(app),
            item.id == plan.me ? app.text("Uses this iPhone", table: "Family") : nil,
            item.language.map { app.languageName($0) },
            item.zone,
            item.sharesSupplies ? nil : app.text("Does not use household supplies", table: "Family"),
        ].compactMap(\.self)
        return values.isEmpty ? app.text("Not set") : values.joined(separator: " · ")
    }
}

extension AppLocale {
    func languageName(_ code: String) -> String { currentLocale.localizedString(forLanguageCode: code)?.capitalized(with: currentLocale) ?? code }
}

private struct MemberEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: Member
    let plan: Household

    private var lastConsumer: Bool { !plan.members.contains { $0.id != draft.id && $0.sharesSupplies } }

    var body: some View {
        Editor(title: app.text("Member", table: "Family"), draft: draft,
               valid: draft.phone.contactPhone != nil && (draft.sharesSupplies || !lastConsumer), remove: remove, save: {
            session.update { $0.save(cleaned) }
        }) {
            Section {
                EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.name, fieldID: "member.name")
                Picker(app.text("Role", table: "Family"), selection: $draft.role) {
                    Text(app.text("Not set")).tag(Member.Role?.none)
                    ForEach(Member.Role.allCases, id: \.self) { Text($0.title(app)).tag(Member.Role?.some($0)) }
                }.pickerStyle(.navigationLink).accessibilityIdentifier("member.role")
                NavigationLink { LanguagePicker(selection: $draft.language) } label: {
                    LabeledContent(app.text("Language"), value: draft.language.map { app.languageName($0) } ?? app.text("Not set"))
                }
                NavigationLink { ZonePicker(app: app, title: app.text("Time zone", table: "Family"), selection: $draft.zone) } label: {
                    LabeledContent(app.text("Time zone", table: "Family"), value: draft.zone ?? app.text("Not set"))
                }
                PhoneField(phone: $draft.phone)
            }
            Section {
                EntryField(title: app.text("Responsibilities", table: "Family"), prompt: app.text("For example, collect the documents", table: "Family"),
                           text: $draft.duties, fieldID: "member.duties")
            }
            Section {
                Toggle(app.text("Uses household supplies", table: "Family"), isOn: $draft.sharesSupplies)
                    .disabled(draft.sharesSupplies && lastConsumer)
            } footer: {
                Text(app.text("Turn this off for a member who lives in another place. The supply estimate counts only people and pets who use the supplies.", table: "Family"))
            }
            Section {
                Toggle(app.text("Agrees to share location", table: "Family"), isOn: $draft.sharesLocation)
                    .accessibilityIdentifier("member.location")
            } footer: {
                Text(app.text("Off by default. For your own record, this lets you add a location to a status. The app reads it only when you tap the button.", table: "Family") + " "
                    + app.text("If you turn this off, the app also removes the location from statuses that wait for a receipt. It cannot delete copies on other iPhones.", table: "Location"))
            }
        }
    }

    private var remove: (() -> Bool)? {
        guard let saved = plan.members.first(where: { $0.id == draft.id }), plan.canRemove(saved) else { return nil }
        return { session.update { $0.removeMember(saved.id) } }
    }

    private var cleaned: Member {
        var value = draft
        value.name = draft.name.trimmed
        value.phone = draft.phone.contactPhone ?? draft.phone
        return value
    }
}

struct PhoneField: View {
    @Environment(\.appLocale) private var app
    @Binding var phone: String

    var body: some View {
        EntryField(title: app.text("Phone"), prompt: app.text("Optional"), text: $phone, keyboard: .phonePad, fieldID: "contact.phone")
        if phone.contactPhone == nil {
            Text(app.text("Check the international number after the + sign.", table: "Family")).foregroundStyle(.secondary)
        }
    }
}

private struct LanguagePicker: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: String?
    @State private var query = ""

    private var codes: [String] {
        let first = AppLanguage.allCases.map(\.rawValue)
        let rest = Locale.LanguageCode.isoLanguageCodes.map(\.identifier)
            .filter { $0.count == 2 && !first.contains($0) && app.currentLocale.localizedString(forLanguageCode: $0) != nil }
            .sorted { app.languageName($0).localizedStandardCompare(app.languageName($1)) == .orderedAscending }
        return first + rest
    }

    var body: some View {
        List {
            Button(app.text("Not set")) { selection = nil; dismiss() }
            ForEach(codes.filter { query.isEmpty || app.languageName($0).localizedStandardContains(query) }, id: \.self) { code in
                Button { selection = code; dismiss() } label: {
                    HStack {
                        Text(app.languageName(code))
                        Spacer()
                        if selection == code { Image(systemName: "checkmark") }
                    }
                }.accessibilityAddTraits(selection == code ? .isSelected : [])
            }
        }.navigationTitle(app.text("Language")).searchable(text: $query)
    }
}

private struct PetEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: Pet
    let plan: Household

    var body: some View {
        Editor(title: app.text("Pet", table: "Family"), draft: draft,
               remove: plan.pets.contains { $0.id == draft.id } ? { session.update { $0.removePet(draft.id) } } : nil, save: {
            draft.name = draft.name.trimmed
            return session.update { $0.save(draft) }
        }) {
            EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.name, fieldID: "pet.name")
            Picker(app.text("Caregiver", table: "Family"), selection: $draft.caregiver) {
                Text(app.text("Not set")).tag(UUID?.none)
                ForEach(plan.members) { Text(plan.name(of: $0.id, app)).tag(UUID?.some($0.id)) }
            }.pickerStyle(.navigationLink)
            EntryField(title: app.text("Notes", table: "Family"), prompt: app.text("Optional"), text: $draft.note)
        }
    }
}

private struct GroupEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: FamilyGroup
    let plan: Household

    var body: some View {
        Editor(title: app.text("Group", table: "Family"), draft: [draft.name, Set(draft.members)] as [AnyHashable],
               valid: !draft.name.trimmed.isEmpty && !draft.members.isEmpty,
               remove: plan.groups.contains { $0.id == draft.id } ? { session.update { $0.removeGroup(draft.id) } } : nil, save: {
            session.update { plan in
                if let index = plan.groups.firstIndex(where: { $0.id == draft.id }) { plan.groups[index] = draft }
                else { plan.groups.append(draft) }
            }
        }) {
            EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Required"), text: $draft.name, fieldID: "group.name")
            Section(app.text("Household members")) {
                ForEach(plan.members) { member in
                    Toggle(plan.name(of: member.id, app), isOn: Binding(
                        get: { draft.members.contains(member.id) },
                        set: { on in
                            draft.members.removeAll { $0 == member.id }
                            if on { draft.members.append(member.id) }
                        }
                    ))
                }
            }
        }
    }
}

private struct DeviceEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State var draft: Device
    let plan: Household

    var body: some View {
        Editor(title: "iPhone", draft: draft, save: {
            session.update { plan in
                guard let index = plan.devices.firstIndex(where: { $0.id == draft.id }) else { throw VaultError.corrupted }
                plan.devices[index] = draft
            }
        }) {
            EntryField(title: app.text("Name", table: "Family"), prompt: app.text("Optional"), text: $draft.name)
            Section {
                Picker(app.text("Owner"), selection: $draft.owner) {
                    Text(app.text("Not set")).tag(UUID?.none)
                    ForEach(plan.members) { Text(plan.name(of: $0.id, app)).tag(UUID?.some($0.id)) }
                }.pickerStyle(.navigationLink).accessibilityIdentifier("device.owner")
            } footer: {
                if draft.id == plan.thisDevice, plan.exchange != nil {
                    Text(app.text("Another owner starts without trusted iPhones. The app deletes the messages and unsent data of the earlier owner.", table: "Exchange"))
                }
            }
        }
    }
}
