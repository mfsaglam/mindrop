#if os(iOS)
import AppIntents
import MindropIntents
import MindropTheme
import MindropWidgetData
import SwiftUI
import WidgetKit

extension StackWidgetSize {
    /// The Home Screen widget's size in `family`; any other family lays out as the medium.
    init(_ family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemLarge: self = .large
        case .systemExtraLarge: self = .extraLarge
        default: self = .medium
        }
    }
}

/// The mosaic shared by the Home Screen widgets and the Stack preview in Mindrop: each
/// record takes a third, half or whole row by its value's length (`StackWidgetMosaic`),
/// so values are read at a glance and long ones are not cut off. Only rows that hold
/// records are drawn: filling a widget, they share its height and their value sizes by
/// `StackWidgetTypeScale`, so few records are drawn large and long ones get the lines
/// they need, and a lone record is shown as the small widget shows it.
struct StackWidgetGrid: View {
    let records: [StackWidgetSnapshot.Record]
    var fillsAvailableHeight = false
    /// Rows in each column.
    var rowCount = StackWidgetGrid.mediumRowCount
    /// Columns of rows, read top to bottom, then left to right.
    var columnCount = 1
    var inset: CGFloat = StackWidgetGrid.inset
    /// Keeps the keyword under the widget's New Memory button clear of it.
    var reservesTopTrailingCorner = false
    /// Each tile opens its own memory: in the widget, not in the app's preview of it.
    var linksRecords = false
    /// The last tile keeps clear of "+N" beside its copy button (`StackWidgetHiddenMark`).
    var reservesHiddenMark = false

    static let mediumRowCount = 2
    /// Space around the grid, in which the copy buttons sit.
    static let inset: CGFloat = 4
    /// Room "+N" takes beside the last copy button.
    static let hiddenMarkClearance: CGFloat = 26
    /// Space between the extra large widget's two columns, besides the tiles' own padding.
    static let columnSpacing: CGFloat = 8
    /// Room the New Memory button takes in the first row's corner tile.
    static let cornerButtonClearance: CGFloat = 32

    static func capacity(rowCount: Int, columnCount: Int = 1) -> Int {
        StackWidgetMosaic.capacity(rowCount: rowCount * columnCount)
    }

