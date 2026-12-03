import MindropCore
import MindropDomain
import SwiftUI

struct MediaTitleRow: View {
    let title: MemoryMedia.Title
    var details: MemoryMedia.Details?
    var highlight: String?

    var body: some View {
        HStack(spacing: 12) {
            if let url = title.posterURL {
                MediaPoster(source: .thumbnail(url), kind: title.id.kind)
                    .frame(width: 44, height: 66)
                    .clipShape(.rect(cornerRadius: CornerRadius.small))
                    .id(url)
                    .accessibilityHidden(true)
            }
            MediaCaption(title: title, details: details, highlight: highlight)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }
}

struct MediaCaption: View {
    let title: MemoryMedia.Title
    let details: MemoryMedia.Details?
    let highlight: String?
    var prominent = false

    @Environment(\.detailArtworkLoader) private var artworkLoader
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedLogo: (source: LinkPreviewArtwork.Source, image: CGImage?)?

    var body: some View {
        let source = prominent ? title.logoURL.map(LinkPreviewArtwork.Source.thumbnail) : nil
        let logoResult: CGImage?? = source.flatMap { source in
            if let loadedLogo, loadedLogo.source == source { return .some(loadedLogo.image) }
            return artworkLoader == nil ? LinkPreviewArtwork.cachedDetail(for: source) : nil
        }
        let logo = logoResult ?? nil
        let checkingDisk = source != nil && artworkLoader == nil && logoResult == nil
        VStack(alignment: .leading, spacing: 4) {
            if let logo {
                Image(decorative: logo, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 240, maxHeight: 76, alignment: .leading)
                    .accessibilityRepresentation {
                        Text(verbatim: title.name)
                    }
                    .transition(.opacity)
            } else {
                HighlightedText(title.formattedName, query: highlight)
                    .font(prominent ? .largeTitle.bold() : .headline)
                    .opacity(checkingDisk ? 0 : 1)
                    .accessibilityHidden(checkingDisk)
                    .transition(.opacity)
            }
            HStack(spacing: 6) {
                if logo != nil, let year = title.year {
                    Text(verbatim: String(year))
                    Text(verbatim: "·").accessibilityHidden(true)
                }
                summary
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: source) {
            guard let source else { return }
            let image: CGImage?
            if let artworkLoader {
                image = await artworkLoader(source)
            } else {
                guard LinkPreviewArtwork.cachedDetail(for: source) == nil else { return }
                let saved = await LinkPreviewArtwork.cachedDiskDetail(for: source)
                guard !Task.isCancelled else { return }
                if let saved {
                    loadedLogo = (source, saved)
                    return
                }
                loadedLogo = (source, nil)
                image = await LinkPreviewArtwork.detail(for: source)
            }
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                loadedLogo = (source, image)
            }
        }
    }

    private var summary: some View {
        switch details {
        case .movie(minutes: let minutes?): Text("\(minutes) min")
        case .series(episodes: 1): Text("1 episode")
        case .series(episodes: let episodes?): Text("\(episodes) episodes")
        default: title.id.kind == .movie ? Text("Movie") : Text("TV Series")
        }
    }
}

private struct MediaPoster: View {
    let source: LinkPreviewArtwork.Source
    let kind: MemoryMedia.Kind
    @State private var image: CGImage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.detailArtworkLoader) private var artworkLoader

    init(source: LinkPreviewArtwork.Source, kind: MemoryMedia.Kind) {
        self.source = source
        self.kind = kind
        _image = State(initialValue: LinkPreviewArtwork.cachedDetail(for: source) ?? nil)
    }

    var body: some View {
        Rectangle()
            .fill(.quaternary)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    Image(systemName: kind == .movie ? "film" : "tv")
                        .foregroundStyle(.secondary)
                }
            }
            .task {
                guard image == nil else { return }
                let loaded = if let artworkLoader {
                    await artworkLoader(source)
                } else {
                    await LinkPreviewArtwork.detail(for: source)
                }
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { image = loaded }
            }
    }
}
