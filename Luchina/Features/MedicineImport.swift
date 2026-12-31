import AVFoundation
import PhotosUI
import SwiftUI

struct PhotoInput: Identifiable {
    enum Source {
        case library(PhotosPickerItem)
        case camera(Data)
        case saved(LabelPhoto)
    }
    let id = UUID()
    let source: Source

    func load() async throws -> LabelPhoto {
        switch source {
        case .saved(let photo): return photo
        case .camera(let data): return try await LabelRecognition.prepare(data)
        case .library(let item):
            guard let data = try await item.loadTransferable(type: Data.self) else { throw VaultError.corrupted }
            return try await LabelRecognition.prepare(data)
        }
    }
}

struct MedicineImport: View {
    @Environment(\.appLocale) private var app
    @Binding var draft: Medicine
    @State private var input: PhotoInput?
    @State private var viewing: LabelPhoto?

    var body: some View {
        Section(app.text("Label photos")) {
            PackagePhotoButtons(photoID: "medicine.photo") { input = PhotoInput(source: $0) }
            ForEach(draft.photos) { photo in
                Button { viewing = photo } label: { MedicineImage(photo: photo) }
                Button(app.text("Read label"), systemImage: "text.viewfinder") {
                    input = PhotoInput(source: .saved(photo))
                }
                Button(app.text("Remove photo"), role: .destructive) {
                    draft.photos.removeAll { $0.id == photo.id }
                }
            }
        }
        .sheet(item: $viewing) { PhotoViewer(jpeg: $0.jpeg, label: app.text("Label photos")) }
        .sheet(item: $input) { source in
            LabelReview(input: source, draft: draft) { draft = $0 }
        }
    }
}

enum CameraAccess {
    case ready, refused, missing

    @MainActor static var current: CameraAccess {
        // The simulator reports a source type for a camera that it does not have.
        guard UIImagePickerController.isSourceTypeAvailable(.camera), AVCaptureDevice.default(for: .video) != nil else { return .missing }
        return [.denied, .restricted].contains(AVCaptureDevice.authorizationStatus(for: .video)) ? .refused : .ready
    }
}

/// The two sources of a package photo. Use it as rows of a form.
struct PackagePhotoButtons: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    let photoID: String
    /// Explains why the camera does not work before the user tries it.
    var showsAccess = false
    /// Opens the camera without another tap.
    var startsCamera = false
    let load: (PhotoInput.Source) -> Void
    @State private var selection: PhotosPickerItem?
    @State private var camera = false
    @State private var capture: Data?
    @State private var cameraError = false
    @State private var started = false

    var body: some View {
        let choosePhoto = app.text("Choose photo")
        if LabelStandIn.photo != nil || CameraAccess.current != .missing {
            Button(app.text("Scan package"), systemImage: "camera") { Task { await scan() } }
                .accessibilityIdentifier("package.scan")
                .task {
                    guard startsCamera, !started else { return }
                    started = true
                    // SwiftUI can ignore the camera while the form still moves in.
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    await scan()
                }
                .fullScreenCover(isPresented: $camera, onDismiss: {
                    if let capture {
                        load(.camera(capture))
                        self.capture = nil
                    }
                }) {
                    PackageCamera { result in
                        camera = false
                        if case .success(let data) = result { capture = data }
                        if case .failure = result { cameraError = true }
                    }.ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
                }
                .alert(app.text("Camera unavailable. Choose a photo or enter the details manually."), isPresented: $cameraError) {
                    Button(app.text("OK")) {}
                }
        }
        if showsAccess, LabelStandIn.photo == nil {
            switch CameraAccess.current {
            case .ready: EmptyView()
            case .refused:
                Label(app.text("The app has no access to the camera. Allow it in Settings, choose a photo or enter the details manually.", table: "SupplyScan"), systemImage: "camera.badge.ellipsis")
                    .accessibilityIdentifier("package.refused")
                Button(app.text("Open iPhone settings", table: "Exchange"), systemImage: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            case .missing:
                Label(app.text("This device has no camera. Choose a photo or enter the details manually.", table: "SupplyScan"), systemImage: "camera")
                    .accessibilityIdentifier("package.missing")
            }
        }
        PhotosPicker(selection: $selection, matching: .images) {
            Label(choosePhoto, systemImage: "photo")
        }
        .accessibilityIdentifier(photoID)
        .onChange(of: selection) {
            if let selection {
                load(.library(selection))
                self.selection = nil
            }
        }
    }

    private func scan() async {
        if let photo = LabelStandIn.photo { return load(.camera(photo)) }
        let allowed = await AVCaptureDevice.requestAccess(for: .video)
        guard session.household != nil else { return }
        if allowed { camera = true } else { cameraError = true }
    }
}

/// The simulator has no camera. A UI test gives the path of a synthetic label.
enum LabelStandIn {
    static var photo: Data? {
        #if DEBUG && targetEnvironment(simulator)
        UserDefaults.standard.string(forKey: "labelStandIn").flatMap { try? Data(contentsOf: URL(filePath: $0)) }
        #else
        nil
        #endif
    }
}

