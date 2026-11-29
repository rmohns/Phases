import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-empty-grid-add] With no image sources, the phase editor offers Add
  /// Photos Album… and Add Folder… where the grid would be. The buttons
  /// open the same picker and sheet as Settings' + menu, which other
  /// tests cover; these check which buttons show.
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct EmptyGridTests {
    @Test func noSourcesOffersBothButtons() async throws {
      let app = try await PhasesApp.launch(imageFolders: [], photosLibrary: TestImages.Photos.library)
      defer { app.quit() }
      _ = try await waitFor("Add Folder… in the empty grid") { try? app.element("emptyAddFolder") }
      #expect((try? app.element("emptyAddPhotosAlbum")) != nil, "No Add Photos Album… in the empty grid")
    }

    /// Without a Photos library (test mode without the fake one
    /// [D-fake-photos]), only folders, as in Settings.
    @Test func noPhotosLibraryOffersOnlyFolders() async throws {
      let app = try await PhasesApp.launch(imageFolders: [])
      defer { app.quit() }
      _ = try await waitFor("Add Folder… in the empty grid") { try? app.element("emptyAddFolder") }
      #expect((try? app.element("emptyAddPhotosAlbum")) == nil, "Add Photos Album… showed with no Photos library")
    }

    /// With a source, the grid shows instead.
    @Test func aSourceShowsTheGrid() async throws {
      let app = try await PhasesApp.launch()
      defer { app.quit() }
      _ = try await waitFor("the Select All button") {
        try? app.window().first { $0.role == "AXButton" && $0.allText.contains("Select All") }
      }
      #expect((try? app.element("emptyAddFolder")) == nil, "The empty grid's buttons showed with a source")
    }
  }
}
