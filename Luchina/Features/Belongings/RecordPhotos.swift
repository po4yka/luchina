import AVFoundation
import PhotosUI
import SwiftUI

extension BelongingPhoto {
    /// Says if the date comes from the photo or from this iPhone.
    func dateText(_ app: AppLocale) -> String {
        taken.map { app.text("Taken \(app.timestamp($0))", table: "Belongings") } ?? app.text("Added \(app.timestamp(added))", table: "Belongings")
    }
}

extension AppLocale {
    func photoProblem(_ error: Error) -> String {
        switch error {
        case BelongingPhoto.Problem.tooMany:
            return text("You can add at most \(BelongingPhoto.groupLimit) photos here.", table: "Belongings")
        case BelongingPhoto.Problem.noSpace:
            let limit = bytes(Int64(BelongingPhoto.totalLimit))
            return text("There is no space for this photo. The record keeps at most \(BelongingPhoto.countLimit) photos and \(limit).", table: "Belongings")
        default:
            return text("Cannot read this photo.", table: "Belongings")
        }
    }
}

/// The photos of a form. New photos stay in memory until the user saves the form.
struct PhotoDraft: Equatable {
    var photos: [BelongingPhoto]
    private(set) var fresh: [UUID: Data] = [:]
    /// Imports that still run. The form cannot save before they end.
    var loading = 0

    init(_ photos: [BelongingPhoto]) { self.photos = photos }

    func photos(_ role: BelongingPhoto.Role) -> [BelongingPhoto] { photos.filter { $0.role == role } }

    /// Checks all limits together with the saved photos of the other rooms and things.
    mutating func add(_ photo: PreparedPhoto, role: BelongingPhoto.Role, saved: BelongingsRecord, at date: Date = .now) throws {
        guard photos(role).count < BelongingPhoto.groupLimit else { throw BelongingPhoto.Problem.tooMany }
        let new = BelongingPhoto(photo, role: role, at: date)
        let own = Set(photos.map(\.id))
        let all = saved.photos.filter { !own.contains($0.id) } + photos + [new]
        guard all.count <= BelongingPhoto.countLimit, all.reduce(0, { $0 + $1.size }) <= BelongingPhoto.totalLimit else { throw BelongingPhoto.Problem.noSpace }
        photos.append(new)
        fresh[new.id] = photo.jpeg
    }

    mutating func remove(_ id: UUID) {
        photos.removeAll { $0.id == id }
        fresh[id] = nil
    }

    func sealed() throws -> [UUID: Data] {
        try Dictionary(uniqueKeysWithValues: photos.compactMap { photo in try fresh[photo.id].map { try (photo.id, photo.seal($0)) } })
    }
}

/// Opens one photo when it is visible and releases it after that.
struct RecordImage: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let photo: BelongingPhoto
    var jpeg: Data?
    var pixels = 400
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFit().privacySensitive()
            } else if failed {
                Label(app.text("Cannot read this photo.", table: "Belongings"), systemImage: "exclamationmark.triangle").font(.footnote)
            } else { ProgressView() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(failed ? app.text("Cannot read this photo.", table: "Belongings") : app.text("Photo", table: "Belongings") + ", " + photo.dateText(app))
        .task(id: photo.id) {
            image = nil
            failed = false
            do {
                let open = try jpeg ?? photo.open(session.file(photo.id))
                let result = await PreparedPhoto.thumbnail(open, pixels: pixels)
                guard !Task.isCancelled else { return }
                image = result
                failed = result == nil
            } catch { failed = session.household != nil }
        }
        .onDisappear { image = nil }
    }
}

struct PhotoToShow: Identifiable {
    let id: UUID
    let jpeg: Data
    let label: String
}

