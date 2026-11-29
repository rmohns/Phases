import CoreGraphics

/// [D-onboarding-light] Pure decisions for the welcome sheet
/// [D-welcome-sheet] and the menu bar tip on first close
/// [D-first-close-tip], kept apart from AppKit so the unit tests reach them.
enum Onboarding {
  /// Set on a first launch, cleared once the tip has had its one chance
  /// (shown, or skipped because the icon couldn't be seen).
  static let tipPendingKey = "firstCloseTipPending"

  /// [D-welcome-login] What closing the welcome sheet does to Launch at
  /// Login. Ticking is consent; the sheet never turns it off (that's done
  /// in Settings), and doesn't register again what's already on.
  static func registersLoginItem(checkboxTicked: Bool, alreadyEnabled: Bool) -> Bool {
    checkboxTicked && !alreadyEnabled
  }

  /// [D-first-close-tip] Whether the menu bar icon can be seen: macOS
  /// says its window is on screen, and the window lies on a display, at
  /// least partly. A frame off every display, or zero-sized, means hidden.
  static func iconIsVisible(iconFrame: CGRect, screenFrames: [CGRect], isOnScreen: Bool) -> Bool {
    guard isOnScreen, iconFrame.width > 0, iconFrame.height > 0 else { return false }
    return screenFrames.contains { $0.intersects(iconFrame) }
  }

  /// A window that may hold the menu bar icon: its frame, and whether macOS
  /// says it's on screen (its occlusion state).
  struct IconCandidate {
    var frame: CGRect
    var isOnScreen: Bool
  }

  /// [D-first-close-tip] [Q-status-window-spares] Which of the app's status
  /// bar windows is the icon: the first one that can be seen. AppKit keeps
  /// spares parked off screen, so "the first" alone isn't safe. Nil means
  /// the icon can't be seen, and the tip is skipped.
  static func visibleIcon(among candidates: [IconCandidate], screenFrames: [CGRect]) -> Int? {
    candidates.firstIndex {
      iconIsVisible(iconFrame: $0.frame, screenFrames: screenFrames, isOnScreen: $0.isOnScreen)
    }
  }
}
