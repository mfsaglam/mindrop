import Foundation

/// More keywords for one memory: `gate` and `kapı`, or `Kadıköy` and `Kadikoy`.
///
/// Spotlight matches only the drawn line, so each alias is drawn after the keyword:
/// `C24 · gate · kapı`. Kept short: a few, each long enough for Spotlight to match.
public enum MemoryAliases {
    public static let limit = 3

    /// The aliases as saved: trimmed and collapsed like a keyword, without empty ones,
    /// repeats or the keyword itself (ignoring case), at most `limit`. Throws if one is
    /// too short to be matched, or if there is no keyword to add them to.
    public static func validate(_ raw: [String], keyword: String) throws -> [String] {
        let keyword = MemoryNormalizer.normalizeKeyword(keyword)
        var seen: Set<String> = [keyword.lowercased()]
        var result: [String] = []
        for alias in raw.map(MemoryNormalizer.normalizeKeyword) where !alias.isEmpty {
            if keyword.isEmpty { throw MemoryValidationError.aliasNeedsKeyword }
            if alias.count < MemoryNormalizer.minimumKeywordLength { throw MemoryValidationError.keywordTooShort }
            guard seen.insert(alias.lowercased()).inserted else { continue }
            result.append(alias)
        }
        return Array(result.prefix(limit))
    }

    /// The keyword as an English keyboard types it, when that differs: `Kadıköy` →
    /// `Kadikoy`, `mom’s` → `mom's`. Spotlight does not match one for the other, so the
    /// editor offers it as an alias. Nil when the keyword is already plain.
    public static func plainSpelling(of keyword: String) -> String? {
        let keyword = MemoryNormalizer.normalizeKeyword(keyword)
        guard !keyword.isEmpty else { return nil }
        let replaced = keyword
            .replacingOccurrences(of: "ı", with: "i")
            .replacingOccurrences(of: "İ", with: "I")
            .replacingOccurrences(of: "ß", with: "ss")
            .replacingOccurrences(of: "æ", with: "ae")
            .replacingOccurrences(of: "ø", with: "o")
            .replacingOccurrences(of: "Ø", with: "O")
            .replacingOccurrences(of: "ł", with: "l")
            .replacingOccurrences(of: "Ł", with: "L")
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "‘", with: "'")
            .replacingOccurrences(of: "“", with: "\"")
            .replacingOccurrences(of: "”", with: "\"")
        let plain = replaced.applyingTransform(.stripDiacritics, reverse: false) ?? replaced
        return plain == keyword ? nil : plain
    }
}

public extension Memory {
    /// The keyword and its aliases, in the order they are drawn.
    var allKeywords: [String] {
        hasKeyword ? [keyword] + aliases : []
    }
}
