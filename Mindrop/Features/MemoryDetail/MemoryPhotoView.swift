import MindropCore
import MindropDomain
import SwiftUI

/// The photo kept with a memory, at the top of its value card as a link's picture is
/// (`DetailHero`): the parking sign, the receipt. The frame crops it; tapping it shows all
/// of it full screen, where it can be zoomed to read the small print.
struct MemoryPhotoView: View {
    let memory: Memory
    let photo: MemoryPhoto

    @Environment(\.memoryPhotos) private var photos
    @State private var image: Image?
    @State private var isShowingFullScreen = false

    var body: some View {
        Button { isShowingFullScreen = true } label: {
            DetailHero {
                if let image {
                    image
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    Rectangle()
                        .fill(.linearGradient(
                            colors: [.primary.opacity(0.1), .primary.opacity(0.045)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                        .overlay {
                            Image(systemName: "photo")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.tertiary)
                        }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if image != nil {
                    DetailHeroBadge {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                    }
                }
            }
            .contentShape(.rect(cornerRadius: CornerRadius.inset))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Photo"))
        .accessibilityHint(Text("Shows the photo full screen."))
        .task(id: photo.id) { image = await load() }
        #if os(iOS)
        .fullScreenCover(isPresented: $isShowingFullScreen) {
            if let image {
                FullScreenPhoto(image: image, aspectRatio: CGFloat(photo.width) / CGFloat(max(photo.height, 1)))
            }
        }
        #endif
    }

    private func load() async -> Image? {
        guard let data = photos?.data(for: memory) else { return nil }
        #if os(iOS)
        let decoded = await Task.detached(priority: .userInitiated) { UIImage(data: data)?.preparingForDisplay() }.value
        return decoded.map(Image.init(uiImage:))
        #else
        return NSImage(data: data).map(Image.init(nsImage:))
        #endif
    }
}

#if os(iOS)
/// The photo on black, pinched or double-tapped to zoom, and dragged around once zoomed,
/// never past its edges.
private struct FullScreenPhoto: View {
    let image: Image
    /// Width over height, to know how far the zoomed photo may move.
    let aspectRatio: CGFloat

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero

    private static let maxScale: CGFloat = 5

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            GeometryReader { geometry in
                let container = geometry.size
                let liveScale = min(max(scale * pinch, 1), Self.maxScale)
                let liveOffset = Self.clamped(
                    CGSize(width: offset.width + drag.width, height: offset.height + drag.height),
                    scale: liveScale, in: container, aspectRatio: aspectRatio
                )
                image
                    .resizable()
                    .scaledToFit()
                    .frame(width: container.width, height: container.height)
                    .scaleEffect(liveScale)
                    .offset(liveOffset)
                    .contentShape(.rect)
                    .gesture(
                        MagnifyGesture()
                            .updating($pinch) { value, state, _ in state = value.magnification }
                            .onEnded { value in
                                scale = min(max(scale * value.magnification, 1), Self.maxScale)
                                offset = Self.clamped(offset, scale: scale, in: container, aspectRatio: aspectRatio)
                            }
                            .simultaneously(with: DragGesture(minimumDistance: scale > 1 ? 0 : 10_000)
                                .updating($drag) { value, state, _ in state = value.translation }
                                .onEnded { value in
                                    offset = Self.clamped(
                                        CGSize(width: offset.width + value.translation.width,
                                               height: offset.height + value.translation.height),
                                        scale: scale, in: container, aspectRatio: aspectRatio
                                    )
                                })
                    )
                    .onTapGesture(count: 2) { location in
                        withAnimation(reduceMotion ? nil : .smooth) {
                            if scale > 1 {
                                scale = 1
                                offset = .zero
                            } else {
                                // Zooms in on where the tap landed.
                                scale = 2.5
                                let towards = CGSize(
                                    width: (container.width / 2 - location.x) * (scale - 1),
                                    height: (container.height / 2 - location.y) * (scale - 1)
                                )
                                offset = Self.clamped(towards, scale: scale, in: container, aspectRatio: aspectRatio)
                            }
                        }
                    }
                    .accessibilityLabel(Text("Photo"))
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .frame(width: 24, height: 24)
            }
                .buttonStyle(.glass)
                .accessibilityLabel(Text("Close"))
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding()
        }
        .preferredColorScheme(.dark)
    }

    /// Keeps the zoomed photo covering the screen where it can: it moves at most until
    /// an edge of the photo meets the edge of the screen, and not at all along a side it
    /// doesn't fill.
    static func clamped(_ offset: CGSize, scale: CGFloat, in container: CGSize, aspectRatio: CGFloat) -> CGSize {
        guard container.width > 0, container.height > 0, aspectRatio > 0 else { return .zero }
        let fitted = container.width / container.height > aspectRatio
            ? CGSize(width: container.height * aspectRatio, height: container.height)
            : CGSize(width: container.width, height: container.width / aspectRatio)
        let limitX = max((fitted.width * scale - container.width) / 2, 0)
        let limitY = max((fitted.height * scale - container.height) / 2, 0)
        return CGSize(
            width: min(max(offset.width, -limitX), limitX),
            height: min(max(offset.height, -limitY), limitY)
        )
    }
}
#endif