/// Takes a photo or loads photos from the library, one after the other.
struct PhotoSource: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Environment(\.scenePhase) private var phase
    var limit = BelongingPhoto.groupLimit
    let id: String
    var busy: Binding<Int> = .constant(0)
    let add: @MainActor (Data, Date?) async -> Void
    @State private var selection: [PhotosPickerItem] = []
    @State private var camera = false
    @State private var capture: Data?
    @State private var cameraError = false
    @State private var loading = false

    var body: some View {
        Group {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button(app.text("Take a photo", table: "Belongings"), systemImage: "camera") {
                    Task {
                        let allowed = await AVCaptureDevice.requestAccess(for: .video)
                        guard session.household != nil else { return }
                        if allowed { camera = true } else { cameraError = true }
                    }
                }
            }
            PhotosPicker(selection: $selection, maxSelectionCount: limit, matching: .images) {
                Label(app.text("Choose photo"), systemImage: "photo")
            }
            .accessibilityIdentifier(id + ".choose")
            // A group applies a modifier to each of its rows, so one row has the sheet, the alert and the import.
            .onChange(of: selection) { _, items in
                guard !items.isEmpty else { return }
                selection = []
                load {
                    for item in items {
                        guard session.household != nil else { return }
                        // An unreadable photo gives the message of the form.
                        await add((try? item.loadTransferable(type: Data.self)) ?? Data(), nil)
                    }
                }
            }
            .fullScreenCover(isPresented: $camera, onDismiss: {
                guard let data = capture else { return }
                capture = nil
                load { await add(data, .now) }
            }) {
                PackageCamera { result in
                    camera = false
                    if case let .success(data) = result { capture = data }
                    if case .failure = result { cameraError = true }
                }.ignoresSafeArea().overlay { if phase != .active { PrivacyCover() } }
            }
            .alert(app.text("Camera unavailable. Choose a photo or enter the details manually."), isPresented: $cameraError) { Button(app.text("OK")) {} }
            #if DEBUG && targetEnvironment(simulator)
            // The system picker is outside the app, so the interface tests use a synthetic photo.
            if Vault.usesTestStore {
                Button("Synthetic photo") { load { await add(Self.synthetic, nil) } }.accessibilityIdentifier(id + ".synthetic")
            }
            #endif
            if loading { ProgressView() }
        }
        .disabled(loading)
    }

    private func load(_ work: @escaping @MainActor () async -> Void) {
        loading = true
        busy.wrappedValue += 1
        Task {
            await work()
            loading = false
            busy.wrappedValue -= 1
        }
    }

    #if DEBUG && targetEnvironment(simulator)
    static var synthetic: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 900, height: 700)).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 900, height: 700))
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 60, y: 260, width: 780, height: 380))
            ("Serial No. SYN-12345678" as NSString).draw(at: CGPoint(x: 60, y: 100), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 56)])
        }
    }
    #endif
}

/// The photos of one role in a form.
struct PhotoSection: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    @Binding var draft: PhotoDraft
    let role: BelongingPhoto.Role
    let title: String
    var footer = ""
    @State private var viewing: PhotoToShow?
    @State private var problem: String?

    var body: some View {
        Section {
            ForEach(draft.photos(role)) { photo in
                HStack {
                    Button { show(photo) } label: { RecordImage(photo: photo, jpeg: draft.fresh[photo.id]).frame(width: 90, height: 72) }.buttonStyle(.plain)
                    Text(photo.dateText(app)).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button(app.text("Remove photo"), systemImage: "trash", role: .destructive) { draft.remove(photo.id) }
                        .labelStyle(.iconOnly).buttonStyle(.borderless).frame(minWidth: 44, minHeight: 44)
                }.accessibilityIdentifier("record.photo.\(role.rawValue)")
            }
            if draft.photos(role).count < BelongingPhoto.groupLimit {
                PhotoSource(limit: BelongingPhoto.groupLimit - draft.photos(role).count, id: "record.\(role.rawValue)", busy: $draft.loading) { data, taken in await add(data, taken) }
            } else {
                Text(app.text("You can add at most \(BelongingPhoto.groupLimit) photos here.", table: "Belongings")).foregroundStyle(.secondary)
            }
        } header: {
            Text(title)
        } footer: {
            if !footer.isEmpty { Text(footer) }
        }
        .sheet(item: $viewing) { PhotoViewer(jpeg: $0.jpeg, label: $0.label) }
        .alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button(app.text("OK")) {} }
    }

    private func show(_ photo: BelongingPhoto) {
        do { viewing = try PhotoToShow(id: photo.id, jpeg: draft.fresh[photo.id] ?? photo.open(session.file(photo.id)), label: photo.dateText(app)) } catch {
            problem = app.text("Cannot read this photo.", table: "Belongings")
        }
    }

    private func add(_ data: Data, _ taken: Date?) async {
        do {
            let photo = try await PreparedPhoto.make(data, taken: taken)
            guard let plan = session.household else { return }
            try draft.add(photo, role: role, saved: plan.belongings ?? BelongingsRecord())
        } catch { problem = app.photoProblem(error) }
    }
}
