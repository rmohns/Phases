import AppKit

/// [D-cache-in-about] Asks before Clear… empties the photo cache.
///
/// Left to right: Cancel, then Clear Cache at the right as the default,
/// by the Mac's button rules (draft 67). Clearing loses nothing, so it's
/// safe as the default, and neither button is marked destructive.
/// [D-cancel-keys] NSAlert gives a button titled "Cancel" Escape, and ⌘.
/// follows Escape, so no key handling of our own is needed
/// ([X-cancel-keys] run 3).
@MainActor
enum ClearCacheConfirmation {
  /// Shows the alert as a sheet on `window` (or on its own without one),
  /// and calls `clear` if the person chooses Clear Cache.
  static func ask(over window: NSWindow?, clear: @escaping () -> Void) {
    let alert = NSAlert()
    alert.messageText = "Clear the Photos cache?"
    alert.informativeText =
      "Phases will download photos again as it needs them. Photos in use as a wallpaper are kept."
    // The first button is the rightmost and the default (Return).
    alert.addButton(withTitle: "Clear Cache")
    alert.addButton(withTitle: "Cancel")

    let finish: (NSApplication.ModalResponse) -> Void = { response in
      if response == .alertFirstButtonReturn { clear() }
    }
    if let window {
      alert.beginSheetModal(for: window, completionHandler: finish)
    } else {
      finish(alert.runModal())
    }
  }
}
