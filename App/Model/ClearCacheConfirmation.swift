import AppKit

/// [D-cache-in-about] Asks before Clear… empties the photo cache, with
/// Cancel the default.
///
/// [D-cancel-keys] Cancel answers Return, Escape, and ⌘.. A button holds
/// one key equivalent, in SwiftUI and AppKit alike: Cancel takes Return
/// (so it shows as the default), and a key monitor, only while this alert
/// is up, sends Escape and ⌘. to it [X-cancel-keys].
@MainActor
enum ClearCacheConfirmation {
  /// Shows the alert as a sheet on `window` (or on its own without one),
  /// and calls `clear` if the person chooses Clear.
  static func ask(over window: NSWindow?, clear: @escaping () -> Void) {
    let alert = NSAlert()
    alert.messageText = "Clear the Photos cache?"
    alert.informativeText =
      "Phases will download photos again as it needs them. Photos in use as a wallpaper are kept."
    let cancelButton = alert.addButton(withTitle: "Cancel")
    let clearButton = alert.addButton(withTitle: "Clear")
    clearButton.hasDestructiveAction = true
    // NSAlert gives a button titled "Cancel" Escape; Return instead makes
    // it the default.
    cancelButton.keyEquivalent = "\r"
    clearButton.keyEquivalent = ""

    let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      guard event.window === alert.window, isCancelKey(event) else { return event }
      cancelButton.performClick(nil)
      return nil
    }
    let finish: (NSApplication.ModalResponse) -> Void = { response in
      if let monitor { NSEvent.removeMonitor(monitor) }
      if response == .alertSecondButtonReturn { clear() }
    }
    if let window {
      alert.beginSheetModal(for: window, completionHandler: finish)
    } else {
      finish(alert.runModal())
    }
  }

  /// Escape, or ⌘. (Command-period), with no other modifiers.
  private static func isCancelKey(_ event: NSEvent) -> Bool {
    let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
    let escape: UInt16 = 53
    if event.keyCode == escape { return modifiers.isEmpty }
    return event.charactersIgnoringModifiers == "." && modifiers == .command
  }
}
