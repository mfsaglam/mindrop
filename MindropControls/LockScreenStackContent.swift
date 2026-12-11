import MindropWidgetData
import SwiftUI

/// Draws the rectangular Lock Screen widget's plan (`LockScreenStackPlan`, where the layout
/// rules are). VoiceOver reads each keyword, shown or not.
struct LockScreenStackContent: View {
    let records: [StackWidgetSnapshot.Record]
    let layout: LockScreenStackLayout
    var showsKeywords = false

    private let columnSpacing: CGFloat = 10

    @Environment(\.stackWidgetDate) private var date

    var body: some View {
        let plan = LockScreenStackPlan(
            records: records, layout: layout.planLayout, showsKeywords: showsKeywords, at: date ?? .distantPast
        )
        Group {
            if plan.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Stack", systemImage: "square.stack")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Stack is Empty")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .lineLimit(2)
                .accessibilityElement(children: .combine)
            } else {
                rows(of: plan)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 5)
    }

    private func rows(of plan: LockScreenStackPlan) -> some View {
        let fills = plan.style == .fill
        let spacing: CGFloat = switch plan.style {
        case .fill: 3
        case .compact(let spacing): spacing
        }
        return VStack(alignment: .leading, spacing: spacing) {
            ForEach(plan.rows.indices, id: \.self) { index in
                let row = plan.rows[index]
                if row.separated {
                    separator.frame(height: 1)
                }
                HStack(alignment: fills ? .center : .firstTextBaseline, spacing: columnSpacing) {
                    ForEach(row.cells.indices, id: \.self) { column in
                        cell(row.cells[column])
                    }
                    if row.cells.count < row.columns {
                        Color.clear
                            .frame(height: 0)
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxHeight: fills ? .infinity : nil)
                .overlay {
                    if plan.separatesColumns { separator.frame(width: 1) }
                }
            }
            if let countdown = plan.countdown {
                StackWidgetCountdown(interval: countdown, font: .system(size: 13, weight: .semibold), leading: true)
            }
        }
    }

    /// The value, and with Show Keywords its keyword before it on the same line, light and
    /// faded. The plan says whether the keyword is drawn whole or cut short first.
    private func cell(_ cell: LockScreenStackPlan.Cell) -> some View {
        let record = cell.record
        return HStack(alignment: .firstTextBaseline, spacing: 4) {
            if let keywordSize = cell.keywordSize {
                Text(record.keyword)
                    .font(.system(size: keywordSize, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: cell.keepsKeywordWhole, vertical: false)
            }
            Text(record.value)
                .font(.system(size: cell.valueSize, weight: .bold))
                .monospacedDigit()
                .lineLimit(cell.lines)
                .minimumScaleFactor(0.6)
                .layoutPriority(1)
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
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