    /// The full-colour widget's background, in the theme's light or dark colours.
    static func background(_ theme: Theme, in scheme: ColorScheme) -> LinearGradient {
        LinearGradient(
            colors: [theme.color(.widgetTop, in: scheme), theme.color(.widgetBottom, in: scheme)],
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
        if mosaic.records.count == 1, let record = mosaic.records.first {
            linked(to: record) {
                StackWidgetSingleRecord(
                    record: record,
                    reservesTopTrailingCorner: reservesTopTrailingCorner,
                    valueLineLimit: fillsAvailableHeight ? nil : 4,
                    reservesCopyButton: copies(record),
                    reservesHiddenMark: reservesHiddenMark
                )
                .padding(16)
            }
        } else {
            let columns = stride(from: 0, to: mosaic.rows.count, by: max(rowCount, 1)).map { start in
                start..<min(start + rowCount, mosaic.rows.count)
            }
            // Only horizontal lines: columns and tiles are set apart by space, so lines that
            // would shift from row to row don't draw a brick pattern.
            HStack(spacing: Self.columnSpacing) {
                ForEach(columns.indices, id: \.self) { column in
                    let range = columns[column]
                    self.column(
                        Array(mosaic.rows[range]),
                        // The button sits over the last column's first row, "+N" by its last.
                        reservesCorner: reservesTopTrailingCorner && column == columns.count - 1,
                        reservesEnd: reservesHiddenMark && column == columns.count - 1
                    )
                }
            }
            .padding(inset)
        }
    }

    /// Filling a widget, the column's rows share its height and their value sizes by
    /// `StackWidgetTypeScale`: short values as large as they all fit, long ones in the room
    /// left, never larger.
    @ViewBuilder
    private func column(_ rows: [[StackWidgetMosaic.Tile]], reservesCorner: Bool, reservesEnd: Bool) -> some View {
        if fillsAvailableHeight {
            GeometryReader { proxy in
                let plan = StackWidgetTypeScale.plan(
                    for: rows,
                    width: proxy.size.width,
                    height: proxy.size.height,
                    trailingReserve: rows.joined().contains { copies($0.record) } ? StackWidgetCopyButton.clearance : 0,
                    cornerReserve: reservesCorner ? Self.cornerButtonClearance : 0,
                    endReserve: reservesEnd ? StackWidgetCopyButton.clearance + Self.hiddenMarkClearance : 0
                )
                WeightedRows(weights: plan.heights) {
                    ForEach(rows.indices, id: \.self) { index in
                        row(
                            rows[index], at: index, valueSize: plan.valueSizes[index], reservesCorner: reservesCorner,
                            reservesEnd: reservesEnd && index == rows.count - 1
                        )
                    }
                }
            }
        } else {
            VStack(spacing: 0) {
                ForEach(rows.indices, id: \.self) { index in
                    let isLong = rows[index].contains { $0.width == .full }
                    row(
                        rows[index], at: index, valueSize: isLong ? 20 : 28, reservesCorner: reservesCorner,
                        reservesEnd: reservesEnd && index == rows.count - 1
                    )
                        .frame(minHeight: 64)
                }
            }
        }
    }

    /// Every value of a row is drawn at one size, so the row reads evenly.
    private func row(
        _ tiles: [StackWidgetMosaic.Tile], at index: Int, valueSize: Double, reservesCorner: Bool, reservesEnd: Bool
    ) -> some View {
        ProportionalRow(fractions: tiles.map { StackWidgetMosaic.fraction(of: $0, in: tiles) }) {
            ForEach(tiles.indices, id: \.self) { offset in
                linked(to: tiles[offset].record) {
                    StackWidgetTile(
                        tile: tiles[offset],
                        valueSize: valueSize,
                        reservesTopTrailingCorner: reservesCorner && index == 0 && offset == tiles.count - 1,
                        valueLineLimit: fillsAvailableHeight ? nil : 3,
                        reservesCopyButton: copies(tiles[offset].record),
                        reservesHiddenMark: reservesEnd && offset == tiles.count - 1
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            if index > 0 {
                Self.divider.frame(height: 1)
            }
        }
    }
}

extension StackWidgetGrid {
    @ViewBuilder
    private func linked(to record: StackWidgetSnapshot.Record, @ViewBuilder _ tile: () -> some View) -> some View {
        if linksRecords {
            Link(destination: record.url, label: tile)
                .overlay(alignment: .bottomTrailing) {
                    if let id = record.id { StackWidgetCopyButton(id: id) }
                }
        } else {
            tile()
        }
    }

    /// In the widget, each memory has a copy button in its bottom corner; the gallery's
    /// examples, which are no memory, and the app's preview have none.
    private func copies(_ record: StackWidgetSnapshot.Record) -> Bool {
        linksRecords && record.id != nil
    }
}

extension EnvironmentValues {
    /// The moment a widget entry is drawn for, or now in the Stack screen's preview. Nil
    /// shows no countdown.
    @Entry var stackWidgetDate: Date?
    /// The memory just copied from the widget, whose copy button shows a checkmark.
    @Entry var stackWidgetCopiedID: UUID?
}

/// A record's keyword, and in its last day the time left until it expires
/// (`StackWidgetSnapshot.Record.countdown(at:)`), drawn by the system so it keeps running.
struct StackWidgetKeywordLine<Keyword: View>: View {
    let record: StackWidgetSnapshot.Record
    let font: Font
    @ViewBuilder let keyword: Keyword

    @Environment(\.stackWidgetDate) private var date

    var body: some View {
        let countdown = date.flatMap(record.countdown(at:))
        if !record.keyword.isEmpty || countdown != nil {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if !record.keyword.isEmpty {
                    keyword.layoutPriority(1)
                }
                if let countdown {
                    StackWidgetCountdown(interval: countdown, font: font)
                }
            }
        }
    }
}

/// Time left until a memory expires, counting down; the system keeps it running.
struct StackWidgetCountdown: View {
    let interval: ClosedRange<Date>
    let font: Font

    var body: some View {
        Text(timerInterval: interval, countsDown: true)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityLabel(Text("Expires in"))
            .accessibilityValue(Text(timerInterval: interval, countsDown: true))
    }
}

/// The Stack's first record on its own, as the small widget shows it: a short value as
/// large as the space allows, the first line of a long one large and the rest below it,
/// centred with its keyword as one block.
struct StackWidgetSingleRecord: View {
    let record: StackWidgetSnapshot.Record
    var reservesTopTrailingCorner = false
    /// Lines a long value may take; none fills whatever height it is given.
    var valueLineLimit: Int? = nil
    /// Keeps the value clear of the widget's copy button in the bottom corner.
    var reservesCopyButton = false
    /// Keeps it clear of "+N" beside the copy button too.
    var reservesHiddenMark = false

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        let lines = record.value.split(maxSplits: 1, whereSeparator: \.isNewline)
        let firstLine = lines.first.map(String.init) ?? record.value
        let width = StackWidgetMosaic.Width(value: firstLine)
        VStack(alignment: .leading, spacing: 4) {
            StackWidgetKeywordLine(record: record, font: .subheadline.weight(.medium)) {
                Text(record.keyword)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(renderingMode == .fullColor ? AnyShapeStyle(.themeKeyword) : AnyShapeStyle(.secondary))
                    .lineLimit(2)
            }
            .padding(.trailing, reservesTopTrailingCorner ? StackWidgetGrid.cornerButtonClearance : 0)
            Text(firstLine)
                .font(Self.valueFont(width))
                .monospacedDigit()
                .lineLimit(width == .full ? valueLineLimit : 1)
                .minimumScaleFactor(width == .full ? 0.8 : 0.5)
            if lines.count > 1 {
                Text(String(lines[1]))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(valueLineLimit)
                    .minimumScaleFactor(0.85)
            }
        }
        .padding(.trailing, (reservesCopyButton ? StackWidgetCopyButton.clearance : 0)
            + (reservesHiddenMark ? StackWidgetGrid.hiddenMarkClearance : 0))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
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

/// One record of the mosaic: a small keyword right above its value, the two centred in
/// the tile as one block. The row picks the value's size.
private struct StackWidgetTile: View {
    let tile: StackWidgetMosaic.Tile
    let valueSize: Double
    var reservesTopTrailingCorner = false
    /// Lines a whole-row value may take; none fills whatever height the row is given.
    var valueLineLimit: Int?
    /// Keeps the value clear of the widget's copy button in the bottom corner.
    var reservesCopyButton = false
    /// Keeps it clear of "+N" beside the copy button too.
    var reservesHiddenMark = false

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            StackWidgetKeywordLine(record: tile.record, font: .caption.weight(.medium)) {
                Text(tile.record.keyword)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(renderingMode == .fullColor ? AnyShapeStyle(.themeKeyword) : AnyShapeStyle(.secondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Text(tile.record.value)
                .font(.system(size: valueSize, weight: .bold))
                .monospacedDigit()
                .lineLimit(tile.width == .full ? valueLineLimit : 1)
                .minimumScaleFactor(tile.width == .full ? 0.8 : 0.5)
                .padding(.trailing, valueReserve)
        }
        // The block is centred, so the whole tile keeps clear of the corner button.
        .padding(.trailing, reservesTopTrailingCorner ? StackWidgetGrid.cornerButtonClearance : 0)
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// The room the value leaves on its right for the copy button and "+N", beyond what
    /// the whole tile already leaves for the corner button.
    private var valueReserve: CGFloat {
        let needed = (reservesCopyButton ? StackWidgetCopyButton.clearance : 0)
            + (reservesHiddenMark ? StackWidgetGrid.hiddenMarkClearance : 0)
        return max(needed - (reservesTopTrailingCorner ? StackWidgetGrid.cornerButtonClearance : 0), 0)
    }
}

/// "+N": memories alive but left out of a widget, faded, at the end of what it shows.
struct StackWidgetHiddenMark: View {
    let count: Int
    let font: Font

    var body: some View {
        Text(verbatim: "+\(count)")
            .font(font)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(Text("Not shown: \(count)"))
    }
}

/// Copies a memory's value from the widget without opening Mindrop
/// (`CopyStackMemoryIntent`).
/// For a moment after, it shows a checkmark (`StackWidgetCopyMark`).
struct StackWidgetCopyButton: View {
    let id: UUID

    /// Room the value leaves for the button beside it.
    static let clearance: CGFloat = 22
    /// The button's tap area, square.
    static let size: CGFloat = 36

    @Environment(\.stackWidgetCopiedID) private var copiedID

    var body: some View {
        let copied = copiedID == id
        Button(intent: CopyStackMemoryIntent(memoryID: id)) {
            Image(systemName: "doc.on.doc")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .opacity(copied ? 0 : 1)
                .frame(width: Self.size, height: Self.size)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay {
            if copied {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.themeKeyword)
                    .widgetAccentable()
                    .allowsHitTesting(false)
            }
        }
        .accessibilityLabel(copied ? Text("Copied") : Text("Copy"))
    }
}

/// Lays its subviews out side by side, each at its share of the width and all at the
/// height of the tallest.
struct ProportionalRow: Layout {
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
/// Stacks its subviews to fill the height it is given, each taking its weight's share.
private struct WeightedRows: Layout {
    let weights: [Double]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let height = proposal.height ?? subviews.reduce(0) {
            $0 + $1.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let total = weights.prefix(subviews.count).reduce(0, +)
        guard total > 0 else { return }
        var y = bounds.minY
        for (subview, weight) in zip(subviews, weights) {
            let height = bounds.height * weight / total
            subview.place(
                at: CGPoint(x: bounds.minX, y: y),
                proposal: ProposedViewSize(width: bounds.width, height: height)
            )
            y += height
        }
    }
}
#endif
