import PhotosUI
import SwiftUI

struct CameraReaderView: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    let reader: CameraReader
    let photo: PhotosPickerItem?
    @State private var original = false
    @State private var selected: CameraLine?
    @State private var zoom = 1.0

    var body: some View {
        NavigationStack {
            List {
                if let frame = reader.frame {
                    Section {
                        CameraCanvas(frame: frame, lines: reader.lines, original: original, zoom: $zoom, select: open)
                            .frame(height: 320)
                            .listRowInsets(EdgeInsets())
                        Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                            .font(.footnote).accessibilityIdentifier("cameraTranslation.warning")
                        controls
                    }
                    Section {
                        if reader.plan.route == nil {
                            Text(app.text("Only known signs can be translated.", table: "Travel")).font(.callout)
                        }
                        results
                    }
                } else {
                    state
                }
            }
            .navigationTitle(reader.plan.source.uppercased() + " → " + reader.plan.target.uppercased())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(app.text("Close")) {
                        reader.close()
                        dismiss()
                    }.accessibilityIdentifier("cameraTranslation.close")
                }
                ToolbarItem(placement: .primaryAction) { UrgentButton { reader.close() } }
            }
            .sheet(item: $selected) { line in
                CameraLineDetails(line: line, plan: reader.plan)
            }
        }
        .task(id: reader.mode) {
            switch reader.mode {
            case .live: await reader.capture()
            case .photo:
                if let photo {
                    let image = try? await NoticeRecognition.prepare(photo.loadTransferable(type: Data.self) ?? Data())
                    if !Task.isCancelled { reader.photo(image) }
                } else {
                    reader.photo(Self.example())
                }
            default: break
            }
        }
        .onChange(of: phase) { _, next in
            if next == .background {
                selected = nil
                reader.close()
                dismiss()
            }
        }
        .onDisappear { reader.close() }
    }

    static func example() -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width: 960, height: 640)
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let style: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 88), .foregroundColor: UIColor.black]
            for (index, text) in ["თბილისი", "ბაქანი 12", "გასასვლელი"].enumerated() {
                (text as NSString).draw(at: CGPoint(x: 74, y: 55 + index * 185), withAttributes: style)
            }
        }.cgImage
    }

    @ViewBuilder private var controls: some View {
        if reader.mode == .live || reader.mode == .frozen {
            Button {
                if reader.mode == .live { reader.freeze() } else { reader.resume() }
            } label: {
                LargeActionLabel(title: reader.mode == .live ? app.text("Freeze", table: "Travel") : app.text("Resume", table: "Packages"),
                                 symbol: reader.mode == .live ? "pause.fill" : "play.fill")
            }.accessibilityIdentifier("cameraTranslation.freeze")
        }
        Toggle(app.text("Original", table: "Travel"), isOn: $original)
            .accessibilityIdentifier("cameraTranslation.original")
        HStack {
            Image(systemName: "magnifyingglass").accessibilityHidden(true)
            Slider(value: $zoom, in: 1...5, step: 0.25) { Text(app.text("Zoom")) }
                .accessibilityValue(zoom.formatted(.percent))
                .accessibilityIdentifier("cameraTranslation.zoom")
            Text(zoom.formatted(.percent)).monospacedDigit().accessibilityHidden(true)
        }
    }

    @ViewBuilder private var state: some View {
        switch reader.mode {
        case .denied:
            Text(app.text("The app has no access to the camera. Allow it in the iPhone settings, or choose a photo.", table: "Notice"))
            Button(app.text("Open iPhone settings", table: "Exchange"), systemImage: "gear") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .unavailable:
            Text(app.text("This device has no camera. Choose a photo.", table: "Notice"))
                .accessibilityIdentifier("cameraTranslation.unavailable")
        case .badPhoto:
            Text(app.text("The app cannot read this photo. Try another one.", table: "Notice"))
        case .interrupted:
            Button(app.text("Try again")) { reader.resume() }
        case .closed:
            Button(app.text("Close")) { dismiss() }
        default:
            ProgressView(app.text("Reading the text…", table: "Notice"))
        }
    }

    @ViewBuilder private var results: some View {
        switch reader.status {
        case .reading:
            ProgressView(app.text("Reading the text…", table: "Notice"))
        case .empty, .failed:
            Text(reader.status == .empty ? app.text("No text found in this photo", table: "Notice")
                 : app.text("The app cannot read this text", table: "Notice"))
            Text(app.text("Take the photo again from a shorter distance, straight and in good light.", table: "Notice"))
        case .ready:
            if reader.limited { Text(app.text("The app did not read all of the text", table: "Notice")) }
            ForEach(reader.lines) { line in
                Button { open(line) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(TranslatedText.spoken(line.original.text, language: reader.plan.source)).foregroundStyle(.secondary)
                        if let translated = line.translation {
                            Text(TranslatedText.spoken(translated.text, language: reader.plan.target)).font(.headline)
                        } else if !line.finished {
                            ProgressView()
                        } else {
                            Label(app.text("No translation for this line.", table: "Travel"), systemImage: "exclamationmark.triangle").font(.callout)
                        }
                        if line.uncertain {
                            Label(app.text("The iPhone makes mistakes when it reads, also in numbers.", table: "Notice"), systemImage: "exclamationmark.triangle").font(.caption)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("cameraTranslation.row.\(line.id)")
            }
        }
    }

    private func open(_ line: CameraLine) {
        reader.freeze()
        selected = line
    }
}

private struct CameraCanvas: View {
    let frame: CameraFrame
    let lines: [CameraLine]
    let original: Bool
    @Binding var zoom: Double
    let select: (CameraLine) -> Void
    @GestureState private var scale = 1.0

    var body: some View {
        GeometryReader { geometry in
            let width = CGFloat(frame.image.width)
            let height = CGFloat(frame.image.height)
            let factor = min(geometry.size.width / width, geometry.size.height / height) * min(5, max(1, zoom * scale))
            let size = CGSize(width: width * factor, height: height * factor)
            ScrollView([.horizontal, .vertical]) {
                ZStack(alignment: .topLeading) {
                    Image(decorative: frame.image, scale: 1).resizable().frame(width: size.width, height: size.height)
                    if !original {
                        ForEach(lines) { line in
                            if let value = line.translation {
                                let box = line.original.box.applying(.init(scaleX: size.width, y: size.height))
                                Button { select(line) } label: {
                                    Text((line.uncertain ? "⚠ " : "") + value.text)
                                        .font(.system(size: min(34, max(12, box.height * 0.85)), weight: .semibold))
                                        .lineLimit(1).minimumScaleFactor(0.5)
                                        .foregroundStyle(.white)
                                        .frame(width: box.width, height: box.height)
                                        .background(.black.opacity(0.9), in: .rect(cornerRadius: 3))
                                }
                                .buttonStyle(.plain)
                                .position(x: box.midX, y: box.midY)
                            }
                        }
                    }
                }
                .frame(width: size.width, height: size.height)
                .frame(minWidth: geometry.size.width, minHeight: geometry.size.height)
            }
            .background(.black)
            .simultaneousGesture(MagnifyGesture().updating($scale) { value, current, _ in
                current = value.magnification
            }.onEnded { value in zoom = min(5, max(1, zoom * value.magnification)) })
            .accessibilityHidden(true)
        }
    }
}

private struct CameraLineDetails: View {
    @Environment(\.appLocale) private var app
    @Environment(\.dismiss) private var dismiss
    let line: CameraLine
    let plan: CameraPlan

    var body: some View {
        NavigationStack {
            List {
                Section(app.text("Original", table: "Travel")) {
                    Text(TranslatedText.spoken(line.original.text, language: plan.source)).textSelection(.enabled)
                    if line.translation == nil && line.finished {
                        Text(app.text("No translation for this line.", table: "Travel"))
                    }
                    Text(app.text("The iPhone makes mistakes when it reads, also in numbers.", table: "Notice")).font(.callout)
                }
                if let result = line.translation {
                    Section(app.text("Translation", table: "Translation")) {
                        Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                        Text(TranslatedText.spoken(result.text, language: plan.target)).font(.title2).textSelection(.enabled)
                        TranslationChecks(source: line.original.text, result: result.text)
                        CompareLink(text: line.original.text, result: result.text, source: plan.source, target: plan.target, trace: result.trace)
                    }
                }
                NavigationLink(app.text("Translate", table: "Translation")) {
                    TranslationView(text: line.original.text, source: plan.source, target: plan.target)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(app.text("Close")) { dismiss() } }
                ToolbarItem(placement: .primaryAction) { UrgentButton() }
            }
        }
    }
}
