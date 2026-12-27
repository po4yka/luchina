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
            let other = studies.filter { !$0.bodyStudy && !$0.interactionStudy }
            let aid = other.filter(\.firstAidStudy)
            let movement = other.filter { !$0.firstAidStudy }
            #if DEBUG
            if studies.contains(where: \.bodyStudy) {
                Section {
                    NavigationLink {
                        List {
                            ForEach(VisualScene.bodyGroups.indices, id: \.self) { index in
                                let group = VisualScene.bodyGroups[index]
                                let scenes = group.scenes.filter(studies.contains)
                                if !scenes.isEmpty {
                                    Section {
                                        links(scenes, preview: true)
                                    } header: {
                                        Text(app.text(group.title, table: "Visualizations"))
                                    }
                                }
                            }
                        }
                        .navigationTitle(app.text("Body movements", table: "Visualizations"))
                        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
                    } label: {
                        Label(app.text("Body movements", table: "Visualizations"), systemImage: "figure.stand")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("scene.bodyStudies")
                } footer: {
                    PreviewNotice()
                }
            }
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

    private func links(_ scenes: [VisualScene], preview: Bool = false) -> some View {
        ForEach(scenes) { scene in
            NavigationLink {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if preview { PreviewNotice(firstAid: scene.firstAidStudy) }
                        if scene.availableNow {
                            VisualizationPlayer(scene: scene, gallery: true)
                        } else {
                            ContentUnavailableView(app.text("Model unavailable", table: "Visualizations"), systemImage: "cube")
                        }
                    }
                    .padding()
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle(scene.title(app))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
            } label: {
                Label(scene.title(app), systemImage: scene.symbol).frame(minHeight: 44)
            }
            .accessibilityIdentifier("scene.\(scene.id)")
        }
    }
}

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
