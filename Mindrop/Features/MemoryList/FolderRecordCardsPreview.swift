#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

#Preview("Edge to Edge") { FolderRecordCardsPreview() }

private struct FolderRecordCardsPreview: View {
    @State private var fixtures = Result { try FolderCardFixtures() }

    var body: some View {
        NavigationStack {
            switch fixtures {
            case .success(let fixture):
                ScrollView {
                    MemoryMosaicGrid(memories: fixture.records, width: { record in
                        MemoryCard.mosaicWidth(for: record, showsArtwork: true, canShow: true)
                    }) { record, width in
                        NavigationLink(value: record.id) {
                            MemoryCard(memory: record, width: width, showsArtwork: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()
                }
                .memoryScreenBackground(usesGradient: true)
                .navigationTitle(Text(verbatim: "Weekend"))
                .inlineNavigationTitle()
                .navigationDestination(for: UUID.self) { id in
                    MemoryDetailView(repository: fixture.repository, memoryID: id)
                }
            case .failure(let error):
                ContentUnavailableView("Preview setup failed", systemImage: "exclamationmark.triangle",
                                       description: Text(error.localizedDescription))
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct FolderCardFixtures {
    let repository: MemoryRepository
    let records: [Memory]

    init() throws {
        let now = Date.now
        let samples: [(keyword: String, value: String, label: String, category: MemoryCategory)] = [
            ("Saturday film", "Jack Reacher: Never Go Back (2016)", "Jack Reacher: Never Go Back", .other),
            ("Sci-fi series", "Fringe (2008)", "Fringe", .other),
            ("Blender short", "https://www.youtube.com/watch?v=aqz-KE-bpKQ", "Big Buck Bunny", .link),
            ("Apollo photo", "https://www.nasa.gov/image-article/apollo-17-blue-marble/", "Blue Marble", .link),
            ("Sunday walk", MemoryDetailArtworkPreview.Sample.map.url.absoluteString, "Golden Gate Park", .address),
            ("Garage code", "2480", "2480", .code)
        ]
        let memories = samples.map { sample in
            Memory(keyword: sample.keyword, value: sample.value, createdAt: now, updatedAt: now,
                   category: CategoryAssignment(category: sample.category, source: .manual))
        }
        let repository = MemoryRepository(
            store: InMemoryMemoryStore(memories),
            synchronizer: SpotlightSynchronizer(indexer: PreviewIndexer(), stateStore: InMemorySpotlightSyncStateStore())
        )
        try repository.load()
        if let film = MemoryDetailArtworkPreview.Sample.movie.mediaTitle {
            try repository.saveMedia(.matched(film, details: .movie(minutes: 118)), for: memories[0])
        }
        if let series = MemoryDetailArtworkPreview.Sample.series.mediaTitle {
            try repository.saveMedia(.matched(series, details: .series(episodes: 100)), for: memories[1])
        }
        let video = MemoryLinkPreview.Card(
            layout: .video, domain: "YouTube", title: samples[2].label, subtitle: "Blender",
            artwork: .thumbnail(URL(string: "https://i.ytimg.com/vi/aqz-KE-bpKQ/hqdefault.jpg")!)
        )
        let website = MemoryLinkPreview.Card(
            layout: .web, domain: "nasa.gov", title: samples[3].label, subtitle: "Apollo 17",
            artwork: .thumbnail(URL(string: "https://images-assets.nasa.gov/image/as17-148-22727/as17-148-22727~thumb.jpg")!)
        )
        let map = MemoryDetailArtworkPreview.Sample.map.card
        for (memory, card) in zip(memories[2...4], [video, website, map]) {
            try repository.saveLinkPreview(.init(destination: URL(string: memory.value)!, card: card), for: memory)
        }
        self.repository = repository
        records = memories.compactMap { repository.memory(id: $0.id) }
    }
}
#endif
