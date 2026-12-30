import AppKit
import PhasesUIDriver
import Testing

extension PhasesUITests {
  /// [D-image-menu] Show in Finder on a folder image (GitHub issue #45).
  @Suite(.enabled(if: !PhasesUITests.isSlowRun))
  @MainActor
  struct ImageMenuTests {
    @Test func showInFinderOpensTheFolderAndSelectsNothing() async throws {
      let finder = try #require(
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first, "Finder isn't running")
      let finderAX = AXNode.application(pid: finder.processIdentifier)
      let folderWindows = {
        finderAX.nodes(kAXWindowsAttribute).filter { ($0.title ?? "").contains(TestImages.secondFolderName) }
      }
      try await withPhases(imageFolders: [TestImages.secondFolder]) { app in
        let image = try await waitFor("Second Image 02") {
          try? app.window().first { $0.role == "AXButton" && $0.label == "Second Image 02.png" }
        }
        let items = try await app.openContextMenu(on: image)
        #expect(items.map(\.title) == ["Show in Finder"], "The menu: \(items.map(\.summary))")
        let item = try #require(items.first, "No context menu on a folder image")
        try await app.chooseContextMenuItem(item)
        defer {
          // Only the window this test opened, by its test folder's name.
          for window in folderWindows() {
            window.node(kAXCloseButtonAttribute)?.perform(kAXPressAction)
          }
        }
        try await waitUntil("a Finder window on the test folder", timeout: .seconds(8)) { !folderWindows().isEmpty }
        let selected = try? await waitFor("the file to be selected in Finder", timeout: .seconds(4)) {
          folderWindows().first?.first { $0.isSelected && $0.allText.contains("Second Image 02") }
        }
        #expect(selected != nil, "Finder didn't select Second Image 02.png")
        #expect(!image.isSelected, "Show in Finder selected the image for the phase")
      }
    }
  }
}
