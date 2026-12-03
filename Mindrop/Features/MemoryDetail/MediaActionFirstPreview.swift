#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

#Preview("Action First") { MediaActionFirstPreview() }

private enum LayoutSample: String, CaseIterable, Identifiable {
    case movie = "Film"
    case series = "TV series"

    var id: Self { self }

    var artworkSample: MemoryDetailArtworkPreview.Sample {
        self == .movie ? .movie : .series
    }

    var trailerURL: URL? {
        switch self {
        case .movie: URL(string: "https://www.youtube.com/watch?v=aoCP_JHzBUM")
        case .series: URL(string: "https://www.youtube.com/watch?v=bkxJ0DojPJ4")
        }
    }

    var credits: [String] {
        self == .movie ? ["Edward Zwick"] : ["J. J. Abrams", "Alex Kurtzman", "Roberto Orci"]
    }

    var genres: [String] {
        self == .movie ? ["Action", "Thriller", "Crime"] : ["Sci-Fi & Fantasy", "Drama", "Mystery"]
    }

    var synopsis: String {
        switch self {
        case .movie:
            "Jack Reacher returns to his old military unit when Major Susan Turner is accused of espionage. Their search for the truth exposes a conspiracy tied to the deaths of his former soldiers."
        case .series:
            "An FBI agent teams up with an unconventional scientist and his son to investigate strange incidents that point toward a larger conspiracy."
        }
    }

    var details: MemoryMedia.Details {
        self == .movie ? .movie(minutes: 118) : .series(episodes: 100)
    }

    var keyword: String {
        self == .movie ? "Weekend watchlist" : "Sci-fi recommendations"
    }
}

private struct MediaActionFirstPreview: View {
    private struct Variant: Hashable {
        let sample: LayoutSample
        let hasTrailer: Bool
    }

    @State private var sample: LayoutSample = .movie
    @State private var trailerAvailable = true
    @State private var fixtures = Result { try Self.makeFixtures() }

    var body: some View {
        VStack(spacing: 0) {
            switch fixtures {
            case .success(let fixture):
                if let id = fixture.ids[Variant(sample: sample, hasTrailer: trailerAvailable)] {
                    NavigationStack {
                        MemoryDetailView(repository: fixture.repository, memoryID: id)
                    }
                    .id(id)
                }
            case .failure(let error):
                ContentUnavailableView("Preview setup failed", systemImage: "exclamationmark.triangle",
                                       description: Text(error.localizedDescription))
            }

            Divider()
            VStack(spacing: 8) {
                Picker(selection: $sample) {
                    ForEach(LayoutSample.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Sample")
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $trailerAvailable) {
                    Text(verbatim: "Trailer available")
                }
                .toggleStyle(.switch)
                .controlSize(.small)
            }
            .padding(12)
            .background(.bar)
        }
        .preferredColorScheme(.dark)
    }

    private static func makeFixtures() throws -> (repository: MemoryRepository, ids: [Variant: UUID]) {
        let now = Date.now
        let entries = LayoutSample.allCases.flatMap { sample -> [(Variant, Memory, MemoryMedia.Title)] in
            guard let artwork = sample.artworkSample.mediaTitle else { return [] }
            return [true, false].map { hasTrailer in
                let memory = Memory(keyword: sample.keyword, value: sample.artworkSample.url.absoluteString,
                                    createdAt: now, updatedAt: now,
                                    category: CategoryAssignment(category: .link, source: .manual))
                let title = MemoryMedia.Title(
                    kind: artwork.id.kind, tmdbID: artwork.id.tmdbID, name: artwork.name, year: artwork.year,
                    posterURL: artwork.posterURL, backdropURL: artwork.backdropURL, logoURL: artwork.logoURL,
                    presentation: .init(
                        genres: sample.genres, credits: sample.credits,
                        overview: sample.synopsis, trailerURL: hasTrailer ? sample.trailerURL : nil
                    )
                )
                return (Variant(sample: sample, hasTrailer: hasTrailer), memory, title)
            }
        }
        let repository = MemoryRepository(
            store: InMemoryMemoryStore(entries.map { $0.1 }),
            synchronizer: SpotlightSynchronizer(indexer: PreviewIndexer(), stateStore: InMemorySpotlightSyncStateStore())
        )
        try repository.load()
        var ids: [Variant: UUID] = [:]
        for (variant, memory, title) in entries {
            let sample = variant.sample
            try repository.saveMedia(.matched(title, details: sample.details), for: memory)
            try repository.saveLinkPreview(.init(destination: sample.artworkSample.url, card: nil), for: memory)
            ids[variant] = memory.id
        }
        return (repository, ids)
    }
}
#endif
