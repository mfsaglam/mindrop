#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

#Preview("Memory Detail Artwork") {
    MemoryDetailArtworkPreview()
        .preferredColorScheme(.dark)
}

struct MemoryDetailArtworkPreview: View {
    enum Sample: String, CaseIterable, Identifiable {
        case youtube = "YouTube"
        case movie = "Movie backdrop"
        case series = "TV backdrop"
        case app = "App icon"
        case website = "Website"
        case map = "Apple Maps"

        var id: Self { self }

        var size: CGSize {
            switch self {
            case .youtube: CGSize(width: 1280, height: 720)
            case .movie: CGSize(width: 600, height: 900)
            case .series: CGSize(width: 400, height: 640)
            case .app: CGSize(width: 512, height: 512)
            case .website: CGSize(width: 1200, height: 630)
            case .map: CGSize(width: 640, height: 360)
            }
        }

        var title: String {
            switch self {
            case .youtube: "A Morning Above the Clouds"
            case .movie: "Jack Reacher: Never Go Back"
            case .series: "Fringe"
            case .app: "Orbit Notes"
            case .website: "Field Notes from the Coast"
            case .map: "Golden Gate Park"
            }
        }

        var url: URL {
            switch self {
            case .youtube: URL(string: "https://www.youtube.com/watch?v=previewdemo")!
            case .movie: URL(string: "https://www.themoviedb.org/movie/343611")!
            case .series: URL(string: "https://www.themoviedb.org/tv/1705")!
            case .app: URL(string: "https://apps.apple.com/app/id123456789")!
            case .website: URL(string: "https://example.com/field-notes")!
            case .map: URL(string: "https://maps.apple.com/place?coordinate=37.7694,-122.4862&name=Golden%20Gate%20Park")!
            }
        }

        var mediaTitle: MemoryMedia.Title? {
            switch self {
            case .movie:
                .init(kind: .movie, tmdbID: 343611, name: title, year: 2016,
                      posterURL: URL(string: "https://image.tmdb.org/t/p/w342/cOg3UT2NYWHZxp41vpxAnVCOC4M.jpg"),
                      backdropURL: URL(string: "https://image.tmdb.org/t/p/w1280/4ynQYtSEuU5hyipcGkfD6ncwtwz.jpg"),
                      logoURL: URL(string: "https://image.tmdb.org/t/p/w500/rlElIaXpRMRP7lR3skjIrhLZ5mq.png"))
            case .series:
                .init(kind: .series, tmdbID: 1705, name: title, year: 2008,
                      posterURL: URL(string: "https://image.tmdb.org/t/p/w342/sY9hg5dLJ93RJOyKEiu1nAtBRND.jpg"),
                      backdropURL: URL(string: "https://image.tmdb.org/t/p/w1280/cyieN1P9Xo5SvLasSUT7SaAAzfy.jpg"))
            default:
                nil
            }
        }

        var source: MemoryLinkPreview.Card.Artwork {
            if self == .map { return .map(url: url, latitude: 37.7694, longitude: -122.4862) }
            return .thumbnail(URL(string: "https://example.com/preview-artwork/\(self).png")!)
        }

        var card: MemoryLinkPreview.Card {
            switch self {
            case .youtube:
                .init(layout: .video, domain: "YouTube", title: title, subtitle: "Cloudline Studio",
                      artwork: source, duration: 824)
            case .app:
                .init(layout: .web, domain: "App Store", title: title, subtitle: "Notes and lists for everyday ideas",
                      artwork: source)
            case .map:
                .init(layout: .map, domain: "Apple Maps", title: title, subtitle: "San Francisco, California",
                      artwork: source)
            default:
                .init(layout: .web, domain: url.host() ?? "example.com", title: title,
                      subtitle: self == .website ? "A weekend guide to the Pacific coast" : nil,
                      artwork: source)
            }
        }

        var palette: (Color, Color, String) {
            switch self {
            case .youtube: (.blue, .orange, "cloud.sun.fill")
            case .movie: (.indigo, .orange, "mountain.2.fill")
            case .series: (.purple, .cyan, "tram.fill")
            case .app: (.blue, .purple, "note.text")
            case .website: (.teal, .blue, "water.waves")
            case .map: (.green, .mint, "map")
            }
        }
    }

    private enum ArtworkState: String, CaseIterable, Identifiable {
        case ready = "Ready"
        case delayed = "Delayed"
        case missing = "Missing"
        case posterFallback = "Poster fallback"

        var id: Self { self }
    }

    private let fixtures = Result { try Self.makeFixtures() }
    @State private var sample: Sample = .movie
    @State private var artworkState: ArtworkState = .ready
    @State private var resolution = 1
    @State private var replay = 0

