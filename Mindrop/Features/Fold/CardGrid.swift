import SwiftUI
#if os(iOS)
import UIKit
#endif

/// The grid of memory cards in the list and in Recently Deleted: as many columns as fit, never
/// fewer than two. Where iPhone Duo's inner display folds down the middle, Apple's advice for
/// grids: an even number, the same on each page, with a wider gap at the fold, so no card
/// lies across it. Two columns, as before, on every other iPhone.
struct CardGrid<Content: View>: View {
    var spansFold = true
    @ViewBuilder var content: Content

    private let spacing: CGFloat = CardGridMetrics.spacing
    /// Narrower cards would cut most values short. Grows with the text size.
    @ScaledMetric(relativeTo: .headline) private var minimumCardWidth: CGFloat = CardGridMetrics.minimumCardWidth
    @State private var space = Space(width: 0, fold: nil)

    var body: some View {
        let minimumCardWidth = minimumCardWidth
        let spansFold = spansFold
        LazyVGrid(columns: columns, alignment: .leading, spacing: spacing) {
            content
        }
        // Measured on the full-width frame, which the columns inside it can't change.
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: Space.self) { proxy in
            Space(width: proxy.size.width, fold: spansFold ? Fold(in: proxy, minimumPage: minimumCardWidth) : nil)
        } action: { space = $0 }
    }

    private var columns: [GridItem] {
        guard let fold = space.fold else {
            let count = CardGridMetrics.columnCount(width: space.width, minimumCardWidth: minimumCardWidth)
            return Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
        }
        // As many as fit on the narrower page, the same on both, so rows line up across.
        let leadingPage = fold.leading
        let trailingPage = space.width - fold.trailing
        let perPage = max(1, Int((min(leadingPage, trailingPage) + spacing) / (minimumCardWidth + spacing)))
        let leadingWidth = (leadingPage - CGFloat(perPage - 1) * spacing) / CGFloat(perPage)
        // Fixed on the leading page, so the gap lands on the fold; flexible on the trailing
        // page, which takes the rest. A vertical toolbar on one side makes them differ.
        let leading = (1...perPage).map { column in
            GridItem(.fixed(leadingWidth), spacing: column == perPage ? fold.trailing - fold.leading : spacing)
        }
        let trailing = Array(repeating: GridItem(.flexible(), spacing: spacing), count: perPage)
        return leading + trailing
    }
}

/// What every card grid shares, so the category blocks line up with plain grids.
enum CardGridMetrics {
    static let spacing: CGFloat = 12

    /// At the standard text size. iPad cards are wider: a value gets two full lines there,
    /// instead of an iPhone card's width spread over a wide column.
    @MainActor static var minimumCardWidth: CGFloat {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .pad ? 210 : 160
        #else
        160
        #endif
    }

    /// As many columns as fit, never fewer than two.
    static func columnCount(width: CGFloat, minimumCardWidth: CGFloat) -> Int {
        max(2, Int((width + spacing) / (minimumCardWidth + spacing)))
    }
}

/// The width a `CardGrid` has, and the fold down it on iPhone Duo.
private nonisolated struct Space: Equatable, Sendable {
    let width: CGFloat
    let fold: Fold?
}
