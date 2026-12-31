import SwiftUI

extension Tool {
    static let container = Tool(
        id: "container",
        symbol: "waterbottle",
        title: { $0.text("Water in a container", table: "Container") },
        detail: { $0.text("Estimate the litres from the size", table: "Container") },
        screen: { AnyView(ContainerView()) }
    )
}

/// The entries of the form. All sizes are in centimetres.
struct ContainerForm: Equatable {
    enum Shape: CaseIterable {
        case box, cylinder, lying, tapered

        var sizes: [Size] {
            switch self {
            case .box: [.length, .width, .height]
            case .cylinder: [.diameter, .height]
            case .lying: [.diameter, .length]
            case .tapered: [.bottom, .top, .height]
            }
        }
    }

    enum Size: String {
        case length, width, height, diameter, bottom, top, water

        var isVertical: Bool { self == .height || self == .water }
    }

    enum Fill: CaseIterable { case full, partial }

    static let errors = [0.5, 1, 2, 3, 5]
    /// The user can select a different value. The camera has no known accuracy, so this is only a more careful assumption.
    static let cameraError = 3.0

    var shape = Shape.box
    /// The user must select the level. Without it the result could be more than the water in the container.
    var fill: Fill?
    var error = 1.0
    var entries: [Size: String] = [:]

    var isEmpty: Bool { self == ContainerForm() }
    var sizes: [Size] { shape.sizes + (fill == .partial ? [.water] : []) }
    var isComplete: Bool { fill != nil && sizes.allSatisfy { !(entries[$0] ?? "").trimmed.isEmpty } }

    func volume(in locale: Locale) -> ContainerVolume? {
        func value(_ size: Size) -> Double { entries[size]?.number(in: locale) ?? .nan }
        guard let fill else { return nil }
        let form: ContainerShape = switch shape {
        case .box: .box(length: value(.length), width: value(.width), height: value(.height))
        case .cylinder: .cylinder(diameter: value(.diameter), height: value(.height))
        case .lying: .lyingCylinder(diameter: value(.diameter), length: value(.length))
        case .tapered: .tapered(bottom: value(.bottom), top: value(.top), height: value(.height))
        }
        return containerVolume(shape: form, water: fill == .partial ? value(.water) : nil, error: error)
    }

    mutating func set(_ centimetres: Double, for size: Size, app: AppLocale) {
        entries[size] = app.decimal(centimetres, fraction: 0 ... 1)
        error = max(error, Self.cameraError)
    }
}

/// Keeps the sizes until the app ends. The iPhone can lock while the user measures with a tape, and the lock rebuilds all screens.
@MainActor @Observable
final class ContainerDraft {
    static let shared = ContainerDraft()
    var form = ContainerForm()
}

extension ContainerForm.Shape {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .box: app.text("Box or canister", table: "Container")
        case .cylinder: app.text("Upright barrel or cylinder", table: "Container")
        case .lying: app.text("Barrel or tank on its side", table: "Container")
        case .tapered: app.text("Bucket, narrower at one end", table: "Container")
        }
    }
}

extension ContainerForm.Size {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .length: app.text("Length", table: "Container")
        case .width: app.text("Width", table: "Container")
        case .height: app.text("Height", table: "Container")
        case .diameter: app.text("Diameter", table: "Container")
        case .bottom: app.text("Diameter at the bottom", table: "Container")
        case .top: app.text("Diameter at the top", table: "Container")
        case .water: app.text("Height of the water", table: "Container")
        }
    }
}

extension AppLocale {
    func litres(_ value: Double) -> String { quantity(value) + " " + text("L") }
}

struct ContainerView: View {
    /// The amount for the save form. A printed volume has no estimate.
    private struct Request: Identifiable {
        let id = UUID()
        let litres: Double?
    }

    private enum Saved { case printed, estimate }

    @Environment(\.appLocale) private var app
    @Bindable private var draft = ContainerDraft.shared
    @State private var usesCamera = false
    @State private var request: Request?
    @State private var saved: Saved?

    private var form: ContainerForm { draft.form }

