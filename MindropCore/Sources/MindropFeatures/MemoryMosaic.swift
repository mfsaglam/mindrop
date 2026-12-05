import Foundation

/// How the memory grid places its cards, in the Home Screen widget's mosaic language: each
/// card takes a width that fits the value it shows, so short codes sit side by side in large
/// type and long values get a whole row instead of being cut off.
///
/// A row is counted in units, two for each short card that fits across it: six on an iPhone,
/// more on iPad, two at the largest text sizes, where every card takes the full width.
public struct MemoryMosaic: Equatable, Sendable {
    /// A card's share of a row, in units.
    public enum Width: Int, Equatable, Sendable {
        /// `C24`, `EU 42`, `4471#`: up to five characters. A third of an iPhone row.
        case short = 2
        /// `Q7M4LX`, `305XL black`: up to sixteen characters. Half an iPhone row.
        case medium = 3
        /// Anything longer, and every value of more than one line. A whole iPhone row.
        case long = 6

        /// The width for the value a card shows. A hidden sensitive value takes the middle
        /// width whatever its length, so its card doesn't hint at it; a card with artwork
        /// takes at least the middle width, so the picture has room.
        public init(value: String, isHidden: Bool = false, hasArtwork: Bool = false) {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if isHidden {
                self = .medium
            } else if value.contains(where: \.isNewline) || value.count > 16 {
                self = .long
            } else if value.count > 5 || hasArtwork {
                self = .medium
            } else {
                self = .short
            }
        }
    }

    public struct Row: Equatable, Sendable {
        /// Positions in the cards given, in the order the row shows them.
        public let items: [Int]
        /// Each card's width, in points.
        public let widths: [CGFloat]
    }

    public let rows: [Row]

    /// Every row starts with the next card in order. A gap a row leaves is filled with the
    /// first of the next few cards that fits it, as the widget does; a card further on stays
    /// where it is, so nothing jumps far from its place in the list. A row with room left
    /// spreads it across its cards, except the last row, whose cards keep their own widths.
    ///
    /// - Parameters:
    ///   - widths: The cards' widths, in list order.
    ///   - rowWidth: The width a row has, in points.
    ///   - spacing: The gap between cards in a row.
    ///   - minimumShortWidth: The narrowest a short card may be.
    public init(widths: [Width], rowWidth: CGFloat, spacing: CGFloat, minimumShortWidth: CGFloat) {
        self.init(widths: widths, rowWidths: [rowWidth], spacing: spacing, minimumShortWidth: minimumShortWidth)
    }

    /// Rows that take their widths in turn: on iPhone Duo's inner display they alternate
    /// between the leading and trailing pages, which are seldom the same width. Each row is
    /// packed and sized for its own page, so neither page is cut to the narrower one.
    ///
    /// - Parameter rowWidths: The widths rows take in turn, repeated. No widths, no rows.
    public init(widths: [Width], rowWidths: [CGFloat], spacing: CGFloat, minimumShortWidth: CGFloat) {
        var remaining = Array(widths.indices)
        var packed: [(items: [Int], sizes: [Int], units: Int, width: CGFloat)] = []
        while !remaining.isEmpty, !rowWidths.isEmpty {
            let rowWidth = rowWidths[packed.count % rowWidths.count]
            let units = Self.units(rowWidth: rowWidth, spacing: spacing, minimumShortWidth: minimumShortWidth)
            let size = { (card: Int) in min(widths[card].rawValue, units) }
            var items = [remaining.removeFirst()]
            var free = units - size(items[0])
            while free > 0,
                  let position = remaining.prefix(Self.lookahead(units: units)).firstIndex(where: { size($0) <= free }) {
                let item = remaining.remove(at: position)
                items.append(item)
                free -= size(item)
            }
            packed.append((items, items.map(size), units, rowWidth))
        }
        rows = packed.enumerated().map { index, row in
            Row(items: row.items, widths: Self.cardWidths(
                row.sizes, units: row.units, rowWidth: row.width, spacing: spacing,
                stretches: index < packed.count - 1
            ))
        }
    }

    /// Two units for every short card that fits across `rowWidth`, and never fewer than two.
    public static func units(rowWidth: CGFloat, spacing: CGFloat, minimumShortWidth: CGFloat) -> Int {
        guard minimumShortWidth + spacing > 0 else { return Width.short.rawValue }
        let shortCards = Int((rowWidth + spacing) / (minimumShortWidth + spacing))
        return Width.short.rawValue * max(1, shortCards)
    }

    /// How many later cards a gap may take one from: a row's worth.
    private static func lookahead(units: Int) -> Int {
        units / Width.short.rawValue
    }

    /// A card of `size` units spans `size / 2` short columns and the gaps between them. A
    /// stretched row shares the width it has in proportion to its cards' units.
    private static func cardWidths(
        _ sizes: [Int], units: Int, rowWidth: CGFloat, spacing: CGFloat, stretches: Bool
    ) -> [CGFloat] {
        let used = sizes.reduce(0, +)
        guard used > 0 else { return [] }
        if stretches, used < units {
            let available = rowWidth - CGFloat(sizes.count - 1) * spacing
            return sizes.map { available * CGFloat($0) / CGFloat(used) }
        }
        let columns = CGFloat(units) / 2
        let column = (rowWidth - (columns - 1) * spacing) / columns
        return sizes.map { size in
            let span = CGFloat(size) / 2
            return span * column + (span - 1) * spacing
        }
    }
}
