import Foundation

/// A stable ID identifies a person. Names, contacts and countries can change.
struct Member: Identifiable, Codable, Equatable {
    enum Role: String, Codable, CaseIterable { case coordinator, adult, child, support }

    var id = UUID()
    var name = ""
    var role: Role?
    var language: String?
    var zone: String?
    var phone = ""
    var duties = ""
    /// Only these members count for household supplies.
    var sharesSupplies = true
    /// A choice for the exchange in 0.6. Nothing reads a location now.
    var sharesLocation = false
}

struct Pet: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var caregiver: UUID?
    var note = ""
}

struct FamilyGroup: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var members: [UUID] = []
}

struct TrustedContact: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var phone = ""
    var note = ""
    var anotherRegion = false

    var valid: Bool { !name.trimmed.isEmpty || !phone.trimmed.isEmpty }
}

/// One installation. The ID contains no key and proves nothing until 0.6 adds device trust.
struct Device: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var owner: UUID?
    var replaced: Date?
    /// The record that followed on the same iPhone.
    var successor: UUID?
}

/// Identifies one agreed text of the plan. A confirmation applies to this ID only.
struct PlanRevision: Codable, Equatable {
    var id = UUID()
    var number = 1
    var date: Date?
}

struct PlanConfirmation: Identifiable, Codable, Equatable {
    var id = UUID()
    let member: UUID
    let revision: UUID
    let number: Int
    let date: Date
    let source: ReportSource
}

extension String {
    /// Keep a local number as typed. Reject a malformed international number.
    var contactPhone: String? {
        trimmed.hasPrefix("+") ? trimmed.internationalPhone : trimmed
    }
}

extension Household {
    var people: Int { members.count(where: \.sharesSupplies) }
    var consumers: Set<UUID> { Set(members.filter(\.sharesSupplies).map(\.id) + pets.map(\.id)) }
    /// The person who uses this iPhone.
    var me: UUID? { devices.first { $0.id == thisDevice }?.owner }

    func name(of id: UUID?, _ app: AppLocale) -> String {
        if let index = members.firstIndex(where: { $0.id == id }) {
            let name = members[index].name.trimmed
            return name.isEmpty ? app.text("Person \(index + 1)", table: "Family") : name
        }
        if let index = pets.firstIndex(where: { $0.id == id }) {
            let name = pets[index].name.trimmed
            return name.isEmpty ? app.text("Pet \(index + 1)", table: "Family") : name
        }
        return id == nil ? app.text("Not set") : app.text("Former member", table: "Family")
    }

    mutating func setOwner(_ member: UUID) {
        guard let index = devices.firstIndex(where: { $0.id == thisDevice }) else { return }
        devices[index].owner = member
    }

    mutating func save(_ member: Member) {
        if let index = members.firstIndex(where: { $0.id == member.id }) { members[index] = member }
        else { members.append(member) }
        renameOwner(member.id)
    }

    mutating func save(_ pet: Pet) {
        if let index = pets.firstIndex(where: { $0.id == pet.id }) { pets[index] = pet }
        else { pets.append(pet) }
        renameOwner(pet.id)
    }

    private var names: [(id: UUID, name: String)] {
        members.map { ($0.id, $0.name.trimmed) } + pets.map { ($0.id, $0.name.trimmed) }
    }

    /// The entered name. It is empty for a member who has only a number.
    func enteredName(of id: UUID) -> String { names.first { $0.id == id }?.name ?? "" }

    /// Only the user links a medicine. An equal name does not prove who the owner is.
    private mutating func renameOwner(_ id: UUID) {
        let name = enteredName(of: id)
        guard !name.isEmpty else { return }
        for index in medicines.indices where medicines[index].ownerID == id { medicines[index].owner = name }
    }

    mutating func removeMember(_ id: UUID) {
        members.removeAll { $0.id == id }
        for index in pets.indices where pets[index].caregiver == id { pets[index].caregiver = nil }
        for index in groups.indices { groups[index].members.removeAll { $0 == id } }
        for index in devices.indices where devices[index].owner == id { devices[index].owner = nil }
        confirmations.removeAll { $0.member == id }
        unlinkMedicines(id)
    }

    mutating func removePet(_ id: UUID) {
        pets.removeAll { $0.id == id }
        unlinkMedicines(id)
    }

