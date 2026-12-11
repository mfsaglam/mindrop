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

        init(record: StackWidgetSnapshot.Record, valueSize: Double, lines: Int = 1, showsKeyword: Bool = false) {
            self.record = record
            self.valueSize = valueSize
            self.lines = lines
            self.keywordSize = showsKeyword && !record.keyword.isEmpty
                ? max(LockScreenStackPlan.smallestKeywordSize, (valueSize * 0.5).rounded())
                : nil
        }
    }

    /// The smallest a keyword is drawn, in points.
    public static let smallestKeywordSize: Double = 11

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

    public let rows: [Row]
    public let style: Style
    /// A line between the two values of a single row (Side by Side).
    public let separatesColumns: Bool
    /// The time left under a memory shown alone, in its last day.
    public let countdown: ClosedRange<Date>?

    public var isEmpty: Bool { rows.isEmpty }

    /// `records` are what the widget read for `layout` (`LockScreenLayout.capacity`); `date`
    /// is the entry's.
    public init(
        records: [StackWidgetSnapshot.Record],
        layout: LockScreenLayout,
        showsKeywords: Bool = false,
        at date: Date
    ) {
        if showsKeywords, layout != .grid {
            self.init(keywordedRecords: records, layout: layout, at: date)
            return
        }
        var countdown: ClosedRange<Date>?
        var separatesColumns = false
        let rows: [Row]
        var style = Style.compact(spacing: 2)

        guard let first = records.first else {
            self.init(rows: [], style: style, separatesColumns: false, countdown: nil)
            return
        }
        switch records.count == 1 ? .focus : layout {
        case .focus:
            let isLong = StackWidgetMosaic.Width(value: first.value) == .full
            countdown = first.countdown(at: date)
            let size: Double = isLong ? 20 : (countdown == nil ? 40 : 34)
            rows = [Row(cells: [Cell(record: first, valueSize: size, lines: isLong ? 2 : 1)], separated: false, columns: 1)]
            style = .compact(spacing: 0)
        case .stacked:
            rows = records.map { Row(cells: [Cell(record: $0, valueSize: 24, lines: 1)], separated: false, columns: 1) }
        case .sideBySide:
            rows = [Self.columns(records.prefix(2), valueSize: 30, separated: false)]
            separatesColumns = true
        case .priority:
            rows = Self.featured(records)
        case .grid:
            if StackWidgetMosaic.Width(value: first.value) == .full {
                rows = Self.featured(records)
            } else {
                rows = [Self.columns(records.prefix(2), valueSize: 22, separated: false)]
                    + (records.count > 2 ? [Self.columns(records.dropFirst(2).prefix(2), valueSize: 22, separated: false)] : [])
                style = .compact(spacing: 4)
            }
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
            let isLong = StackWidgetMosaic.Width(value: first.value) == .full
            let countdown = first.countdown(at: date)
            let size: Double = isLong ? 18 : (countdown == nil ? 34 : 30)
            self.init(
                rows: [single(cell(first, size, lines: isLong ? 2 : 1))],
                style: .compact(spacing: 0), separatesColumns: false, countdown: countdown
            )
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

    private init(rows: [Row], style: Style, separatesColumns: Bool, countdown: ClosedRange<Date>?) {
        self.rows = rows
        self.style = style
        self.separatesColumns = separatesColumns
        self.countdown = countdown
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
