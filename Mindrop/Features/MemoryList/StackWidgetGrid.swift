#if os(iOS)
import MindropWidgetData
import SwiftUI
import WidgetKit

/// The mosaic shared by the Home Screen widgets and the Stack preview in Mindrop: each
/// record takes a third, half or whole row by its value's length (`StackWidgetMosaic`),
/// so values are read at a glance and long ones are not cut off.
struct StackWidgetGrid: View {
    let records: [StackWidgetSnapshot.Record]
    var fillsAvailableHeight = false
    /// Rows in each column.
    var rowCount = StackWidgetGrid.mediumRowCount
    /// Columns of rows, read top to bottom, then left to right.
    var columnCount = 1
    var inset: CGFloat = 4

    static let mediumRowCount = 2

    static func capacity(rowCount: Int, columnCount: Int = 1) -> Int {
        StackWidgetMosaic.capacity(rowCount: rowCount * columnCount)
    }

    static var background: LinearGradient {
        LinearGradient(
            colors: [Color(.stackPreviewTop), Color(.stackPreviewBottom)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    static var divider: some View {
        Rectangle()
            .fill(.primary.opacity(0.14))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    var body: some View {
        let mosaic = StackWidgetMosaic(records: records, rowCount: rowCount * columnCount)
        HStack(spacing: 0) {
            ForEach(0..<columnCount, id: \.self) { column in
                if column > 0 {
                    Self.divider.frame(width: 1)
                }
                let start = column * rowCount
                rows(Array(mosaic.rows.dropFirst(start).prefix(rowCount)))
            }
        }
        .padding(inset)
    }

    private func rows(_ rows: [[StackWidgetMosaic.Tile]]) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<rowCount, id: \.self) { index in
                Group {
                    if rows.indices.contains(index) {
                        ProportionalRow(fractions: rows[index].map { StackWidgetMosaic.fraction(of: $0, in: rows[index]) }) {
                            ForEach(Array(rows[index].enumerated()), id: \.offset) { offset, tile in
                                StackWidgetTile(tile: tile)
                                    .overlay(alignment: .leading) {
                                        if offset > 0 {
                                            Self.divider.frame(width: 1)
                                        }
                                    }
                            }
                        }
                    } else {
                        Color.clear.accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: fillsAvailableHeight ? 0 : 64, maxHeight: fillsAvailableHeight ? .infinity : nil)
                .overlay(alignment: .top) {
                    if index > 0 {
                        Self.divider.frame(height: 1)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The Stack's first record on its own, as the small widget shows it: a short value as
/// large as the space allows, the first line of a long one large and the rest below it.
struct StackWidgetSingleRecord: View {
    let record: StackWidgetSnapshot.Record

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        let lines = record.value.split(maxSplits: 1, whereSeparator: \.isNewline)
        let firstLine = lines.first.map(String.init) ?? record.value
        let width = StackWidgetMosaic.Width(value: firstLine)
        VStack(alignment: .leading, spacing: 4) {
            if !record.keyword.isEmpty {
                Text(record.keyword)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(renderingMode == .fullColor ? Color(.stackWidgetAccent) : .secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Text(firstLine)
                .font(Self.valueFont(width))
                .monospacedDigit()
                .lineLimit(width == .full ? 4 : 1)
                .minimumScaleFactor(0.5)
            if lines.count > 1 {
                Text(String(lines[1]))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    private static func valueFont(_ width: StackWidgetMosaic.Width) -> Font {
        switch width {
        case .third: .system(size: 60, weight: .bold)
        case .half: .system(size: 40, weight: .bold)
        case .full: .title2.bold()
        }
    }
}

/// One record of the mosaic: a small keyword above a value sized by the tile's width.
private struct StackWidgetTile: View {
    let tile: StackWidgetMosaic.Tile

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !tile.record.keyword.isEmpty {
                Text(tile.record.keyword)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(renderingMode == .fullColor ? Color(.stackWidgetAccent) : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
            Text(tile.record.value)
                .font(valueFont)
                .monospacedDigit()
                .lineLimit(tile.width == .full ? 2 : 1)
                .minimumScaleFactor(tile.width == .full ? 0.8 : 0.5)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    private var valueFont: Font {
        switch tile.width {
        case .third: .largeTitle.bold()
        case .half: .title.bold()
        case .full: .title3.bold()
        }
    }
}

/// Lays its subviews out side by side, each at its share of the width and all at the
/// height of the tallest.
private struct ProportionalRow: Layout {
    let fractions: [Double]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.reduce(0) { $0 + $1.sizeThatFits(.unspecified).width }
        let height = proposal.height ?? zip(subviews, fractions).map { subview, fraction in
            subview.sizeThatFits(ProposedViewSize(width: width * fraction, height: nil)).height
        }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (subview, fraction) in zip(subviews, fractions) {
            let width = bounds.width * fraction
            subview.place(
                at: CGPoint(x: x, y: bounds.minY),
                proposal: ProposedViewSize(width: width, height: bounds.height)
            )
            x += width
        }
    }
}
#endif
