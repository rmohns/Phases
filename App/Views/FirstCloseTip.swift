import AppKit
import SwiftUI

/// [D-diagnostics-switch] The first-close tip: which window it anchors to,
/// whether the icon could be seen, and when it closes.
private let tipLog = Diagnostics.logger("onboarding")

/// [D-first-close-tip] The first time the window closes after a first
/// launch, a popover from the menu bar icon says Phases is still running.
/// SwiftUI's `MenuBarExtra` offers nothing to anchor a popover to, so the
/// icon's own window is found through AppKit.
@MainActor
enum FirstCloseTip {
  private static var popover: NSPopover?
  private static var monitors: [Any] = []
  private static var anchorWindow: NSWindow?

  /// Called whenever the Phases window closes. Waits a moment so the focus
  /// handoff [D-close-stays-here] and the Dock icon's removal
  /// [D-dock-while-open] finish first, and so a close caused by quitting
  /// never shows it: the app is gone by then, and the tip stays pending.
  static func windowClosed() {
    guard SettingsStore.defaults.bool(forKey: Onboarding.tipPendingKey) else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { show() }
  }

  private static func show() {
    let defaults = SettingsStore.defaults
    guard popover == nil, defaults.bool(forKey: Onboarding.tipPendingKey) else { return }
    // A window that came back in the meantime is the user's focus now.
    guard !NSApp.windows.contains(where: { $0.identifier?.rawValue.hasPrefix(PhasesWindow.windowID) == true && $0.isVisible }) else {
      tipLog.log("window reopened before the tip; waiting for the next close")
      return
    }
    if Diagnostics.isEnabled {
      for window in NSApp.windows {
        tipLog.log("window \(String(describing: type(of: window)), privacy: .public) frame \(NSStringFromRect(window.frame), privacy: .public) visible=\(window.isVisible, privacy: .public) occlusion=\(window.occlusionState.rawValue, privacy: .public) level=\(window.level.rawValue, privacy: .public)")
      }
    }
    // It has its one chance now, shown or not.
    defaults.set(false, forKey: Onboarding.tipPendingKey)
    // [Q-status-window-spares] Spares sit off screen; take the one that shows.
    let candidates = statusBarWindows()
    guard let index = Onboarding.visibleIcon(
      among: candidates.map { .init(frame: $0.frame, isOnScreen: $0.isVisible && $0.occlusionState.contains(.visible)) },
      screenFrames: NSScreen.screens.map(\.frame)
    ) else {
      tipLog.log("menu bar icon not visible among \(candidates.count, privacy: .public) status bar windows; tip skipped")
      return
    }
    let iconFrame = candidates[index].frame
    tipLog.log("icon window frame \(NSStringFromRect(iconFrame), privacy: .public), \(index + 1, privacy: .public) of \(candidates.count, privacy: .public)")

    // [Q-status-window-anchor] Anchored to a stand-in over the icon, not the
    // icon's own window: attached there, a click on the icon closed the tip
    // but never opened the menu ([X-tip-anchor] runs 2 to 5). The stand-in
    // ignores the mouse, so clicks reach the icon.
    let standIn = NSWindow(contentRect: iconFrame, styleMask: .borderless, backing: .buffered, defer: false)
    standIn.isOpaque = false
    standIn.backgroundColor = .clear
    standIn.ignoresMouseEvents = true
    standIn.level = .statusBar
    standIn.isReleasedWhenClosed = false
    standIn.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    standIn.orderFrontRegardless()
    anchorWindow = standIn

    let tip = NSPopover()
    tip.behavior = .applicationDefined
    tip.contentViewController = NSHostingController(rootView: FirstCloseTipView { close() })
    if let anchor = standIn.contentView {
      tip.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
    }
    popover = tip
    // [D-first-close-tip] The next click anywhere closes it. Clicks in other
    // apps reach only a global monitor, which needs no permission for mouse
    // events; clicks on the icon or the tip reach the local one, which
    // passes them on, so the menu still opens.
    let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
    if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { _ in close() }) {
      monitors.append(global)
    }
    // Closed after the click is handled, not during it: closing the popover
    // mid-click on the icon kept the menu from opening once (*observed*,
    // [X-tip-anchor] run 2).
    if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { event in
      tipLog.log("click in \(event.window.map { String(describing: type(of: $0)) } ?? "no window", privacy: .public) frame \(event.window.map { NSStringFromRect($0.frame) } ?? "-", privacy: .public) at screen \(NSStringFromPoint(NSEvent.mouseLocation), privacy: .public)")
      DispatchQueue.main.async { close() }
      return event
    }) {
      monitors.append(local)
    }
    if let tipWindow = tip.contentViewController?.view.window {
      NSAccessibility.post(
        element: tipWindow, notification: .announcementRequested,
        userInfo: [.announcement: "Phases is still running. Click its menu bar icon to open Phases, change your wallpaper now, or pause it.", .priority: NSAccessibilityPriorityLevel.high.rawValue]
      )
    }
  }

  private static func close() {
    guard popover != nil else { return }
    monitors.forEach(NSEvent.removeMonitor)
    monitors = []
    popover?.close()
    popover = nil
    anchorWindow?.close()
    anchorWindow = nil
    tipLog.log("tip closed by a click")
  }

  /// The windows that may hold the menu bar icon. `MenuBarExtra` puts its
  /// icon in an `NSStatusItem`, whose button lives in an `NSStatusBarWindow`
  /// listed in `NSApp.windows` (*verified* 2026-11-29, `[X-tip-anchor]`
  /// run 1), alongside spares parked off screen [Q-status-window-spares].
  private static func statusBarWindows() -> [NSWindow] {
    NSApp.windows.filter { String(describing: type(of: $0)) == "NSStatusBarWindow" }
  }
}

/// The tip's text, and a close button that does what any click does
/// [D-first-close-tip].
private struct FirstCloseTipView: View {
  var close: () -> Void

  var body: some View {
    HStack(alignment: .top, spacing: 8) {
      Button(action: close) {
        Label("Close", systemImage: "xmark.circle.fill")
          .labelStyle(.iconOnly)
          .font(.system(size: 15))
          .symbolRenderingMode(.hierarchical)
          .foregroundStyle(.secondary)
          .contentShape(.circle)
      }
      .buttonStyle(.plain)
      VStack(alignment: .leading, spacing: 4) {
        Text("Phases is still running")
          .font(.headline)
        Text("Click here to open Phases, change your wallpaper now, or pause it.")
          .font(.callout)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .frame(width: 262, alignment: .leading)
    .padding(12)
  }
}
