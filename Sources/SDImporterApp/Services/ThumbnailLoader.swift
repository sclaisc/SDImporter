import AppKit
import AVFoundation
import Foundation
import ImageIO
import SDImporterCore

public final class ThumbnailLoader {
    public static let shared = ThumbnailLoader()

    private let cache = NSCache<NSURL, NSImage>()

    private init() {
        cache.countLimit = 40
    }

    public func loadThumbnail(for url: URL, kind: MediaKind?, maxPixelSize: CGFloat = 240) -> NSImage? {
        if let cached = cache.object(forKey: url as NSURL) {
            return cached
        }

        let resolvedKind = kind ?? MediaKind.classify(extension: url.pathExtension)
        let image: NSImage?

        switch resolvedKind {
        case .video:
            image = loadVideoThumbnail(for: url, maxPixelSize: maxPixelSize)
        case .raw, .still, .none:
            image = loadImageThumbnail(for: url, maxPixelSize: maxPixelSize)
        }

        if let image {
            cache.setObject(image, forKey: url as NSURL)
        }
        return image
    }

    private func loadImageThumbnail(for url: URL, maxPixelSize: CGFloat) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelSize)
        ]

        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    private func loadVideoThumbnail(for url: URL, maxPixelSize: CGFloat) -> NSImage? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxPixelSize, height: maxPixelSize)

        let time = CMTime(seconds: 0.1, preferredTimescale: 600)
        guard let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) else {
            return nil
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    public func clearCache() {
        cache.removeAllObjects()
    }
}
