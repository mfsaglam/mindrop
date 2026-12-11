import Foundation
import MindropDomain

/// Which memories Siri and Shortcuts know by name, which one a spoken name means, and what
/// Siri may say about it. Plain data in, plain data out.
public enum SiriMemoryLookup {
    /// How many memories Siri's phrases are told about, most recently touched first: each
    /// one's keyword and aliases expand "What's my ‹gate› in Mindrop", and the system caps
    /// the phrases it keeps.
    public static let phraseLimit = 100

    /// Memories with a keyword that are neither expired nor in Recently Deleted, in the
    /// library's order (most recently touched first), at most `limit`.
    public static func named(in memories: [Memory], now: Date, limit: Int = phraseLimit) -> [Memory] {
        Array(memories.filter { $0.hasKeyword && isAvailable($0, now: now) }.prefix(limit))
    }

    /// The memories a spoken or typed name means. A keyword or alias that is the name, ignoring
    /// case, diacritics and the letters an English keyboard lacks (`kapi` is `kapı`), comes
    /// first; then memories whose keywords contain it; then any memory the in-app search finds,
    /// except a sensitive one, which a word of its value must not reveal.
    public static func memories(named name: String, in memories: [Memory], now: Date) -> [Memory] {
        let wanted = folded(name)
        guard !wanted.isEmpty else { return [] }
        let live = memories.filter { isAvailable($0, now: now) }
        let exact = live.filter { $0.allKeywords.contains { folded($0) == wanted } }
        if !exact.isEmpty { return exact }
        let partial = live.filter { $0.allKeywords.contains { folded($0).contains(wanted) } }
        if !partial.isEmpty { return partial }
        return live.filter { !$0.isSensitive && $0.matches(query: name) }
    }

    public enum Reading: Equatable, Sendable {
        /// The value, to say and to hand to the next shortcut action.
        case value(String)
        /// A sensitive memory: never said aloud, opened in Mindrop to unlock instead.
        case hidden
    }

    public static func reading(of memory: Memory) -> Reading {
        memory.isSensitive ? .hidden : .value(memory.value)
    }

    package static func isAvailable(_ memory: Memory, now: Date) -> Bool {
        !memory.isDeleted && !memory.isExpired(at: now)
    }

    /// Lowercased, without diacritics, `ı` read as `i`: how a name sounds, not how it is spelled.
    static func folded(_ text: String) -> String {
        let normalized = MemoryNormalizer.normalizeKeyword(text)
        let plain = MemoryAliases.plainSpelling(of: normalized) ?? normalized
        return plain.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}
