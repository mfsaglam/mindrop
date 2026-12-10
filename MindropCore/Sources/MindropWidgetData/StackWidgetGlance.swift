import Foundation

/// What the smallest Stack widgets show: the one line above the clock (inline) and the
/// circle (circular, and the watch's corner). Shared by the Lock Screen and the watch.
public enum StackWidgetGlance {
    /// Characters a value may have to be drawn large in a circle or a watch corner.
    public static let circularValueLimit = 5
    /// Records the circle looks through for a short value.
    public static let circularCapacity = 6

    public enum Circular: Equatable, Sendable {
        /// A short value, large, with its keyword small under it.
        case value(StackWidgetSnapshot.Record, text: String)
        /// No value short enough: the Stack's symbol and how many it holds.
        case stack(count: Int)
        /// Nothing in the Stack: a button for a new memory.
        case empty
    }

    /// The line above the clock: the first record's value, then its keyword, as
    /// "C24 · gate". Only a value's first line; a quick memory shows its value alone.
    public static func inline(_ record: StackWidgetSnapshot.Record) -> String {
        let value = firstLine(of: record.value)
        let keyword = record.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        return keyword.isEmpty ? value : "\(value) · \(keyword)"
    }

    /// The first record in Stack order whose value fits a circle; the Stack's symbol when
    /// none does; a new memory button when the Stack is empty.
    public static func circular(_ records: [StackWidgetSnapshot.Record]) -> Circular {
        guard !records.isEmpty else { return .empty }
        for record in records {
            let text = firstLine(of: record.value)
            if !text.isEmpty, text.count <= circularValueLimit, record.value == text {
                return .value(record, text: text)
            }
        }
        return .stack(count: records.count)
    }

    /// Where tapping the circle goes: the memory it shows, or the Stack.
    public static func url(for circular: Circular) -> URL {
        if case .value(let record, _) = circular { return record.url }
        return StackWidgetSnapshot.stackURL
    }

    static func firstLine(of value: String) -> String {
        let line = value.split(whereSeparator: \.isNewline).first.map(String.init) ?? value
        return line.trimmingCharacters(in: .whitespaces)
    }
}
