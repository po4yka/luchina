import SwiftUI
@preconcurrency import Translation

struct NoticeFromPhoto: View {
    @Environment(\.appLocale) private var app
    let image: CGImage
    let details: NoticeDetails
    @State private var pdf: DocumentPDF?
    @State private var failed = false

    var body: some View {
        Group {
            if let pdf {
                let page = NoticeReading.Page(blocks: details.text.blocks, partial: details.text.unreadParts > 0)
                let reading = NoticeReading(pages: [page], language: details.language).withTranslation(details, app: app)
                NoticeDocumentView(pdf: pdf, initial: reading)
            } else if failed { Text(app.text("Cannot read this document.", table: "Documents")) }
            else { ProgressView() }
        }.task {
            guard pdf == nil else { return }
            do {
                guard let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.9) else { throw DocumentPDF.Problem.unreadable }
                pdf = try await .images([data])
            } catch { failed = true }
        }
    }
}

extension NoticeReading {
    @MainActor func withTranslation(_ details: NoticeDetails, app: AppLocale) -> Self {
        var copy = self
        if copy.language != details.language {
            copy.translations = nil
            copy.target = nil
        }
        copy.language = details.language
        if !details.translations.isEmpty && details.translations.count == blocks.count {
            copy.target = app.language.rawValue
            copy.translations = details.translations.map { if case let .done(value) = $0 { value } else { nil } }
        }
        return copy
    }
}

struct NoticeDocumentView: View {
    @Environment(\.appLocale) private var app
    @Environment(Session.self) private var session
    let pdf: DocumentPDF
    var existing: FamilyDocument?
    var initial: NoticeReading?
    @State var script = ""
    @State private var reading: NoticeReading?
    @State private var details: NoticeDetails?
    @State private var page = 0
    @State private var progress = 0
    @State private var query = ""
    @State private var failure: String?
    @State private var editing = false
    @State private var updated = false
    @State private var scan = 0
    @State private var photo: CGImage?
    @State private var showing = false
    @State private var imageFailed = false
    private let packages = PackageStore.shared

