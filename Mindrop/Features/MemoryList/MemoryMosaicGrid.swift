import MindropDomain
import MindropFeatures
import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Memory cards in the mosaic (`MemoryMosaic`): each as wide as its value needs, the cards
/// of a row as tall as the tallest. Built a row at a time as it scrolls in.
///
/// On iPhone Duo's inner display, where the screen folds down the middle, rows sit two by
/// two, one on each page and as wide as that page, so no card lies across the fold.
struct MemoryMosaicGrid<Card: View>: View {
    let memories: [Memory]
    let width: (Memory) -> MemoryMosaic.Width
    var spansFold = true
    /// Rows beyond this are left out; nil shows every memory.
    var maximumRowCount: Int? = nil
    @ViewBuilder var card: (Memory, MemoryMosaic.Width) -> Card

    private let spacing = CardGridMetrics.spacing
    /// Narrower short cards would shrink their large values. Grows with the text size, so
    /// the largest sizes give one card a row.
    @ScaledMetric(relativeTo: .title) private var minimumShortWidth: CGFloat = Self.standardShortWidth
    @State private var space = MosaicSpace(width: 0, fold: nil)

    /// At the standard text size: three across an iPhone, more on iPad.
    @MainActor private static var standardShortWidth: CGFloat {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .pad ? 120 : 100
        #else
        120
        #endif
    }

    var body: some View {
        let minimumShortWidth = minimumShortWidth
        let spansFold = spansFold
        Group {
            if space.width > 0 {
                rows
            } else {
                // Something to measure before the rows can be laid out.
                Color.clear.frame(height: 1)
            }
        }
        // Measured on the full-width frame, which the rows inside it can't change.
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: MosaicSpace.self) { proxy in
            MosaicSpace(width: proxy.size.width, fold: spansFold ? Fold(in: proxy, minimumPage: minimumShortWidth) : nil)
        } action: { space = $0 }
    }

    @ViewBuilder
    private var rows: some View {
        if let fold = space.fold {
            // Rows alternate between the pages, each as wide as its own page: the trailing
            // one is often narrower, beside the vertical toolbar.
            let rows = mosaicRows(rowWidths: [fold.leading, space.width - fold.trailing])
            let spreads = stride(from: 0, to: rows.count, by: 2).map { index in
                MosaicSpread(leading: rows[index], trailing: index + 1 < rows.count ? rows[index + 1] : nil)
            }
            LazyVStack(alignment: .leading, spacing: spacing) {
                ForEach(spreads) { spread in
                    HStack(alignment: .top, spacing: 0) {
                        row(spread.leading).frame(width: fold.leading, alignment: .leading)
                        Color.clear.frame(width: fold.trailing - fold.leading, height: 0)
                        if let trailing = spread.trailing {
                            row(trailing)
                        }
                    }
                }
            }
        } else {
            LazyVStack(alignment: .leading, spacing: spacing) {
                ForEach(mosaicRows(rowWidths: [space.width])) { row($0) }
            }
        }
    }

    private func mosaicRows(rowWidths: [CGFloat]) -> [MosaicRow] {
        let sizes = memories.map(width)
        let mosaic = MemoryMosaic(
            widths: sizes, rowWidths: rowWidths, spacing: spacing, minimumShortWidth: minimumShortWidth
        )
        return mosaic.rows.prefix(maximumRowCount ?? .max).map { row in
            MosaicRow(cards: zip(row.items, row.widths).map {
                MosaicCard(memory: memories[$0], size: sizes[$0], width: $1)
            })
        }
    }

    private func row(_ row: MosaicRow) -> some View {
        HStack(alignment: .top, spacing: spacing) {
            ForEach(row.cards) { item in
                card(item.memory, item.size)
                    .frame(width: item.width)
                    .frame(maxHeight: .infinity)
            }
        }
        // Every card as tall as the row's tallest.
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct MosaicCard: Identifiable {
    let memory: Memory
    let size: MemoryMosaic.Width
    let width: CGFloat
    var id: UUID { memory.id }
}

private struct MosaicRow: Identifiable {
    let cards: [MosaicCard]
    var id: [UUID] { cards.map(\.id) }
}

/// Two rows side by side, one on each page of iPhone Duo's inner display.
private struct MosaicSpread: Identifiable {
    let leading: MosaicRow
    let trailing: MosaicRow?
    var id: [UUID] { leading.id }
}

/// The width a `MemoryMosaicGrid` has, and the fold down it on iPhone Duo.
private nonisolated struct MosaicSpace: Equatable, Sendable {
    let width: CGFloat
    let fold: Fold?
}
