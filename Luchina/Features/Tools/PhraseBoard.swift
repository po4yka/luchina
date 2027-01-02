import SwiftUI

struct PhraseBoard: View {
    let pair: TravelPhrases.Pair
    let region: String
    @Environment(\.appLocale) private var app
    @Environment(\.dynamicTypeSize) private var type
    private let symbols = [
        ("yes", "checkmark.circle"), ("no", "xmark.circle"), ("ambulance", "cross.case"),
        ("police", "shield"), ("fire", "flame"), ("water", "drop"), ("phone", "phone"),
        ("shelter", "house"), ("station", "tram"), ("pharmacy", "pills")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                tool("draw", "pencil.and.scribble") { PhraseDrawing(pair: pair) }
                tool("time", "clock") { PhraseValue(pair: pair, key: "time", region: region) }
                tool("price", "banknote") { PhraseValue(pair: pair, key: "price", region: region) }
                tool("body", "figure.stand") { PhraseBody(pair: pair) }
                tool("map", "map") { SearchNoticeMap(query: "") }
            }
            .padding(.horizontal)
            .background(.background, in: .rect(cornerRadius: 20))
            if pair.isTranslation { UncheckedNote().padding(.vertical, 12) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: type.isAccessibilitySize ? 1 : 2), spacing: 12) {
                ForEach(symbols, id: \.0) { key, symbol in
                    let book = Phrasebook.bundled
                    if let phrase = book.phrases.first(where: { $0.id == key }), let text = book.text(phrase, in: pair.language) {
                        let meaning = book.meaning(phrase, for: app.language)
                        NavigationLink {
                            PhraseCard(text: text, meaning: meaning, language: pair.language, isTranslation: pair.isTranslation, symbol: symbol)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: symbol).font(.largeTitle).accessibilityHidden(true)
                                Text(meaning).font(.headline)
                                if text != meaning { Text(text).foregroundStyle(.secondary) }
                            }
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 90)
                            .padding(8)
                            .background(.background, in: .rect(cornerRadius: 16))
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("phrases.icon." + key)
                    }
                }
            }
        }
        .contentMargins(16, for: .scrollContent)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(pair.label("point"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    @ViewBuilder private func tool<Content: View>(_ key: String, _ icon: String, @ViewBuilder destination: () -> Content) -> some View {
        if key != "draw" { Divider() }
        NavigationLink(destination: destination()) {
            HStack {
                Image(systemName: icon).frame(width: 28).accessibilityHidden(true)
                Text(pair.label(key)).multilineTextAlignment(.leading).foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(.tertiary).accessibilityHidden(true)
            }
            .frame(minHeight: 54)
            .contentShape(.rect)
        }
        .accessibilityIdentifier("phrases." + key)
    }
}

private struct PhraseValue: View {
    let pair: TravelPhrases.Pair
    let key: String
    let region: String
    @Environment(\.appLocale) private var app
    @State private var time = Date()
    @State private var amount = ""
    @State private var override: String?

    private var currency: String { override ?? Locale(identifier: "en_" + region).currency?.identifier ?? "USD" }

    private var value: String? {
        if key == "price" { return TravelPhrases.price(amount, currency: currency) }
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }

    var body: some View {
        List {
            Section {
                if key == "price" {
                    TextField(pair.label(key), text: $amount)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("phrases.amount")
                    Picker(app.text("Currency"), selection: Binding(get: { currency }, set: { override = $0 })) {
                        ForEach(Set(Locale.commonISOCurrencyCodes + [currency]).sorted(), id: \.self) { Text($0).tag($0) }
                    }
                    if value == nil && !amount.isEmpty {
                        Label("0.00 – 99999999.99", systemImage: "exclamationmark.triangle")
                    }
                } else {
                    DatePicker(pair.label(key), selection: $time, displayedComponents: .hourAndMinute)
                }
            }
            if let value {
                let template = key == "price" ? "cost" : "meet"
                let meaning = pair.label(template).replacing("{value}", with: value)
                let text = pair.local(template).replacing("{value}", with: value)
                Section {
                    NavigationLink {
                        PhraseCard(text: text, meaning: meaning, language: pair.language, isTranslation: pair.isTranslation)
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(text).font(.title.bold())
                            if text != meaning { Text(meaning) }
                        }.padding(.vertical, 8)
                    }.accessibilityIdentifier("phrases.value")
                    if pair.isTranslation { UncheckedNote() }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(pair.label(key))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }
}

private struct PhraseBody: View {
    let pair: TravelPhrases.Pair
    private let parts = ["head", "chest", "stomach", "back", "arm", "leg"]
    @State private var part = "head"

    var body: some View {
        List {
            Section {
                Picker(pair.label("body"), selection: $part) {
                    ForEach(parts, id: \.self) { key in Text(pair.label(key)).tag(key) }
                }.accessibilityIdentifier("phrases.part")
                HStack {
                    Spacer()
                    ZStack {
                        Image(systemName: "figure.stand").resizable().scaledToFit().foregroundStyle(.secondary)
                        ForEach(parts.filter { $0 == "back" ? part == "back" : $0 != "chest" || part != "back" }, id: \.self) { key in
                            Button { part = key } label: {
                                Image(systemName: part == key ? "record.circle.fill" : "circle.fill")
                                    .font(.title2).foregroundStyle(part == key ? Color.orange : Color.accentColor)
                                    .background(.background, in: .circle)
                                    .frame(width: 44, height: 44).contentShape(.circle)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(pair.label(key))
                            .accessibilityAddTraits(part == key ? .isSelected : [])
                            .offset(offset(key))
                        }
                    }.frame(width: 150, height: 290)
                    Spacer()
                }
                let entry = TravelPhrases.Entry(subject: part, question: "pain")
                NavigationLink {
                    PhraseCard(text: pair.render(entry, translated: true), meaning: pair.render(entry, translated: false),
                               language: pair.language, isTranslation: pair.isTranslation)
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(pair.render(entry, translated: true)).font(.title.bold())
                        Text(pair.render(entry, translated: false))
                    }
                }.accessibilityIdentifier("phrases.pain")
                if pair.isTranslation { UncheckedNote() }
            }
        }
        .navigationTitle(pair.label("body"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private func offset(_ key: String) -> CGSize {
        switch key {
        case "head": CGSize(width: 0, height: -120)
        case "arm": CGSize(width: 52, height: -28)
        case "leg": CGSize(width: -20, height: 83)
        case "stomach": CGSize(width: 0, height: -4)
        default: CGSize(width: 0, height: -60)
        }
    }
}

private struct PhraseDrawing: View {
    let pair: TravelPhrases.Pair
    @Environment(\.scenePhase) private var phase
    @State private var lines: [[CGPoint]] = []
    @State private var current: [CGPoint] = []
    @State private var canvasSize = CGSize.zero

    var body: some View {
        VStack {
            Canvas { context, size in
                for points in lines + [current] where !points.isEmpty {
                    var path = Path()
                    path.addLines(points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                    context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                }
            }
            .background(.background.secondary, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
            .accessibilityLabel(pair.label("draw"))
            .accessibilityIdentifier("phrases.canvas")
            .gesture(DragGesture(minimumDistance: 0).onChanged { event in
                guard canvasSize.width > 0, canvasSize.height > 0 else { return }
                let point = CGPoint(x: min(1, max(0, event.location.x / canvasSize.width)),
                                    y: min(1, max(0, event.location.y / canvasSize.height)))
                if current.isEmpty { current.append(point) }
                current.append(point)
            }.onEnded { _ in
                if !current.isEmpty { lines.append(current) }
                current = []
            })
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size in canvasSize = size }
            ViewThatFits {
                HStack { controls }
                VStack { controls }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(lines.isEmpty)
        }
        .padding()
        .navigationTitle(pair.label("draw"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
        .onChange(of: phase) { _, phase in if phase == .background { clear() } }
    }

    @ViewBuilder private var controls: some View {
        Button(pair.label("undo"), systemImage: "arrow.uturn.backward") { _ = lines.popLast() }.accessibilityIdentifier("phrases.undo")
        Button(pair.label("clear"), systemImage: "trash", role: .destructive) { clear() }.accessibilityIdentifier("phrases.clear")
    }

    private func clear() {
        current = []
        lines = []
    }
}