    var body: some View {
        VStack(spacing: 0) {
            switch fixtures {
            case .success(let fixtures):
                if let id = fixtures.ids[sample] {
                    NavigationStack {
                        MemoryDetailView(repository: fixtures.repository, memoryID: id)
                    }
                    .environment(\.detailArtworkLoader, loadArtwork)
                    .id(PreviewIdentity(sample: sample, artworkState: artworkState,
                                        resolution: resolution, replay: replay))
                }
            case .failure(let error):
                ContentUnavailableView("Preview setup failed", systemImage: "exclamationmark.triangle",
                                       description: Text(error.localizedDescription))
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Picker("Scenario", selection: $sample) {
                    ForEach(Sample.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Resolution", selection: $resolution) {
                    ForEach([1, 2, 4, 8], id: \.self) { divisor in
                        Text(pixelSize(for: divisor)).tag(divisor)
                    }
                }
                HStack {
                    Picker("Artwork", selection: $artworkState) {
                        ForEach(ArtworkState.allCases.filter { $0 != .posterFallback || sample.mediaTitle != nil }) {
                            Text($0.rawValue).tag($0)
                        }
                    }
                    Button("Replay") { replay += 1 }
                        .buttonStyle(.bordered)
                }
            }
            .pickerStyle(.menu)
            .padding()
            .onChange(of: sample) {
                if sample.mediaTitle == nil, artworkState == .posterFallback { artworkState = .ready }
            }
        }
    }

    private struct PreviewIdentity: Hashable {
        let sample: Sample
        let artworkState: ArtworkState
        let resolution: Int
        let replay: Int
    }

    private func pixelSize(for divisor: Int) -> String {
        if sample.mediaTitle != nil {
            return divisor == 1 ? "Full resolution" : "1/\(divisor) scale"
        }
        return "\(Int(sample.size.width) / divisor) × \(Int(sample.size.height) / divisor) px"
    }

    private func loadArtwork(_ source: LinkPreviewArtwork.Source) async -> CGImage? {
        let sample = sample
        let divisor = resolution
        let artworkState = artworkState
        guard artworkState != .missing else { return nil }
        if artworkState == .delayed {
            try? await Task.sleep(for: .seconds(1))
        }
        guard !Task.isCancelled else { return nil }
        if let media = sample.mediaTitle, case .thumbnail(let url) = source {
            guard url == media.posterURL || url == media.logoURL
                    || (url == media.backdropURL && artworkState != .posterFallback),
                  let image = await LinkPreviewArtwork.detail(for: source) else { return nil }
            guard divisor > 1 else { return image }
            let width = max(1, image.width / divisor)
            let height = max(1, image.height / divisor)
            guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context.makeImage()
        }
        guard source == sample.source else { return nil }
        let renderer = ImageRenderer(content: sampleImage(sample))
        renderer.scale = 1 / CGFloat(divisor)
        return renderer.cgImage
    }

    private func sampleImage(_ sample: Sample) -> some View {
        let (start, end, symbol) = sample.palette
        return ZStack {
            LinearGradient(colors: [start, end, .black],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            if sample == .map {
                Canvas { context, size in
                    context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.84, green: 0.87, blue: 0.79)))
                    for x in stride(from: 0.0, to: size.width, by: 28) {
                        let road = CGRect(x: x, y: 0, width: 5, height: size.height)
                        context.fill(Path(road), with: .color(.white))
                    }
                    for y in stride(from: 0.0, to: size.height, by: 28) {
                        let road = CGRect(x: 0, y: y, width: size.width, height: 5)
                        context.fill(Path(road), with: .color(.white))
                    }
                    let park = CGRect(x: size.width * 0.15, y: size.height * 0.35,
                                      width: size.width * 0.7, height: size.height * 0.3)
                    context.fill(Path(roundedRect: park, cornerRadius: 14), with: .color(.green.opacity(0.5)))
                }
            } else {
                Image(systemName: symbol)
                    .font(.system(size: min(sample.size.width, sample.size.height) * 0.36, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .frame(width: sample.size.width, height: sample.size.height)
    }

    private static func makeFixtures() throws -> (repository: MemoryRepository, ids: [Sample: UUID]) {
        let now = Date.now
        let memories = Sample.allCases.map { sample in
            Memory(keyword: sample.title, value: sample.url.absoluteString, createdAt: now, updatedAt: now)
        }
        let repository = MemoryRepository(
            store: InMemoryMemoryStore(memories),
            synchronizer: SpotlightSynchronizer(indexer: PreviewIndexer(), stateStore: InMemorySpotlightSyncStateStore())
        )
        try repository.load()

        var ids: [Sample: UUID] = [:]
        for (sample, memory) in zip(Sample.allCases, memories) {
            ids[sample] = memory.id
            try repository.saveLinkPreview(.init(destination: sample.url, card: sample.card), for: memory)
            if let title = sample.mediaTitle {
                try repository.saveMedia(.matched(title, details: sample == .movie ? .movie(minutes: 113) : .series(episodes: 100)),
                                         for: memory)
            }
        }
        return (repository, ids)
    }
}

struct PreviewIndexer: SpotlightIndexing {
    func index(_ items: [SpotlightAttributes]) async throws {}
    func remove(ids: [UUID]) async throws {}
    func removeAll() async throws {}
    func indexedItems() async throws -> [String: String] { [:] }
}
#endif
