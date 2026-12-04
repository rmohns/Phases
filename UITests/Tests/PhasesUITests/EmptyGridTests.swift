import AppKit
import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-empty-grid-add] With no image sources, the phase editor offers Add
  /// Photos Album… and Add Folder… where the grid would be, and
  /// [D-empty-sources-add] Settings' Image Sources box offers the same
  /// prompt. The buttons open the same picker and sheet as Settings' +
  /// menu, which other tests cover; these check which buttons show.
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
      #expect((try? app.element("imageHeader")) != nil, "No image header with a source")
    }

    /// [D-image-header] With one display and no sources, the header has
    /// nothing to show, so neither it nor its divider shows. With more
    /// displays the header holds the display tabs [D-display-tabs-visibility],
    /// so the test only runs with one (it failed with two online,
    /// 2026-12-03, as the spec says it should).
    @Test(.enabled(if: NSScreen.screens.count == 1, "Needs exactly one display: with more, the header shows the display tabs"))
    func noSourcesHidesTheEmptyHeader() async throws {
      let app = try await PhasesApp.launch(imageFolders: [])
      defer { app.quit() }
      _ = try await waitFor("Add Folder… in the empty grid") { try? app.element("emptyAddFolder") }
      #expect((try? app.element("imageHeader")) == nil, "The empty image header showed with no sources")
    }

    /// [D-empty-sources-add] Settings with no sources: the prompt, with
    /// both buttons, in place of the list and its + / − bar.
    @Test func settingsWithNoSourcesOffersBothButtons() async throws {
      let app = try await PhasesApp.launch(imageFolders: [], photosLibrary: TestImages.Photos.library)
      defer { app.quit() }
      try await app.click(try #require(try app.row(named: "Settings")))
      _ = try await waitFor("Add Folder… in Settings") { try? app.element("emptyAddFolder") }
      #expect((try? app.element("emptyAddPhotosAlbum")) != nil, "No Add Photos Album… in Settings")
      #expect((try? app.element("imageSources")) == nil, "The empty list showed with the prompt")
      #expect((try? app.element("addImageSource")) == nil, "The + / − bar showed with the prompt")
    }

    /// With a source, Settings shows the list and its bar, not the prompt.
    @Test func settingsWithASourceShowsTheList() async throws {
      let app = try await PhasesApp.launch()
      defer { app.quit() }
      try await app.click(try #require(try app.row(named: "Settings")))
      _ = try await waitFor("the Image Sources list") { try? app.element("imageSources") }
      #expect((try? app.element("emptyAddFolder")) == nil, "The prompt showed in Settings with a source")
      #expect((try? app.element("addImageSource")) != nil, "No + / − bar with a source")
    }
  }
}
