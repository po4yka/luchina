import SwiftUI

struct MedicineCabinet: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    var outage = false
    @State private var query = ""
    @State private var adding = false

    var body: some View {
        if let plan = session.household {
            let items = plan.medicines.filter { $0.matches(query.trimmed) && (!outage || $0.hasStock) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            TimelineView(.everyMinute) { tick in
                List {
                    if outage {
                        Section {
                            Label(app.text("Check medicine storage"), systemImage: "bolt.slash")
                        }
                    } else {
                        Button(app.text("Add medicine"), systemImage: "plus.circle") { adding = true }
                            .accessibilityIdentifier("cabinet.add")
                    }
                    if items.isEmpty {
                        ContentUnavailableView(query.isEmpty ? app.text("No items") : app.text("No results"), systemImage: "pills")
                    } else {
                        ForEach(items) { item in
                            MedicineLink(item: item, date: tick.date, outage: outage)
                        }
                    }
                    if !outage {
                        Section {
                            NavigationLink(app.text("Review and reminders")) { ReviewView() }
                        } footer: {
                            Text(app.text("Set the household estimate in days separately in Supplies."))
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: app.text("Name, owner or code"))
            .navigationTitle(outage ? app.text("Storage conditions") : app.text("Medicine cabinet"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .sheet(isPresented: $adding) { MedicineEditor() }
        }
    }
}

struct MedicineLink: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let item: Medicine
    let date: Date
    var outage = false

    var body: some View {
        let warnings = item.warnings(at: date, app: app)
        let amount = item.quantity.map { app.quantity($0) + " " + item.unit } ?? app.text("Unknown")
        let owner = session.household?.ownerLabel(item, app) ?? item.owner
        let details = outage ? [owner, item.place, item.storage.trimmed.isEmpty ? app.text("Not set") : item.storage] :
            [owner, amount.trimmed, item.place]
        NavigationLink { MedicineDetail(id: item.id) } label: {
            DetailLabel(title: item.name, detail: (details + warnings).filter { !$0.isEmpty }.joined(separator: " · "),
                        symbol: warnings.isEmpty ? "pills" : "exclamationmark.triangle",
                        color: warnings.isEmpty ? .blue : .orange)
        }.accessibilityIdentifier("cabinet.record")
    }
}

private struct MedicineDetail: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(Session.self) private var session
    let id: UUID
    @State private var editing = false
    @State private var removing = false
    @State private var photo: LabelPhoto?
    @State private var failed = false

    var body: some View {
        if let item = session.household?.medicines.first(where: { $0.id == id }) {
            List {
                Section {
                    Button(app.text("Edit and review"), systemImage: "pencil") { editing = true }
                        .accessibilityIdentifier("cabinet.edit")
                    TimelineView(.everyMinute) { tick in
                        ForEach(item.warnings(at: tick.date, app: app), id: \.self) { warning in
                            Label(warning, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                        }
                    }
                    field(app.text("Owner"), session.household?.ownerLabel(item, app) ?? item.owner)
                    field(app.text("Quantity"), item.quantity.map { app.quantity($0) + " " + item.unit } ?? app.text("Unknown"))
                    if let threshold = item.threshold {
                        field(app.text("Replenish at or below"), app.quantity(threshold) + " " + item.unit)
                    }
                    field(app.text("Expiration date"), item.expires?.date()?.formatted(.dateTime.day().month().year().locale(app.locale)) ?? app.text("Unknown"))
                }
                Section(app.text("Storage conditions")) {
                    field(app.text("Storage place"), item.place)
                    Text(verbatim: item.storage.trimmed.isEmpty ? app.text("Not set") : item.storage)
                }
                Section {
                    labelField(.genericName, item)
                    labelField(.manufacturer, item)
                    labelField(.package, item)
                    labelField(.code, item)
                    labelField(.instructions, item)
                    field(app.text("Personal schedule"), item.schedule)
                    ForEach(item.photos) { image in
                        Button { photo = image } label: { MedicineImage(photo: image) }
                    }
                }
                Button(app.text("Remove"), role: .destructive) { removing = true }
                    .accessibilityIdentifier("cabinet.remove")
            }
            .navigationTitle(item.name)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $editing) { MedicineEditor(existing: item) }
            .sheet(item: $photo) { PhotoViewer(jpeg: $0.jpeg, label: app.text("Label photos")) }
            .confirmationDialog(app.text("Remove medicine and photos?"), isPresented: $removing, titleVisibility: .visible) {
                Button(app.text("Remove"), role: .destructive) {
                    if session.update({ $0.medicines.removeAll { $0.id == id } }) { dismiss() }
                    else { failed = true }
                }.accessibilityIdentifier("cabinet.confirmRemove")
            }
            .alert(app.text("Could not save"), isPresented: $failed) {
                Button(app.text("OK")) { session.error = nil }
            }
        }
    }

    private func labelField(_ field: LabelField, _ item: Medicine) -> some View {
        self.field(field.title(app), item[keyPath: field.path])
    }

    @ViewBuilder private func field(_ title: String, _ value: String) -> some View {
        if !value.trimmed.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Text(verbatim: value)
            }.accessibilityElement(children: .combine)
        }
    }
}

private struct MedicineEditor: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    var existing: Medicine?
    @State private var draft = Medicine()
    @State private var quantity = ""
    @State private var threshold = ""
    @State private var loaded = false

    private var candidate: Medicine? {
        var value = draft
        value.quantity = quantity.stockNumber(app)
        value.threshold = threshold.stockNumber(app)
        guard (quantity.trimmed.isEmpty || value.quantity != nil),
              (threshold.trimmed.isEmpty || value.threshold != nil), value.valid else { return nil }
        return value
    }

    @ViewBuilder private var ownerPicker: some View {
        if let plan = session.household {
            Picker(app.text("Member or pet", table: "Family"), selection: $draft.ownerID) {
                Text(app.text("Not set")).tag(UUID?.none)
                ForEach(plan.members.map(\.id) + plan.pets.map(\.id), id: \.self) { id in
                    Text(plan.name(of: id, app)).tag(UUID?.some(id))
                }
            }
            .onChange(of: draft.ownerID) { _, id in
                // Keep the last label if the link is removed or the person has no name.
                if let name = id.map(plan.enteredName(of:)), !name.isEmpty { draft.owner = name }
            }
        }
    }

    var body: some View {
        Editor(title: existing == nil ? app.text("Add medicine") : app.text("Edit and review"),
               draft: loaded ? [draft, quantity, threshold] as [AnyHashable] : nil, valid: candidate != nil, save: save) {
            Section {
                EntryField(title: app.text("Trade name"), prompt: app.text("Required"), text: $draft.name, fieldID: "medicine.name")
                ownerPicker
                if draft.ownerID == nil {
                    EntryField(title: app.text("Owner"), prompt: app.text("Optional"), text: $draft.owner, fieldID: "medicine.owner")
                }
                EntryField(title: app.text("Package code"), prompt: app.text("Optional"), text: $draft.code, fieldID: "medicine.code")
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            MedicineImport(draft: $draft)
            Section(app.text("Package")) {
                EntryField(title: app.text("Generic name"), prompt: app.text("Optional"), text: $draft.genericName, fieldID: "medicine.generic")
                if !draft.genericName.trimmed.isEmpty {
                    Toggle(app.text("I verified the generic name"), isOn: $draft.genericConfirmed)
                        .accessibilityIdentifier("medicine.confirmGeneric")
                }
                EntryField(title: app.text("Manufacturer"), prompt: app.text("Optional"), text: $draft.manufacturer)
                EntryField(title: app.text("Package"), prompt: app.text("Optional"), text: $draft.package)
            }
            Section {
                EntryField(title: app.text("Quantity"), prompt: app.text("Unknown"), text: $quantity, keyboard: .decimalPad, fieldID: "medicine.quantity")
                EntryField(title: app.text("Unit"), prompt: app.text("Optional"), text: $draft.unit)
                EntryField(title: app.text("Replenish at or below"), prompt: "0", text: $threshold, keyboard: .decimalPad, fieldID: "medicine.threshold")
                Toggle(app.text("Has an expiration date"), isOn: Binding(
                    get: { draft.expires != nil }, set: { draft.expires = $0 ? ExpirationDay(.now) : nil }
                ))
                if draft.expires != nil {
                    DatePicker(app.text("Expiration date"), selection: Binding(
                        get: { draft.expires?.date() ?? .now }, set: { draft.expires = ExpirationDay($0) }
                    ), displayedComponents: .date)
                }
            } footer: {
                if (!quantity.trimmed.isEmpty && quantity.stockNumber(app) == nil) ||
                    (!threshold.trimmed.isEmpty && threshold.stockNumber(app) == nil) {
                    Text(app.text("Enter a nonnegative number with up to three decimal places."))
                }
            }
            Section {
                EntryField(title: app.text("Storage place"), prompt: app.text("Optional"), text: $draft.place)
                EntryField(title: app.text("Storage conditions"), prompt: app.text("Optional"), text: $draft.storage, fieldID: "medicine.storage")
            }
            Section {
                EntryField(title: app.text("Label instructions"), prompt: app.text("Optional"), text: $draft.instructions)
                EntryField(title: app.text("Personal schedule"), prompt: app.text("Optional"), text: $draft.schedule, fieldID: "medicine.schedule")
            } footer: {
                Text(app.text("Only your notes are saved. The app does not calculate doses."))
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let existing {
                draft = existing
                quantity = existing.quantity.map(app.quantity) ?? ""
                threshold = existing.threshold.map(app.quantity) ?? ""
            }
        }
    }

    private func save() -> Bool {
        guard let candidate else { return false }
        return session.update { plan in
            if let existing {
                guard let index = plan.medicines.firstIndex(where: { $0.id == existing.id }) else { throw VaultError.corrupted }
                plan.medicines[index] = candidate
            } else { plan.medicines.append(candidate) }
        }
    }
}
