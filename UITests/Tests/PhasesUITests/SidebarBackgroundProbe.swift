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
  }
}
