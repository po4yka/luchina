import SwiftUI

extension RichText.Table {
    func label(row: Int) -> String {
        zip(columns, rows[row]).map { $0.plain + ": " + $1.plain }.joined(separator: "\n")
    }
}

struct RichTableView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let table: RichText.Table

    var body: some View {
        if textSize.isAccessibilitySize { cards } else { grid }
    }

    private var grid: some View {
        Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
                ForEach(table.columns.indices, id: \.self) { column in
                    table.columns[column].text.font(.subheadline.bold()).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityHidden(true)
            ForEach(table.rows.indices, id: \.self) { row in
                Divider()
                GridRow {
                    ForEach(table.columns.indices, id: \.self) { column in
                        table.rows[row][column].text.fontWeight(column == 0 ? .semibold : nil)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel(table.label(row: row))
                            .accessibilityHidden(column > 0)
                    }
                }
            }
        }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(table.rows.indices, id: \.self) { row in
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(table.columns.indices, id: \.self) { column in
                        VStack(alignment: .leading, spacing: 2) {
                            table.columns[column].text.font(.subheadline).foregroundStyle(.secondary)
                            table.rows[row][column].text.fontWeight(column == 0 ? .semibold : nil)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .tertiarySystemFill), in: .rect(cornerRadius: 12))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(table.label(row: row))
                .accessibilityAddTraits(.isStaticText)
            }
        }
    }
}
