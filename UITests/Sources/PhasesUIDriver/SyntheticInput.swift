import CoreGraphics
import Foundation

/// Real mouse and key events, posted the way hardware posts them. Only
/// `PhasesApp`, after checking that the test instance is frontmost
/// [D-ui-test-runner], and the `phases-drive` command [D-input-driver]
/// call these.
public enum SyntheticInput {
  public enum Key: CGKeyCode {
    case tab = 48
    case downArrow = 125
    case rightArrow = 124
    case space = 49
    case x = 7
    // Draft 63: renaming a phase in place [D-name-row].
    case y = 16
    case returnKey = 36
    case escape = 53
    // Draft 64: folding grid headings [D-grid-collapse].
    case leftArrow = 123
    // Draft 66: ⌘. cancels a dialog [D-cancel-keys].
    case period = 47
    // Draft 70: ⌘W closes the window, for the first-close tip [D-first-close-tip].
    case w = 13
  }

  package static func click(at point: CGPoint) async throws {
    post(.mouseMoved, at: point)
    try await pause(0.05)
    post(.leftMouseDown, at: point)
    post(.leftMouseUp, at: point)
    try await pause(0.2)
  }

  /// A right-click, for context menus [D-image-menu].
  package static func rightClick(at point: CGPoint) async throws {
    post(.mouseMoved, at: point)
    try await pause(0.05)
    post(.rightMouseDown, at: point, button: .right)
    post(.rightMouseUp, at: point, button: .right)
    try await pause(0.2)
  }

  /// A click with `modifiers` held (⇧-click, ⌥-click; draft 64). Each
  /// modifier goes down as a key of its own before the click and up after
  /// it, as `press` does, and the click carries their flags. Throws if any
  /// modifier still reads held afterward [D-input-modifier-keys].
  package static func click(at point: CGPoint, modifiers: Set<Modifier>) async throws {
    let source = CGEventSource(stateID: .hidSystemState)
    let ordered = Modifier.allCases.filter(modifiers.contains)
    post(.mouseMoved, at: point)
    try await pause(0.05)
    var held: CGEventFlags = []
    for modifier in ordered {
      held.insert(modifier.flag)
      post(keyCode: modifier.keyCode, isDown: true, flags: held, source: source)
    }
    try await pause(0.05)
    post(.leftMouseDown, at: point, flags: held)
    post(.leftMouseUp, at: point, flags: held)
    try await pause(0.05)
    for modifier in ordered.reversed() {
      held.remove(modifier.flag)
      post(keyCode: modifier.keyCode, isDown: false, flags: held, source: source)
    }
    try await pause(0.2)
    let stuck = heldModifiers()
    if !stuck.isEmpty {
      throw UITestFailure(
        "\(stuck.map(\.description).joined(separator: ", ")) still reads held after a modifier-click (GitHub issue #39); later clicks would carry it")
    }
  }

  package static func move(to point: CGPoint) async throws {
    post(.mouseMoved, at: point)
    try await pause(0.5)
  }

