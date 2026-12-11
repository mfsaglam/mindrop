import Foundation

/// A value a memory held before it was changed: by Replace, when the same keyword was saved
/// again, or by an edit. Shown under Previous on the detail screen, never in Spotlight.
public struct PreviousValue: Codable, Hashable, Sendable {
    public let value: String
    /// When the value stopped being the memory's value.
    public let replacedAt: Date

    public init(value: String, replacedAt: Date) {
        self.value = value
        self.replacedAt = replacedAt
    }
}

public extension Memory {
    /// How many previous values a memory keeps, newest first.
    static let previousValueLimit = 10

    /// Whether this memory is saved under `keyword`, or has it as an alias, ignoring case:
    /// what makes saving `Gate` again offer to replace `gate`. A quick memory has no keyword
    /// to match.
    func hasKeyword(matching keyword: String) -> Bool {
        let keyword = MemoryNormalizer.normalizeKeyword(keyword)
        guard !keyword.isEmpty else { return false }
        return allKeywords.contains { $0.compare(keyword, options: [.caseInsensitive]) == .orderedSame }
    }

    /// The history after `value` replaced `old`: the old value on top, the new one taken
    /// out if it was there (restoring an old value does not list it twice), at most
    /// `previousValueLimit`.
    static func previousValues(
        _ history: [PreviousValue], replacing old: String, with value: String, at now: Date
    ) -> [PreviousValue] {
        let kept = history.filter { $0.value != value && $0.value != old }
        return Array(([PreviousValue(value: old, replacedAt: now)] + kept).prefix(previousValueLimit))
    }
}
