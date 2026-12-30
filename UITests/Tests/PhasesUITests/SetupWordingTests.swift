import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-setup-says-several] The setup text says that several sources can
  /// be added (GitHub issue #56), first on the welcome sheet, then in the
  /// empty grid under it.
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct SetupWordingTests {
    @Test func welcomeSheetAndEmptyGridSaySeveral() async throws {
      let app = try await PhasesApp.launch(imageFolders: [], photosLibrary: TestImages.Photos.library, firstLaunch: true)
      defer { app.quit() }
      let words = "Add one or more Photos albums or folders, then pick images for each phase"
      _ = try await waitFor("the welcome sheet's line") {
        try? app.window().descendants().first { node in
          [node.title, node.value, node.label].contains { $0?.contains(words + " from any of them") == true }
        }
      }
      print("SHOT", try app.screenshot("setup-welcome").path)
      try await app.press(.escape)
      try await waitUntil("the sheet to close") { (try? app.element("welcomeSheet")) == nil }
      _ = try await waitFor("the empty grid's line") { 
        try? app.window().descendants().first { node in
          [node.title, node.value, node.label].contains { $0?.contains(words + ".") == true }
        }
      }
      print("SHOT", try app.screenshot("setup-empty-grid").path)
    }
  }
}
