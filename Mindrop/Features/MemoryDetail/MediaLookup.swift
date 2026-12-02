import Foundation
import MindropCore
import Observation

nonisolated enum MediaInput: Hashable, Sendable {
    case imdb(String)
    case title(String, year: Int?, kind: MemoryMedia.Kind?)

    static func fromTitle(_ value: String, keyword: String) -> Self? {
        guard value.count <= 120, value.contains(where: \.isLetter), !value.contains(where: \.isNewline) else { return nil }
        let hint = normalized(keyword)
        let words = Set(hint.split(separator: " "))
        let movie = !words.isDisjoint(with: ["film", "filmi", "filmler", "movie", "movies", "sinema", "cinema"])
        let series = !words.isDisjoint(with: ["dizi", "dizisi", "diziler", "series", "tv"])
        guard movie || series || hint.contains("bilim kurgu") || hint.contains("bilimkurgu") || hint.contains("sci fi") else { return nil }
        let kind: MemoryMedia.Kind? = movie == series ? nil : (movie ? .movie : .series)
        if let match = value.wholeMatch(of: /(.+?)\s+\(([0-9]{4})\)/) {
            return .title(String(match.1), year: Int(match.2), kind: kind)
        }
        return .title(value, year: nil, kind: kind)
    }

    static func fromIMDb(_ url: URL) -> Self? {
        guard let host = url.host()?.lowercased(), ["imdb.com", "www.imdb.com", "m.imdb.com"].contains(host) else { return nil }
        let path = url.pathComponents.dropFirst()
        guard path.first == "title", let id = path.dropFirst().first,
              id.wholeMatch(of: /tt[0-9]{7,12}/) != nil else { return nil }
        return .imdb(id)
    }

    static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "ı", with: "i")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(separator: " ")
    }
}

@MainActor
enum MediaLookup {
    private enum Action: Hashable {
        case search(MediaInput)
        case details(MemoryMedia.Title)
    }

    private struct Request: Hashable {
        let id: UUID
        let keyword: String
        let value: String
        let updatedAt: Date
        let action: Action
    }

    static func prepare(in repository: MemoryRepository, client: TMDBClient? = TMDBClient.configured) async {
        guard let client else { return }
        var attempted: Set<Request> = []
        for await memories in Observations({ repository.memories }) {
            let pending = memories.compactMap(request(for:))
            attempted.formIntersection(pending)
            for request in pending where attempted.insert(request).inserted {
                guard !Task.isCancelled else { return }
                guard let original = repository.memory(id: request.id), self.request(for: original) == request else { continue }
                do {
                    try await perform(request.action, for: original, in: repository, client: client)
                } catch {
                    // The record remains usable. A later foreground pass can retry by title or ID.
                }
            }
        }
    }

    static func select(_ title: MemoryMedia.Title, for original: Memory, in repository: MemoryRepository) throws {
        guard case .suggestions(let titles) = original.media, titles.contains(title) else { return }
        try repository.saveMedia(.matched(title, details: nil), for: original,
                                 replacingValueWith: MemoryAction.webAddress(in: original.value) == nil ? title.formattedName : nil)
    }

    private static func request(for memory: Memory) -> Request? {
        guard !memory.isSensitive, !memory.isDeleted, (memory.expiresAt ?? .distantFuture) > .now else { return nil }
        let action: Action
        switch memory.media {
        case .matched(let title, let details) where details == nil || title.artworkLookupComplete != true:
            action = .details(title)
        case nil:
            let hintedTitle = MediaInput.fromTitle(memory.value, keyword: memory.keyword)
            guard hintedTitle != nil || memory.value.localizedCaseInsensitiveContains("imdb.com") else { return nil }
            let input: MediaInput?
            if let url = MemoryAction.webAddress(in: memory.value) {
                input = MediaInput.fromIMDb(url)
            } else {
                input = hintedTitle
            }
            guard let input else { return nil }
            action = .search(input)
        default:
            return nil
        }
        return Request(id: memory.id, keyword: memory.keyword, value: memory.value, updatedAt: memory.updatedAt, action: action)
    }

    private static func perform(
        _ action: Action, for original: Memory, in repository: MemoryRepository, client: TMDBClient
    ) async throws {
        switch action {
        case .search(let input):
            let matches = try await client.matches(for: input)
            try Task.checkCancellation()
            if matches.count == 1, let title = matches.first {
                let value: String?
                switch input {
                case .title: value = title.formattedName
                case .imdb: value = nil
                }
                try repository.saveMedia(.matched(title, details: nil), for: original, replacingValueWith: value)
            } else {
                try repository.saveMedia(.suggestions(matches), for: original)
            }
        case .details(let title):
            let enriched = try await client.details(for: title)
            try Task.checkCancellation()
            if try repository.saveMedia(.matched(enriched.title, details: enriched.details), for: original) != nil,
               let artwork = enriched.title.backdropURL ?? enriched.title.posterURL {
                await LinkPreviewArtwork.prepare(.thumbnail(artwork))
            }
        }
    }
}
