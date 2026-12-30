import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-menu-settings] Settings… in the menu bar menu opens the window on
  /// Settings (GitHub issue #55).
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct MenuSettingsTests {
    @Test func opensSettingsWhenTheWindowWasNeverOpened() async throws {
      let app = try await PhasesApp.launch(opensWindow: false)
      defer { app.quit() }
      try await app.chooseMenuItem("Settings…")
      try await app.waitForWindow()
      try await Self.expectSettings(app)
    }

    /// The closed window keeps its selection, a phase, so this fails if
    /// the menu item only opens the window.
    @Test func opensSettingsAfterTheWindowWasClosedOnAPhase() async throws {
      try await withPhases { app in
        try await app.click(try #require(try app.row(named: "Evening")))
        try await waitUntil("Evening to be selected") { (try? app.selectedRowText())??.contains("Evening") == true }
        try await app.closeWindow()
        try await waitUntil("the Dock icon to go") { !app.hasDockIcon }
        try await app.chooseMenuItem("Settings…")
        try await app.waitForWindow()
        try await Self.expectSettings(app)
      }
    }

    private static func expectSettings(_ app: PhasesApp) async throws {
      try await waitUntil("Settings to be selected") { (try? app.selectedRowText())??.contains("Settings") == true }
      _ = try await waitFor("the Settings pane") { try? app.element("pauseSwitch") }
    }
  }
}
