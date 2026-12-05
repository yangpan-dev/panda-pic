import Foundation
import ImageIO
import UniformTypeIdentifiers

actor GIFAnimation {
    struct Frame: Sendable {
        let image: CGImage
        let duration: TimeInterval
    }

    nonisolated let firstFrame: Frame
    nonisolated let frameCount: Int
    nonisolated let playCount: Int
    private let source: CGImageSource

    init?(source: CGImageSource, firstImage: CGImage) {
        guard CGImageSourceGetType(source) as String? == UTType.gif.identifier else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return nil }

        let properties = CGImageSourceCopyProperties(source, nil) as? [CFString: Any]
        let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        // ImageIO reports total plays (including the initial play), with zero for infinite playback.
        playCount = gif?[kCGImagePropertyGIFLoopCount] as? Int ?? 1
        frameCount = count
        firstFrame = Frame(image: firstImage, duration: Self.duration(in: source, at: 0))
        self.source = source
    }

    func frame(at index: Int) -> Frame? {
        guard !Task.isCancelled else { return nil }
        if index == 0 { return firstFrame }
        let options = [kCGImageSourceShouldCache: false, kCGImageSourceShouldCacheImmediately: true]
        guard let image = CGImageSourceCreateImageAtIndex(source, index, options as CFDictionary) else { return nil }
        return Frame(image: image, duration: Self.duration(in: source, at: index))
    }

    private static func duration(in source: CGImageSource, at index: Int) -> TimeInterval {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        let delay = gif?[kCGImagePropertyGIFUnclampedDelayTime] as? TimeInterval
            ?? gif?[kCGImagePropertyGIFDelayTime] as? TimeInterval
            ?? 0.1
        return delay.isFinite && delay >= 0.02 ? delay : 0.1
    }
}
