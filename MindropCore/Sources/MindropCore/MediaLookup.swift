#if os(iOS) || os(macOS)
import Foundation
import MindropDomain
import Observation

/// A film and TV catalog to search. Implemented with TMDB in the app.
public protocol MediaCatalog: Sendable {
    /// Up to a few titles matching the input, most popular first.
    func matches(for input: MediaInput) async throws -> [MemoryMedia.Title]
    /// The title with its artwork and presentation filled in, and its runtime or episode count.
    func details(for title: MemoryMedia.Title) async throws -> (title: MemoryMedia.Title, details: MemoryMedia.Details)
}

/// Corrects an abbreviated or misspelled title, when nothing matched it as written.
/// Implemented with the on-device language model in the app.
public protocol MediaTitleRefining: Sendable {
    /// The corrected title, or nil when it cannot tell.
    func correctedTitle(for title: String) async -> String?
}

/// Looks up film and TV titles for memories that name one, and stores what it found: a
/// match, suggestions to choose from, or nothing. Runs in the background whenever the
/// library changes; each memory, as it stands, is tried once per run.
@available(iOS 26.0, macOS 26.0, *)
@MainActor
public final class MediaLookup {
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

    private let repository: MemoryRepository
    private let catalog: any MediaCatalog
    private let refiner: (any MediaTitleRefining)?
    private let prefetchArtwork: (URL) async -> Void
    private let now: () -> Date

    /// - Parameter prefetchArtwork: Called with a matched title's backdrop or poster, so the
    ///   detail screen has it ready.
    public init(
        repository: MemoryRepository,
        catalog: any MediaCatalog,
        refiner: (any MediaTitleRefining)? = nil,
        prefetchArtwork: @escaping (URL) async -> Void = { _ in },
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.catalog = catalog
        self.refiner = refiner
        self.prefetchArtwork = prefetchArtwork
        self.now = now
    }

    /// Follows the library until cancelled, looking up every memory that needs it.
    public func run() async {
        var attempted: Set<Request> = []
        for await memories in Observations({ self.repository.memories }) {
            guard await lookUpPending(in: memories, skipping: &attempted) else { return }
        }
    }

    /// One pass over the library as it is now. Returns false if cancelled.
    package func lookUpPending() async -> Bool {
        var attempted: Set<Request> = []
        return await lookUpPending(in: repository.memories, skipping: &attempted)
    }

    private func lookUpPending(in memories: [Memory], skipping attempted: inout Set<Request>) async -> Bool {
        let pending = memories.compactMap(request(for:))
        attempted.formIntersection(pending)
        for request in pending where attempted.insert(request).inserted {
            guard !Task.isCancelled else { return false }
            guard let original = repository.memory(id: request.id), self.request(for: original) == request else { continue }
            do {
                try await perform(request.action, for: original)
            } catch {
                // The record remains usable. A later foreground pass can retry by title or ID.
            }
        }
        return true
    }

    /// The user picked one of the suggestions.
    public static func select(_ title: MemoryMedia.Title, for original: Memory, in repository: MemoryRepository) throws {
        guard case .suggestions(let titles) = original.media, titles.contains(title) else { return }
        try saveMatch(title, for: original, in: repository)
    }

    /// A title typed as the value becomes the catalog's spelling of it; a link stays a link.
    private static func saveMatch(_ title: MemoryMedia.Title, for original: Memory, in repository: MemoryRepository) throws {
        try repository.saveMedia(
            .matched(title, details: nil), for: original,
            replacingValueWith: ValueDetector.webAddress(in: original.value) == nil ? title.formattedName : nil
        )
    }

    private func request(for memory: Memory) -> Request? {
        guard !memory.isSensitive, !memory.isDeleted, (memory.expiresAt ?? .distantFuture) > now() else { return nil }
        let action: Action
        switch memory.media {
        case .matched(let title, let details)
            where details == nil || title.artworkLookupComplete != true || title.presentation == nil:
            action = .details(title)
        case nil:
            let input: MediaInput?
            if let url = ValueDetector.webAddress(in: memory.value) {
                input = MediaInput.fromIMDb(url)
            } else {
                input = MediaInput.fromTitle(memory.value, keyword: memory.keyword, category: memory.category?.category)
            }
            guard let input else { return nil }
            action = .search(input)
        default:
            return nil
        }
        return Request(id: memory.id, keyword: memory.keyword, value: memory.value, updatedAt: memory.updatedAt, action: action)
    }

    private func perform(_ action: Action, for original: Memory) async throws {
        switch action {
        case .search(let input):
            var matches = try await catalog.matches(for: input)
            try Task.checkCancellation()
            if matches.count == 1, let match = matches.first, input.isExactMatch(for: match) {
                try Self.saveMatch(match, for: original, in: repository)
                return
            }
            if matches.isEmpty, let refined = await refinedInput(for: input) {
                try Task.checkCancellation()
                matches = try await catalog.matches(for: refined)
            }
            try Task.checkCancellation()
            let suggestions = matches.count <= 1 || input.allowsMultipleSuggestions ? matches : []
            try repository.saveMedia(.suggestions(suggestions), for: original)
        case .details(let title):
            let enriched = try await catalog.details(for: title)
            try Task.checkCancellation()
            if try repository.saveMedia(.matched(enriched.title, details: enriched.details), for: original) != nil,
               let artwork = enriched.title.backdropURL ?? enriched.title.posterURL {
                await prefetchArtwork(artwork)
            }
        }
    }

    private func refinedInput(for input: MediaInput) async -> MediaInput? {
        guard case .title(let title, _, _, _) = input, let refiner,
              let correction = await refiner.correctedTitle(for: title), !Task.isCancelled else { return nil }
        return input.refined(with: correction)
    }
}
#endif
