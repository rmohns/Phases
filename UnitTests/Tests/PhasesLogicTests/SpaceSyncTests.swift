import Foundation
import Testing
@testable import PhasesLogic

/// [D-sync-spaces] Which displays a Space change brings up to date.
struct SpaceSyncTests {
  private let a = URL(fileURLWithPath: "/Pictures/a.jpg")
  private let b = URL(fileURLWithPath: "/Pictures/b.jpg")

  private func display(_ id: String = "D1", target: URL?, showing: URL?, cover: Bool = false) -> SpaceSync.Display {
    SpaceSync.Display(id: id, target: target, showing: showing, hasCoverShowing: cover)
  }

  @Test func staleSpaceIsBroughtUpToDate() {
    let result = SpaceSync.displaysToBringUpToDate(isOn: true, isPaused: false, displays: [display(target: a, showing: b)])
    #expect(result == ["D1"])
  }

  @Test func matchingSpaceIsLeftAlone() {
    let same = URL(fileURLWithPath: "/Pictures/./a.jpg")
    let result = SpaceSync.displaysToBringUpToDate(isOn: true, isPaused: false, displays: [display(target: a, showing: same)])
    #expect(result.isEmpty)
  }

  @Test func unknownWallpaperCountsAsStale() {
    let result = SpaceSync.displaysToBringUpToDate(isOn: true, isPaused: false, displays: [display(target: a, showing: nil)])
    #expect(result == ["D1"])
  }

  @Test func switchOffSyncsNothing() {
    let result = SpaceSync.displaysToBringUpToDate(isOn: false, isPaused: false, displays: [display(target: a, showing: b)])
    #expect(result.isEmpty)
  }

  @Test func pausedSyncsNothing() {
    let result = SpaceSync.displaysToBringUpToDate(isOn: true, isPaused: true, displays: [display(target: a, showing: b)])
    #expect(result.isEmpty)
  }

  @Test func coverOnTheSpaceSkipsThatDisplay() {
    let result = SpaceSync.displaysToBringUpToDate(
      isOn: true, isPaused: false,
      displays: [display("D1", target: a, showing: b, cover: true), display("D2", target: a, showing: b)]
    )
    #expect(result == ["D2"])
  }

  @Test func noFileOnHandSkipsThatDisplay() {
    let result = SpaceSync.displaysToBringUpToDate(isOn: true, isPaused: false, displays: [display(target: nil, showing: b)])
    #expect(result.isEmpty)
  }
}
