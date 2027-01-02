import AVFoundation
import MessageUI
import SwiftUI

struct ReadinessLine: Identifiable, Equatable {
    enum Kind: CaseIterable { case supplies, checklists, guideVoice, phraseVoices, maps, storage, backup, exchange, rehearsal, satellite, unavailable }

    enum State { case good, attention, unknown, info }

    let id: Kind
    let detail: String
    let state: State
}

@MainActor struct ReadinessFacts {
    var plan: Household?
    var voices: Set<String>?
    var phraseLanguages: [String] = []
    var maps: [PackageManifest] = []
    var canDownload = false
    var freeSpace: Int64 = 0
    var installedSize: Int64 = 0
    var level: StorageLevel?
    var backup: Date?
    var check: BackupCheck?
    var rehearsal: Date?
    var hiddenGuides = 0
    var missing: [String] = []

    private static let guideIDs = GuideLibrary.names("Guides")

    nonisolated static func installedVoices() async -> Set<String> {
        Set(await VoiceActor.installed().filter { !$0.voiceTraits.contains(.isNoveltyVoice) }
            .compactMap { Locale.Language(identifier: $0.language).languageCode?.identifier })
    }

    static func current(plan: Household?, voices: Set<String>?, app: AppLocale) -> Self {
        let packages = PackageStore.shared
        let settings = PublicSettings.store
        var missing = Tool.all.filter { !$0.isAvailable() }.map { $0.title(app) }
        if !MFMessageComposeViewController.canSendText() { missing.append(app.text("SMS", table: "Experience")) }
        if !packages.trust.canDownload { missing.append(app.text("Package downloads", table: "Experience")) }
        return Self(plan: plan, voices: voices, phraseLanguages: Phrasebook.bundled.available, maps: packages.savedMaps.map(\.manifest),
                    canDownload: packages.trust.canDownload, freeSpace: packages.freeSpace,
                    installedSize: packages.installed.values.reduce(0) { $0 + $1.manifest.size },
                    level: settings.string(forKey: PublicSettings.storageLevel).flatMap(StorageLevel.init),
                    backup: PublicSettings.date(PublicSettings.backupDate), check: BackupCheck.last(),
                    rehearsal: PublicSettings.date(PublicSettings.rehearsalDate),
                    hiddenGuides: guideIDs.subtracting(GuideLibrary.bundled.guides.map(\.id)).count, missing: missing)
    }

    func lines(_ app: AppLocale, at date: Date) -> [ReadinessLine] {
        ReadinessLine.Kind.allCases.map { kind in
            let (detail, state) = switch kind {
            case .supplies: supplies(app, date)
            case .checklists: checklists(app, date)
            case .guideVoice: guideVoice(app)
            case .phraseVoices: phraseVoices(app)
            case .maps: maps(app)
            case .storage: storage(app)
            case .backup: backup(app, date)
            case .exchange: exchange(app, date)
            case .rehearsal: rehearsal(app, date)
            case .satellite: Self.satellite(app, catalog: .bundled, isSupported: SatelliteDevice.isSupported())
            case .unavailable: unavailable(app)
            }
            return ReadinessLine(id: kind, detail: detail, state: state)
        }
    }

    private typealias Value = (String, ReadinessLine.State)

    private func isOld(_ value: Date, _ now: Date, _ plan: Household) -> Bool {
        Calendar.current.date(byAdding: .day, value: plan.inventory.reviewDays, to: value).map { $0 <= now } ?? true
    }

    private func locked(_ app: AppLocale) -> Value { (app.text("Unknown. Unlock the plan to check.", table: "Experience"), .unknown) }

    private func supplies(_ app: AppLocale, _ date: Date) -> Value {
        guard let plan else { return locked(app) }
        let known = plan.report(at: date).known.count
        let old = plan.attentionCount(at: date, app: app)
        let oldest = plan.stocks.values.map(\.updated).min()
        let detail = app.text("\(known) of \(Category.allCases.count) complete")
            + (oldest.map { " · " + app.text("Updated \($0.formatted(.dateTime.day().month().year().locale(app.locale)))") } ?? "")
        if old > 0 { return (detail + " · " + app.text("Needs attention") + " · " + String(old), .attention) }
        return (detail, known == Category.allCases.count ? .good : .attention)
    }

    private func checklists(_ app: AppLocale, _ date: Date) -> Value {
        guard let plan else { return locked(app) }
        let lists = ChecklistCatalog.current()
        let due = plan.dueChecks(lists, at: date).count
        if due > 0 { return (app.text("Time to check again — \(due)", table: "Checklists"), .attention) }
        guard let next = (lists + plan.ownLists).filter({ !$0.isPublic }).compactMap({ plan.nextCheck($0.id) }).min() else {
            return (app.text("No saved date of a check", table: "Checklists"), .info)
        }
        return (app.nextCheck(next), .good)
    }

