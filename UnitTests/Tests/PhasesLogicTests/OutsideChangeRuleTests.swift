import Foundation
import Testing
@testable import PhasesLogic

/// [D-outside-change-rule]
struct OutsideChangeRuleTests {
  let display = "37D8832A-2D66-02CA-B9F7-8F30A301B230"
  let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)

  func image(_ name: String, setAt date: Date, display: String? = nil) -> WallpaperStoreEntry {
    WallpaperStoreEntry(displayUUID: display ?? self.display, isImage: true, fileName: name, lastSet: date)
  }

  /// One step: the newest time seen is what the earlier reading held.
  func changes(
    from old: [String: WallpaperStoreEntry], to new: [String: WallpaperStoreEntry],
    ownSets: [OwnWallpaperSet] = [], now: Date
  ) -> [OutsideChange] {
    let seen = old.isEmpty ? nil : OutsideChangeRule.newestSeen(nil, after: old)
    return OutsideChangeRule.changes(in: new, newestSeen: seen, ownSets: ownSets, now: now)
  }

  @Test func pickInSystemSettingsCounts() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    let new = ["space/A/\(display)": image("Ergo.jpg", setAt: t0 + 60)]
    let found = changes(from: old, to: new, ownSets: [], now: t0 + 61)
    #expect(found == [OutsideChange(displayUUID: display, fileName: "Ergo.jpg", isImage: true)])
  }

  @Test func phasesOwnSetDoesNotCount() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    let new = ["space/A/\(display)": image("Ergo.jpg", setAt: t0 + 60)]
    let own = [OwnWallpaperSet(displayUUID: display, fileName: "Ergo.jpg", date: t0 + 59.75)]
    #expect(changes(from: old, to: new, ownSets: own, now: t0 + 60.1).isEmpty)
  }

  @Test func oldOwnSetOfTheSameImageCountsAgain() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    let new = ["space/A/\(display)": image("Ergo.jpg", setAt: t0 + 600)]
    let own = [OwnWallpaperSet(displayUUID: display, fileName: "Ergo.jpg", date: t0 + 60)]
    #expect(changes(from: old, to: new, ownSets: own, now: t0 + 600).count == 1)
  }

  @Test func ownSetOnAnotherDisplayDoesNotExcuse() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    let new = ["space/A/\(display)": image("Ergo.jpg", setAt: t0 + 60)]
    let own = [OwnWallpaperSet(displayUUID: "OTHER", fileName: "Ergo.jpg", date: t0 + 59.75)]
    #expect(changes(from: old, to: new, ownSets: own, now: t0 + 60).count == 1)
  }

  /// Opening or quitting System Settings and switching Spaces only touch
  /// "last used" (`[L-store-watch]`), which the reading leaves out.
  @Test func unchangedLastSetDoesNotCount() {
    let entries = ["space/A/\(display)": image("Canyon.png", setAt: t0), "space/B/\(display)": image("Ergo.jpg", setAt: t0)]
    #expect(changes(from: entries, to: entries, ownSets: [], now: t0 + 60).isEmpty)
  }

  @Test func aerialPickCounts() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    let aerial = WallpaperStoreEntry(displayUUID: display, isImage: false, fileName: nil, lastSet: t0 + 60)
    let found = changes(from: old, to: ["space/A/\(display)": aerial], now: t0 + 61)
    #expect(found == [OutsideChange(displayUUID: display, fileName: nil, isImage: false)])
  }

  @Test func twoEntriesForOnePickReportOnce() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0), "space/A/default": image("Canyon.png", setAt: t0, display: nil)]
    var new = old
    new["space/A/\(display)"] = image("Ergo.jpg", setAt: t0 + 60)
    new["space/A/default"] = WallpaperStoreEntry(displayUUID: nil, isImage: true, fileName: "Ergo.jpg", lastSet: t0 + 60)
    let found = changes(from: old, to: new, ownSets: [], now: t0 + 61)
    #expect(found.count == 2)
    #expect(found.contains { $0.displayUUID == nil })
  }

  @Test func newEntryCounts() {
    let old = ["space/A/\(display)": image("Canyon.png", setAt: t0)]
    var new = old
    new["space/B/\(display)"] = image("Ergo.jpg", setAt: t0 + 60)
    #expect(changes(from: old, to: new, ownSets: [], now: t0 + 61).count == 1)
  }

  /// Issue #29: a new Space (Mission Control's +, or an app going full
  /// screen) gets entries copied from the display, keeping its old
  /// "last set" time (`[L-new-space-pauses]`).
  @Test func newSpaceCopyingTheDisplayDoesNotCount() {
    let old = [
      "display/\(display)": image("Neon.jpg", setAt: t0),
      "space/A/\(display)": image("Neon.jpg", setAt: t0),
    ]
    var new = old
    new["space/B/default"] = image("Neon.jpg", setAt: t0, display: nil)
    new["space/B/\(display)"] = image("Neon.jpg", setAt: t0)
    #expect(changes(from: old, to: new, ownSets: [], now: t0 + 3600).isEmpty)
  }

  /// A pick on a Space that's new since the last reading stamps the
  /// current time, which is newer than anything already in the store.
  @Test func pickOnANewSpaceCounts() {
    let old = ["space/A/\(display)": image("Neon.jpg", setAt: t0)]
    var new = old
    new["space/B/\(display)"] = image("Ergo.jpg", setAt: t0 + 3600)
    let found = changes(from: old, to: new, ownSets: [], now: t0 + 3601)
    #expect(found == [OutsideChange(displayUUID: display, fileName: "Ergo.jpg", isImage: true)])
  }

  /// [Q-display-plug-swaps-entries] Run 1 of `[X-display-plug-store]`:
  /// unplugging a display swapped entries back to older saved values, and
  /// replugging swapped them forward again. Neither is a pick.
  @Test func displayUnplugAndReplugSwapsDoNotCount() {
    let cinema = "8B2A22B6"
    let before = [
      "display/\(cinema)": image("Misty.png", setAt: t0 + 100, display: cinema),
      "space/7BDB/default": image("Lake.jpeg", setAt: t0 + 100, display: nil),
      "space//default": image("Misty.png", setAt: t0 - 4_000_000, display: nil),
    ]
    let unplugged = [
      "display/\(cinema)": image("Bamboo.jpg", setAt: t0 - 600_000, display: cinema),
      "space/7BDB/default": image("Ergo.jpg", setAt: t0 - 3_000_000, display: nil),
      "space//default": image("NoSignal.png", setAt: t0 - 6_000_000, display: nil),
    ]
    var seen = OutsideChangeRule.newestSeen(nil, after: before)
    #expect(OutsideChangeRule.changes(in: unplugged, newestSeen: seen, ownSets: [], now: t0 + 160).isEmpty)
    seen = OutsideChangeRule.newestSeen(seen, after: unplugged)
    #expect(OutsideChangeRule.changes(in: before, newestSeen: seen, ownSets: [], now: t0 + 180).isEmpty)
    // A real pick afterwards still counts.
    seen = OutsideChangeRule.newestSeen(seen, after: before)
    var picked = before
    picked["display/\(cinema)"] = image("Ergo.jpg", setAt: t0 + 200, display: cinema)
    #expect(OutsideChangeRule.changes(in: picked, newestSeen: seen, ownSets: [], now: t0 + 201)
      == [OutsideChange(displayUUID: cinema, fileName: "Ergo.jpg", isImage: true)])
  }

  /// The old rule compared with the previous reading only, so an entry
  /// coming back to a time seen two readings ago counted.
  @Test func entryReturningToAnEarlierTimeDoesNotCount() {
    let a = ["space/A/\(display)": image("Canyon.png", setAt: t0 + 60)]
    let b = ["space/A/\(display)": image("Neon.jpg", setAt: t0)]
    var seen = OutsideChangeRule.newestSeen(nil, after: a)
    seen = OutsideChangeRule.newestSeen(seen, after: b)
    #expect(seen == t0 + 60)
    #expect(OutsideChangeRule.changes(in: a, newestSeen: seen, ownSets: [], now: t0 + 100).isEmpty)
  }

  @Test func nothingReadYetMeansNoMark() {
    #expect(OutsideChangeRule.newestSeen(nil, after: [:]) == nil)
  }

  @Test func unreadableEarlierReadingCountsNothing() {
    let new = ["space/A/\(display)": image("Ergo.jpg", setAt: t0 + 60)]
    #expect(changes(from: [:], to: new, ownSets: [], now: t0 + 61).isEmpty)
  }

  @Test func readerFindsEntriesAndFileNames() throws {
    let configuration = try PropertyListSerialization.data(
      fromPropertyList: ["type": "imageFile", "url": ["relative": "file:///Users/me/Pictures/Ergo%20Proxy.jpg"]],
      format: .binary, options: 0)
    func desktop(_ provider: String, _ config: Data?, _ date: Date) -> [String: Any] {
      var choice: [String: Any] = ["Provider": provider]
      if let config { choice["Configuration"] = config }
      return ["Desktop": ["Content": ["Choices": [choice]], "LastSet": date, "LastUse": date]]
    }
    let store: [String: Any] = [
      "AllSpacesAndDisplays": desktop(WallpaperStoreReader.imageProvider, configuration, t0),
      "Spaces": ["SPACE": ["Default": desktop("default", nil, t0), "Displays": [display: desktop("com.apple.wallpaper.choice.aerials", nil, t0 + 5)]]],
    ]
    let entries = WallpaperStoreReader.entries(in: store)
    #expect(entries["all"] == WallpaperStoreEntry(displayUUID: nil, isImage: true, fileName: "Ergo Proxy.jpg", lastSet: t0))
    #expect(entries["space/SPACE/default"]?.isImage == false)
    #expect(entries["space/SPACE/\(display)"] == WallpaperStoreEntry(displayUUID: display, isImage: false, fileName: nil, lastSet: t0 + 5))
  }
}
