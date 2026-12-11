import Foundation

/// A Home Screen size of the Stack widget, and what it shows of the Stack. The widget and
/// the Stack's preview in Mindrop both lay out through it, so the records the preview fades
/// are the ones the widget leaves out.
public enum StackWidgetSize: String, CaseIterable, Codable, Sendable {
    case small, medium, large
    /// iPad only: two columns of the large size's rows.
    case extraLarge

    /// The sizes an iPhone offers, smallest first.
    public static let phoneSizes: [Self] = [.small, .medium, .large]

    /// Mosaic rows in each column. The small size shows its one record on its own.
    public var rowCount: Int {
        switch self {
        case .small: 0
        case .medium: 2
        case .large, .extraLarge: 4
        }
    }

    public var columnCount: Int { self == .extraLarge ? 2 : 1 }

    /// The records the widget reads from the top of the Stack: as many as fill it when all
    /// of them are short. Longer values take more room and leave some of these out.
    public var capacity: Int {
        self == .small ? 1 : StackWidgetMosaic.capacity(rowCount: rowCount * columnCount)
    }

    /// Positions in `records` the widget shows. It reads the first `capacity` records, and
    /// the mosaic leaves out those that find no room, which need not be the last ones: a
    /// short record further down can fill a gap a long one could not.
    public func shownIndices(of records: [StackWidgetSnapshot.Record]) -> [Int] {
        let read = Array(records.prefix(capacity))
        guard self != .small else { return read.indices.map { $0 } }
        return StackWidgetMosaic(records: read, rowCount: rowCount * columnCount).rows.flatMap { $0.map(\.index) }
    }

    /// How many of `liveCount` memories the widget leaves out when it reads `records`: those
    /// past its capacity and those the mosaic finds no room for.
    public func hiddenCount(reading records: [StackWidgetSnapshot.Record], liveCount: Int) -> Int {
        max(liveCount - shownIndices(of: records).count, 0)
    }

    /// Whether the size shows every record without cutting a value short. An estimate from
    /// character counts: the widget's text shrinks a little before it is cut, which the
    /// budgets below allow for.
    public func showsUncut(_ records: [StackWidgetSnapshot.Record]) -> Bool {
        guard shownIndices(of: records).count == records.count else { return false }
        guard let first = records.first else { return true }
        if records.count == 1 {
            // A lone record is shown as the small widget shows it, across the whole width.
            let lines = StackWidgetMosaic.estimatedLines(of: first.value, charactersPerLine: singleRecordLineLength)
            return lines <= singleRecordLineBudget
        }
        let mosaic = StackWidgetMosaic(records: records, rowCount: rowCount * columnCount)
        let tooLong = mosaic.rows.joined().contains { tile in
            tile.width == .full && StackWidgetMosaic.estimatedLines(of: tile.record.value) > StackWidgetMosaic.maximumLines
        }
        guard !tooLong else { return false }
        let weights = mosaic.rowWeights
        return stride(from: 0, to: weights.count, by: rowCount).allSatisfy { start in
            weights[start..<min(start + rowCount, weights.count)].reduce(0, +) <= rowWeightBudget
        }
    }

    /// Characters a line of a lone record's value holds.
    private var singleRecordLineLength: Int { self == .small ? 13 : 30 }

    /// Lines a lone record's value has room for.
    private var singleRecordLineBudget: Int {
        switch self {
        case .small, .medium: 4
        case .large, .extraLarge: 11
        }
    }

    /// The `rowWeights` a column has room for: two rows of short values, or one of them and
    /// a three-line value, in the medium size; four rows, one of them five lines, in the
    /// large ones.
    private var rowWeightBudget: Double {
        switch self {
        case .small: 0
        case .medium: 3.2
        case .large, .extraLarge: 6.4
        }
    }

    /// The smallest iPhone size that shows the whole Stack uncut, or the large size when
    /// none does.
    public static func suggested(for records: [StackWidgetSnapshot.Record]) -> Self {
        phoneSizes.first { $0.showsUncut(records) } ?? .large
    }

    /// The size the Stack is previewed at when the person hasn't picked one: the largest
    /// on their Home Screen, where a record shown at any size isn't hidden, otherwise the
    /// suggested size.
    public static func automatic(installed: Set<Self>, records: [StackWidgetSnapshot.Record]) -> Self {
        allCases.last(where: installed.contains) ?? suggested(for: records)
    }

    /// The size to preview: the one picked, otherwise the automatic one.
    public static func preview(
        chosen: Self?, installed: Set<Self>, records: [StackWidgetSnapshot.Record]
    ) -> Self {
        chosen ?? automatic(installed: installed, records: records)
    }

    /// What to remember when the person picks `size`: nothing when it is the automatic
    /// size, so the preview keeps following the Home Screen and the Stack.
    public static func choice(
        picking size: Self, installed: Set<Self>, records: [StackWidgetSnapshot.Record]
    ) -> Self? {
        size == automatic(installed: installed, records: records) ? nil : size
    }

    /// What the preview says about `size`.
    public static func note(
        for size: Self, installed: Set<Self>, records: [StackWidgetSnapshot.Record]
    ) -> StackWidgetSizeNote {
        if installed.contains(size) { return .onHomeScreen }
        let suggested = suggested(for: records)
        return size == suggested ? .suggested : .suggests(suggested)
    }
}

/// Why the preview is at its size, shown under the size picker.
public enum StackWidgetSizeNote: Equatable, Sendable {
    /// A widget of this size is on the Home Screen.
    case onHomeScreen
    /// The size suits the Stack best.
    case suggested
    /// Another size suits the Stack better.
    case suggests(StackWidgetSize)
}