    private func guideVoice(_ app: AppLocale) -> Value {
        guard let voices else { return (app.text("Unknown"), .unknown) }
        let language = app.guides.language
        let installed = Locale.Language(identifier: language.voice).languageCode.map { voices.contains($0.identifier) } ?? false
        return installed ? (app.text("Installed — \(language.nativeName)", table: "Experience"), .good)
            : (app.text("Not installed — \(language.nativeName). Add a voice in iOS Settings.", table: "Experience"), .attention)
    }

    private func phraseVoices(_ app: AppLocale) -> Value {
        guard !phraseLanguages.isEmpty else { return (app.text("The phrasebook is not available in this build.", table: "Experience"), .info) }
        guard let voices else { return (app.text("Unknown"), .unknown) }
        let count = phraseLanguages.count { voices.contains($0) }
        return (app.text("Voices for \(count) of \(phraseLanguages.count) languages", table: "Experience"), count == phraseLanguages.count ? .good : .info)
    }

    private func maps(_ app: AppLocale) -> Value {
        guard !maps.isEmpty else { return (app.text("No saved map", table: "Maps"), canDownload ? .attention : .info) }
        return (maps.map { ($0.name[app.language.rawValue] ?? $0.name["en"] ?? $0.id) + " — " + app.day($0.published) }.joined(separator: "\n"), .good)
    }

    private func storage(_ app: AppLocale) -> Value {
        guard freeSpace > 0 else { return (app.text("Unknown"), .unknown) }
        let detail = app.text("Free — \(app.bytes(freeSpace))", table: "Experience")
        let need = StorageLevel.need(level, used: installedSize)
        guard freeSpace < need else { return (detail, .good) }
        return (detail + " · " + app.text("Necessary — \(app.bytes(need))", table: "Experience"), .attention)
    }

    private func backup(_ app: AppLocale, _ date: Date) -> Value {
        let (detail, state) = savedFile(app, date)
        return ([detail, checkDetail(app, date)].compactMap(\.self).joined(separator: "\n"), state)
    }

    private func checkDetail(_ app: AppLocale, _ date: Date) -> String? {
        let check = check.flatMap { $0.date <= date ? $0 : nil }
        if let check, check.isNewest { return app.text("File and key checked \(app.timestamp(check.date))", table: "Recovery") }
        let missing = backup == nil ? nil : app.text("The newest file has not been checked with its key.", table: "Recovery")
        let other = check.map { app.text("Another file was checked \(app.timestamp($0.date))", table: "Recovery") }
        return missing == nil && other == nil ? nil : [missing, other].compactMap(\.self).joined(separator: "\n")
    }

    private func savedFile(_ app: AppLocale, _ date: Date) -> Value {
        let copy = plan?.recovery?.helpers.map(\.created).filter { $0 <= date }.max()
        let extra = copy.map { "\n" + app.text("Copy on a family iPhone — \(app.timestamp($0))", table: "Experience") } ?? ""
        guard let backup, backup <= date else {
            return (app.text("Unknown. This iPhone has no record of a saved backup file.", table: "Experience") + extra, .unknown)
        }
        let detail = app.text("File saved \(app.timestamp(backup))", table: "Experience")
        guard let plan else { return (detail + "\n" + app.text("Unlock the plan to compare the file with it.", table: "Experience"), .unknown) }
        guard let record = plan.lastBackup, record.date == backup else {
            return (detail + "\n" + app.text("Save a new file after you change supplies, medicines or documents.", table: "Experience") + extra, .unknown)
        }
        if record.changed || (plan.revision.date.map { $0 > backup } ?? false) {
            return (detail + " · " + app.text("The plan changed later", table: "Experience") + extra, .attention)
        }
        return (detail + "\n" + app.text("Save a new file after you change supplies, medicines or documents.", table: "Experience") + extra, isOld(backup, date, plan) ? .attention : .good)
    }

    private func exchange(_ app: AppLocale, _ date: Date) -> Value {
        guard let plan else { return locked(app) }
        let active = plan.exchange?.active ?? []
        guard !active.isEmpty else { return (app.text("No trusted iPhones. You can add one in Family.", table: "Exchange"), .info) }
        guard let last = active.compactMap(\.lastContact).filter({ $0 <= date }).max() else { return (app.text("No exchange yet", table: "Exchange"), .attention) }
        return (app.text("Last exchange \(app.timestamp(last))", table: "Exchange"), isOld(last, date, plan) ? .attention : .good)
    }

    private func rehearsal(_ app: AppLocale, _ date: Date) -> Value {
        guard let rehearsal, rehearsal <= date else { return (app.text("No completed rehearsal", table: "Experience"), .info) }
        return (app.text("Completed \(app.timestamp(rehearsal))", table: "Experience"), plan.map { isOld(rehearsal, date, $0) } == true ? .attention : .good)
    }

