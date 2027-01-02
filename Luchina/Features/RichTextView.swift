import SwiftUI

extension RichText {
    static let pause = "\u{2029}"

    func speech(_ app: AppLocale) -> String {
        blocks.flatMap { block in
            if case let .callout(kind, _) = block { [kind.title(app)] + block.lines } else { block.lines }
        }.map { $0 + Self.pause }.joined()
    }
}

extension RichText.Callout {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .warning: app.text("Warning", table: "TextFormat")
        case .dont: app.text("Do not do this", table: "TextFormat")
        case .tip: app.text("Tip", table: "TextFormat")
        case .note: app.text("Note", table: "TextFormat")
        }
    }

    var symbol: String {
        switch self {
        case .warning: "exclamationmark.triangle.fill"
        case .dont: "nosign"
        case .tip: "lightbulb.fill"
        case .note: "info.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .warning: .orange
        case .dont: .red
        case .tip: .green
        case .note: .blue
        }
    }
}

extension RichText.List {
    func label(_ app: AppLocale) -> String {
        items.enumerated().map { index, item in
            let position = items.count > 1 ? app.text("\(index + 1) of \(items.count)", table: "Belongings") + ": " : ""
            return ([position + item.line.plain] + [item.nested?.label(app)].compactMap(\.self)).joined(separator: "\n")
        }.joined(separator: "\n")
    }
}

extension RichText.Block {
    func label(_ app: AppLocale) -> String {
        switch self {
        case let .list(list): list.label(app)
        case let .callout(kind, blocks): ([kind.title(app)] + blocks.map { $0.label(app) }).joined(separator: "\n")
        default: lines.joined(separator: "\n")
        }
    }
}

extension RichText.Line {
    var text: Text {
        runs.reduce(Text(verbatim: "")) { Text("\($0)\($1.view)") }
    }
}

private extension RichText.Run {
    var view: Text {
        let view = symbol.map { Text(Image(systemName: $0)) } ?? Text(verbatim: text)
        return switch mark {
        case nil: view
        case .bold: view.bold()
        case .italic: view.italic()
        case .underline: view.underline()
        }
    }
}

struct RichBlockView: View {
    @Environment(\.appLocale) private var app
    let block: RichText.Block
    var pictures: [(name: String, label: String)] = []
    var label: String?
    let language: AppLanguage
    let neutral: Bool

    private var guide: AppLocale { AppLocale(language: language, region: app.region) }

    var body: some View {
        switch block {
        case let .table(table):
            RichTableView(table: table).fixedSize(horizontal: false, vertical: true)
        case let .picture(name):
            if let picture = pictures.first(where: { $0.name == name }) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(name).resizable().scaledToFit()
                    Text(picture.label).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(picture.label)
                .accessibilityAddTraits(.isImage)
            }
        case .paragraph, .list, .callout:
            content(block)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label ?? block.label(guide))
                .accessibilityAddTraits(.isStaticText)
        }
    }

    @ViewBuilder private func content(_ block: RichText.Block) -> some View {
        switch block {
        case let .paragraph(line): line.text
        case let .list(list): RichListView(list: list, locale: guide.currentLocale)
        case let .callout(kind, blocks): callout(kind, blocks)
        default: EmptyView()
        }
    }

    private func callout(_ kind: RichText.Callout, _ blocks: [RichText.Block]) -> some View {
        let color = neutral ? Color.secondary : kind.color
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: kind.symbol).foregroundStyle(color)
                Text(kind.title(guide))
            }
            .font(.headline)
            ForEach(blocks.indices, id: \.self) { index in
                switch blocks[index] {
                case let .paragraph(line): line.text
                case let .list(list): RichListView(list: list, locale: guide.currentLocale)
                default: EmptyView()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(color.opacity(0.5)) }
    }
}

private struct RichListView: View {
    let list: RichText.List
    let locale: Locale
    var level = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(list.items.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(list.numbered ? (index + 1).formatted(.number.locale(locale)) + "." : level == 0 ? "•" : "◦")
                        .monospacedDigit().bold(list.numbered)
                    VStack(alignment: .leading, spacing: 8) {
                        list.items[index].line.text
                        if let nested = list.items[index].nested {
                            RichListView(list: nested, locale: locale, level: level + 1)
                        }
                    }
                }
            }
        }
    }
}
