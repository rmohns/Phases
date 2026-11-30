import AppKit

/// [D-icon-from-bundle] The app icon, read from the bundle's own
/// `AppIcon.icns` rather than asked of macOS, whose icon cache has served
/// an old icon after icon changes [L-stale-app-icon].
enum BundleAppIcon {
  /// The icon from the bundle, or macOS's copy if the file is missing.
  static let image: NSImage =
    Bundle.main.image(forResource: "AppIcon") ?? NSApp.applicationIconImage

  /// [D-brand-spacing] The icon grid's transparent margin above and below
  /// the visible tile, as a fraction of the drawn size. Measured from the
  /// built AppIcon.icns (2026-11-29): about 6.6 pt above and 5.6 pt below
  /// at 68 pt (the shadow baked into the icon sits below the tile).
  static let marginTopFraction: CGFloat = 6.6 / 68
  static let marginBottomFraction: CGFloat = 5.6 / 68
}
