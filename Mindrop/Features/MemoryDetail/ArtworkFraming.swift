import CoreGraphics
import Vision

@MainActor
enum ArtworkFraming {
    private static let focusCache = LinkPreviewCache<CGPoint?>(
        countLimit: 64, retention: { _ in .seconds(3600) }
    )

    static func cachedFocus(for key: String) -> CGPoint? {
        focusCache.cachedValue(for: key) ?? nil
    }

    static func focus(for image: CGImage, cacheKey: String?) async -> CGPoint? {
        guard let cacheKey else { return await detectFocus(in: image) }
        return await focusCache.load(for: cacheKey) { await detectFocus(in: image) }
    }

    nonisolated private static func detectFocus(in image: CGImage) async -> CGPoint? {
        let faces = (try? await DetectFaceRectanglesRequest().perform(on: image)) ?? []
        let boxes = faces.map { $0.boundingBox.cgRect }
        if let largest = boxes.max(by: { area($0) < area($1) }) {
            let prominentFaces = boxes.filter { area($0) >= area(largest) * 0.45 }
            return center(fromVision: prominentFaces.reduce(largest) { $0.union($1) })
        }

        guard !Task.isCancelled,
              let saliency = try? await GenerateAttentionBasedSaliencyImageRequest().perform(on: image),
              let subject = saliency.salientObjects.map({ $0.boundingBox.cgRect }).max(by: { area($0) < area($1) })
        else { return nil }
        return center(fromVision: subject)
    }

    nonisolated private static func area(_ rect: CGRect) -> CGFloat {
        rect.width * rect.height
    }

    nonisolated private static func center(fromVision rect: CGRect) -> CGPoint {
        CGPoint(x: rect.midX, y: 1 - rect.midY)
    }

    nonisolated static func imageFrame(
        imageSize: CGSize, viewport: CGSize, focus: CGPoint?, isBackdrop: Bool
    ) -> CGRect {
        let scale = max(viewport.width / imageSize.width, viewport.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        let overflowX = max(0, width - viewport.width)
        let overflowY = max(0, height - viewport.height)
        let x = focus.map { $0.x * width - viewport.width / 2 } ?? overflowX / 2
        let y: CGFloat
        if let focus, isBackdrop || focus.y * height > viewport.height * 0.55 {
            y = focus.y * height - viewport.height * 0.42
        } else {
            y = isBackdrop ? overflowY / 2 : 0
        }
        return CGRect(x: -min(max(0, x), overflowX), y: -min(max(0, y), overflowY),
                      width: width, height: height)
    }
}
