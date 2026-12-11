import CoreGraphics
import Foundation
import ImageIO
import MindropDomain
import MindropSaveUI
import Testing
import UniformTypeIdentifiers

@Suite("Shrinking a photo to keep")
struct PhotoEncodingTests {
    /// A noisy 4000 × 3000 photo with a location in its metadata, as a camera writes it.
    private func cameraPhoto() throws -> Data {
        let width = 4000, height = 3000
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        for _ in 0..<400 {
            context.setFillColor(red: .random(in: 0...1), green: .random(in: 0...1), blue: .random(in: 0...1), alpha: 1)
            context.fill(CGRect(x: .random(in: 0...3900), y: .random(in: 0...2900), width: 100, height: 100))
        }
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        let gps: [CFString: Any] = [kCGImagePropertyGPSLatitude: 40.98, kCGImagePropertyGPSLongitude: 29.02]
        CGImageDestinationAddImage(destination, image, [kCGImagePropertyGPSDictionary: gps] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    @Test("A camera photo comes out at most 1600 px, under the size limit, without its location")
    func shrinks() throws {
        let encoded = try #require(PhotoEncoding.encode(try cameraPhoto()))
        #expect(max(encoded.width, encoded.height) == MemoryPhoto.maxPixelLength)
        #expect(encoded.width * 3 == encoded.height * 4)
        #expect(encoded.data.count <= MemoryPhoto.maxByteCount)
        let source = try #require(CGImageSourceCreateWithData(encoded.data as CFData, nil))
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        #expect(properties?[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test("Not an image: nothing to keep")
    func notAnImage() {
        #expect(PhotoEncoding.encode(Data("hello".utf8)) == nil)
        #expect(PhotoEncoding.thumbnail(of: Data("hello".utf8)) == nil)
    }

    @Test("Spotlight's thumbnail is small")
    func thumbnail() throws {
        let data = try #require(PhotoEncoding.thumbnail(of: try cameraPhoto()))
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == MemoryPhoto.thumbnailPixelLength)
    }
}
