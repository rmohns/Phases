import ApplicationServices
import Foundation
import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-cancel-keys] Every dialog with Cancel cancels on Escape and on ⌘..
  /// Draft 65's Clear… confirmation [D-cache-in-about] lost Escape and ⌘.
  /// by making Cancel the default ([X-cancel-keys] runs 1–5); from draft
  /// 67, Clear Cache is the default and Return clears. The test photo cache starts
  /// with three 1 MB placeholders [D-test-photo-cache-files], so a key
  /// that cleared instead of cancelling shows in the About line.
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct CancelKeysTests {
    private typealias Photos = TestImages.Photos
    private static let fullCache = "3 MB · 3 photos"
    private static let clearButton = "Clear Cache"

    /// A key that should cancel, with its name for messages.
    struct CancelKey: CustomTestStringConvertible, Sendable {
      var key: SyntheticInput.Key
      var modifiers: Set<SyntheticInput.Modifier> = []
      var name: String
      var testDescription: String { name }

      static let escape = CancelKey(key: .escape, name: "Escape")
      static let commandPeriod = CancelKey(key: .period, modifiers: [.command], name: "⌘.")
      static let returnKey = CancelKey(key: .returnKey, name: "Return")
    }

    // MARK: - Clear… [D-cache-in-about]: Clear Cache is the default

    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func clearConfirmationCancels(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch(photoCacheFiles: 3)
      defer { app.quit() }
      try await Self.openClearConfirmation(app)
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the confirmation") { Self.dialogButton(app, Self.clearButton) == nil }
      // Give a Clear that fired a moment to update the line.
      try await Task.sleep(for: .seconds(0.5))
      #expect(Self.text(app, Self.fullCache) != nil, "\(key.name) cleared the cache instead of cancelling")
    }

    /// The other side: Clear Cache does clear, by a click or by Return
    /// (it's the default, draft 67), so a kept line above means the key
    /// cancelled, not that clearing did nothing.
    @Test(arguments: [false, true])
    func clearConfirmationClears(byReturn: Bool) async throws {
      let app = try await PhasesApp.launch(photoCacheFiles: 3)
      defer { app.quit() }
      try await Self.openClearConfirmation(app)
      if byReturn {
        try await app.press(CancelKey.returnKey.key)
      } else {
        try await app.click(
          try #require(Self.dialogButton(app, Self.clearButton), "No Clear Cache button in the confirmation"))
      }
      try await waitUntil("the confirmation to close") { Self.dialogButton(app, Self.clearButton) == nil }
      try await waitUntil("the cache line to change from \(Self.fullCache)") { Self.text(app, Self.fullCache) == nil }
    }

    // MARK: - The other dialogs: Escape and ⌘.

    /// Removing a source a phase uses asks first [D-undo-remove-source].
    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func removeSourceConfirmationCancels(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch()
      defer { app.quit() }
      // The window opens on the first phase. The test phases select no
      // images, and only a source some phase uses asks before removal.
      let selectAll = try await waitFor("the Select All button") {
        try? app.window().first { $0.role == "AXButton" && $0.allText.contains("Select All") }
      }
      try await app.click(selectAll)
      try await Self.openSettings(app)
      let row = try await waitFor("the folder source's row") { try? app.element("imageFolderName") }
      try await app.click(row)
      try await app.click(try app.element("removeImageSource"))
      _ = try await waitFor("the Remove confirmation") { Self.dialogButton(app, "Remove") }
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the confirmation") { Self.dialogButton(app, "Remove") == nil }
      #expect((try? app.element("imageFolderName")) != nil, "\(key.name) removed the source instead of cancelling")
    }

    /// [D-login-consent] Turning Launch at Login on asks first. Skipped if
    /// it's already on: clicking would turn it off for real, with no
    /// question.
    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func launchAtLoginConfirmationCancels(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch()
      defer { app.quit() }
      try await Self.openSettings(app)
      let toggle = try await Self.scrollIntoView(app, "the Launch at Login switch") { Self.launchAtLoginSwitch(app) }
      guard Self.isOn(toggle) == false else {
        print("Launch at Login is on for this Mac; skipped so the test doesn't turn it off")
        return
      }
      try await app.click(toggle)
      _ = try await waitFor("the Launch at Login confirmation") { Self.dialogButton(app, "Add Login Item") }
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the confirmation") { Self.dialogButton(app, "Add Login Item") == nil }
      #expect(Self.isOn(try #require(Self.launchAtLoginSwitch(app))) == false, "\(key.name) turned Launch at Login on")
    }

    /// [D-welcome-close] The welcome sheet has no Cancel button, but
    /// Escape and ⌘. close it, leaving the window open on the phase it
    /// showed. Its Launch at Login checkbox is never touched here.
    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func welcomeSheetCloses(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch(firstLaunch: true)
      defer { app.quit() }
      _ = try await waitFor("the welcome sheet") { Self.dialogButton(app, "Open Settings") }
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the welcome sheet") { Self.dialogButton(app, "Open Settings") == nil }
      #expect((try? app.window()) != nil, "\(key.name) closed the window too")
      #expect((try? app.element("imageSources")) == nil, "\(key.name) opened Settings, which only Open Settings should")
    }

    /// [D-welcome-open-settings] The other side: Return is Open Settings,
    /// which closes the sheet and shows Settings.
    @Test func welcomeSheetReturnOpensSettings() async throws {
      let app = try await PhasesApp.launch(firstLaunch: true)
      defer { app.quit() }
      _ = try await waitFor("the welcome sheet") { Self.dialogButton(app, "Open Settings") }
      try await app.press(CancelKey.returnKey.key)
      try await waitUntil("Return to close the welcome sheet") { Self.dialogButton(app, "Open Settings") == nil }
      _ = try await waitFor("Settings to appear") { try? app.element("imageSources") }
    }

    /// [D-quit-confirm] Quit Phases asks first (AppKit's alert, app-modal).
    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func quitConfirmationCancels(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch()
      defer { app.quit() }
      try await app.chooseMenuItem(menu: "Phases", startingWith: "Quit")
      _ = try await waitFor("the Quit confirmation") { Self.dialogButton(app, "Keep in Menu Bar") }
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the confirmation") { Self.dialogButton(app, "Keep in Menu Bar") == nil }
      try await Task.sleep(for: .seconds(0.5))
      #expect(!app.running.isTerminated, "\(key.name) quit Phases instead of cancelling")
      #expect((try? app.window()) != nil, "\(key.name) closed the window instead of cancelling")
    }

    /// [D-photos-sources] The Add Photos Album sheet.
    @Test(arguments: [CancelKey.escape, .commandPeriod])
    func addPhotosAlbumSheetCancels(on key: CancelKey) async throws {
      let app = try await PhasesApp.launch(photosLibrary: Photos.library)
      defer { app.quit() }
      try await Self.openSettings(app)
      try await app.chooseMenuButtonItem("addImageSource", startingWith: "Add Photos Album")
      _ = try await waitFor("the album list", timeout: .seconds(10)) { try? app.element("photosAlbumList") }
      try await app.press(key.key, modifiers: key.modifiers)
      try await waitUntil("\(key.name) to close the sheet") { (try? app.element("photosAlbumList")) == nil }
    }

    // MARK: - Steps

    private static func openSettings(_ app: PhasesApp) async throws {
      try await app.click(try #require(try app.row(named: "Settings")))
      _ = try await waitFor("Settings to appear") { try? app.element("imageSources") }
    }

    /// Settings › About › Clear…, once the line shows the full cache.
    private static func openClearConfirmation(_ app: PhasesApp) async throws {
      try await openSettings(app)
      _ = try await scrollIntoView(app, "the Clear… button") { try? app.element("clearPhotoCacheButton") }
      _ = try await waitFor("the cache line to read \(fullCache)") { text(app, fullCache) }
      try await app.click(try app.element("clearPhotoCacheButton"))
      _ = try await waitFor("the confirmation's Clear Cache button") { dialogButton(app, clearButton) }
    }

    /// Scrolls Settings down with the wheel until the element is well
    /// inside the window. AXScrollToVisible didn't scroll the form
    /// (*observed* 2026-11-28; [X-cancel-keys]).
    private static func scrollIntoView(
      _ app: PhasesApp, _ what: String, _ find: () -> AXNode?
    ) async throws -> AXNode {
      let window = try #require(try app.window().frame, "No window frame")
      let pane = CGPoint(x: window.maxX - window.width * 0.3, y: window.midY)
      for _ in 0..<15 {
        if let node = find(), let frame = node.frame,
          window.insetBy(dx: 0, dy: 40).contains(CGPoint(x: frame.midX, y: frame.midY))
        {
          return node
        }
        try await SyntheticInput.wheel(at: pane, lines: 10)
        try await Task.sleep(for: .seconds(0.3))
      }
      throw UITestFailure("\(what) never scrolled into the window")
    }

    // MARK: - Reading

    /// A button in a dialog: a sheet on a Phases window (SwiftUI's alerts
    /// and sheets, AppKit's sheets) or a dialog window of its own (an
    /// app-modal NSAlert). SwiftUI names alert buttons by AX description,
    /// not title (*observed* 2026-11-28, macOS 27.2).
    private static func dialogButton(_ app: PhasesApp, _ name: String) -> AXNode? {
      for window in app.app.nodes(kAXWindowsAttribute) {
        let dialogs =
          window.string(kAXSubroleAttribute) == kAXStandardWindowSubrole
          ? window.children.filter { $0.role == "AXSheet" } : [window]
        for dialog in dialogs {
          if let button = dialog.first(where: { $0.role == "AXButton" && [$0.label, $0.title].contains(name) }) {
            return button
          }
        }
      }
      return nil
    }

    private static func text(_ app: PhasesApp, _ text: String) -> AXNode? {
      (try? app.window())?.first { [$0.value, $0.title, $0.label].contains(text) }
    }

    /// The switch has no AX name of its own (*observed* 2026-11-28), so
    /// it's found by its test ID [D-ui-test-ids].
    private static func launchAtLoginSwitch(_ app: PhasesApp) -> AXNode? {
      try? app.element("launchAtLoginSwitch")
    }

    private static func isOn(_ toggle: AXNode) -> Bool? {
      (toggle.attribute(kAXValueAttribute) as? NSNumber)?.boolValue
    }
  }
}
