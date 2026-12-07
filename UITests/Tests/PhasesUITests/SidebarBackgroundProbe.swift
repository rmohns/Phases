import Foundation
import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [X-sidebar-background] Experiment only: does a left click select a
  /// sidebar row? Run with `PHASES_PROBE=1`, so the normal suites skip it.
  @Suite(.enabled(if: ProcessInfo.processInfo.environment["PHASES_PROBE"] == "1"))
  @MainActor
  struct SidebarBackgroundProbe {
    @Test func leftClickSelectsRows() async throws {
      try await withPhases { app in
        try app.screenshot("probe 1 opened")
        print("PROBE rows: \(try app.sidebarRows().map { "\($0.allText) \($0.frame.map { "\($0)" } ?? "?")" })")
        print("PROBE selected at open: \(try app.selectedRowText() ?? "nothing")")
        for name in ["Afternoon", "Settings", "Evening"] {
          let row = try #require(try app.row(named: name), "no \(name) row")
          try await app.click(row)
          let selected = (try? await waitUntil("\(name) to be selected") {
            (try? app.selectedRowText())??.contains(name) == true
          }) != nil
          print("PROBE click \(name): selected=\(selected), now \(try app.selectedRowText() ?? "nothing")")
          try app.screenshot("probe 2 clicked \(name)")
          #expect(selected, "A left click didn't select \(name)")
        }
      }
    }

    /// [D-brand-egg] Option A: the meme from a click in the panel's middle
    /// (the spacer row) and on its outer edge (the panel drawn behind).
    @Test(arguments: ["middle", "edge"])
    func brandPanelClickShowsMeme(spot: String) async throws {
      try await withPhases { app in
        let brand = try #require(try app.row(named: "Wallpaper for every"), "no brand row")
        let window = try #require(try app.window().frame)
        let row = try #require(brand.frame)
        // The edge: 4 pt in from the drawn panel's left edge, which sits
        // 16.5 pt from the window's (2x screenshot, 2026-12-07); outside
        // the narrowed list.
        let point = spot == "middle"
          ? CGPoint(x: row.midX - window.minX, y: row.midY - window.minY)
          : CGPoint(x: 20.5, y: row.midY - window.minY)
        print("PROBE brand row \(row), window \(window), clicking \(spot) at \(point)")
        try await app.click(app.window(), insetFromTopLeft: point)
        let meme = (try? await waitUntil("the meme to show") {
          (try? app.row(named: "Meme")) != nil
        }) != nil
        print("PROBE brand \(spot): meme=\(meme)")
        try app.screenshot("probe 3 brand \(spot)")
        #expect(meme, "A click on the brand panel's \(spot) didn't show the meme")
      }
    }
  }
}
