import SwiftUI

extension Tool {
    static let visualizations = Tool(
        id: "visualizations", symbol: "cube",
        title: { $0.text("3D examples", table: "Visualizations") },
        detail: { $0.text("Explore objects and movements offline", table: "Visualizations") },
        screen: { AnyView(VisualizationsView()) }
    )
}

extension VisualScene {
    static var previews: [Self] {
        #if DEBUG
        [.backpack, .apartment, .filter, .hand, .body, .pair]
        #else
        []
        #endif
    }

    @MainActor var availableNow: Bool {
        _ = PackageStore.shared.guideRevision
        return Self.previews.contains(self) || Self.available(in: .bundled).contains(self)
            || Self.studies(in: .bundled).contains(self)
    }
}

private struct VisualizationsView: View {
    @Environment(\.appLocale) private var app
    var body: some View {
        let _ = PackageStore.shared.guideRevision
        List {
            Section { links(VisualScene.available(in: .bundled)) }
            let studies = VisualScene.studies(in: .bundled)
            let interactions = studies.filter(\.interactionStudy)
            let other = studies.filter {
                !$0.bodyStudy && !$0.handStudy && !$0.interactionStudy && !$0.hazardStudy
                    && !$0.homeStudy && !$0.outdoorStudy && !$0.protectionStudy
            }
            let aid = other.filter(\.firstAidStudy)
            let movement = other.filter { !$0.firstAidStudy }
            #if DEBUG
            studyGroups(VisualScene.protectionGroups, in: studies, title: "Care, search and personal safety",
                        symbol: "person.2", id: "scene.protectionStudies", shortTitle: "Care and safety")
            studyGroups(VisualScene.outdoorGroups, in: studies, title: "Snow, water and natural hazards",
                        symbol: "mountain.2", id: "scene.outdoorStudies", shortTitle: "Outdoor hazards")
            studyGroups(VisualScene.homeGroups, in: studies, title: "Home, camp and roadside",
                        symbol: "tent", id: "scene.homeStudies")
            studyGroups(VisualScene.hazardGroups, in: studies, title: "Safety examples",
                        symbol: "house.and.flag", id: "scene.hazardStudies")
            studyGroups(VisualScene.handGroups, in: studies, title: "Hands and objects",
                        symbol: "hand.point.up.left", id: "scene.handStudies")
            studyGroups(VisualScene.bodyGroups, in: studies, title: "Body movements",
                        symbol: "figure.stand", id: "scene.bodyStudies")
            #endif
            if !interactions.isEmpty {
                Section {
                    NavigationLink {
                        List { links(interactions, preview: true) }
                            .navigationTitle(app.text("Working together", table: "Visualizations"))
                            .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                    } label: {
                        Label(app.text("Working together", table: "Visualizations"), systemImage: "person.2")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("scene.interactions")
                } footer: {
                    PreviewNotice()
                }
            }
            if !aid.isEmpty {
                Section {
                    links(aid, preview: true)
                } header: {
                    Text(app.text("First aid studies", table: "Visualizations"))
                } footer: {
                    PreviewNotice(firstAid: true)
                }
            }
            if !movement.isEmpty {
                Section {
                    links(movement, preview: true)
                } header: {
                    Text(app.text("Movement studies", table: "Visualizations"))
                } footer: {
                    PreviewNotice()
                }
            }
            if !VisualScene.previews.isEmpty {
                Section {
                    links(VisualScene.previews, preview: true)
                } header: {
                    Text(app.text("Internal previews", table: "Visualizations"))
                } footer: {
                    PreviewNotice()
                }
            }
        }
        .navigationTitle(app.text("3D examples", table: "Visualizations"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    #if DEBUG
    @ViewBuilder private func studyGroups(
        _ groups: [(title: String.LocalizationValue, scenes: [VisualScene])],
        in studies: [VisualScene], title: String.LocalizationValue, symbol: String, id: String,
        shortTitle: String.LocalizationValue? = nil
    ) -> some View {
        let available = groups.map { ($0.title, $0.scenes.filter(studies.contains)) }.filter { !$0.1.isEmpty }
        if !available.isEmpty {
            Section {
                NavigationLink {
                    List {
                        ForEach(available.indices, id: \.self) { index in
                            let group = available[index]
                            Section {
                                links(group.1, preview: true)
                            } header: {
                                Text(app.text(group.0, table: "Visualizations"))
                            }
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        if available.contains(where: { $0.1.contains { $0.isDiscreetStudy(in: .bundled) } }) {
                            ReviewQuickClose()
                        }
                    }
                    .navigationTitle(app.text(shortTitle ?? title, table: "Visualizations"))
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                } label: {
                    Label(app.text(title, table: "Visualizations"), systemImage: symbol)
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier(id)
            } footer: {
                PreviewNotice()
            }
        }
    }
    #endif

    private func links(_ scenes: [VisualScene], preview: Bool = false) -> some View {
        ForEach(scenes) { scene in
            NavigationLink {
                VisualExample(scene: scene, preview: preview)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            } label: {
                Label(scene.title(app), systemImage: scene.symbol).frame(minHeight: 44)
            }
            .accessibilityIdentifier("scene.\(scene.id)")
        }
    }
}

private struct VisualExample: View {
    let scene: VisualScene
    let preview: Bool
    @Environment(\.appLocale) private var app

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if preview { PreviewNotice(firstAid: scene.firstAidStudy) }
                #if DEBUG
                if scene.isDiscreetStudy(in: .bundled) {
                    Text(app.text("Not reviewed by a specialist in support for victims of violence.", table: "DiscreetGuides"))
                        .font(.subheadline.bold())
                }
                #endif
                if scene.availableNow {
                    VisualizationPlayer(scene: scene, gallery: true)
                    #if DEBUG
                    if let source = scene.reviewSource(in: .bundled, language: app.guides.language) {
                        Divider()
                        Text(verbatim: source)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("scene.reviewSource")
                    }
                    #endif
                } else {
                    ContentUnavailableView(app.text("Model unavailable", table: "Visualizations"), systemImage: "cube")
                }
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        #if DEBUG
        .safeAreaInset(edge: .bottom) {
            if scene.isDiscreetStudy(in: .bundled) { ReviewQuickClose() }
        }
        #endif
        .navigationTitle(scene.title(app))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#if DEBUG
/// A review sheet keeps the guide session at the source step while the model is open.
struct OutdoorReviewLink: View {
    let scene: VisualScene
    @Environment(\.appLocale) private var app
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Label(app.text("Internal previews", table: "Visualizations") + " · " + scene.title(app), systemImage: "cube")
                .frame(minHeight: 44, alignment: .leading)
        }
        .accessibilityIdentifier("scene.outdoorReview")
        .sheet(isPresented: $showing) {
            NavigationStack {
                VisualExample(scene: scene, preview: true)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(app.text("Done")) { showing = false }
                                .accessibilityIdentifier("scene.returnToStep")
                        }
                        ToolbarItem(placement: .topBarTrailing) { CallItem() }
                    }
            }
        }
    }
}

/// Use the same return to the locked start screen as the source guide.
private struct ReviewQuickClose: View {
    @Environment(\.appLocale) private var app

    var body: some View {
        Button(action: close) {
            Label(app.text("Quick close", table: "DiscreetGuides"), systemImage: "xmark")
                .frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(.red)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .accessibilityIdentifier("scene.quickClose")
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            close()
        }
    }

    private func close() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { NotificationCenter.default.post(name: .quickClose, object: nil) }
    }
}
#endif

private struct PreviewNotice: View {
    @Environment(\.appLocale) private var app
    var firstAid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if firstAid {
                Text(app.text("Not reviewed by a medical professional.", table: "Guides"))
                    .bold().accessibilityIdentifier("scene.medicalNotice")
                Text(app.text("Motion study only. Playback does not show actual timing or force.", table: "Visualizations"))
                    .foregroundStyle(.secondary)
            } else {
                Text(app.text("For design review only. These examples give no safety instructions.", table: "Visualizations"))
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Stay on the same step so closing the model cannot end the guide session or interrupt its clock.
struct VisualizationDisclosure: View {
    let scene: VisualScene
    var guideLanguage = false
    @Environment(\.appLocale) private var app
    @State private var expanded = false

    var body: some View {
        if scene.availableNow {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    expanded.toggle()
                } label: {
                    Label(expanded ? app.text("Hide 3D", table: "Visualizations") : app.text("Show in 3D", table: "Visualizations"),
                          systemImage: expanded ? "chevron.up" : "cube")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("scene.disclosure")
                if expanded { VisualizationPlayer(scene: scene, guideLanguage: guideLanguage) }
            }
        }
    }
}
