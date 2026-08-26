import XCTest

@testable import Switcher

final class ThumbnailCaptureTests: XCTestCase {
  private let maxSize = CGSize(width: 440, height: 280)

  private func assertAspectPreserved(
    frame: CGRect, file: StaticString = #filePath, line: UInt = #line
  ) {
    let size = ThumbnailCapture.aspectPreservingCaptureSize(forWindowFrame: frame, maxSize: maxSize)
    XCTAssertLessThanOrEqual(size.width, Int(maxSize.width), file: file, line: line)
    XCTAssertLessThanOrEqual(size.height, Int(maxSize.height), file: file, line: line)

    let expectedAspect = frame.width / frame.height
    let actualAspect = CGFloat(size.width) / CGFloat(size.height)
    // Integer pixel rounding means the reconstructed aspect ratio won't be exact.
    XCTAssertEqual(actualAspect, expectedAspect, accuracy: 0.05, file: file, line: line)
  }

  func testPortraitWindowKeepsPortraitAspectRatio() {
    // Regression test: a tall, narrow window (e.g. System Settings) used to get clamped to
    // 440x280 independently on each axis, producing a wide landscape capture for a portrait
    // window. That mismatch left visible gaps around the thumbnail in its tile.
    assertAspectPreserved(frame: CGRect(x: 0, y: 0, width: 700, height: 900))
  }

  func testWideWindowKeepsLandscapeAspectRatio() {
    assertAspectPreserved(frame: CGRect(x: 0, y: 0, width: 1600, height: 500))
  }

  func testSquareWindowKeepsSquareAspectRatio() {
    assertAspectPreserved(frame: CGRect(x: 0, y: 0, width: 600, height: 600))
  }

  func testSmallWindowSmallerThanMaxSizeIsUnscaled() {
    let size = ThumbnailCapture.aspectPreservingCaptureSize(
      forWindowFrame: CGRect(x: 0, y: 0, width: 200, height: 100), maxSize: maxSize)
    XCTAssertEqual(size.width, 200)
    XCTAssertEqual(size.height, 100)
  }

  func testResultNeverExceedsMaxSize() {
    assertAspectPreserved(frame: CGRect(x: 0, y: 0, width: 5120, height: 2880))
  }
}
