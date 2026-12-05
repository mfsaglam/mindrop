import MindropDomain
import MindropFeatures
import SwiftUI

/// The category filter above the memory grid: All, then each category the shown memories
/// are in, with how many the search finds there. Scrolls sideways past the screen's edges.
struct CategoryChipBar: View {
    let chips: [MemoryListModel.CategoryChip]
    let selection: MemoryCategory?
    let select: (MemoryCategory?) -> Void
    /// The grid's side margin: the row scrolls under it to the screen's edge.
    var margin: CGFloat = 16

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(chips) { chip in
                    CategoryChipButton(chip: chip, isSelected: chip.category == selection) {
                        select(chip.category)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -margin)
    }
}

private struct CategoryChipButton: View {
    let chip: MemoryListModel.CategoryChip
    let isSelected: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 38

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let category = chip.category {
                    Image(systemName: category.symbolName)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(isSelected ? Color(.memoryScreenDarkBackground) : category.tint)
                        .accessibilityHidden(true)
                    Text(category.title)
                } else {
                    Text("All")
                }
                Text(chip.count, format: .number)
                    .foregroundStyle(isSelected ? AnyShapeStyle(Color(.memoryScreenDarkBackground).opacity(0.7)) : AnyShapeStyle(.secondary))
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(isSelected ? Color(.memoryScreenDarkBackground) : .primary)
            .padding(.horizontal, 14)
            .frame(minHeight: height)
            .background(
                isSelected ? AnyShapeStyle(Color(.stackWidgetAccent)) : AnyShapeStyle(Color(.memorySheetDarkRowBackground)),
                in: .capsule
            )
            // A 44-point target around the smaller chip.
            .padding(.vertical, 3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
