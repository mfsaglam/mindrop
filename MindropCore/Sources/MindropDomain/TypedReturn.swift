import Foundation

/// Return pressed in a multi-line field that should save instead.
///
/// SwiftUI's vertical `TextField` puts a line break in on Return and offers no way to
/// submit, so the editor compares each change: one line break added and nothing else is
/// a Return. A paste or a picked image line adds more than one character, so line breaks
/// that arrive that way stay.
public enum TypedReturn {
    /// The text as it was before a single Return was typed into it, or nil if the change
    /// was anything else.
    public static func textBefore(_ text: String, previous: String) -> String? {
        guard text.count == previous.count + 1 else { return nil }
        var inserted = text.startIndex
        var kept = previous.startIndex
        while kept < previous.endIndex, text[inserted] == previous[kept] {
            inserted = text.index(after: inserted)
            kept = previous.index(after: kept)
        }
        guard text[inserted].isNewline else { return nil }
        var withoutReturn = text
        withoutReturn.remove(at: inserted)
        return withoutReturn == previous ? previous : nil
    }
}
