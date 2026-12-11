#if os(iOS) || os(macOS)
import Foundation
import ImageIO
import MindropDomain
import UniformTypeIdentifiers

/// Shrinks a shared or chosen photo to what Mindrop keeps: at most
/// `MemoryPhoto.maxPixelLength` on its longest side, HEIC where the device can write it,
/// otherwise JPEG, and under `MemoryPhoto.maxByteCount`. Only the pixels are kept: the
/// location and camera details in the original's metadata are dropped.
public enum PhotoEncoding {
    /// Nil when the data is not an image, or cannot be brought under the size limit.
    public static func encode(_ data: Data) -> EncodedPhoto? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        // Smaller and plainer until it fits; a photo of a sign stays readable at 900 px.
        let attempts: [(length: Int, quality: Double)] = [
            (MemoryPhoto.maxPixelLength, 0.7), (1200, 0.6), (900, 0.5),
        ]
        for attempt in attempts {
            guard let image = image(from: source, maxPixelLength: attempt.length) else { return nil }
            for type in [UTType.heic, .jpeg] {
                if let encoded = encode(image, as: type, quality: attempt.quality), encoded.count <= MemoryPhoto.maxByteCount {
                    return EncodedPhoto(data: encoded, width: image.width, height: image.height)
                }
            }
        }
        return nil
    }

    /// A small JPEG of the photo, for Spotlight's thumbnail.
    public static func thumbnail(of data: Data, maxPixelLength: Int = MemoryPhoto.thumbnailPixelLength) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = image(from: source, maxPixelLength: maxPixelLength)
        else { return nil }
        return encode(image, as: .jpeg, quality: 0.7)
    }

    private static func image(from source: CGImageSource, maxPixelLength: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelLength,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func encode(_ image: CGImage, as type: UTType, quality: Double) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
#endif