    private func unavailable(_ app: AppLocale) -> Value {
        var items = missing
        if hiddenGuides > 0 { items.append(app.text("Withdrawn guides — \(hiddenGuides)", table: "Experience")) }
        return items.isEmpty ? (app.text("All functions are available", table: "Experience"), .good) : (items.joined(separator: "\n"), .info)
    }
}

extension ReadinessLine.Kind {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .supplies: app.text("Supplies")
        case .checklists: app.text("Checklists", table: "Checklists")
        case .guideVoice: app.text("Voice for guides", table: "Experience")
        case .phraseVoices: app.text("Voices for phrases", table: "Experience")
        case .maps: app.text("Saved maps", table: "Experience")
        case .storage: app.text("Free storage", table: "Experience")
        case .backup: app.text("Backup", table: "Experience")
        case .exchange: app.text("Exchange with a trusted iPhone", table: "Experience")
        case .rehearsal: app.text("Offline rehearsal", table: "Experience")
        case .satellite: app.text("Satellite connection", table: "Satellite")
        case .unavailable: app.text("Not available now", table: "Experience")
        }
    }
}

extension ReadinessLine.State {
    var symbol: String {
        switch self {
        case .good: "checkmark.circle.fill"
        case .attention: "exclamationmark.triangle.fill"
        case .unknown: "questionmark.circle"
        case .info: "info.circle"
        }
    }

    var color: Color {
        switch self {
        case .good: .green
        case .attention: .orange
        case .unknown, .info: .secondary
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .good: app.text("In order", table: "Experience")
        case .attention: app.text("Needs attention")
        case .unknown: app.text("Unknown")
        case .info: app.text("Information", table: "Experience")
        }
    }
}

struct ReadinessView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var voices: Set<String>?
    @State private var shown = Date.now

    var body: some View {
        TimelineView(.everyMinute) { tick in
            List {
                Section {
                    ForEach(ReadinessFacts.current(plan: session.household, voices: voices, app: app).lines(app, at: max(tick.date, shown))) { line in
                        row(line)
                    }
                } footer: {
                    Text(app.text("The check reads only this iPhone. It does not use the network and does not prove that you are ready.", table: "Experience"))
                }
                if session.household == nil {
                    Button(app.text("Unlock"), systemImage: "lock.open") { Task { await session.unlock(app) } }
                        .disabled(session.opening).accessibilityIdentifier("readiness.unlock")
                }
                NavigationLink { PreparationView() } label: { Label(app.text("Get ready", table: "Experience"), systemImage: "checklist") }
                    .accessibilityIdentifier("readiness.prepare")
            }
        }
        .task { voices = await ReadinessFacts.installedVoices() }
        .onAppear { shown = .now }
        .navigationTitle(app.text("Readiness", table: "Experience"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    @ViewBuilder private func row(_ line: ReadinessLine) -> some View {
        let label = DetailLabel(title: line.id.title(app), detail: line.detail, symbol: line.state.symbol, color: line.state.color)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(line.id.title(app))
            .accessibilityValue(line.state.title(app) + ". " + line.detail)
        Group {
            switch line.id {
            case .supplies: NavigationLink { PlanGate { _ in ReviewView() } } label: { label }
            case .checklists: NavigationLink { ChecklistsView() } label: { label }
            case .phraseVoices where !Phrasebook.bundled.available.isEmpty: NavigationLink { PhrasebookView() } label: { label }
            case .maps, .storage: NavigationLink { PackagesView() } label: { label }
            case .backup: NavigationLink { PlanGate { _ in RecoveryView() } } label: { label }
            case .exchange: NavigationLink { PlanGate { _ in ExchangeView() } } label: { label }
            case .rehearsal: NavigationLink { RehearsalView() } label: { label }
            case .satellite: NavigationLink { SatelliteView() } label: { label }
            case .guideVoice, .phraseVoices, .unavailable: label
            }
        }.accessibilityIdentifier("readiness.\(line.id)")
    }
}

struct ReadinessLink: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @State private var voices: Set<String>?
    let date: Date

    var body: some View {
        let count = ReadinessFacts.current(plan: session.household, voices: voices, app: app).lines(app, at: date).count { $0.state == .attention }
        NavigationLink { ReadinessView() } label: {
            DetailLabel(title: app.text("Readiness check", table: "Experience"),
                        detail: count == 0 ? app.text("Supplies, voices, maps, storage and backup", table: "Experience") : app.text("Needs attention") + " · " + String(count),
                        symbol: "checklist")
        }
        .accessibilityIdentifier("now.readiness")
        .task { voices = await ReadinessFacts.installedVoices() }
    }
}
