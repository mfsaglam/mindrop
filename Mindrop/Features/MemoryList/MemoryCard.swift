import MindropCore
import MindropDomain
import MindropFeatures
import SwiftUI

/// A memory in the grid, in the Home Screen widget's mosaic language: the category's symbol
/// and a small cobalt keyword above the value, whose size follows the card's width. Cards
/// with artwork place the text over the picture.
struct MemoryCard: View {
    let memory: Memory
    let width: MemoryMosaic.Width
    /// The search in progress, whose words are marked in the keyword and value.
    var query: String = ""
    /// A checkmark is shown when the card is in selection mode.
    var isSelected: Bool?
    var showsArtwork = false
    /// Room in the top trailing corner for a `MemoryCardCopyButton` laid over the card.
    var reservesCorner = false
    /// The card takes a whole row, as in the Stack: its header has room for the category's
    /// symbol even when the value is short.
    var spansRow = false

    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedArtwork: (source: LinkPreviewArtwork.StoredArtwork, image: CGImage?)?
    @ScaledMetric(relativeTo: .title) private var minimumHeight: CGFloat = 92
    /// What the selection checkmark or the copy button takes from the header's end.
    @ScaledMetric(relativeTo: .body) private var cornerSpace: CGFloat = 28

    /// The width the mosaic gives `memory`'s card.
    static func mosaicWidth(for memory: Memory, showsArtwork: Bool, canShow: Bool) -> MemoryMosaic.Width {
        MemoryMosaic.Width(
            value: MemoryCardText(memory: memory).value,
            isHidden: !canShow,
            hasArtwork: showsArtwork && LinkPreviewArtwork.storedArtwork(for: memory) != nil
        )
    }

    var body: some View {
        let source = showsArtwork ? LinkPreviewArtwork.storedArtwork(for: memory) : nil
        let image = source.flatMap { source in
            loadedArtwork?.source == source ? loadedArtwork?.image : LinkPreviewArtwork.cachedDetail(for: source)
        }
        let onArtwork = image != nil
        VStack(alignment: .leading, spacing: 6) {
            header(onArtwork: onArtwork)
            Spacer(minLength: 0)
            content(onArtwork: onArtwork)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: minimumHeight, maxHeight: .infinity, alignment: .topLeading)
        .background { artwork(image) }
        .memoryCellSurface()
        .overlay(alignment: .topTrailing) {
            if let isSelected {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.body.weight(.medium))
                    .foregroundStyle(onArtwork ? Color.white : (isSelected ? Color(.folderAccent) : .secondary))
                    .shadow(color: onArtwork ? .black.opacity(0.6) : .clear, radius: 2)
                    .padding(12)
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

    /// The category's symbol, the keyword and the sensitive badge. No symbol for Other or a
    /// memory without a category, where it would say nothing, nor on a short mosaic card,
    /// where the keyword needs the room beside the corner button.
    private func header(onArtwork: Bool) -> some View {
        HStack(spacing: 6) {
            if width != .short || spansRow, let category = memory.category?.category, category != .other {
                Image(systemName: category.symbolName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(category.tint)
                    .padding(onArtwork ? 5 : 0)
                    .background(.black.opacity(onArtwork ? 0.42 : 0), in: .circle)
                    .accessibilityLabel(Text(category.title))
            }
            if memory.hasKeyword {
                HighlightedText(memory.keyword, query: query, highlightsBackground: !onArtwork)
                    .font(.footnote.weight(.semibold))
                    // The widget's keyword cobalt; over artwork, white, which the gradient and
                    // shadow keep legible.
                    .foregroundStyle(onArtwork ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(Color(.stackWidgetAccent)))
                    .lineLimit(1)
            }
            if memory.isSensitive {
                SensitiveBadge()
                    .font(.footnote)
            }
            Spacer(minLength: 0)
        }
        .padding(.trailing, isSelected != nil || reservesCorner ? cornerSpace : 0)
    }

    @ViewBuilder
    private func content(onArtwork: Bool) -> some View {
        let canShow = sensitiveAccess.canShow(memory)
        let text = MemoryCardText(memory: memory)
        VStack(alignment: .leading, spacing: 2) {
            if canShow, let site = text.site {
                Text(site)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(onArtwork ? AnyShapeStyle(.white.opacity(0.8)) : AnyShapeStyle(.secondary))
                    .lineLimit(1)
            }
            Group {
                if canShow {
                    HighlightedText(text.value, query: query, highlightsBackground: !onArtwork)
                        .foregroundStyle(onArtwork ? Color.white : .primary)
                } else {
                    HiddenValue()
                        .foregroundStyle(.secondary)
                }
            }
            .font(valueFont)
            .monospacedDigit()
            .lineLimit(valueLineLimit)
            .minimumScaleFactor(width == .short ? 0.6 : 0.85)

            if let expiry = ExpiryText(memory: memory, isCompact: width == .short && !spansRow) {
                expiry
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(onArtwork ? Color.white : .orange)
            }
        }
    }

    /// Large for a short code, smaller as the value grows, like the widget's tiles.
    private var valueFont: Font {
        switch width {
        case .short: .title.bold()
        case .medium: .title3.bold()
        case .long: .body.weight(.semibold)
        }
    }

    private var valueLineLimit: Int {
        switch width {
        case .short: 1
        case .medium: 2
        case .long: 3
        }
    }

    @ViewBuilder
    private func artwork(_ image: CGImage?) -> some View {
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

/// Copies a card's value from its top trailing corner, without opening the memory, under
/// the same rules as Copy in its menu. Laid over the card, outside the card's `Menu`, which
/// would otherwise take the tap. VoiceOver gets a Copy action on the card instead.
struct MemoryCardCopyButton: View {
    let memory: Memory
    /// Over artwork the circle is dark, like the category symbol's there.
    var onArtwork = false

    @State private var copyCount = 0
    @State private var isCopied = false
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 28

    var body: some View {
        Button {
            Clipboard.copy(memory)
            copyCount += 1
            isCopied = true
        } label: {
            Image(systemName: isCopied ? "checkmark" : "document.on.document")
                .font(.caption.weight(.semibold))
                .foregroundStyle(onArtwork ? AnyShapeStyle(.white) : AnyShapeStyle(Color(.stackWidgetAccent)))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: diameter, height: diameter)
                .background(
                    onArtwork ? AnyShapeStyle(.black.opacity(0.42)) : AnyShapeStyle(Color(.stackWidgetAccent).opacity(0.16)),
                    in: .circle
                )
                // A 44-point target around the smaller circle.
                .frame(width: max(44, diameter), height: max(44, diameter))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: copyCount)
        .task(id: copyCount) {
            guard copyCount > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            isCopied = false
        }
        .accessibilityHidden(true)
    }
}

/// What a card shows for a memory: a film's title; a page's title, or its name from the
/// address, under the site; otherwise the value itself.
struct MemoryCardText {
    let value: String
    /// The site a link goes to, shown above its title.
    let site: String?

    init(memory: Memory) {
        if case .matched(let title, _) = memory.media {
            value = title.name
            site = nil
        } else if let url = ValueDetector.webAddress(in: memory.value), let label = LinkLabel(url: url) {
            if let title = LinkPreview.storedPreview(for: memory, url: url)?.card?.title, !title.isEmpty {
                value = title
                site = label.site
            } else if let page = label.page {
                value = page
                site = label.site
            } else {
                value = label.site
                site = nil
            }
        } else {
            value = memory.value
            site = nil
        }
    }
}
