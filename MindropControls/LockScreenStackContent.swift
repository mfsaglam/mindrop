import MindropWidgetData
import SwiftUI

/// The Lock Screen shows values only: the person saved them and knows what they are, and
/// the room a keyword would take goes to larger values. VoiceOver still reads each keyword.
struct LockScreenStackContent: View {
    typealias Record = StackWidgetSnapshot.Record

    let records: [Record]
    let layout: LockScreenStackLayout

    private let columnSpacing: CGFloat = 10

    @Environment(\.stackWidgetDate) private var date

    var body: some View {
        Group {
            if let first = records.first {
                arrangement(first: first)
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Stack", systemImage: "square.stack")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Stack is Empty")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .lineLimit(2)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 5)
    }

    @ViewBuilder
    private func arrangement(first: Record) -> some View {
        if records.count == 1 {
            focus(first)
        } else {
            switch layout {
            case .automatic:
                automatic
            case .focus:
                focus(first)
            case .stacked:
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(records.indices, id: \.self) { index in
                        cell(records[index], valueSize: 24)
                    }
                }
            case .sideBySide:
                columns(records.prefix(2), valueSize: 30)
                    .overlay { separator.frame(width: 1) }
            case .priority:
                featured(first)
            case .grid:
                if StackWidgetMosaic.Width(value: first.value) == .full {
                    featured(first)
                } else {
                    VStack(spacing: 4) {
                        columns(records.prefix(2), valueSize: 22)
                        if records.count > 2 {
                            columns(records.dropFirst(2).prefix(2), valueSize: 22)
                        }
                    }
                }
            }
        }
    }

    /// One row while it shows every record that fits, two rows otherwise (`StackWidgetMosaic`).
    private var automatic: some View {
        let rows = StackWidgetMosaic(records: records, rowCount: StackWidgetMosaic.lockScreenRowCount).rows
        return VStack(alignment: .leading, spacing: 3) {
            ForEach(rows.indices, id: \.self) { index in
                if index > 0 {
                    separator.frame(height: 1)
                }
                let size = Self.valueSize(for: rows[index], rowCount: rows.count)
                HStack(spacing: columnSpacing) {
                    ForEach(rows[index].indices, id: \.self) { column in
                        cell(rows[index][column].record, valueSize: size)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
    }

    /// The size every value of a row shares: the smallest its widest tile allows.
    private static func valueSize(for row: [StackWidgetMosaic.Tile], rowCount: Int) -> CGFloat {
        row.map { tile in
            switch (rowCount, tile.width) {
            case (1, .third): 28
            case (1, .half): 34
            case (1, .full): 20
            case (_, .third): 24
            case (_, .half): 21
            case (_, .full): 15
            }
        }.min() ?? 15
    }

    /// One record alone, with the time left in its last day under it.
    private func focus(_ record: Record) -> some View {
        let isLong = StackWidgetMosaic.Width(value: record.value) == .full
        let countdown = date.flatMap(record.countdown(at:))
        return VStack(alignment: .leading, spacing: 0) {
            cell(record, valueSize: isLong ? 20 : (countdown == nil ? 40 : 34), valueLines: isLong ? 2 : 1)
            if let countdown {
                StackWidgetCountdown(interval: countdown, font: .system(size: 13, weight: .semibold), leading: true)
            }
        }
    }

    private func featured(_ first: Record) -> some View {
        VStack(spacing: 2) {
            cell(first, valueSize: 26)
            separator.frame(height: 1)
            columns(records.dropFirst().prefix(2), valueSize: 18)
        }
    }

    private func columns(_ items: ArraySlice<Record>, valueSize: CGFloat) -> some View {
        HStack(alignment: .top, spacing: columnSpacing) {
            ForEach(items.indices, id: \.self) { index in
                cell(items[index], valueSize: valueSize)
            }
            if items.count == 1 {
                Color.clear
                    .frame(height: 0)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
    }

    private func cell(_ record: Record, valueSize: CGFloat, valueLines: Int = 1) -> some View {
        Text(record.value)
            .font(.system(size: valueSize, weight: .bold))
            .monospacedDigit()
            .lineLimit(valueLines)
            .minimumScaleFactor(0.6)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(Text(record.keyword.isEmpty ? record.value : record.keyword))
            .accessibilityValue(Text(record.keyword.isEmpty ? "" : record.value))
            .privacySensitive()
    }

    private var separator: some View {
        Rectangle()
            .fill(.primary.opacity(0.24))
            .accessibilityHidden(true)
    }
}