    var body: some View {
        Form {
            Section {
                Label(app.text("Is a volume printed on the container? Use it. It is better than this estimate.", table: "Container"), systemImage: "info.circle")
                    .accessibilityIdentifier("container.printed.note")
                Button(app.text("Enter the printed volume", table: "Container"), systemImage: "character.cursor.ibeam") { request = Request(litres: nil) }
                    .accessibilityIdentifier("container.printed")
                if saved == .printed { savedLabel }
            }
            sizes
            level
            assumedError
            if form.isComplete { result }
            if !form.isEmpty {
                Button(app.text("Clear the sizes", table: "Container"), systemImage: "arrow.counterclockwise") { draft.form = ContainerForm() }
                    .accessibilityIdentifier("container.clear")
            }
            guides
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(app.text("Water in a container", table: "Container"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .navigationDestination(isPresented: $usesCamera) {
            ContainerCamera(sizes: form.sizes) { size, value in draft.form.set(value, for: size, app: app) }
        }
        .sheet(item: $request) { request in
            WaterSaver(litres: request.litres) { saved = request.litres == nil ? .printed : .estimate }
        }
        .onChange(of: form) { saved = nil }
    }

    private var savedLabel: some View {
        Label(app.text("Saved in Supplies", table: "Container"), systemImage: "checkmark.circle")
            .accessibilityIdentifier("container.saved")
    }

    private var sizes: some View {
        Section {
            Picker(app.text("Shape", table: "Container"), selection: $draft.form.shape) {
                ForEach(ContainerForm.Shape.allCases, id: \.self) { Text($0.title(app)).tag($0) }
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("container.shape")
            ForEach(form.shape.sizes, id: \.self) { field($0) }
            Button(app.text("Measure with the camera", table: "Container"), systemImage: "camera.viewfinder") { usesCamera = true }
                .accessibilityIdentifier("container.camera")
        } header: {
            Text(app.text("Sizes in centimetres", table: "Container"))
        } footer: {
            Text(app.text("Measure the part that holds water, without the neck, handles and lid. Inside sizes are better. Outside sizes include the walls and give too much.", table: "Container"))
        }
    }

    private var level: some View {
        Section {
            Picker(app.text("Water level", table: "Container"), selection: $draft.form.fill) {
                if form.fill == nil { Text(app.text("Select", table: "Container")).tag(ContainerForm.Fill?.none) }
                Text(app.text("Filled to the top", table: "Container")).tag(ContainerForm.Fill?.some(.full))
                Text(app.text("Partly filled", table: "Container")).tag(ContainerForm.Fill?.some(.partial))
            }
            .accessibilityIdentifier("container.fill")
            if form.fill == .partial { field(.water) }
        } footer: {
            if form.fill == .partial {
                Text(app.text("Measure from the lowest inside point up to the surface of the water.", table: "Container"))
            }
        }
    }

    private var assumedError: some View {
        Section {
            Picker(app.text("Possible error of each size", table: "Container"), selection: $draft.form.error) {
                ForEach(ContainerForm.errors, id: \.self) { Text(centimetres($0)).tag($0) }
            }
            .accessibilityIdentifier("container.error")
        } footer: {
            Text(app.text("This is your assumption. The app does not know how exact the camera or your tape is. To check, measure an object of known length. If the difference is larger, select a larger error.", table: "Container"))
        }
    }

    private var result: some View {
        Section {
            if let volume = form.volume(in: app.locale) {
                LabeledContent(app.text("Water, approximately", table: "Container"), value: app.litres(volume.water.litres))
                    .font(.headline)
                    .accessibilityIdentifier("container.result")
                LabeledContent(app.text("Possible range", table: "Container"), value: range(volume.water))
                    .accessibilityIdentifier("container.range")
                if form.fill == .partial {
                    LabeledContent(app.text("Full container", table: "Container"), value: range(volume.full))
                }
                Button(app.text("Save in Supplies", table: "Container"), systemImage: "square.and.arrow.down") {
                    request = Request(litres: volume.water.low)
                }
                .accessibilityIdentifier("container.save")
                if saved == .estimate { savedLabel }
            } else {
                Label(app.text("Check the sizes. Each size must be from 1 to 1000 cm. The water cannot be higher than the container.", table: "Container"),
                      systemImage: "exclamationmark.triangle")
                    .accessibilityIdentifier("container.invalid")
            }
        } footer: {
            Text(app.text("The range has the smallest and the largest volume if each size is wrong by up to the possible error. The numbers are rounded. The range does not include walls, handles and rounded edges. With outside sizes, the real volume can be below the low end.", table: "Container"))
        }
    }

    private var guides: some View {
        Section {
            // An update of the guides changes the catalog.
            let _ = PackageStore.shared.guideRevision
            let catalog = Guide.catalog(app)
            ForEach(["water-containers", "water-supply", "water-uses"], id: \.self) { id in
                if let guide = catalog.first(where: { $0.id == id }) {
                    NavigationLink { GuideView(guide: guide) } label: { Label(guide.title, systemImage: guide.icon) }
                        .accessibilityIdentifier("container.guide.\(id)")
                }
            }
        } footer: {
            Text(app.text("The app does not check the water or the container. Use the guides to decide what is suitable.", table: "Container"))
        }
    }

    private func field(_ size: ContainerForm.Size) -> some View {
        EntryField(title: size.title(app), prompt: "0", text: Binding { form.entries[size] ?? "" } set: { draft.form.entries[size] = $0 },
                   keyboard: .decimalPad, fieldID: "container.\(size.rawValue)")
    }

    private func centimetres(_ value: Double) -> String {
        app.text("±\(app.decimal(value, fraction: 0 ... 1)) cm", table: "Container")
    }

    private func range(_ value: VolumeRange) -> String {
        app.quantity(value.low) + "–" + app.litres(value.high)
    }
}
