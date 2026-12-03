import Foundation
import os

// [D-diagnostics-switch] Off unless diagnostics are switched on at launch.
private let diagLog = Diagnostics.logger("sidebar")

/// [D-test-window-layout] Test mode only: keeps AppKit's saved window frame
/// and sidebar layout in the real settings as they were at launch. The
/// window turns its autosave off when it opens, but SwiftUI can name the
/// window for autosave after that, and AppKit then saves the test's frame
/// (*verified* 2026-12-03, `[X-test-window-layout]` run 1). So the values
/// found at launch are put back whenever anything in this process changes
/// them.
final class TestLayoutGuard {
  static let shared = TestLayoutGuard()

  /// AppKit's names for the saved window frame and sidebar layout.
  static let keys = [
    "NSWindow Frame phases",
    "NSSplitView Subview Frames phases, SidebarNavigationSplitView",
  ]

  private var snapshot: [String: Any] = [:]
  private var observer: NSObjectProtocol?
  private var isRestoring = false

  /// Records the keys as they are now and starts watching. Call before any
  /// window opens.
  func start() {
    guard observer == nil else { return }
    let defaults = UserDefaults.standard
    for key in Self.keys { snapshot[key] = defaults.object(forKey: key) }
    diagLog.log("test layout guard: recorded \(Self.summary(), privacy: .public)")
    observer = NotificationCenter.default.addObserver(
      forName: UserDefaults.didChangeNotification, object: defaults, queue: nil
    ) { [weak self] _ in
      self?.restoreIfChanged()
    }
  }

  private func restoreIfChanged() {
    guard !isRestoring else { return }
    isRestoring = true
    defer { isRestoring = false }
    let defaults = UserDefaults.standard
    for key in Self.keys {
      let now = defaults.object(forKey: key) as? NSObject
      let then = snapshot[key] as? NSObject
      guard now != then else { continue }
      defaults.set(then, forKey: key)
      diagLog.log("test layout guard: put back \(key, privacy: .public) (was changed to \(now.map { "\($0)" } ?? "none", privacy: .public))")
    }
  }

  /// The keys' values now, for the log.
  static func summary() -> String {
    keys.map { key in
      let value = UserDefaults.standard.object(forKey: key).map { "\($0)" } ?? "none"
      return "\(key) = \(value.replacingOccurrences(of: "\n", with: " "))"
    }.joined(separator: "; ")
  }
}
