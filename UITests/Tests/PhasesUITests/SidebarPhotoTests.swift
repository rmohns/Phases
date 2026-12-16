import Foundation
import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-sidebar-photo-picker] [D-brand-drawn-behind] With the default photo
  /// (Lunar 1), the list is narrowed and the brand panel drawn behind it.
  /// Ported from the click probe of [X-sidebar-background].
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct SidebarPhotoTests {
    /// [Q-geometry-after-tag] A left click selects every kind of row: the
    /// geometry tracking on phase rows must stay under `.tag`.
    @Test func leftClickSelectsRows() async throws {
      try await withPhases { app in
        for name in ["Afternoon", "Settings", "Evening"] {
          let row = try #require(try app.row(named: name), "no \(name) row")
          try await app.click(row)
          let selected = (try? await waitUntil("\(name) to be selected") {
            (try? app.selectedRowText())??.contains(name) == true
          }) != nil
          #expect(selected, "A left click didn't select \(name)")
        }
      }
    }

    /// [D-brand-egg] The meme from a click in the panel's middle (the
    /// spacer row) and on its outer edge (the panel drawn behind the list).
    @Test(arguments: ["middle", "edge"])
    func brandPanelClickShowsMeme(spot: String) async throws {
      try await withPhases { app in
        let brand = try #require(try app.row(named: "Wallpaper for every"), "no brand row")
        let window = try #require(try app.window().frame)
        let row = try #require(brand.frame)
        // The edge: 4 pt in from the drawn panel's left edge, which sits
        // 16.5 pt from the window's (2x screenshot, 2026-12-07), outside
        // the narrowed list.
        let point = spot == "middle"
          ? CGPoint(x: row.midX - window.minX, y: row.midY - window.minY)
          : CGPoint(x: 20.5, y: row.midY - window.minY)
        try await app.click(app.window(), insetFromTopLeft: point)
        let meme = (try? await waitUntil("the meme to show") {
          (try? app.row(named: "Meme")) != nil
        }) != nil
        #expect(meme, "A click on the brand panel's \(spot) didn't show the meme")
      }
    }
  }
}
