import Foundation

/// How the Home Screen widgets and the Stack preview place records: each record takes a
/// width that fits its value, so short codes stay large side by side and long values use a
/// whole row instead of being cut off.
public struct StackWidgetMosaic: Equatable, Sendable {
    /// A share of a row, counted in sixths so that thirds and halves can be combined.
    public enum Width: Int, Equatable, Sendable {
        /// `C24`, `18A`, `412`: one to four characters.
        case third = 2
        /// `EU 42`, `09:30`, `305XL`: up to nine characters.
        case half = 3
        /// Anything longer, and every value of more than one line.
        case full = 6

        public init(value: String) {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if value.contains(where: \.isNewline) {
                self = .full
            } else if value.count <= 4 {
                self = .third
            } else if value.count <= 9 {
                self = .half
            } else {
                self = .full
            }
        }
    }

    public struct Tile: Equatable, Sendable {
        public let record: StackWidgetSnapshot.Record
        public let width: Width
    }

    public static let rowUnits = 6

    /// The Lock Screen's rectangular widget holds two rows at most, and uses one when that
    /// shows every record it can, so the values stay large.
    public static let lockScreenRowCount = 2

    /// The most records `rowCount` rows can hold, all of them short.
    public static func capacity(rowCount: Int) -> Int {
        max(rowCount, 0) * (rowUnits / Width.third.rawValue)
    }

    public let rows: [[Tile]]

    /// Every row starts with the next record in Stack order. A gap a row leaves is filled
    /// with the first later record that fits it; records that find no room are left out.
    public init(records: [StackWidgetSnapshot.Record], rowCount: Int) {
        var remaining = records.map { Tile(record: $0, width: Width(value: $0.value)) }
        var rows: [[Tile]] = []
        while rows.count < rowCount, !remaining.isEmpty {
            var row = [remaining.removeFirst()]
            var free = Self.rowUnits - row[0].width.rawValue
            while free > 0, let index = remaining.firstIndex(where: { $0.width.rawValue <= free }) {
                let tile = remaining.remove(at: index)
                row.append(tile)
                free -= tile.width.rawValue
            }
            rows.append(row)
        }
        self.rows = rows
    }

    public var records: [StackWidgetSnapshot.Record] {
        rows.flatMap { $0.map(\.record) }
    }

    /// A rough line length for a whole-row value, at the widget's width.
    static let charactersPerLine = 32
    static let maximumLines = 5

    /// How much of the height each row takes, relative to the others. A row of short values
    /// counts one. A row with a whole-row value counts 0.6 more for each further line it is
    /// likely to need, up to five lines, so long values get room and short ones stay compact.
    public var rowWeights: [Double] {
        rows.map { row in
            let lines = row.map { tile in
                guard tile.width == .full else { return 1 }
                return tile.record.value.split(whereSeparator: \.isNewline).reduce(0) { total, line in
                    total + (line.count + Self.charactersPerLine - 1) / Self.charactersPerLine
                }
            }.max() ?? 1
            return 1 + 0.6 * Double(min(max(lines, 1), Self.maximumLines) - 1)
        }
    }

    /// The share of its row's width a tile draws at: a row that is not full spreads the
    /// rest across its tiles in proportion.
    public static func fraction(of tile: Tile, in row: [Tile]) -> Double {
        let used = row.reduce(0) { $0 + $1.width.rawValue }
        return used == 0 ? 0 : Double(tile.width.rawValue) / Double(used)
    }
}

/// The widget size the Stack preview in Mindrop takes: the smallest Home Screen size that
/// shows every record in the Stack, and the large size once the medium one leaves one out.
public enum StackWidgetPreviewSize: Equatable, Sendable {
    case small, medium, large

    public static let mediumRowCount = 2
    public static let largeRowCount = 4

    public init(records: [StackWidgetSnapshot.Record]) {
        if records.count <= 1 {
            self = .small
        } else if StackWidgetMosaic(records: records, rowCount: Self.mediumRowCount).records.count == records.count {
            self = .medium
        } else {
            self = .large
        }
    }

    /// Mosaic rows the size draws; the small size shows one record on its own.
    public var rowCount: Int {
        switch self {
        case .small: 0
        case .medium: Self.mediumRowCount
        case .large: Self.largeRowCount
        }
    }
}
