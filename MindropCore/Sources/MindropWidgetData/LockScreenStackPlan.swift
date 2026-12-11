import Foundation

/// A layout of the rectangular Lock Screen widget, as its Layout setting offers it. The
/// widget's `AppEnum` shares these raw values, which placed widgets store: never change one.
public enum LockScreenLayout: String, CaseIterable, Sendable {
    case automatic, focus, stacked, sideBySide, priority, grid

    /// The records the layout reads from the top of the Stack.
    public var capacity: Int { capacity(showingKeywords: false) }

    /// With keywords, Automatic gives each record a line of its own: three at most.
    public func capacity(showingKeywords: Bool) -> Int {
        switch self {
        case .automatic where showingKeywords: 3
        case .automatic: StackWidgetMosaic.capacity(rowCount: StackWidgetMosaic.lockScreenRowCount)
        case .focus: 1
        case .stacked, .sideBySide: 2
        case .priority: 3
        case .grid: 4
        }
    }
}

/// What the rectangular Lock Screen widget draws for some records in a layout: rows of
/// values, each at a size, with separators. By default values only: the person saved them
/// and knows what they are, and the room a keyword would take goes to larger values. With
/// Show Keywords on, each value has its keyword beside it on the same line, small and faded,
/// except in the Grid, which has no room for them. The widget draws the plan as it is; the
/// choices are made, and tested, here.
public struct LockScreenStackPlan: Equatable, Sendable {
    public struct Cell: Equatable, Sendable {
        public let record: StackWidgetSnapshot.Record
        /// Points.
        public let valueSize: Double
        public let lines: Int
        /// The keyword's size beside the value; none draws the value alone.
        public let keywordSize: Double?
        /// The keyword is drawn whole and the value shrinks to leave it room. False for a
        /// long keyword, or when even the smallest value would not fit beside it: then the
        /// keyword is cut short and the value stays whole.
        public let keepsKeywordWhole: Bool
        /// The keyword sits on its own line above the value (Single Focus), not beside it.
        public let keywordAbove: Bool

        init(
            record: StackWidgetSnapshot.Record, valueSize: Double, lines: Int = 1,
            showsKeyword: Bool = false, keepsKeywordWhole: Bool = true, keywordAbove: Bool = false
        ) {
            self.record = record
            self.valueSize = valueSize
            self.lines = lines
            let shows = showsKeyword && !record.keyword.isEmpty
            self.keywordAbove = shows && keywordAbove
            self.keywordSize = !shows ? nil
                : keywordAbove ? LockScreenStackPlan.aboveKeywordSize
                : max(LockScreenStackPlan.smallestKeywordSize, (valueSize * 0.5).rounded())
            self.keepsKeywordWhole = shows && !keywordAbove && keepsKeywordWhole
                && record.keyword.count <= LockScreenStackPlan.wholeKeywordLength
        }
    }

    /// The smallest a keyword is drawn, in points.
    public static let smallestKeywordSize: Double = 11
    /// A keyword on its own line above a value shown alone.
    public static let aboveKeywordSize: Double = 13

    public struct Row: Equatable, Sendable {
        public let cells: [Cell]
        /// A line above the row.
        public let separated: Bool
        /// A row of one in a two-column layout keeps its value to the left half.
        public let columns: Int
    }

    public enum Style: Equatable, Sendable {
        /// Rows share the widget's height (Automatic).
        case fill
        /// Rows sit at the top, `spacing` points apart.
        case compact(spacing: Double)
    }

    public private(set) var rows: [Row]
    /// Memories alive but not shown, marked "+N" at the end of the last row. Zero for
    /// Single Focus, where one memory is the choice.
    public private(set) var hiddenCount = 0
    public let style: Style
    /// A line between the two values of a single row (Side by Side).
    public let separatesColumns: Bool
    /// The time left under a memory shown alone, in its last day.
    public let countdown: ClosedRange<Date>?

    public var isEmpty: Bool { rows.isEmpty }

    /// `records` are what the widget read for `layout` (`LockScreenLayout.capacity`);
    /// `liveCount` the memories alive in all, to count those left out; `date` the entry's.
    public init(
        records: [StackWidgetSnapshot.Record],
        layout: LockScreenLayout,
        showsKeywords: Bool = false,
        liveCount: Int? = nil,
        at date: Date
    ) {
        self.init(laying: records, layout: layout, showsKeywords: showsKeywords, at: date)
        let focused = records.count == 1 || Self.fitting(layout, to: records) == .focus
        let shown = rows.reduce(0) { $0 + $1.cells.count }
        guard !focused, let liveCount, liveCount > shown, let last = rows.indices.last else { return }
        hiddenCount = liveCount - shown
        // The mark takes the end of the last row; a row the plan fits leaves it room.
        if style != .fill || rows[last].columns == 1 {
            rows[last] = Self.fitted(rows[last], reserve: Self.markWidth)
        }
    }

