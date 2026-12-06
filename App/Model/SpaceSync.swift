import Foundation

/// [D-sync-spaces] Keep all Spaces in sync: which displays a Space change
/// brings up to date. Pure, so the unit tests can reach it
/// [D-tests-unhosted].
enum SpaceSync {
  /// The note under the Settings switch [D-settings-order].
  static let note = "When you switch Spaces, the wallpaper may take a moment to catch up."

  /// One display, as the Space now showing on it stands.
  struct Display: Equatable {
    /// The display's UUID.
    var id: String
    /// The image Phases last showed on this display, if its file is on hand.
    var target: URL?
    /// What macOS reports as this Space's wallpaper.
    var showing: URL?
    /// A cover (fading, settled, or pending) is on this Space: it already
    /// shows the image, or sets its own change [D-change-stays-on-its-space].
    var hasCoverShowing: Bool
  }

  /// The displays whose Space now showing should change to its target.
  static func displaysToBringUpToDate(isOn: Bool, isPaused: Bool, displays: [Display]) -> [String] {
    guard isOn, !isPaused else { return [] }
    return displays.compactMap { display in
      guard let target = display.target, !display.hasCoverShowing else { return nil }
      if display.showing?.standardizedFileURL == target.standardizedFileURL { return nil }
      return display.id
    }
  }
}
