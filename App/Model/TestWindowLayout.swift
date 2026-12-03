import CoreGraphics

/// [D-test-window-layout] Where a test-mode window opens. Pure, so the unit
/// tests can reach it; the window code that applies it is in
/// `WindowLayoutConfigurator`.
enum TestWindowLayout {
  /// Where the test window opens when no size is asked for: the window's
  /// own default size (`App.swift`).
  static let defaultSize = CGSize(width: 960, height: 680)

  /// `1000x700` → 1000 × 700; nil for anything else, or a size that isn't
  /// positive.
  static func parseSize(_ text: String?) -> CGSize? {
    guard let parts = text?.lowercased().split(separator: "x", omittingEmptySubsequences: false),
      parts.count == 2,
      let width = Double(parts[0].trimmingCharacters(in: .whitespaces)),
      let height = Double(parts[1].trimmingCharacters(in: .whitespaces)),
      width > 0, height > 0
    else { return nil }
    return CGSize(width: width, height: height)
  }

  /// The window's frame: `size`, 100 pt in from the left and 50 pt down
  /// from the top of `visible` (a screen's visible frame, AppKit
  /// coordinates, y up), shrunk to fit inside it.
  static func frame(size: CGSize, in visible: CGRect) -> CGRect {
    let width = min(size.width, visible.width - 100)
    let height = min(size.height, visible.height - 50)
    return CGRect(x: visible.minX + 100, y: visible.maxY - 50 - height, width: width, height: height)
  }
}
