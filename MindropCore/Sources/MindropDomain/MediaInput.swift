import Foundation

/// What a memory gives a film and TV search to go on: an IMDb link, or a title with
/// whatever hints its keyword and value carry.
public enum MediaInput: Hashable, Sendable {
    case imdb(String)
    case title(String, year: Int?, kind: MemoryMedia.Kind?, hasContext: Bool)

    public var allowsMultipleSuggestions: Bool {
        switch self {
        case .imdb: true
        case .title(_, _, _, let hasContext): hasContext
        }
    }

    public func isExactMatch(for candidate: MemoryMedia.Title) -> Bool {
        switch self {
        case .imdb:
            return true
        case .title(let title, let year, _, _):
            return year != nil && year == candidate.year && Self.normalized(title) == Self.normalized(candidate.name)
        }
    }

    public static func fromTitle(_ value: String, keyword: String, category: MemoryCategory?) -> Self? {
        guard isTitleLike(value), MemoryCategory.evident(fromValue: value) == nil else { return nil }
        let hint = normalized(keyword)
        let words = Set(hint.split(separator: " "))
        let movie = !words.isDisjoint(with: ["film", "filmi", "filmler", "movie", "movies", "sinema", "cinema"])
        let series = !words.isDisjoint(with: ["dizi", "dizisi", "diziler", "series", "tv"])
        let kind: MemoryMedia.Kind? = movie == series ? nil : (movie ? .movie : .series)
        let mediaHint = movie || series || hint.contains("bilim kurgu") || hint.contains("bilimkurgu") || hint.contains("sci fi")
        let allowsTitleLookup = category == nil || category == .other || category == .media
        if let match = value.wholeMatch(of: /(.+?)\s+\(([0-9]{4})\)/) {
            guard mediaHint || allowsTitleLookup else { return nil }
            return .title(String(match.1), year: Int(match.2), kind: kind, hasContext: true)
        }
        guard mediaHint || (allowsTitleLookup && meaningfulWords(value).count >= 3) else { return nil }
        return .title(value, year: nil, kind: kind, hasContext: mediaHint)
    }

    private static func isTitleLike(_ value: String) -> Bool {
        let punctuation = " -–—:,'’&.!?()"
        return value.count <= 120 && value.split(separator: " ").count <= 14
            && value.contains(where: \.isLetter)
            && value.allSatisfy { $0.isLetter || $0.isNumber || punctuation.contains($0) }
    }

    public static func titleMatches(_ candidate: String, query: String) -> Bool {
        if normalized(candidate) == normalized(query) { return true }
        let candidateWords = normalized(candidate).split(separator: " ").filter { $0 != "the" }
        let queryWords = normalized(query).split(separator: " ").filter { $0 != "the" }
        return meaningfulWords(query).count >= 3 && candidateWords == queryWords
    }

    private static func meaningfulWords(_ title: String) -> Set<Substring> {
        let connectiveWords: Set<Substring> = ["the", "of", "a", "an", "and", "in", "on", "to", "for", "ve", "bir"]
        return Set(normalized(title).split(separator: " ")).subtracting(connectiveWords)
    }

    /// The search again with a corrected title, if the correction is believable: still a
    /// title, really different, and keeping most of the original's words. Nil otherwise.
    public func refined(with correction: String) -> Self? {
        guard case .title(let title, let year, let kind, let hasContext) = self else { return nil }
        let corrected = correction.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isTitleLike(corrected), !Self.titleMatches(corrected, query: title) else { return nil }
        let originalWords = Self.meaningfulWords(title)
        let retained = originalWords.intersection(Self.meaningfulWords(corrected)).count
        guard retained >= 2, retained * 2 >= originalWords.count else { return nil }
        return .title(corrected, year: year, kind: kind, hasContext: hasContext)
    }

    public static func fromIMDb(_ url: URL) -> Self? {
        guard let host = url.host()?.lowercased(), ["imdb.com", "www.imdb.com", "m.imdb.com"].contains(host) else { return nil }
        let path = url.pathComponents.dropFirst()
        guard path.first == "title", let id = path.dropFirst().first,
              id.wholeMatch(of: /tt[0-9]{7,12}/) != nil else { return nil }
        return .imdb(id)
    }

    public static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "ı", with: "i")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(separator: " ")
    }
}
