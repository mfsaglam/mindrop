import MindropDomain
import SwiftUI

/// Category sections on a wide screen, packed side by side: each section as wide as its
/// cards, in reading order, so a folder of many small categories fills the width instead of
/// leaving one card per row. A section with more cards than fit in a row spans the width.
///
/// Uses the same columns as `CardGrid`, so cards are the same size in both.
struct CategoryBlockGrid<Header: View, Cards: View>: View {
    let sections: [CategorySection]
    @ViewBuilder var header: (CategorySection) -> Header
    @ViewBuilder var cards: (CategorySection) -> Cards

    private let spacing = CardGridMetrics.spacing
    @ScaledMetric(relativeTo: .headline) private var minimumCardWidth: CGFloat = CardGridMetrics.minimumCardWidth
    @State private var width: CGFloat = 0

    private struct Block: Identifiable {
        let section: CategorySection
        let span: Int
        var id: String { section.id }
    }

    private struct Row: Identifiable {
        let blocks: [Block]
        var id: String { blocks.map(\.id).joined(separator: "|") }
    }

    var body: some View {
        let columnCount = CardGridMetrics.columnCount(width: width, minimumCardWidth: minimumCardWidth)
        let columnWidth = width > 0
            ? (width - CGFloat(columnCount - 1) * spacing) / CGFloat(columnCount)
            : minimumCardWidth
        LazyVStack(alignment: .leading, spacing: spacing) {
            ForEach(Self.rows(of: sections, columnCount: columnCount)) { row in
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(row.blocks) { block in
                        VStack(alignment: .leading, spacing: spacing) {
                            header(block.section)
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: block.span),
                                alignment: .leading,
                                spacing: spacing
                            ) {
                                cards(block.section)
                            }
                        }
                        .frame(width: CGFloat(block.span) * columnWidth + CGFloat(block.span - 1) * spacing)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    /// Fills each row with whole sections, in order, starting a new row when the next one
    /// does not fit.
    private static func rows(of sections: [CategorySection], columnCount: Int) -> [Row] {
        var rows: [Row] = []
        var current: [Block] = []
        var used = 0
        for section in sections {
            let span = min(max(section.memories.count, 1), columnCount)
            if used + span > columnCount, !current.isEmpty {
                rows.append(Row(blocks: current))
                current = []
                used = 0
            }
            current.append(Block(section: section, span: span))
            used += span
        }
        if !current.isEmpty { rows.append(Row(blocks: current)) }
        return rows
    }
}
