import SwiftUI

/// The menu bar icon. Also opens the window on a relaunch while running
/// [D-reopen-shows-window], a click on the pause notification
/// [D-notice-opens-window], and the first launch
/// [D-first-launch-shows-window]: it's the one view alive while the window
/// is closed.
struct MenuBarLabel: View {
  var isPaused: Bool
  var isFirstLaunch: Bool
  @Environment(\.openWindow) private var openWindow

  var body: some View {
    Image(nsImage: isPaused ? Self.pausedIcon : Self.icon)
      .accessibilityLabel(isPaused ? "Phases, paused" : "Phases")
      // Runs once, when the icon first appears at launch.
      .task {
        // [D-notice-opens-window] A click on the notification that
        // launched Phases may arrive before this view did.
        let requestedEarly = WindowRequest.labelAppeared()
        // [Q-launch-activate-refused] Waits for the launch to finish, then
        // takes activation so the window comes to the front.
        if isFirstLaunch || requestedEarly { await FirstLaunchWindow.open(openWindow) }
      }
      .onReceive(NotificationCenter.default.publisher(for: .showPhasesWindowRequested)) { request in
        if request.object as? WindowRequest.Source == .notification {
          // [D-notice-opens-window] [Q-launch-activate-refused] The click
          // may have just launched Phases, which then can't bring itself
          // to the front; take activation as the first launch does.
          Task { await FirstLaunchWindow.open(openWindow) }
        } else {
          openWindow.showPhasesWindow()
        }
      }
  }

  private static let size = NSSize(width: 24, height: 24)

  /// [D-menubar-icon] Shaded by transparency, drawn at 24 pt as a template so macOS
  /// colors it for light and dark menu bars.
  private static let icon: NSImage = {
    let image = NSImage(named: "MenuBarIconLuna") ?? NSImage()
    image.size = size
    image.isTemplate = true
    return image
  }()

  /// [D-menubar-icon-paused] The icon with a pause badge (two bars) at its
  /// lower right, cut out of the icon so it reads at menu bar size.
  private static let pausedIcon: NSImage = {
    let image = NSImage(size: size, flipped: false) { rect in
      icon.draw(in: rect)
      let badge = NSRect(x: 15, y: 2, width: 9, height: 9)
      NSGraphicsContext.current?.compositingOperation = .clear
      NSBezierPath(ovalIn: badge.insetBy(dx: -1.5, dy: -1.5)).fill()
      NSGraphicsContext.current?.compositingOperation = .sourceOver
      NSColor.black.setFill()
      for x in [badge.minX + 2, badge.minX + 5] {
        NSBezierPath(roundedRect: NSRect(x: x, y: badge.minY + 1.5, width: 2, height: 6), xRadius: 0.75, yRadius: 0.75).fill()
      }
      return true
    }
    image.isTemplate = true
    return image
  }()
}
