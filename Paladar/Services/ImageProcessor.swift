import Foundation
import ImageIO
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Handles image decoding, cached thumbnail downsampling, and JPEG compression outside SwiftUI views.
enum ImageProcessor {
    #if canImport(UIKit)
    @MainActor
    private static let thumbnailCache: NSCache<NSNumber, UIImage> = {
        let cache = NSCache<NSNumber, UIImage>()
        cache.countLimit = 200
        return cache
    }()
    #endif

    static func swiftUIImage(from data: Data?) -> Image? {
        guard let data else { return nil }
        #if canImport(UIKit)
        guard let uiImage = UIImage(data: data) else { return nil }
        return Image(uiImage: uiImage)
        #else
        return nil
        #endif
    }

    /// Downsamples and caches image data using ImageIO to keep list scrolling smooth.
    @MainActor
    static func thumbnailImage(from data: Data?, maxPixelSize: CGFloat = 140) -> Image? {
        guard let data else { return nil }
        #if canImport(UIKit)
        let cacheKey = NSNumber(value: data.hashValue)
        if let cached = thumbnailCache.object(forKey: cacheKey) {
            return Image(uiImage: cached)
        }
        guard let cgImage = downsampleCGImage(from: data, maxPixelSize: maxPixelSize) else {
            return nil
        }
        let uiImage = UIImage(cgImage: cgImage)
        thumbnailCache.setObject(uiImage, forKey: cacheKey)
        return Image(uiImage: uiImage)
        #else
        return nil
        #endif
    }

    /// Maximum allowed raw image payload (25 MB) to prevent memory exhaustion.
    nonisolated static let maxInputByteSize = 25 * 1024 * 1024

    nonisolated static func compressJPEG(_ data: Data, maxDimension: CGFloat = 1200, quality: CGFloat = 0.72) -> Data? {
        guard !data.isEmpty, data.count <= maxInputByteSize else {
            return nil
        }
        #if canImport(UIKit)
        guard let cgImage = downsampleCGImage(from: data, maxPixelSize: maxDimension) else {
            return nil
        }
        return UIImage(cgImage: cgImage).jpegData(compressionQuality: quality)
        #else
        return nil
        #endif
    }

    private nonisolated static func downsampleCGImage(from data: Data, maxPixelSize: CGFloat) -> CGImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary)
    }
}