    var body: some View {
        ScrollViewReader { scroll in
            List {
                if let failure {
                    Label(failure, systemImage: "exclamationmark.triangle")
                    if pdf.pages <= NoticeReading.limit { options }
                } else if let reading, let details {
                    pages(reading, scroll)
                    preview
                    options
                    controls(details)
                    save(reading.withTranslation(details, app: app))
                    let current = reading.pages[page]
                    if current.partial {
                        Label(app.text("The app did not read all of the text", table: "Notice"), systemImage: "exclamationmark.triangle")
                    }
                    if !current.blocks.isEmpty {
                        NoticeHighlights(blocks: current.blocks, page: page + 1) { index in
                            scroll.scrollTo(index, anchor: .center)
                        }.id(page)
                    } else { Text(app.text("No text found in this photo", table: "Notice")) }
                    paragraphs(reading, details)
                } else {
                    ProgressView(app.text("Reading the text…", table: "Notice") + " \(progress)/\(pdf.pages)")
                }
            }
        }
        .searchable(text: $query)
        .navigationTitle(app.text("Read a notice", table: "Notice"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .task(id: scan) { if reading == nil { await read() } }
        .task(id: page) {
            photo = nil
            imageFailed = false
            do {
                let image = try await pdf.image(page)
                if !Task.isCancelled { photo = image }
            } catch { if !Task.isCancelled { imageFailed = true } }
        }
        .task(id: details?.language) {
            if let details, !details.language.isEmpty { await details.translator.check(details.language, app.language.rawValue) }
        }
        .translationTask(details?.translator.download) { session in
            await details?.translator.finishDownload { try await session.prepareTranslation() }
        }
        .sheet(isPresented: $showing) { if let photo { NoticePhoto(image: photo) } }
        .sheet(isPresented: $editing) {
            if session.household != nil, let reading, let details {
                DocumentEditor(pdf: pdf, name: "", reading: reading.withTranslation(details, app: app))
            }
        }
        .onDisappear { details?.stopTranslation() }
    }

    private var preview: some View {
        Section {
            if let photo {
                Button { showing = true } label: {
                    Image(decorative: photo, scale: 1).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 220)
                }.buttonStyle(.plain).accessibilityLabel(app.text("Photo of the notice", table: "Notice"))
                    .accessibilityIdentifier("document.preview")
            } else if imageFailed { Text(app.text("Cannot read this document.", table: "Documents")) }
            else { ProgressView() }
        } footer: {
            Text(app.text("Compare the text with the photo", table: "Notice") + ". " + app.text("Check with an official source", table: "Notice"))
        }
    }

    @ViewBuilder private func pages(_ reading: NoticeReading, _ scroll: ScrollViewProxy) -> some View {
        if query.isEmpty {
            Picker(app.text("Document", table: "Documents"), selection: $page) {
                ForEach(reading.pages.indices, id: \.self) { index in
                    Text(app.text("Page \(index + 1)", table: "Belongings") + " / \(pdf.pages)").tag(index)
                }
            }.accessibilityIdentifier("document.page")
        } else {
            let current = details.map { reading.withTranslation($0, app: app) } ?? reading
            let matches = current.pages.indices.filter { current.matches($0, query) }
            if matches.isEmpty { Text(app.text("No results")) }
            ForEach(matches, id: \.self) { index in
                Button(app.text("Page \(index + 1)", table: "Belongings")) {
                    let hit = current.range(index).first { current.blocks[$0].text.localizedStandardContains(query) || current.translations?[$0]?.localizedStandardContains(query) == true }
                    page = index
                    query = ""
                    if let hit {
                        Task { await Task.yield(); scroll.scrollTo(hit - current.range(index).lowerBound, anchor: .center) }
                    }
                }
            }
        }
    }

    private var options: some View {
        Section {
            Picker("OCR", selection: $script) {
                Text("Vision").tag("")
                ForEach(packages.installed.values.filter { $0.manifest.type == .ocr }.sorted { $0.id < $1.id }) { package in
                    let code = package.manifest.languages?.first ?? ""
                    Text("Tesseract · " + (app.currentLocale.localizedString(forLanguageCode: code) ?? code)).tag(package.id)
                }
            }
            Button(app.text("Read a notice", table: "Notice") + " · OCR", systemImage: "text.viewfinder") {
                details?.stopTranslation()
                details = nil
                reading = nil
                updated = false
                failure = nil
                scan += 1
            }.disabled(!script.isEmpty && packages.installed[script] == nil).accessibilityIdentifier("document.ocr")
            NavigationLink(app.text("Offline packages", table: "Packages")) { PackagesView() }
        }
    }

    @ViewBuilder private func controls(_ details: NoticeDetails) -> some View {
        if !details.text.blocks.isEmpty {
            Picker(app.text("Language of the notice", table: "Notice"), selection: Binding(get: { details.language }, set: { code in
                details.stopTranslation()
                self.details = NoticeDetails(details.text)
                self.details?.language = code
                updated = false
            })) {
                Text(app.text("Not known", table: "Notice")).tag("")
                let codes = Set(AppLanguage.allCases.map(\.rawValue) + [details.language]).subtracting([""])
                ForEach(codes.sorted(), id: \.self) { code in
                    Text(app.currentLocale.localizedString(forLanguageCode: code) ?? code).tag(code)
                }
            }.pickerStyle(.navigationLink)
            if !details.language.isEmpty && details.language != app.language.rawValue {
                NoticeTranslation(details: details, controlsOnly: true)
            }
        }
    }

    private func save(_ value: NoticeReading) -> some View {
        Section {
            if session.household == nil {
                UnlockTravel(title: app.text("Documents", table: "Documents"))
            } else if !value.valid(for: pdf.pages) {
                Text(app.text("The plan exceeds the backup limit. Remove a photo or shorten the text."))
            } else {
                Button(app.text("Save") + " · " + app.text("Documents", table: "Documents"), systemImage: "lock.doc") {
                    if let existing {
                        updated = session.update { plan in
                            guard let index = plan.documents?.firstIndex(where: { $0.id == existing.id }) else { throw VaultError.corrupted }
                            plan.documents?[index].reading = value
                        }
                    } else { editing = true }
                }.disabled(details?.isTranslating == true).accessibilityIdentifier("document.protect")
                if updated { Label(app.text("Documents", table: "Documents"), systemImage: "checkmark.circle") }
                if let error = session.error { Text(app.text(error)) }
            }
        } footer: {
            Text(app.text("Documents are encrypted on this iPhone. They are not in iPhone backups. A backup file from this app includes them.", table: "Documents"))
        }
    }

    private func paragraphs(_ reading: NoticeReading, _ details: NoticeDetails) -> some View {
        let range = reading.range(page)
        let saved = reading.language == details.language && details.translations.isEmpty && !details.isTranslating ? reading.translations : nil
        return Section {
            if !details.translations.isEmpty || saved != nil {
                Label(app.translationWarning, systemImage: "exclamationmark.triangle")
                if saved != nil, let code = reading.target {
                    Text(app.currentLocale.localizedString(forLanguageCode: code) ?? code)
                }
            }
            ForEach(range, id: \.self) { index in
                let block = details.text.blocks[index]
                VStack(alignment: .leading, spacing: 8) {
                    Text("¶ \(index - range.lowerBound + 1)").font(.caption).foregroundStyle(.secondary)
                    Text(block.lines.joined(separator: "\n")).font(.title3).textSelection(.enabled)
                    if block.isUncertain { Text(app.text("The iPhone is not sure of this text", table: "Notice")).font(.footnote) }
                    if details.translations.indices.contains(index) {
                        if case let .done(result) = details.translations[index] {
                            Text(result).font(.headline).textSelection(.enabled)
                            TranslationChecks(source: block.text, result: result)
                        } else { Text(app.text("The translation of this part did not work.", table: "Notice")) }
                    }
                    if let result = saved?[index] {
                        Text(result).font(.headline).textSelection(.enabled)
                        TranslationChecks(source: block.text, result: result)
                    }
                    NavigationLink(app.text("Compare with the original", table: "Travel")) {
                        TranslationView(text: block.text, source: details.language, target: app.language.rawValue)
                    }.buttonStyle(.borderless)
                }.id(index - range.lowerBound)
            }
        } header: { Text(app.text("Text of the notice", table: "Notice")) }
    }

    private func read() async {
        do {
            let value: NoticeReading
            if scan == 0, let known = existing?.reading ?? initial { value = known }
            else {
                value = try await pdf.readNotices(package: packages.installed[script], useEmbedded: scan == 0) { progress = $0 }
            }
            try Task.checkCancellation()
            guard value.valid(for: pdf.pages) else { throw DocumentPDF.Problem.unreadable }
            let text = await Task.detached { NoticeText(blocks: value.blocks, languageOverride: value.language, extractFacts: false) }.value
            try Task.checkCancellation()
            let details = NoticeDetails(text)
            if value.target == app.language.rawValue, let translations = value.translations {
                details.restore(translations, language: value.language)
            }
            self.details = details
            reading = value
        } catch DocumentPDF.ReadingError.pageLimit {
            failure = app.text("Up to 20 pages", table: "NoticeImport")
        } catch { if !Task.isCancelled { failure = app.text("Cannot read this document.", table: "Documents") } }
    }
}
