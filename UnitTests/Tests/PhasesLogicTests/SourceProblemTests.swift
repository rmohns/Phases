import Foundation
import Testing
@testable import PhasesLogic

/// [D-source-problems] [D-refused-shown]
struct SourceProblemTests {
  // MARK: Telling the cause

  @Test func folderNotFoundWhenNoRouteShowsIt() {
    #expect(SourceProblem.forFolder(bookmark: .missing, location: .missing) == .notFound)
    #expect(SourceProblem.forFolder(bookmark: nil, location: .missing) == .notFound)
    #expect(SourceProblem.forFolder(bookmark: nil, location: nil) == .notFound)
  }

  @Test func anyRefusedRouteMeansNoPermission() {
    #expect(SourceProblem.forFolder(bookmark: .notPermitted, location: .missing) == .notPermitted)
    #expect(SourceProblem.forFolder(bookmark: .missing, location: .notPermitted) == .notPermitted)
    #expect(SourceProblem.forFolder(bookmark: nil, location: .notPermitted) == .notPermitted)
  }

  @Test func photosCause() {
    #expect(SourceProblem.forPhotos(accessAllowed: false) == .photosAccessOff)
    #expect(SourceProblem.forPhotos(accessAllowed: true) == .notInPhotos)
  }

  // MARK: Folder state, on real folders

  @Test func folderStates() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: "SourceProblemTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }

    #expect(SourceProblem.state(of: root) == .readable)
    #expect(SourceProblem.state(of: root.appending(path: "gone", directoryHint: .isDirectory)) == .missing)

    let file = root.appending(path: "file.jpg")
    try Data().write(to: file)
    #expect(SourceProblem.state(of: file) == .missing, "A file isn't a folder")

    let locked = root.appending(path: "locked", directoryHint: .isDirectory)
    try fm.createDirectory(at: locked, withIntermediateDirectories: true)
    try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked.path(percentEncoded: false))
    defer { try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path(percentEncoded: false)) }
    #expect(SourceProblem.state(of: locked) == .notPermitted, "There, but can't be listed")
  }

  // MARK: Words

  @Test func labelsAreDistinct() {
    let all: [SourceProblem] = [.notFound, .notPermitted, .photosAccessOff, .notInPhotos]
    #expect(Set(all.map(\.label)).count == all.count)
    #expect(Set(all.map { $0.explanation() }).count == all.count)
    #expect(!all.map(\.label).contains("Can't open"))
  }

  @Test func folderExplanationsPointToLocate() {
    #expect(SourceProblem.notFound.explanation().contains("Locate…"))
    #expect(SourceProblem.notPermitted.explanation().contains("Locate…"))
    #expect(SourceProblem.photosAccessOff.explanation().contains("Privacy & Security"))
  }

  @Test func photosFolderSaysFolder() {
    #expect(SourceProblem.notInPhotos.explanation().contains("This album"))
    #expect(SourceProblem.notInPhotos.explanation(isPhotosFolder: true).contains("This folder"))
  }

  @Test func refusedSummaryAndList() {
    #expect(SourceProblem.refusedSummary(count: 2) == "2 can't be read")
    let two = SourceProblem.refusedExplanation(["_link.png", "Winter/old.jpg"])
    #expect(two.contains("_link.png, Winter/old.jpg."))
    #expect(!two.contains("more"))
  }

  @Test func refusedListStopsAtTen() {
    let names = (1...13).map { "link\($0).png" }
    let text = SourceProblem.refusedExplanation(names)
    #expect(text.contains("link10.png, and 3 more."))
    #expect(!text.contains("link11.png"))
  }
}
