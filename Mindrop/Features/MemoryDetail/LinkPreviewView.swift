import MindropCore
import MindropDomain
import SwiftUI

struct LinkPreviewView: View {
    private enum ArtworkPhase {
        case loading
        case ready(CGImage)
        case unavailable

        init(image: CGImage?) {
            self = image.map(Self.ready) ?? .unavailable
        }

        var showsArtwork: Bool {
            if case .unavailable = self { return false }
            return true
        }
    }

    let card: LinkPreview.Card
    let savedValue: String
    var highlight: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.detailArtworkLoader) private var artworkLoader
    @State private var artwork: (source: LinkPreview.Card.Artwork?, phase: ArtworkPhase)

    init(card: LinkPreview.Card, savedValue: String, highlight: String? = nil) {
        self.card = card
        self.savedValue = savedValue
        self.highlight = highlight
        _artwork = State(initialValue: (card.artwork, Self.initialPhase(for: card.artwork)))
    }

    private static func initialPhase(for source: LinkPreview.Card.Artwork?) -> ArtworkPhase {
        guard let source else { return .unavailable }
        if let cached = LinkPreviewArtwork.cachedDetail(for: source) { return ArtworkPhase(image: cached) }
        return .loading
    }

    var body: some View {
        let phase = artwork.source == card.artwork ? artwork.phase : Self.initialPhase(for: card.artwork)
        return Group {
            if card.layout == .web, phase.showsArtwork, !dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .center, spacing: 12) {
                    details(showsArtwork: true)
                    thumbnail(phase)
                }
            } else {
                stacked(phase)
            }
        }
        .task(id: card.artwork) {
            guard let source = card.artwork, !Task.isCancelled else { return }
            if artworkLoader != nil || LinkPreviewArtwork.cachedDetail(for: source) == nil {
                artwork = (source, .loading)
            }
            let image = if let artworkLoader {
                await artworkLoader(source)
            } else {
                await LinkPreviewArtwork.detail(for: source)
            }
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                artwork = (source, ArtworkPhase(image: image))
            }
        }
    }

    private func stacked(_ phase: ArtworkPhase) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if phase.showsArtwork, card.layout != .web {
                hero(phase)
            }
            details(showsArtwork: phase.showsArtwork)
            if phase.showsArtwork, card.layout == .web {
                thumbnail(phase)
            }
        }
    }

    private func details(showsArtwork: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: card.domain)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
            if let title = card.title {
                HighlightedText(title, query: highlight)
                    .font(.title2.weight(.semibold))
            } else if !showsArtwork || card.layout == .web {
                HighlightedText(savedValue, query: highlight)
                    .font(.callout)
            }
            if let subtitle = card.subtitle {
                Text(verbatim: subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(card.layout == .web && !dynamicTypeSize.isAccessibilitySize ? 3 : nil)
            }
            if !showsArtwork, let duration = card.duration {
                Text(verbatim: MemoryLink.clockTime(duration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func thumbnail(_ phase: ArtworkPhase) -> some View {
        Color.clear.overlay {
            artworkContents(phase, contentMode: .fill)
        }
        .frame(width: 76, height: 76)
        .clipShape(.rect(cornerRadius: CornerRadius.inset))
        .accessibilityHidden(true)
    }

    private func hero(_ phase: ArtworkPhase) -> some View {
        Color.clear
            .aspectRatio(16.0 / 9, contentMode: .fit)
            .overlay {
                artworkContents(phase, contentMode: card.layout == .map ? .fit : .fill)
            }
            .overlay {
                if case .ready = phase, card.artwork?.showsMapPin == true {
                    Image(systemName: "mappin")
                        .font(.title.weight(.bold))
                        .foregroundStyle(.red)
                        .shadow(color: .black.opacity(0.6), radius: 2)
                        .offset(y: -12)
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if let duration = card.duration {
                    Text(verbatim: MemoryLink.clockTime(duration))
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.8), in: .rect(cornerRadius: CornerRadius.small))
                        .padding(8)
                }
            }
            .clipShape(.rect(cornerRadius: CornerRadius.inset))
            .frame(maxWidth: 680)
            .accessibilityHidden(card.duration == nil)
    }

    private func artworkContents(_ phase: ArtworkPhase, contentMode: ContentMode) -> some View {
        ZStack {
            if case .loading = phase {
                Rectangle()
                    .fill(.linearGradient(
                        colors: [.primary.opacity(0.1), .primary.opacity(0.045)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .overlay {
                        Image(systemName: card.layout == .map ? "map" : "photo")
                            .font(.title3.weight(.medium))
                            .foregroundStyle(.tertiary)
                    }
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
            if case .ready(let image) = phase {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
    }
}