  /// Presses at `start`, moves to `end` in steps, and releases there.
  package static func drag(from start: CGPoint, to end: CGPoint, steps: Int = 30) async throws {
    post(.mouseMoved, at: start)
    try await pause(0.1)
    post(.leftMouseDown, at: start)
    try await pause(0.1)
    for step in 1...steps {
      let t = CGFloat(step) / CGFloat(steps)
      post(.leftMouseDragged, at: CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t))
      try await pause(0.015)
    }
    post(.leftMouseUp, at: end)
    try await pause(0.4)
  }

  /// A mouse wheel's scroll at `point`: `lines` notches, vertical only (a
  /// plain wheel has no horizontal axis), positive scrolls content down.
  /// No phases and not continuous, as a wheel mouse sends.
  package static func wheel(at point: CGPoint, lines: Int32) async throws {
    post(.mouseMoved, at: point)
    try await pause(0.1)
    for _ in 0..<abs(lines) {
      let event = CGEvent(
        scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines > 0 ? -1 : 1, wheel2: 0, wheel3: 0
      )
      event?.location = point
      event?.post(tap: .cghidEventTap)
      try await pause(0.05)
    }
    try await pause(0.4)
  }

  /// A two-finger trackpad swipe at `point`, sideways by `pixels` (positive
  /// moves content left, showing what's to the right): continuous pixel
  /// deltas with began/changed/ended phases, as a trackpad sends. No
  /// momentum phase.
  package static func swipe(at point: CGPoint, pixels: Int32, steps: Int32 = 20) async throws {
    post(.mouseMoved, at: point)
    try await pause(0.1)
    let step = -pixels / steps
    for index in 0...steps + 1 {
      // Phases: 1 began, 2 changed, 4 ended (NSEvent.Phase raw values).
      let phase: Int64 = index == 0 ? 1 : index == steps + 1 ? 4 : 2
      let delta = (index == 0 || index == steps + 1) ? 0 : step
      let event = CGEvent(
        scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: delta, wheel3: 0
      )
      event?.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
      event?.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
      event?.location = point
      event?.post(tap: .cghidEventTap)
      try await pause(0.016)
    }
    try await pause(0.4)
  }

  /// A modifier key, pressed as a key of its own [D-input-modifier-keys].
  /// Declared in the order they go down (and the reverse of how they come up).
  public enum Modifier: CaseIterable, CustomStringConvertible, Sendable {
    case control, option, shift, command

    /// The left-hand key.
    var keyCode: CGKeyCode {
      switch self {
      case .control: 59
      case .option: 58
      case .shift: 56
      case .command: 55
      }
    }

    var flag: CGEventFlags {
      switch self {
      case .control: .maskControl
      case .option: .maskAlternate
      case .shift: .maskShift
      case .command: .maskCommand
      }
    }

    public var description: String {
      switch self {
      case .control: "Control"
      case .option: "Option"
      case .shift: "Shift"
      case .command: "Command"
      }
    }
  }

  /// The modifiers the system reads as held right now.
  package static func heldModifiers() -> [Modifier] {
    let flags = CGEventSource.flagsState(.hidSystemState)
    return Modifier.allCases.filter { flags.contains($0.flag) }
  }

  /// Presses `key` with `modifiers` held. Each modifier is pressed as a key
  /// of its own, down before `key` and up after it, as a keyboard sends it.
  /// Flags on `key`'s events alone left the system holding the modifier
  /// afterward, so later clicks came out as modifier-clicks (GitHub issue
  /// #39; seen with Control in MDPrinter's copy of this driver). Throws if
  /// any modifier still reads held afterward [D-input-modifier-keys].
  package static func press(_ key: Key, modifiers: Set<Modifier> = []) async throws {
    let source = CGEventSource(stateID: .hidSystemState)
    let ordered = Modifier.allCases.filter(modifiers.contains)
    var held: CGEventFlags = []
    for modifier in ordered {
      held.insert(modifier.flag)
      post(keyCode: modifier.keyCode, isDown: true, flags: held, source: source)
    }
    post(keyCode: key.rawValue, isDown: true, flags: held, source: source)
    post(keyCode: key.rawValue, isDown: false, flags: held, source: source)
    for modifier in ordered.reversed() {
      held.remove(modifier.flag)
      post(keyCode: modifier.keyCode, isDown: false, flags: held, source: source)
    }
    try await pause(0.15)
    let stuck = heldModifiers()
    if !stuck.isEmpty {
      throw UITestFailure(
        "\(stuck.map(\.description).joined(separator: ", ")) still reads held after pressing \(key) (GitHub issue #39); later clicks would carry it")
    }
  }

  private static func post(keyCode: CGKeyCode, isDown: Bool, flags: CGEventFlags, source: CGEventSource?) {
    let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: isDown)
    event?.flags = flags
    event?.post(tap: .cghidEventTap)
  }

  /// Mouse down, up and drag carry click state 1, a single click
  /// [D-input-click-state]. Left alone, mouse up is created with 0. A
  /// precaution: Phases' clicks worked without it
  /// [L-click-state-not-needed]. Taken from MDPrinter's copy of this
  /// driver (`e40eef1`), whose claim that AppKit read `clickCount` 0 is
  /// unsupported.
  private static func post(
    _ type: CGEventType, at point: CGPoint, flags: CGEventFlags = [], button: CGMouseButton = .left
  ) {
    let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: button)
    if [.leftMouseDown, .leftMouseUp, .leftMouseDragged, .rightMouseDown, .rightMouseUp].contains(type) {
      event?.setIntegerValueField(.mouseEventClickState, value: 1)
    }
    if !flags.isEmpty { event?.flags = flags }
    event?.post(tap: .cghidEventTap)
  }

  private static func pause(_ seconds: Double) async throws {
    try await Task.sleep(for: .seconds(seconds))
  }
}