private struct LabelReview: View {
    @Environment(\.appLocale) private var app
    let input: PhotoInput
    @State var draft: Medicine
    let commit: (Medicine) -> Void
    @State private var photo: LabelPhoto?
    @State private var loading = true
    @State private var keep = false
    @State private var viewing = false
    @State private var candidates: [LabelCandidate] = []
    @State private var pending: LabelCandidate?
    @State private var destination: LabelField = .name
    @State private var copied = false

    var body: some View {
        Editor(title: app.text("Read label"), draft: [draft, keep] as [AnyHashable], valid: keep || copied, save: {
            if keep, let photo { draft.photos.append(photo) }
            commit(draft)
            return true
        }) {
            if let photo {
                Section {
                    Button { viewing = true } label: { MedicineImage(photo: photo) }
                        .sheet(isPresented: $viewing) { PhotoViewer(jpeg: photo.jpeg, label: app.text("Label photos")) }
                    if !draft.photos.contains(where: { $0.id == photo.id }) {
                        Toggle(app.text("Keep photo"), isOn: $keep)
                    }
                }
            }
            if loading {
                ProgressView(app.text("Checking…"))
            } else if photo == nil {
                Text(app.text("Cannot read this photo. Try another or enter the details manually."))
            } else if candidates.isEmpty {
                Text(app.text("No text or codes found. Enter the details manually."))
            } else {
                Section {
                    ForEach(candidates) { candidate in
                        Menu {
                            ForEach(candidate.fields) { field in
                                Button(field.title(app)) {
                                    destination = field
                                    pending = candidate
                                }
                            }
                        } label: {
                            Label(candidate.value, systemImage: candidate.isCode ? "barcode" : "text.alignleft")
                                .fixedSize(horizontal: false, vertical: true).menuRow()
                        }
                    }
                } header: {
                    Text(app.text("Check each value against the package before copying it."))
                }
            }
        }
        .alert(destination.title(app), isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } }
        ), presenting: pending) { candidate in
            Button(app.text("Confirm")) {
                candidate.confirm(destination, in: &draft)
                copied = true
            }
            Button(app.text("Cancel"), role: .cancel) {}
        } message: { candidate in
            let old = draft[keyPath: destination.path]
            let append = destination == .instructions || destination == .storage
            Text(verbatim: old.isEmpty ? candidate.value : old + (append ? "\n+ " : "\n→ ") + candidate.value)
        }
        .task {
            defer { loading = false }
            do {
                let prepared = try await input.load()
                try Task.checkCancellation()
                photo = prepared
                candidates = try await LabelRecognition.candidates(prepared)
            } catch {
                // Manual entry and an explicitly selected image remain available without OCR.
                candidates = []
            }
        }
    }
}

struct MedicineImage: View {
    @Environment(\.appLocale) private var app
    @Environment(\.displayScale) private var scale
    let photo: LabelPhoto
    @State private var image: CGImage?
    private static let height = 160.0

    var body: some View {
        // The place stays the same while the photo opens. Each letter in the editor draws this view again, so the photo opens one time.
        Group {
            if let image { Image(decorative: image, scale: 1).resizable().scaledToFit() } else { Color.clear }
        }
        .frame(maxHeight: Self.height)
        .frame(minHeight: image == nil ? Self.height : nil)
        .accessibilityElement()
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel(app.text("Label photos")).privacySensitive()
        // A narrow photo can be three times as high as wide.
        .task(id: photo.id) {
            let opened = await LabelRecognition.image(photo.jpeg, size: Int(Self.height * scale * 3))
            if !Task.isCancelled { image = opened }
        }
    }
}

struct PhotoViewer: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    let jpeg: Data
    let label: String
    @State private var zoom = 1.0
    @State private var image: CGImage?

    var body: some View {
        NavigationStack {
            GeometryReader { bounds in
                ScrollView([.horizontal, .vertical]) {
                    if let image {
                        Image(decorative: image, scale: 1).resizable().scaledToFit()
                            .frame(width: bounds.size.width * zoom)
                            .accessibilityElement()
                            .accessibilityAddTraits(.isImage)
                            .accessibilityLabel(label).privacySensitive()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(app.text("Close"), systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .bottomBar) {
                    Slider(value: $zoom, in: 1 ... 4) { Text(app.text("Zoom")) }
                        .frame(minWidth: 180)
                }
            }
        }
        .task(id: jpeg) {
            let opened = await LabelRecognition.image(jpeg)
            if !Task.isCancelled { image = opened }
        }
        .overlay { if phase != .active { PrivacyCover() } }
    }
}

/// Takes one photo with the camera of iOS. The app gets the photo in memory.
struct PackageCamera: UIViewControllerRepresentable {
    let finish: (Result<Data?, any Error>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(finish: finish) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let finish: (Result<Data?, any Error>) -> Void
        init(finish: @escaping (Result<Data?, any Error>) -> Void) { self.finish = finish }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(.success(nil)) }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            guard let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.95) else {
                finish(.failure(VaultError.corrupted))
                return
            }
            finish(.success(data))
        }
    }
}
