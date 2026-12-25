import Cocoa
import ScreenCaptureKit

enum ThumbnailCapture {
  /// Main-thread only.
  private static var cache: [CGWindowID: (image: NSImage, capturedAt: Date)] = [:]
  private static let cacheTTL: TimeInterval = 3
  private static let cacheCap = 40

  static func cached(windowID: CGWindowID) -> NSImage? {
    guard let entry = cache[windowID], Date().timeIntervalSince(entry.capturedAt) < cacheTTL
    else { return nil }
    return entry.image
  }

  static func evictStale(keeping liveIDs: Set<CGWindowID>) {
    cache = cache.filter { liveIDs.contains($0.key) }
    enforceCacheCap()
  }

  private static func enforceCacheCap() {
    guard cache.count > cacheCap else { return }
    let overflow = cache.count - cacheCap
    let oldestKeys =
      cache
      .sorted { $0.value.capturedAt < $1.value.capturedAt }
      .prefix(overflow)
      .map(\.key)
    for key in oldestKeys { cache.removeValue(forKey: key) }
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
    enforceCacheCap()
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

  /// Computes an SCStreamConfiguration width/height that preserves `frame`'s aspect ratio
  /// while fitting within `maxSize`. Clamping width and height independently (without this)
  /// distorts the captured image's aspect ratio away from the window's real shape, which then
  /// shows up as gaps around the thumbnail when displayed in a tile sized to the real aspect ratio.
  static func aspectPreservingCaptureSize(forWindowFrame frame: CGRect, maxSize: CGSize) -> (
    width: Int, height: Int
  ) {
    let aspect = frame.width / max(frame.height, 1)
    var width = min(frame.width, maxSize.width)
    var height = width / aspect
    if height > maxSize.height {
      height = maxSize.height
      width = height * aspect
    }
    return (max(1, Int(width)), max(1, Int(height)))
  }

  /// Fetches shareable content once and captures thumbnails for all of `windowIDs`,
  /// reusing the single enumeration instead of one `SCShareableContent` round-trip per window.
  @available(macOS 14.0, *)
  static func captureAsync(
    windowIDs: [CGWindowID], perWindow: @escaping (CGWindowID, NSImage?) -> Void
  ) {
    guard !windowIDs.isEmpty else { return }

    SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) {
      content, error in
      guard let content else {
        DispatchQueue.main.async {
          for windowID in windowIDs { perWindow(windowID, nil) }
        }
        return
      }

      for windowID in windowIDs {
        guard let scWindow = content.windows.first(where: { $0.windowID == windowID }) else {
          DispatchQueue.main.async { perWindow(windowID, nil) }
          continue
        }
        captureImage(windowID: windowID, scWindow: scWindow, completion: perWindow)
      }
    }
  }

  @available(macOS 14.0, *)
  private static func captureImage(
    windowID: CGWindowID, scWindow: SCWindow, completion: @escaping (CGWindowID, NSImage?) -> Void
  ) {
    let maxSize = NSSize(width: 440, height: 280)
    let filter = SCContentFilter(desktopIndependentWindow: scWindow)
    let config = SCStreamConfiguration()

    let captureSize = aspectPreservingCaptureSize(forWindowFrame: scWindow.frame, maxSize: maxSize)
    config.width = captureSize.width
    config.height = captureSize.height
    config.showsCursor = false
    config.captureResolution = .nominal

    SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) { image, _ in
      let result = image.map { downsample($0, to: maxSize) }
      // This handler can run on a background queue, but the cache is main-thread only.
      DispatchQueue.main.async {
        if let result {
          cache[windowID] = (result, Date())
          enforceCacheCap()
        }
        completion(windowID, result)
      }
    }
  }
}
