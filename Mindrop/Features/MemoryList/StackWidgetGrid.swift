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
    static let capacity = StackWidgetMosaic.capacity(rowCount: mediumRowCount)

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

/// One record of the mosaic: a small keyword above a value sized by the tile's width.
private struct StackWidgetTile: View {
    let tile: StackWidgetMosaic.Tile

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(tile.record.keyword)
                .font(.caption.weight(.medium))
                .foregroundStyle(renderingMode == .fullColor ? Color(.stackWidgetAccent) : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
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