    /// About how wide "+N" is drawn, with the gap before it.
    static let markWidth: Double = 22

    private init(
        laying records: [StackWidgetSnapshot.Record],
        layout: LockScreenLayout,
        showsKeywords: Bool,
        at date: Date
    ) {
        let layout = Self.fitting(layout, to: records)
        if showsKeywords, layout != .grid {
            self.init(keywordedRecords: records, layout: layout, at: date)
            return
        }
        let countdown: ClosedRange<Date>? = nil
        var separatesColumns = false
        let rows: [Row]
        var style = Style.compact(spacing: 2)

        guard let first = records.first else {
            self.init(rows: [], style: style, separatesColumns: false, countdown: nil)
            return
        }
        switch records.count == 1 ? .focus : layout {
        case .focus:
            self.init(focusing: first, showsKeyword: false, at: date)
            return
        case .stacked:
            rows = records.map { Row(cells: [Cell(record: $0, valueSize: 24, lines: 1)], separated: false, columns: 1) }
        case .sideBySide:
            rows = [Self.columns(records.prefix(2), valueSize: 30, separated: false)]
            separatesColumns = true
        case .priority:
            rows = Self.featured(records)
        case .grid:
            rows = [Self.columns(records.prefix(2), valueSize: 22, separated: false)]
                + (records.count > 2 ? [Self.columns(records.dropFirst(2).prefix(2), valueSize: 22, separated: false)] : [])
            style = .compact(spacing: 4)
        case .automatic:
            let mosaic = StackWidgetMosaic(records: records, rowCount: StackWidgetMosaic.lockScreenRowCount).rows
            rows = mosaic.enumerated().map { index, tiles in
                let size = Self.automaticValueSize(for: tiles, rowCount: mosaic.count)
                return Row(
                    cells: tiles.map { Cell(record: $0.record, valueSize: size, lines: 1) },
                    separated: index > 0, columns: tiles.count
                )
            }
            style = .fill
        }
        self.init(rows: rows, style: style, separatesColumns: separatesColumns, countdown: countdown)
    }

    /// Each value with its keyword beside it. Values are a step smaller than without, to
    /// leave the keyword room; Automatic gives each record its own line.
    private init(keywordedRecords records: [StackWidgetSnapshot.Record], layout: LockScreenLayout, at date: Date) {
        func cell(_ record: StackWidgetSnapshot.Record, _ size: Double, lines: Int = 1) -> Cell {
            Cell(record: record, valueSize: size, lines: lines, showsKeyword: true)
        }
        func single(_ cells: Cell..., separated: Bool = false) -> Row {
            Row(cells: cells, separated: separated, columns: cells.count == 1 ? 1 : 2)
        }
        guard let first = records.first else {
            self.init(rows: [], style: .compact(spacing: 2), separatesColumns: false, countdown: nil)
            return
        }
        let effective: LockScreenLayout = records.count == 1 ? .focus : layout
        switch effective {
        case .focus:
            self.init(focusing: first, showsKeyword: true, at: date)
        case .sideBySide:
            let pair = records.prefix(2).map { cell($0, 18) }
            self.init(
                rows: [Row(cells: pair, separated: false, columns: 2)],
                style: .compact(spacing: 2), separatesColumns: true, countdown: nil
            )
        case .priority:
            let rest = records.dropFirst().prefix(2).map { cell($0, 15) }
            self.init(
                rows: [single(cell(first, 22)), Row(cells: rest, separated: true, columns: 2)],
                style: .compact(spacing: 2), separatesColumns: false, countdown: nil
            )
        case .stacked, .automatic, .grid:
            // Two records a line each at 20 points; three at 16, which still fit the height.
            let size: Double = records.count > 2 ? 16 : 20
            self.init(
                rows: records.prefix(3).map { single(cell($0, size)) },
                style: .compact(spacing: records.count > 2 ? 0 : 2), separatesColumns: false, countdown: nil
            )
        }
    }

    /// Single Focus fills the widget: a short value as large as the width and height allow,
    /// with the time left, in its last day, on the right of it. With Show Keywords the
    /// keyword is a line above the value. A long value takes two smaller lines.
    private init(focusing record: StackWidgetSnapshot.Record, showsKeyword: Bool, at date: Date) {
        let isLong = StackWidgetMosaic.Width(value: record.value) == .full
        let countdown = record.countdown(at: date)
        let keyword = showsKeyword && !record.keyword.isEmpty
        let size: Double
        if isLong {
            size = keyword ? 18 : 20
        } else {
            let room = Self.width - 2 * Self.inset - (countdown == nil ? 0 : Self.countdownWidth + Self.columnSpacing)
            let tallest: Double = keyword ? (countdown == nil ? 40 : 36) : (countdown == nil ? 52 : 44)
            let fitting = (room / (Double(max(record.value.count, 1)) * Self.characterWidth)).rounded(.down)
            size = max(20, min(tallest, fitting))
        }
        let cell = Cell(record: record, valueSize: size, lines: isLong ? 2 : 1, showsKeyword: keyword, keywordAbove: true)
        self.init(
            rows: [Row(cells: [cell], separated: false, columns: 1)],
            style: .compact(spacing: 0), separatesColumns: false, countdown: countdown
        )
    }

