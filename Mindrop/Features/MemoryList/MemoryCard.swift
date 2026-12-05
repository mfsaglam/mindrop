import MindropCore
import MindropDomain
import SwiftUI

/// A memory in the grid. Folder cards with artwork place compact text over the image.
struct MemoryCard: View {
    let memory: Memory
    /// The category's symbol beside the keyword, when no section heading names it.
    let showsCategory: Bool
    /// The search in progress, whose words are marked in the keyword and value.
    var query: String = ""
    /// A checkmark is shown when the card is in selection mode.
    var isSelected: Bool?
    var showsArtwork = false

    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedArtwork: (source: LinkPreviewArtwork.StoredArtwork, image: CGImage?)?
    @ScaledMetric(relativeTo: .headline) private var folderCardHeight: CGFloat = 132
    @ScaledMetric(relativeTo: .body) private var selectionMarkSpace: CGFloat = 26

    var body: some View {
        let source = showsArtwork ? LinkPreviewArtwork.storedArtwork(for: memory) : nil
        let image = source.flatMap { source in
            loadedArtwork?.source == source ? loadedArtwork?.image : LinkPreviewArtwork.cachedDetail(for: source)
        }
        let hasArtwork = image != nil
        Group {
            if showsArtwork {
                folderCard(image)
            } else {
                labels()
                    .padding(14)
                    .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
            }
        }
        .memoryCellSurface(opacity: showsArtwork ? 0.72 : 1)
        .overlay(alignment: .topTrailing) {
            if let isSelected {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.body.weight(.medium))
                    .foregroundStyle(hasArtwork ? Color.white : (isSelected ? Color(.folderAccent) : .secondary))
                    .shadow(color: hasArtwork ? .black.opacity(0.6) : .clear, radius: 2)
                    .padding(14)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .task(id: source) {
            guard !Task.isCancelled else { return }
            guard let source else {
                loadedArtwork = nil
                return
            }
            let image = await LinkPreviewArtwork.detail(for: source)
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                loadedArtwork = (source, image)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func folderCard(_ image: CGImage?) -> some View {
        let foreground: Color = image == nil ? .primary : .white
        return VStack(alignment: .leading, spacing: 8) {
            if showsCategory || memory.isSensitive {
                HStack(spacing: 6) {
                    if showsCategory, let category = memory.category?.category {
                        Image(systemName: category.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(category.tint)
                            .padding(7)
                            .background(.black.opacity(image == nil ? 0 : 0.42), in: .circle)
                            .accessibilityLabel(Text(category.title))
                    }
                    if memory.isSensitive {
                        SensitiveBadge()
                    }
                }
                .padding(.trailing, isSelected == nil ? 0 : selectionMarkSpace)
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 4) {
                if memory.hasKeyword {
                    HighlightedText(memory.keyword, query: query, highlightsBackground: image == nil)
                        .font(.caption.weight(.medium))
                        // The system's secondary level, which Increase Contrast strengthens; over
                        // artwork, brighter white, which the gradient and shadow keep legible.
                        .foregroundStyle(image == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white.opacity(0.8)))
                        .lineLimit(1)
                }
                Group {
                    if sensitiveAccess.canShow(memory) {
                        HighlightedText(folderDisplayValue, query: query, highlightsBackground: image == nil)
                    } else {
                        HiddenValue()
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(foreground)
                .lineLimit(2)

                if let expiry = ExpiryText(memory: memory) {
                    expiry.font(.caption).foregroundStyle(image == nil ? Color.orange : .white)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: folderCardHeight, alignment: .bottomLeading)
        .background {
            if let image {
                Color.clear
                    .overlay { Image(decorative: image, scale: 1).resizable().scaledToFill() }
                    .overlay {
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0.18),
                            .init(color: .black.opacity(0.7), location: 0.76),
                            .init(color: .black.opacity(0.86), location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                    }
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
    }

    private var folderDisplayValue: String {
        if case .matched(let title, _) = memory.media {
            return title.name
        }
        if let url = ValueDetector.webAddress(in: memory.value),
           let title = LinkPreview.storedPreview(for: memory, url: url)?.card?.title {
            return title
        }
        return memory.value
    }

    private func labels() -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if showsCategory, let category = memory.category?.category {
                    Image(systemName: category.symbolName)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(category.tint)
                        .accessibilityLabel(Text(category.title))
                }
                if memory.hasKeyword {
                    HighlightedText(memory.keyword, query: query)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if memory.isSensitive {
                    SensitiveBadge()
                }
            }
            .font(.footnote.weight(.medium))
            .padding(.trailing, isSelected == nil ? 0 : selectionMarkSpace)

            Spacer(minLength: 0)

            Group {
                if sensitiveAccess.canShow(memory) {
                    HighlightedText(memory.value, query: query)
                } else {
                    HiddenValue()
                }
            }
            .font(.headline)
            .lineLimit(3)
            .multilineTextAlignment(.leading)

            if let expiry = ExpiryText(memory: memory) {
                expiry
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .foregroundStyle(.primary)
    }
}
