import Foundation

struct RichText: Equatable, Sendable {
    enum Mark: Sendable { case bold, italic, underline }

    struct Run: Equatable, Sendable {
        let source: String
        let text: String
        var symbol: String?
        var mark: Mark?
    }

    struct Line: Equatable, Sendable {
        let runs: [Run]

        var plain: String {
            runs.map(\.text).joined().replacing(/\ {2,}/, with: " ").trimmingCharacters(in: .whitespaces)
        }

        fileprivate var parts: [(mark: Mark?, runs: ArraySlice<Run>)] {
            var result: [(mark: Mark?, runs: ArraySlice<Run>)] = [], rest = runs[...]
            while let mark = rest.first.map(\.mark) {
                let group = rest.prefix { $0.mark == mark }
                rest = rest.dropFirst(group.count)
                result.append((mark, group))
            }
            return result
        }

        fileprivate var isValid: Bool {
            let parts = parts.map { (mark: $0.mark, text: $0.runs.map(\.source).joined(), words: $0.runs.filter { $0.symbol == nil }.map(\.source).joined()) }
            let words = runs.filter { $0.symbol == nil }.map(\.source)
            return Self.hasContent(parts.map(\.text).joined(), words: words.joined())
                && parts.allSatisfy { $0.mark == nil || Self.hasContent($0.text, words: $0.words) }
                && zip(runs, runs.dropFirst()).allSatisfy { $0.symbol == nil || $1.symbol == nil }
                && zip(parts, parts.dropFirst()).allSatisfy { !Self.touch($0, $1) }
                && !words.contains { $0.replacing(/\{[a-z-]+\}/, with: "").contains(/[{}*_~\[\]|`<>\\@\u{FFFC}\u{2029}]|:\/\/|(?i:www\.)|&#?\w+;/) }
        }

        private static func hasContent(_ text: String, words: String) -> Bool {
            !words.allSatisfy(\.isWhitespace) && text.first?.isWhitespace == false && text.last?.isWhitespace == false
        }

        private static func touch(_ one: (mark: Mark?, text: String, words: String), _ other: (mark: Mark?, text: String, words: String)) -> Bool {
            guard let left = one.text.last, let right = other.text.first else { return true }
            let stars: [Mark?] = [.bold, .italic]
            return switch (stars.contains(one.mark), stars.contains(other.mark)) {
            case (true, true): true
            case (true, false): left.isSymbol && right.isLetterInMarkdown
            case (false, true): right.isSymbol && left.isLetterInMarkdown
            case (false, false): false
            }
        }
    }

    struct Item: Equatable, Sendable {
        let line: Line
        let nested: List?
    }

    struct List: Equatable, Sendable {
        let numbered: Bool
        let items: [Item]
    }

    struct Table: Equatable, Sendable {
        let columns: [Line]
        let rows: [[Line]]
    }

    enum Callout: String, Sendable { case warning = "WARNING", dont = "DONT", tip = "TIP", note = "NOTE" }

    enum Block: Equatable, Sendable {
        case paragraph(Line)
        case list(List)
        indirect case callout(Callout, [Block])
        case table(Table)
        case picture(String)
    }

    let blocks: [Block]

    var plain: String { blocks.flatMap(\.lines).joined(separator: "\n") }
    var pictures: [String] { blocks.compactMap { if case let .picture(name) = $0 { name } else { nil } } }
    var symbols: [String] { blocks.flatMap(\.content).flatMap(\.runs).compactMap(\.symbol) }
    var hasTable: Bool { blocks.contains { if case .table = $0 { true } else { false } } }

    var startsWithAction: Bool {
        switch blocks.first {
        case .paragraph, .list, .callout(.warning, _), .callout(.dont, _): true
        default: false
        }
    }

    static func isMarked(_ text: String) -> Bool {
        if text.utf8.contains(where: { $0 == UInt8(ascii: "*") || $0 == UInt8(ascii: "[") || $0 == UInt8(ascii: "|") }) { return true }
        let starts = ["- ", "1. ", "> "]
        if starts.contains(where: text.hasPrefix) { return true }
        return text.utf8.contains(UInt8(ascii: "\n")) && starts.contains { text.contains("\n" + $0) }
    }

    init?(_ markup: String, values: (String) -> String = { $0 }) {
        let options = AttributedString.MarkdownParsingOptions(allowsExtendedAttributes: true, interpretedSyntax: .full)
        guard let parsed = try? AttributedString(markdown: markup, including: MarkupScope.self, options: options) else { return nil }
        let root = Node(nil)
        for part in parsed.runs {
            guard let intent = part.presentationIntent, part.link == nil else { return nil }
            var node = root
            for component in intent.components.reversed() { node = node.child(component) }
            let source = String(parsed.characters[part.range])
            let inline = part.inlinePresentationIntent ?? []
            guard inline.isSubset(of: [.stronglyEmphasized, .emphasized, .softBreak]) else { return nil }
            let style = part[MarkupStyle.self]
            guard style == nil || style == "underline" else { return nil }
            let marks: [Mark] = (inline.contains(.stronglyEmphasized) ? [.bold] : []) + (inline.contains(.emphasized) ? [.italic] : [])
                + (style == nil ? [] : [.underline])
            guard marks.count < 2 else { return nil }
            var run = Run(source: source, text: values(source), mark: marks.first)
            if let image = part.imageURL?.absoluteString {
                guard source == "\u{FFFC}" else { return nil }
                if image.hasPrefix("symbol:") {
                    let name = String(image.dropFirst("symbol:".count))
                    guard name.wholeMatch(of: /([a-z]+\.)*[a-z]+/) != nil else { return nil }
                    run = Run(source: "![](\(image))", text: "", symbol: name, mark: run.mark)
                } else {
                    guard run.mark == nil, image.wholeMatch(of: /[A-Za-z]+/) != nil else { return nil }
                    node.picture = image
                }
            }
            node.runs.append(run)
        }
        let found = root.children.compactMap(\.block)
        guard !found.isEmpty, found.count == root.children.count,
              found.flatMap(\.content).allSatisfy(\.isValid) else { return nil }
        let source = markup.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            line.hasPrefix("|") && line.hasSuffix("|") && line.count > 1
                ? "| " + line.dropFirst().dropLast().split(separator: "|", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " | ") + " |" : String(line)
        }.joined(separator: "\n")
        guard Self.markup(found) == source else { return nil }
        blocks = found
    }

    private static func markup(_ blocks: [Block]) -> String {
        blocks.map { block in
            switch block {
            case let .paragraph(line): markup(line)
            case let .list(list): markup(list)
            case let .callout(kind, content):
                (["[!\(kind.rawValue)]"] + markup(content).split(separator: "\n", omittingEmptySubsequences: false).map(String.init))
                    .map { $0.isEmpty ? ">" : "> " + $0 }.joined(separator: "\n")
            case let .table(table):
                ([row(table.columns), row(table.columns.map { _ in "---" })] + table.rows.map { row($0) }).joined(separator: "\n")
            case let .picture(name): "![](\(name))"
            }
        }.joined(separator: "\n\n")
    }

    private static func row(_ cells: [Line]) -> String { row(cells.map { markup($0) }) }
    private static func row(_ cells: [String]) -> String { "| " + cells.joined(separator: " | ") + " |" }

    private static func markup(_ list: List) -> String {
        let marker = list.numbered ? "1. " : "- "
        let indent = String(repeating: " ", count: marker.count)
        return list.items.map { item in
            let nested = item.nested.map { "\n" + markup($0).split(separator: "\n").map { indent + $0 }.joined(separator: "\n") } ?? ""
            return marker + markup(item.line) + nested
        }.joined(separator: "\n")
    }

    private static func markup(_ line: Line) -> String {
        line.parts.map { mark, runs in
            let text = runs.map(\.source).joined()
            return switch mark {
            case nil: text
            case .bold: "**\(text)**"
            case .italic: "*\(text)*"
            case .underline: "^[\(text)](style: 'underline')"
            }
        }.joined()
    }

    private final class Node {
        let component: PresentationIntent.IntentType?
        var children: [Node] = []
        var runs: [Run] = []
        var picture: String?

        init(_ component: PresentationIntent.IntentType?) { self.component = component }

        func child(_ component: PresentationIntent.IntentType) -> Node {
            if let last = children.last, last.component?.identity == component.identity { return last }
            let node = Node(component)
            children.append(node)
            return node
        }

        var block: Block? {
            switch component?.kind {
            case .paragraph:
                if let picture { return runs.count == 1 ? .picture(picture) : nil }
                return .paragraph(Line(runs: runs))
            case .orderedList, .unorderedList: return list(nestedLists: 1).map(Block.list)
            case .blockQuote: return callout
            case let .table(columns):
                let rows = children.map { $0.children.map { Line(runs: $0.runs) } }
                guard (2 ... 4).contains(columns.count), rows.count > 1, rows.allSatisfy({ $0.count == columns.count }),
                      !children.contains(where: { $0.children.contains { $0.picture != nil } }) else { return nil }
                return .table(Table(columns: rows[0], rows: Array(rows.dropFirst())))
            default: return nil
            }
        }

        private func list(nestedLists: Int) -> List? {
            let items = children.compactMap { item -> Item? in
                guard let first = item.children.first, first.component?.kind == .paragraph, first.picture == nil, item.children.count <= 2 else { return nil }
                guard item.children.count == 2 else { return Item(line: Line(runs: first.runs), nested: nil) }
                guard nestedLists > 0, let nested = item.children[1].list(nestedLists: nestedLists - 1) else { return nil }
                return Item(line: Line(runs: first.runs), nested: nested)
            }
            guard !items.isEmpty, items.count == children.count else { return nil }
            return switch component?.kind {
            case .orderedList: List(numbered: true, items: items)
            case .unorderedList: List(numbered: false, items: items)
            default: nil
            }
        }

        private var callout: Block? {
            guard let first = children.first, first.component?.kind == .paragraph, let title = first.runs.first,
                  title.mark == nil, title.source.hasPrefix("[!"), title.source.hasSuffix("]"),
                  let kind = Callout(rawValue: String(title.source.dropFirst(2).dropLast())) else { return nil }
            first.runs.removeFirst(min(2, first.runs.count))
            let content = (first.runs.isEmpty ? Array(children.dropFirst()) : children).map(\.block)
            guard !content.isEmpty, content.allSatisfy({ block in
                switch block {
                case .paragraph, .list: true
                default: false
                }
            }) else { return nil }
            return .callout(kind, content.compactMap(\.self))
        }
    }
}

extension RichText.List {
    var content: [RichText.Line] { items.flatMap { [$0.line] + ($0.nested?.content ?? []) } }
}

extension RichText.Block {
    var content: [RichText.Line] {
        switch self {
        case let .paragraph(line): [line]
        case let .list(list): list.content
        case let .callout(_, blocks): blocks.flatMap(\.content)
        case let .table(table): table.columns + table.rows.flatMap(\.self)
        case .picture: []
        }
    }

    var lines: [String] {
        switch self {
        case let .callout(_, blocks): blocks.flatMap(\.lines)
        case let .table(table): ([table.columns] + table.rows).map { $0.map(\.plain).joined(separator: ", ") }
        default: content.map(\.plain)
        }
    }
}

private extension Character {
    var isLetterInMarkdown: Bool { !isWhitespace && !isPunctuation && !(isASCII && isSymbol) }
}

private enum MarkupStyle: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey {
    typealias Value = String
    static let name = "style"
}

private struct MarkupScope: AttributeScope {
    let style: MarkupStyle
    let foundation: AttributeScopes.FoundationAttributes
}
