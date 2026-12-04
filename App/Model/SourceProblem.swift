import Foundation

/// [D-source-problems] Why a source can't be opened, so its Settings row
/// can say so instead of a bare "Can't open". File system only, no AppKit,
/// so the unit tests can reach it.
enum SourceProblem: Equatable {
  /// A folder with nothing at its bookmark or saved location.
  case notFound
  /// A folder that's there, but macOS doesn't let Phases read it.
  case notPermitted
  /// A Photos source while Photos access is off.
  case photosAccessOff
  /// A Photos album or folder that's gone from Photos.
  case notInPhotos

  /// What one route to a folder (its bookmark, or its saved location) led to.
  enum FolderState: Equatable {
    case readable
    /// Something macOS refused to let Phases look at or list.
    case notPermitted
    /// Nothing there, or something that isn't a folder.
    case missing
  }

  /// [D-source-problems] The cause for a folder source that couldn't be
  /// opened, from what each route led to (nil: no such route, e.g. no
  /// bookmark). Any sign the folder exists wins over "not found", which
  /// would then be untrue.
  static func forFolder(bookmark: FolderState?, location: FolderState?) -> SourceProblem {
    [bookmark, location].contains(.notPermitted) ? .notPermitted : .notFound
  }

  /// [D-source-problems] The cause for a Photos source that couldn't be
  /// opened.
  static func forPhotos(accessAllowed: Bool) -> SourceProblem {
    accessAllowed ? .notInPhotos : .photosAccessOff
  }

  /// Whether a folder can be read, could be but macOS refuses, or isn't
  /// there. Call with the folder's security scope open, if it has one.
  static func state(of folder: URL) -> FolderState {
    var info = stat()
    if stat(folder.path(percentEncoded: false), &info) != 0 {
      return [EPERM, EACCES].contains(errno) ? .notPermitted : .missing
    }
    guard info.st_mode & S_IFMT == S_IFDIR else { return .missing }
    do {
      _ = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
      return .readable
    } catch {
      return FolderScan.isNotPermitted(error) ? .notPermitted : .missing
    }
  }

  /// The row's short label, in place of the image count.
  var label: String {
    switch self {
    case .notFound: "Not found"
    case .notPermitted: "No permission"
    case .photosAccessOff: "No Photos access"
    case .notInPhotos: "Not in Photos"
    }
  }

  /// The label's tooltip: what happened and what to do. `isPhotosFolder`
  /// picks "folder" over "album" for a Photos folder of albums.
  func explanation(isPhotosFolder: Bool = false) -> String {
    switch self {
    case .notFound:
      "Phases can't find this folder. It may have been moved, renamed, or deleted, or be on a drive that isn't connected. Use Locate… to choose it again."
    case .notPermitted:
      "This folder is there, but macOS doesn't let Phases read it. Use Locate… to choose it again, which gives Phases permission."
    case .photosAccessOff:
      "Phases isn't allowed to use Photos. Turn it on in System Settings › Privacy & Security › Photos."
    case .notInPhotos:
      "This \(isPhotosFolder ? "folder" : "album") is no longer in Photos. It may have been deleted. Remove it, or add the \(isPhotosFolder ? "folder" : "album") again."
    }
  }

  // MARK: - Items that can't be read [D-refused-shown]

  /// How many names a tooltip lists before "and N more".
  static let refusedListLimit = 10

  /// `2 can't be read`, after a source's count.
  static func refusedSummary(count: Int) -> String {
    "\(count.formatted()) can't be read"
  }

  /// The tooltip naming the refused items, by path in the source.
  static func refusedExplanation(_ names: [String]) -> String {
    let shown = names.prefix(refusedListLimit).joined(separator: ", ")
    let more = names.count > refusedListLimit ? ", and \((names.count - refusedListLimit).formatted()) more" : ""
    return "Phases isn't permitted to read these, so their images aren't shown: \(shown)\(more). Links and aliases that point outside the folder can't be read; use Grant Access… to let Phases read them, or move the images into the folder."
  }
}