    /// About how wide the time left is drawn beside a value ("23:59:59" at 13 points).
    static let countdownWidth: Double = 60

    private init(rows: [Row], style: Style, separatesColumns: Bool, countdown: ClosedRange<Date>?) {
        // Automatic's short values are sized by its own width rule; a whole-row value, and
        // every other layout's row, is fitted here.
        self.rows = rows.map { row in
            style == .fill && row.columns > 1 ? row : Self.fitted(row)
        }
        self.style = style
        self.separatesColumns = separatesColumns
        self.countdown = countdown
    }

    /// The widget's width and how it is shared, in points: about 160 on current iPhones,
    /// a little inset, two columns 10 apart.
    static let width: Double = 160
    static let inset: Double = 5
    static let columnSpacing: Double = 10
    /// An em's share a character of a bold value takes, measured on short codes.
    static let characterWidth = 0.56

    /// A fixed layout can't show a long value: its cells keep to one line, so "Level B2 blue
    /// zone 147" would be cut short. With one among its records, a frame falls back to
    /// Automatic, which gives a long value a whole row. Single Focus gives it two lines.
    static func fitting(_ layout: LockScreenLayout, to records: [StackWidgetSnapshot.Record]) -> LockScreenLayout {
        guard layout != .automatic, layout != .focus, records.count > 1,
              records.contains(where: { StackWidgetMosaic.Width(value: $0.value) == .full })
        else { return layout }
        return .automatic
    }

    /// The longest keyword always drawn whole; a longer one is cut short.
    public static let wholeKeywordLength = 8
    static let smallestValueSize: Double = 12

    /// Every value of a row at one size: its own, or smaller where one of them would not
    /// fit its cell on a line beside its keyword, so the cells of a row match and sit on one
    /// baseline.
    static func fitted(_ row: Row, reserve: Double = 0) -> Row {
        guard row.cells.allSatisfy({ $0.lines == 1 }), let base = row.cells.map(\.valueSize).min() else { return row }
        let full = width - 2 * inset - reserve
        let cellWidth = row.columns > 1 ? (full - columnSpacing) / 2 : full
        func fits(_ size: Double) -> Bool {
            row.cells.allSatisfy { Self.width(of: $0, at: size) <= cellWidth }
        }
        let sizes = stride(from: base, through: smallestValueSize, by: -1)
        let fitting = sizes.first(where: fits)
        let shared = fitting ?? smallestValueSize
        return Row(
            cells: row.cells.map {
                // Without room, a long value's keyword would be cut to a letter: it goes.
                Cell(
                    record: $0.record, valueSize: shared, lines: 1,
                    showsKeyword: $0.keywordSize != nil
                        && (fitting != nil || StackWidgetMosaic.Width(value: $0.record.value) != .full),
                    keepsKeywordWhole: fitting != nil, keywordAbove: $0.keywordAbove
                )
            },
            separated: row.separated, columns: row.columns
        )
    }

    /// About how wide a cell draws at `size`: its value, and a keyword beside it (up to
    /// `wholeKeywordLength` characters) at the keyword's size, light, with the gap between.
    /// Counted whether or not an earlier fitting had to cut it, so fitting a row again
    /// gives the same answer.
    static func width(of cell: Cell, at size: Double) -> Double {
        let value = Double(max(cell.record.value.count, 1)) * characterWidth * size
        guard cell.keywordSize != nil, !cell.keywordAbove else { return value }
        let keywordSize = max(smallestKeywordSize, (size * 0.5).rounded())
        let keyword = Double(min(cell.record.keyword.count, wholeKeywordLength)) * 0.5 * keywordSize
        return value + keyword + 4
    }

    /// The first record large, the next two below it.
    private static func featured(_ records: [StackWidgetSnapshot.Record]) -> [Row] {
        [Row(cells: [Cell(record: records[0], valueSize: 26, lines: 1)], separated: false, columns: 1),
         columns(records.dropFirst().prefix(2), valueSize: 18, separated: true)]
    }

    private static func columns(_ records: ArraySlice<StackWidgetSnapshot.Record>, valueSize: Double, separated: Bool) -> Row {
        Row(cells: records.map { Cell(record: $0, valueSize: valueSize, lines: 1) }, separated: separated, columns: 2)
    }

    /// The size every value of an Automatic row shares: the smallest its widest tile allows.
    private static func automaticValueSize(for row: [StackWidgetMosaic.Tile], rowCount: Int) -> Double {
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
}

public extension StackWidgetSnapshot {
    /// The Stack as Mindrop last wrote it for the widgets; empty before it has.
    static func stored() -> Self {
        read(from: fileURL) ?? Self(records: [])
    }
}
