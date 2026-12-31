import AVFoundation
import PhotosUI
import SwiftUI

private struct PhotoInput: Identifiable {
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
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    @Binding var draft: Medicine
    @State private var selection: PhotosPickerItem?
    @State private var camera = false
    @State private var capture: Data?
    @State private var input: PhotoInput?
    @State private var cameraError = false
    @State private var viewing: LabelPhoto?

    var body: some View {
        let choosePhoto = app.text("Choose photo")
        Section(app.text("Label photos")) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button(app.text("Scan package"), systemImage: "camera") {
                    Task {
                        let allowed = await AVCaptureDevice.requestAccess(for: .video)
                        guard session.household != nil else { return }
                        if allowed { camera = true } else { cameraError = true }
                    }
                }
            }
            PhotosPicker(selection: $selection, matching: .images) {
                Label(choosePhoto, systemImage: "photo")
            }.accessibilityIdentifier("medicine.photo")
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
        .onChange(of: selection) {
            if let selection {
                input = PhotoInput(source: .library(selection))
                self.selection = nil
            }
        }
        .fullScreenCover(isPresented: $camera, onDismiss: {
            if let capture {
                input = PhotoInput(source: .camera(capture))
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
        .sheet(item: $viewing) { MedicinePhotoViewer(photo: $0) }
        .sheet(item: $input) { source in
            LabelReview(input: source, draft: draft) { draft = $0 }
        }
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
                        .sheet(isPresented: $viewing) { MedicinePhotoViewer(photo: photo) }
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
    let photo: LabelPhoto

    var body: some View {
        if let image = UIImage(data: photo.jpeg) {
            Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 160)
                .accessibilityLabel(app.text("Label photos")).privacySensitive()
        }
    }
}

struct MedicinePhotoViewer: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    let photo: LabelPhoto
    @State private var zoom = 1.0

    var body: some View {
        NavigationStack {
            if let image = UIImage(data: photo.jpeg) {
                GeometryReader { bounds in
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: image).resizable().scaledToFit()
                            .frame(width: bounds.size.width * zoom)
                            .accessibilityLabel(app.text("Label photos")).privacySensitive()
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
        }.overlay { if phase != .active { PrivacyCover() } }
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
