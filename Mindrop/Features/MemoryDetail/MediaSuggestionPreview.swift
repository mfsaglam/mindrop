#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

#Preview("Dismiss and Undo Suggestion") {
    MediaSuggestionPreview()
        .preferredColorScheme(.dark)
}

private struct MediaSuggestionPreview: View {
    private struct Fixture {
        let repository: MemoryRepository
        let memoryID: UUID

        init() throws {
            guard let title = MemoryDetailArtworkPreview.Sample.movie.mediaTitle else {
                throw FixtureError.missingTitle
            }
            let now = Date.now
            let memory = Memory(keyword: "Weekend watchlist", value: "Jack Reacher Never Go Back",
                                createdAt: now, updatedAt: now)
            let repository = MemoryRepository(
                store: InMemoryMemoryStore([memory]),
                synchronizer: SpotlightSynchronizer(indexer: PreviewIndexer(),
                                                      stateStore: InMemorySpotlightSyncStateStore())
            )
            try repository.load()
            try repository.saveMedia(.suggestions([title]), for: memory)
            self.repository = repository
            memoryID = memory.id
        }
    }

    private enum FixtureError: Error {
        case missingTitle
    }

    @State private var fixture = Result { try Fixture() }

    var body: some View {
        VStack(spacing: 0) {
            switch fixture {
            case .success(let fixture):
                NavigationStack {
                    MemoryDetailView(repository: fixture.repository, memoryID: fixture.memoryID)
                }
                .id(fixture.memoryID)
            case .failure(let error):
                ContentUnavailableView("Preview setup failed", systemImage: "exclamationmark.triangle",
                                       description: Text(error.localizedDescription))
            }

            Divider()
            Button {
                fixture = Result { try Fixture() }
            } label: {
                Text(verbatim: "Reset suggestion")
            }
            .buttonStyle(.bordered)
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
    }
}
#endif
