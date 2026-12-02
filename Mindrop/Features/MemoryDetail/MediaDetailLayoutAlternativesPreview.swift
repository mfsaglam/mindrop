#if DEBUG
import MindropCore
import SwiftUI

extension EnvironmentValues {
    @Entry var mediaDetailPreviewLayout: (@MainActor (Memory, Bool) -> AnyView?)? = nil
}

#Preview("Action First") { MediaDetailLayoutPreview(layout: nil) }
#Preview("Saved Card") { MediaDetailLayoutPreview(layout: .savedCard) }
#Preview("Split Columns") { MediaDetailLayoutPreview(layout: .splitColumns) }
#Preview("Editorial") { MediaDetailLayoutPreview(layout: .editorial) }
#Preview("Stack First") { MediaDetailLayoutPreview(layout: .stackFirst) }

private enum MediaDetailLayout {
    case savedCard, splitColumns, editorial, stackFirst
}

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

    var creditLabel: String { self == .movie ? "Director" : "Created by" }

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

private struct MediaDetailLayoutPreview: View {
    private struct Variant: Hashable {
        let sample: LayoutSample
        let hasTrailer: Bool
    }

    let layout: MediaDetailLayout?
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
                    .environment(\.mediaDetailPreviewLayout) { memory, hasHeader in
                        guard let layout else { return nil }
                        return AnyView(
                            VStack(alignment: .leading, spacing: 18) {
                                if !hasHeader, case .matched(let title, let details) = memory.media {
                                    MediaCaption(title: title, details: details, highlight: nil, prominent: true)
                                }
                                MediaDetailLayoutBody(
                                    layout: layout, sample: sample, memory: memory,
                                    trailerURL: trailerAvailable ? sample.trailerURL : nil
                                )
                            }
                            .padding()
                        )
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

private struct MediaDetailLayoutBody: View {
    let layout: MediaDetailLayout
    let sample: LayoutSample
    let memory: Memory
    let trailerURL: URL?
    @State private var category: MemoryCategory = .link
    @State private var isInStack = false
    @State private var didCopy = false

    private var primaryDestination: URL { trailerURL ?? sample.artworkSample.url }
    private var primaryTitle: String { trailerURL == nil ? "Open in TMDB" : "Watch Trailer" }
    private var primarySymbol: String { trailerURL == nil ? "arrow.up.right" : "play.fill" }

    var body: some View {
        Group {
            switch layout {
            case .savedCard: savedCard
            case .splitColumns: splitColumns
            case .editorial: editorial
            case .stackFirst: stackFirst
            }
        }
        .frame(maxWidth: 650)
        .frame(maxWidth: .infinity)
        .controlSize(.large)
    }

    private var savedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            creditAndGenres
            VStack(alignment: .leading, spacing: 14) {
                recordRow
                Divider()
                stackToggle
                Divider()
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { tileActions }
                    VStack(spacing: 10) { tileActions }
                }
                .buttonStyle(.borderless)
            }
            .padding(16)
            .background(.white.opacity(0.07), in: .rect(cornerRadius: 22))
            Text(verbatim: sample.synopsis)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var splitColumns: some View {
        VStack(alignment: .leading, spacing: 16) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    layoutPanel { overview }
                        .frame(idealWidth: 190)
                    layoutPanel { recordControls }
                        .frame(idealWidth: 150)
                }
                VStack(alignment: .leading, spacing: 12) {
                    layoutPanel { overview }
                    layoutPanel { recordControls }
                }
            }
            HStack(spacing: 8) {
                openButton.buttonStyle(.glass)
                copyButton(iconOnly: true).buttonStyle(.glass)
                shareButton(iconOnly: true).buttonStyle(.glass)
            }
        }
    }

    private var editorial: some View {
        VStack(alignment: .leading, spacing: 17) {
            VStack(alignment: .leading, spacing: 10) {
                Text(verbatim: sample.genres.joined(separator: " · "))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(.folderAccent))
                Text(verbatim: sample.synopsis)
                    .font(.body)
                    .lineSpacing(3)
                creditLine
            }
            HStack(spacing: 16) {
                Link(destination: primaryDestination) {
                    actionLabel(primaryTitle, symbol: primarySymbol)
                        .fontWeight(.semibold)
                }
                Spacer(minLength: 0)
                copyButton(iconOnly: true)
                shareButton(iconOnly: true)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Color(.folderAccent))
            Divider()
            recordRow
            stackToggle
        }
    }

    private var stackFirst: some View {
        VStack(alignment: .leading, spacing: 14) {
            recordRow
            HStack(spacing: 12) {
                Image(systemName: "square.stack")
                    .font(.title3)
                    .foregroundStyle(Color(.folderAccent))
                    .accessibilityHidden(true)
                stackToggle
            }
            .padding(14)
            .glassEffect(.regular.tint(Color(.brandCobalt).opacity(0.22)), in: .rect(cornerRadius: 19))

            VStack(alignment: .leading, spacing: 0) {
                Link(destination: primaryDestination) {
                    HStack {
                        actionLabel(primaryTitle, symbol: primarySymbol)
                        Spacer()
                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                    }
                    .font(.headline)
                    .frame(minHeight: 46)
                }
                Divider()
                HStack {
                    copyButton()
                    Spacer()
                    shareButton()
                }
                .frame(minHeight: 46)
            }
            .buttonStyle(.borderless)
            overview
        }
    }

    private var recordControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            keyword
            categoryMenu
            Divider()
            stackToggle
        }
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 8) {
            creditAndGenres
            Text(verbatim: sample.synopsis)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var creditAndGenres: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: sample.genres.joined(separator: " · "))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(.folderAccent))
            creditLine
        }
    }

    private var creditLine: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: sample.creditLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(verbatim: sample.credits.formatted())
                .font(.subheadline.weight(.medium))
        }
        .accessibilityElement(children: .combine)
    }

    private var recordRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                keyword
                Spacer(minLength: 8)
                categoryMenu.fixedSize()
            }
            VStack(alignment: .leading, spacing: 8) {
                keyword
                categoryMenu
            }
        }
    }

    private var keyword: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: "Keyword")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(verbatim: memory.keyword)
                .font(.headline)
        }
        .accessibilityElement(children: .combine)
    }

    private var categoryMenu: some View {
        Menu {
            Picker("Category", selection: $category) {
                ForEach(MemoryCategory.allCases, id: \.self) { option in
                    option.menuLabel.tag(option)
                }
            }
        } label: {
            HStack(spacing: 6) {
                CategoryTile(category: category, size: 25)
                Text(category.title).font(.footnote.weight(.medium))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(.white.opacity(0.06), in: .capsule)
        }
        .accessibilityLabel(Text("Category"))
        .accessibilityValue(Text(category.title))
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
    }

    private var stackToggle: some View {
        Toggle("Show in Stack", isOn: $isInStack)
            .toggleStyle(.switch)
            .tint(Color(.brandCobalt))
    }

    private var openButton: some View {
        Link(destination: primaryDestination) {
            actionLabel(primaryTitle, symbol: primarySymbol)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
    }

    private func copyButton(iconOnly: Bool = false) -> some View {
        Button {
            Clipboard.copy(memory.value)
            didCopy = true
        } label: {
            actionLabel(didCopy ? "Copied" : "Copy", symbol: didCopy ? "checkmark" : "document.on.document",
                        iconOnly: iconOnly)
        }
    }

    private func shareButton(iconOnly: Bool = false) -> some View {
        ShareLink(item: memory.value) {
            actionLabel("Share", symbol: "square.and.arrow.up", iconOnly: iconOnly)
        }
    }

    @ViewBuilder
    private var tileActions: some View {
        Link(destination: primaryDestination) {
            actionTile(trailerURL == nil ? "TMDB" : primaryTitle, symbol: primarySymbol)
        }
        Button {
            Clipboard.copy(memory.value)
            didCopy = true
        } label: {
            actionTile(didCopy ? "Copied" : "Copy", symbol: didCopy ? "checkmark" : "document.on.document")
        }
        ShareLink(item: memory.value) {
            actionTile("Share", symbol: "square.and.arrow.up")
        }
    }

    @ViewBuilder
    private func actionLabel(_ title: String, symbol: String, iconOnly: Bool = false) -> some View {
        let label = Label {
            Text(verbatim: title)
        } icon: {
            Image(systemName: symbol)
        }
        if iconOnly {
            label.labelStyle(.iconOnly)
        } else {
            label.labelStyle(.titleAndIcon)
        }
    }

    private func actionTile(_ title: String, symbol: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.headline).accessibilityHidden(true)
            Text(verbatim: title).font(.caption.weight(.medium))
        }
        .foregroundStyle(Color(.folderAccent))
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(.white.opacity(0.05), in: .rect(cornerRadius: 12))
    }

    private func layoutPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.07), in: .rect(cornerRadius: 17))
    }
}
#endif
