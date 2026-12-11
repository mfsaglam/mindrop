import SwiftUI

/// The picture at the top of a detail screen's value card: a link's artwork or a memory's
/// photo, in one frame so both read the same way. 16:9, the inset corner radius, no wider
/// than a readable column; what it holds fills it.
struct DetailHero<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        Color.clear
            .aspectRatio(16.0 / 9, contentMode: .fit)
            .overlay { content }
            .clipShape(.rect(cornerRadius: CornerRadius.inset))
            .frame(maxWidth: 680)
    }
}

/// A small dark label in a hero's corner: a video's length, a photo's "see all of it".
struct DetailHeroBadge<Label: View>: View {
    @ViewBuilder let label: Label

    var body: some View {
        label
            .font(.caption.monospacedDigit().weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.black.opacity(0.8), in: .rect(cornerRadius: CornerRadius.small))
            .padding(8)
    }
}