    /// The text label stays on the package.
    private mutating func unlinkMedicines(_ id: UUID) {
        for index in medicines.indices where medicines[index].ownerID == id { medicines[index].ownerID = nil }
    }

    mutating func removeGroup(_ id: UUID) {
        groups.removeAll { $0.id == id }
        for index in windows.indices where windows[index].group == id { windows[index].group = nil }
    }

    /// A backup can be older than events from its device. A restored plan never reuses that device ID.
    func restored(over current: Household, at date: Date = .now) -> Household {
        var plan = self
        plan.restoredDate = date
        var device = Device()
        var known: Set<UUID> = [current.thisDevice]
        while let earlier = current.devices.first(where: { !known.contains($0.id) && $0.successor.map(known.contains) == true }) {
            known.insert(earlier.id)
        }
        // The backup can know a later record of this iPhone that the current plan does not have.
        while let later = plan.devices.first(where: { known.contains($0.id) && $0.successor.map { !known.contains($0) } == true })?.successor {
            known.insert(later)
        }
        if let index = plan.devices.lastIndex(where: { known.contains($0.id) }) {
            device.name = plan.devices[index].name
            device.owner = plan.devices[index].owner
            plan.devices[index].replaced = date
            plan.devices[index].successor = device.id
        }
        if device.owner == nil, plan.members.count == 1 { device.owner = plan.members[0].id }
        plan.devices.append(device)
        plan.thisDevice = device.id
        return plan
    }

    func ownerLabel(_ medicine: Medicine, _ app: AppLocale) -> String {
        medicine.ownerID.map { name(of: $0, app) } ?? medicine.owner
    }

    // MARK: Plan agreement

    private func sameAgreement(as other: Household) -> Bool {
        // A repeated save of the same point changes only its date.
        func undated(_ points: [MeetingPoint]) -> [MeetingPoint] {
            points.map { point in var point = point; point.updated = .distantPast; return point }
        }
        // Each iPhone sets these dates locally. They are not part of the agreement.
        func undated(_ windows: [ContactWindow]) -> [ContactWindow] {
            windows.map { window in
                var window = window
                window.agreed = .distantPast
                window.joined = [:]
                window.missed = [:]
                return window
            }
        }
        return city == other.city && members == other.members && pets == other.pets && groups == other.groups &&
            contacts == other.contacts && undated(points) == undated(other.points) && undated(windows) == undated(other.windows) &&
            windowNote == other.windowNote && rules == other.rules
    }

    /// Restored plans have their own revision and keep it.
    mutating func updateRevision(from old: Household, at date: Date = .now) {
        guard revision == old.revision, !sameAgreement(as: old) else { return }
        revision = PlanRevision(number: old.revision.number + 1, date: date)
    }

    mutating func confirm(_ member: UUID, source: ReportSource, at date: Date = .now) {
        confirmations.removeAll { $0.member == member && $0.revision == revision.id }
        confirmations.append(PlanConfirmation(member: member, revision: revision.id, number: revision.number, date: date, source: source))
    }

    func confirmation(of member: UUID) -> PlanConfirmation? {
        confirmations.last { $0.member == member }
    }

    var familyValid: Bool {
        let people = Set(members.map(\.id))
        let everyone = people.union(pets.map(\.id))
        return members.count <= 99 && everyone.count == members.count + pets.count &&
            pets.allSatisfy { $0.caregiver.map(people.contains) ?? true } &&
            Set(groups.map(\.id)).count == groups.count && groups.allSatisfy { group in
                Set(group.members).count == group.members.count && people.isSuperset(of: group.members)
            } &&
            Set(contacts.map(\.id)).count == contacts.count && contacts.allSatisfy(\.valid) &&
            Set(windows.map(\.id)).count == windows.count && windows.allSatisfy { window in
                window.valid && (window.group == nil || groups.contains { $0.id == window.group })
            } &&
            Set(rules.map(\.id)).count == rules.count && rules.allSatisfy { (1 ... 168).contains($0.hours) } &&
            (1 ... 168).contains(freshHours) &&
            Set(devices.map(\.id)).count == devices.count && devices.contains { $0.id == thisDevice } &&
            devices.allSatisfy { $0.owner.map(people.contains) ?? true } &&
            Set(confirmations.map(\.id)).count == confirmations.count &&
            medicines.allSatisfy { $0.ownerID.map(everyone.contains) ?? true }
    }
}
