import Foundation

/// How large the Home Screen widget draws its values, and how it shares its height among
/// its rows. The widget decides, not the tile: short values (codes, seats, times) are what
/// it is read for, so they get the largest step every one of them fits, and every value of
/// a row shares one size so the row reads evenly. Long values fit the room left, never
/// larger than the short ones nor much smaller. Shrinking a single value (`minimumScaleFactor`) stays a last
/// resort for what the estimate misses.
public enum StackWidgetTypeScale {
    /// Value sizes in points, smallest first.
    public static let steps: [Double] = [17, 20, 22, 26, 30, 34, 40, 48, 56, 64]
    /// A whole-row value stays readable as text, not a headline.
    public static let largestFullStep: Double = 34
    /// A whole-row value is drawn at least this share of the short values' size, so a
    /// widget does not draw a code huge beside text too small to read.
    public static let smallestFullShare = 0.55

    /// Room a tile takes around its value: its padding, and the keyword line above it.
    public struct TileMetrics: Equatable, Sendable {
        public var horizontalPadding: Double
        public var verticalPadding: Double
        public var keywordHeight: Double

        public init(horizontalPadding: Double = 24, verticalPadding: Double = 16, keywordHeight: Double = 18) {
            self.horizontalPadding = horizontalPadding
            self.verticalPadding = verticalPadding
            self.keywordHeight = keywordHeight
        }
    }

    /// Each row's value size and height, top to bottom.
    public struct Plan: Equatable, Sendable {
        public let valueSizes: [Double]
        public let heights: [Double]
    }

    /// An em's share a character of a bold value takes, on the wide side, and a line's height.
    static let characterWidth = 0.62
    static let lineHeight = 1.2

    /// The plan for `rows` drawn in `width` by `height` points; `trailingReserve` is room
    /// each value leaves beside it (the copy button), `cornerReserve` the room the first
    /// row's last tile leaves (the New Memory button) and `endReserve` the last row's last
    /// tile (the copy button and "+N" beside it), whichever is more.
    public static func plan(
        for rows: [[StackWidgetMosaic.Tile]],
        width: Double,
        height: Double,
        trailingReserve: Double = 0,
        cornerReserve: Double = 0,
        endReserve: Double = 0,
        metrics: TileMetrics = TileMetrics()
    ) -> Plan {
        guard !rows.isEmpty else { return Plan(valueSizes: [], heights: []) }
        var reserves: [Int: Double] = [:]
        if let corner = rows.first?.last { reserves[corner.index] = cornerReserve }
        if let end = rows.last?.last { reserves[end.index] = max(reserves[end.index] ?? 0, endReserve) }
        let room = Room(width: width, reserve: trailingReserve, reserves: reserves, metrics: metrics)
        let hasFull = rows.contains { $0.contains { $0.width == .full } }
        var fallback: (sizes: [Double], needed: [Double])?
        // The largest short size first; for it, the largest long size that still fits.
        for short in steps.reversed() {
            let fullSteps = hasFull
                ? steps.filter { $0 <= min(short, largestFullStep) && $0 >= short * smallestFullShare }.reversed()
                : [short]
            for full in fullSteps {
                let sizes = rows.map { room.size(of: $0, short: short, full: full) }
                let needed = zip(rows, sizes).map { room.height(of: $0, at: $1) }
                if needed.reduce(0, +) <= height {
                    return Plan(valueSizes: sizes, heights: spread(needed, over: height))
                }
                fallback = (sizes, needed)
            }
        }
        // Nothing fits: the smallest step, each row in proportion to what it needs.
        let last = fallback!
        return Plan(valueSizes: last.sizes, heights: spread(last.needed, over: height))
    }

    /// Shares `height` among rows: each gets what it needs, and what is left in proportion.
    static func spread(_ needed: [Double], over height: Double) -> [Double] {
        let total = needed.reduce(0, +)
        guard total > 0 else { return needed.map { _ in height / Double(max(needed.count, 1)) } }
        return needed.map { height * $0 / total }
    }

    struct Room {
        let width: Double
        let reserve: Double
        /// Tiles that leave more room, by their index among the records.
        let reserves: [Int: Double]
        let metrics: TileMetrics

        func textWidth(of tile: StackWidgetMosaic.Tile, in row: [StackWidgetMosaic.Tile]) -> Double {
            let reserve = max(reserve, reserves[tile.index] ?? 0)
            return width * StackWidgetMosaic.fraction(of: tile, in: row) - metrics.horizontalPadding - reserve
        }

        /// A row of short values: `short`, or the largest step below it at which each fits on
        /// one line. A long value: `full`.
        func size(of row: [StackWidgetMosaic.Tile], short: Double, full: Double) -> Double {
            row.map { tile in
                if tile.width == .full { return full }
                let width = textWidth(of: tile, in: row)
                return steps.last { $0 <= short && StackWidgetTypeScale.lines(of: tile, at: $0, width: width) == 1 }
                    ?? steps[0]
            }.min() ?? short
        }

        /// The height a row needs at `size`: its padding, keyword and value lines. The keyword
        /// line is drawn only for a keyword or a countdown, so a row whose records have
        /// neither (no keyword, no expiry) gives that room to its values.
        func height(of row: [StackWidgetMosaic.Tile], at size: Double) -> Double {
            // A short value takes one line; one too wide for it is scaled down, not wrapped.
            let lines = row.map { tile -> Double in
                guard tile.width == .full else { return 1 }
                let lines = StackWidgetTypeScale.lines(of: tile, at: size, width: textWidth(of: tile, in: row))
                return lines.isFinite ? lines : 1
            }.max() ?? 1
            let hasKeywordLine = row.contains { !$0.record.keyword.isEmpty || $0.record.expiresAt != nil }
            return metrics.verticalPadding + (hasKeywordLine ? metrics.keywordHeight : 0) + lines * size * lineHeight
        }
    }

    /// Lines the value takes at `size`: one for a short value, or none if it does not fit on
    /// it (an infinite count); wrapped lines for a whole-row value.
    static func lines(of tile: StackWidgetMosaic.Tile, at size: Double, width: Double) -> Double {
        let perLine = width / (size * characterWidth)
        guard perLine >= 1 else { return .infinity }
        let value = tile.record.value.trimmingCharacters(in: .whitespacesAndNewlines)
        if tile.width != .full {
            return Double(max(value.count, 1)) <= perLine ? 1 : .infinity
        }
        let characters = Int(perLine)
        return Double(value.split(whereSeparator: \.isNewline).reduce(0) { total, line in
            total + max((line.count + characters - 1) / characters, 1)
        })
    }
}
