import CryptoKit
import Foundation
import LocalAuthentication
@testable import Luchina
import SwiftData
import SwiftUI
import Testing

@Test func `household recalculates with pets and expiration`() throws {
    var plan = Household()
    let now = Date.now
    plan.stocks[.water] = Stock(amount: 18, person: 2, pet: nil, expires: nil)
    #expect(plan.report(at: now).minimum == nil)
    #expect(plan.report(at: now).known.first?.days == 9)
    plan.members.append(Member())
    plan.pets = [Pet()]
    #expect(plan.report(at: now).known.isEmpty)
    plan.stocks[.water]?.pet = 1
    #expect(plan.report(at: now).known.first?.days == 3)
    plan.stocks[.water]?.expires = ExpirationDay(now)
    #expect(plan.report(at: now).known.first?.days == 1)
    let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: now))
    #expect(plan.report(at: tomorrow).known.first?.days == 0)
}

@Test func `card search is local and does not invent instructions`() {
    let app = AppLocale(language: .russian, region: "GE")
    #expect(Guide.matching("ПОЖАР!", in: app).first?.id == "home-fire")
    #expect(Guide.matching("семья связь", in: app).first?.id == "contact-plan")
    // The word alone can be about a medicine, and no guide gives the dose of a medicine. The only dose is that of the bleach for water.
    #expect(Guide.matching("дозировка", in: app).isEmpty)
    #expect(Guide.matching("дозировка хлора для воды", in: app).first?.id == "safer-water")
    #expect(Guide.matching("", in: app).count == Guide.catalog(app).count)
}

@Test func `localized numbers`() {
    #expect("41,75".number(in: Locale(identifier: "de-DE")) == 41.75)
    #expect("-0.25".number(in: Locale(identifier: "en-US")) == -0.25)
    #expect("nan".number(in: Locale(identifier: "en-US")) == nil)
    #expect("infinity".number(in: Locale(identifier: "en-US")) == nil)
    #expect("2,0.0".number(in: Locale(identifier: "en-US")) == nil)
}

@Test @MainActor func `encrypted snapshot survives reopen and rejects damage`() throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let key = SymmetricKey(size: .bits256)
    let store = Vault(context: ModelContext(container), key: key)
    var plan = try store.read()
    plan.city = "Тбилиси"
    plan.points = [MeetingPoint(name: "Ворота парка")]
    try store.write(plan)
    plan.history.append(CheckIn(kind: .help, place: "Дома", created: Date(timeIntervalSince1970: 42)))
    try store.write(plan)
    let fresh = Vault(context: ModelContext(container), key: key)
    #expect(try fresh.read() == plan)
    let records = try fresh.context.fetch(FetchDescriptor<EncryptedPlan>())
    #expect(records.count == 1)
    let row = try #require(records.first)
    #expect(row.payload.range(of: Data(plan.city.utf8)) == nil)
    let wrongKey = Vault(context: fresh.context, key: SymmetricKey(size: .bits256))
    #expect(throws: (any Error).self) { try wrongKey.read() }
    row.payload[0] ^= 1
    #expect(throws: (any Error).self) { try fresh.read() }
}

@Test @MainActor func `canceling unlock leaves the session locked without a shared error`() async {
    let app = AppLocale(language: .russian, region: "GE")
    let session = Session()
    for code in [LAError.Code.userCancel, .systemCancel, .appCancel] {
        await session.unlock(app) { _ in throw LAError(code) }
        #expect(session.household == nil)
        #expect(!session.opening)
        #expect(session.error == nil)
    }
}

@Test @MainActor func `a canceled retry clears the prior failure and permits another unlock`() async throws {
    let app = AppLocale(language: .english, region: "AU")
    let session = Session()
    await session.unlock(app) { _ in throw LAError(.authenticationFailed) }
    #expect(session.error != nil)
    #expect(session.household == nil)

    await session.unlock(app) { _ in throw CancellationError() }
    #expect(session.error == nil)
    #expect(!session.opening)
    #expect(session.household == nil)

    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: config)
    let store = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    var plan = Household()
    plan.city = "Sydney"
    try store.write(plan)
    await session.unlock(app) { _ in store }
    #expect(session.household == plan)
    #expect(session.error == nil)
}

@MainActor @Observable private final class ScenePhaseModel { var phase = ScenePhase.active }

private struct QuestionScreen: View {
    let model: ScenePhaseModel
    @State private var asks = true

    var body: some View {
        Color.clear
            .confirmationDialog("Send this status to Ben?", isPresented: $asks, titleVisibility: .visible) { Button("Send") {} }
            .modifier(SceneCover())
            .environment(\.scenePhase, model.phase)
    }
}

@MainActor @Test func `the cover hides an open question and keeps it`() async throws {
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let model = ScenePhaseModel()
    let host = UIHostingController(rootView: QuestionScreen(model: model))
    let window = UIWindow(windowScene: scene)
    defer { window.isHidden = true }
    window.rootViewController = host
    window.isHidden = false
    func cover() -> UIWindow? { scene.windows.first { $0.windowLevel > .alert && !$0.isHidden } }
    func wait(_ condition: () -> Bool) async throws {
        let end = ContinuousClock.now + .seconds(20)
        while !condition(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(50)) }
    }

    // UIKit ignores a request to close the question while it appears.
    try await wait { host.presentedViewController.map { $0.viewIfLoaded?.window != nil && !$0.isBeingPresented } ?? false }
    let question = try #require(host.presentedViewController)
    #expect(cover() == nil)

    model.phase = .inactive
    try await wait { cover() != nil }
    let shown = try #require(cover())
    #expect(shown.frame == scene.screen.bounds)
    #expect(try shown.windowLevel > #require(question.view.window).windowLevel)
    #expect(host.presentedViewController === question && !question.isBeingDismissed)

    model.phase = .active
    try await wait { cover() == nil }
    #expect(cover() == nil)
    #expect(host.presentedViewController === question && !question.isBeingDismissed)
}

/// The emergency call has the words of all urgent guides, so these words alone are not an emergency.
@Test(arguments: [(AppLanguage.english, "chlorine for water"), (.english, "bleach for water"), (.russian, "хлор для воды"), (.russian, "хлорка для воды"), (.russian, "дозировка хлора для воды"), (.russian, "отбеливатель для воды"), (.russian, "таблетки для воды")])
func aQuestionAboutSafeWaterIsNotAnEmergency(_ language: AppLanguage, _ query: String) {
    #expect(Guide.matching(query, in: AppLocale(language: language, region: "GE")).first?.id == "safer-water")
}

@Test(arguments: [(AppLanguage.english, "smell of chlorine", "chemical-release"), (.russian, "пахнет хлором", "chemical-release"), (.english, "My baby is turning blue", "emergency-call")])
func aSignOfAnEmergencyStaysFirst(_ language: AppLanguage, _ query: String, _ first: String) {
    #expect(Guide.matching(query, in: AppLocale(language: language, region: "GE")).first?.id == first)
}

/// The English "fell" has a danger mark, so its translations gave only the emergency call.
@Test(arguments: [(AppLanguage.english, "fell"), (.russian, "упал"), (.german, "gestürzt"), (.french, "tombé"), (.italian, "caduta"), (.polish, "upadek"), (.ukrainian, "падіння"), (.georgian, "დაეცა")])
func aFallAloneFindsItsGuide(_ language: AppLanguage, _ query: String) {
    #expect(Guide.matching(query, in: AppLocale(language: language, region: "GE")).first?.id == "older-fall")
}
