import Cocoa
import ScreenCaptureKit

enum ThumbnailCapture {
private static var cache: [CGWindowID: (image: NSImage, capturedAt: Date)] = [:]
  private static let cacheTTL: TimeInterval = 3

  static func cached(windowID: CGWindowID) -> NSImage? {
    guard let entry = cache[windowID], Date().timeIntervalSince(entry.capturedAt) < cacheTTL
    else { return nil }
    return entry.image
  }

  static func evictStale(keeping liveIDs: Set<CGWindowID>) {
    cache = cache.filter { liveIDs.contains($0.key) }
  }

  static func capture(windowID: CGWindowID, maxSize: CGSize) -> NSImage? {
    guard
      let cgImage = CGWindowListCreateImage(
        .null,
        .optionIncludingWindow,
        windowID,
        [.boundsIgnoreFraming, .nominalResolution]
      )
    else { return nil }

    let w = CGFloat(cgImage.width)
    let h = CGFloat(cgImage.height)
    guard w > 0, h > 0 else { return nil }

    let scale = min(1, min(maxSize.width / w, maxSize.height / h))
    let targetSize = NSSize(width: w * scale, height: h * scale)

    let image = downsample(cgImage, to: targetSize)
    cache[windowID] = (image, Date())
    return image
  }

  private static func downsample(_ cgImage: CGImage, to size: NSSize) -> NSImage {
    guard size.width < CGFloat(cgImage.width) else {
      return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    let context = CGContext(
      data: nil,
      width: Int(size.width),
      height: Int(size.height),
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    context?.interpolationQuality = .medium
    context?.draw(cgImage, in: CGRect(origin: .zero, size: size))

    guard let scaledImage = context?.makeImage() else {
      return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }
    return NSImage(cgImage: scaledImage, size: size)
  }

  @available(macOS 14.0, *)
  static func captureAsync(windowID: CGWindowID, completion: @escaping (NSImage?) -> Void) {
    SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) {
      content, error in
      guard let content else {
        DispatchQueue.main.async { completion(nil) }
        return
      }

      guard let scWindow = content.windows.first(where: { $0.windowID == windowID }) else {
        DispatchQueue.main.async { completion(nil) }
        return
      }

      let filter = SCContentFilter(desktopIndependentWindow: scWindow)
      let config = SCStreamConfiguration()
      config.width = min(Int(scWindow.frame.width), 440)
      config.height = min(Int(scWindow.frame.height), 280)
      config.showsCursor = false
      config.captureResolution = .nominal

      SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) { image, _ in
        var result: NSImage?
        if let image {
          let nsImage = NSImage(
            cgImage: image, size: NSSize(width: image.width, height: image.height))
          cache[windowID] = (nsImage, Date())
          result = nsImage
        }
        DispatchQueue.main.async { completion(result) }
      }
    }
  }
}
