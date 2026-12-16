import AppKit

private let diagLog = Diagnostics.logger("store")

/// [D-outside-change-rule] Watches macOS's wallpaper store (read only) and
/// reports wallpapers picked outside Phases. Event-driven, no polling: it
/// watches the store's folder, because macOS replaces the file rather than
/// writing it in place (`[L-store-watch]`).
@MainActor
final class WallpaperStoreWatcher {
  static let shared = WallpaperStoreWatcher()

  /// Called with each batch of outside changes.
  var onOutsideChange: (([OutsideChange]) -> Void)?

  /// [Q-sandbox-container-home] The real home, not the container; the
  /// sandbox exception covers this folder [D-sandbox-entitlements]
  /// [Q-sandbox-store-exception].
  private let folderURL = SystemWallpaperCheck.storeFolder()
  private var source: DispatchSourceFileSystemObject?
  private var lastReading: [String: WallpaperStoreEntry] = [:]
  /// [D-outside-change-rule] The newest "last set" time seen since launch;
  /// nil until the store has been read.
  private var newestSeen: Date?
  private var ownSets: [OwnWallpaperSet] = []

  func start() {
    guard source == nil else { return }
    if let reading = read() {
      lastReading = reading
      newestSeen = OutsideChangeRule.newestSeen(nil, after: reading)
    } else {
      // [D-store-unreadable-safe] Said once, at launch.
      diagLog.log("can't read the wallpaper store: outside changes won't be noticed")
      lastReading = [:]
    }
    let fd = open(folderURL.path, O_EVTONLY)
    guard fd >= 0 else {
      diagLog.log("can't watch the store folder: errno=\(errno)")
      return
    }
    let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
    source.setEventHandler { [weak self] in
      MainActor.assumeIsolated { self?.storeChanged() }
    }
    source.setCancelHandler { close(fd) }
    source.resume()
    self.source = source
    diagLog.log("watching the store: \(self.lastReading.count) entries")
  }

  /// Called just before Phases sets a wallpaper, so the store write that
  /// follows isn't taken for an outside change.
  func noteOwnSet(_ url: URL, on screen: NSScreen) {
    guard let uuid = screen.displayUUID else {
      diagLog.log("phases-set NOT NOTED (no display UUID) on \(screen.localizedName, privacy: .public) -> \(url.lastPathComponent, privacy: .public)")
      return
    }
    let now = Date()
    ownSets.removeAll { now.timeIntervalSince($0.date) > OutsideChangeRule.ownSetWindow }
    ownSets.append(OwnWallpaperSet(displayUUID: uuid, fileName: url.lastPathComponent, date: now))
    diagLog.log("phases-set \(uuid, privacy: .public) -> \(url.lastPathComponent, privacy: .public)")
  }

  private func storeChanged() {
    // An unreadable store (mid-replace, or not allowed) keeps the last good
    // reading.
    guard let reading = read(), !reading.isEmpty else { return }
    let now = Date()
    let changes = OutsideChangeRule.changes(in: reading, newestSeen: newestSeen, ownSets: ownSets, now: now)
    // [X-display-plug-store] Every entry added, removed, or changed, so a
    // display plug can be told apart from a pick.
    if Diagnostics.isEnabled { logDiff(from: lastReading, to: reading, outside: changes.count) }
    lastReading = reading
    newestSeen = OutsideChangeRule.newestSeen(newestSeen, after: reading)
    guard !changes.isEmpty else { return }
    for change in changes {
      diagLog.log("outside change on \(change.displayUUID ?? "all displays", privacy: .public): \(change.isImage ? change.fileName ?? "image" : "system wallpaper", privacy: .public)")
    }
    onOutsideChange?(changes)
  }

  /// [X-display-plug-store] Experiment logging: one line per store write,
  /// then one per entry added, removed, or changed, and the own-set list.
  private func logDiff(from old: [String: WallpaperStoreEntry], to new: [String: WallpaperStoreEntry], outside: Int) {
    let fmt = ISO8601DateFormatter()
    fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    func describe(_ e: WallpaperStoreEntry?) -> String {
      guard let e else { return "-" }
      let set = e.lastSet.map(fmt.string(from:)) ?? "nil"
      return "\(e.isImage ? (e.fileName ?? "image?") : "system") set=\(set)"
    }
    let newestOld = newestSeen.map(fmt.string(from:)) ?? "nil"
    let screens = NSScreen.screens.map { "\($0.localizedName)=\($0.displayUUID ?? "nil")" }.joined(separator: ", ")
    diagLog.log("diff: \(old.count) -> \(new.count) entries, outside=\(outside), newestSeen=\(newestOld, privacy: .public), screens: \(screens, privacy: .public)")
    for key in Set(old.keys).union(new.keys).sorted() where old[key] != new[key] {
      let kind = old[key] == nil ? "added" : new[key] == nil ? "removed" : "changed"
      diagLog.log("diff \(kind, privacy: .public) \(key, privacy: .public): \(describe(old[key]), privacy: .public) -> \(describe(new[key]), privacy: .public)")
    }
    for own in ownSets {
      diagLog.log("diff own-set \(own.displayUUID, privacy: .public) \(own.fileName, privacy: .public) \(String(format: "%.1f", Date().timeIntervalSince(own.date)), privacy: .public)s ago")
    }
  }

  /// Every file name the store names, on every Space and display, or nil if
  /// the store can't be read. The photo cache never deletes these
  /// [D-photos-cache].
  func fileNamesInStore() -> Set<String>? {
    guard let entries = read(), !entries.isEmpty else { return nil }
    return Set(entries.values.compactMap(\.fileName))
  }

  /// The store's entries, or nil if it can't be read.
  private func read() -> [String: WallpaperStoreEntry]? {
    guard let data = try? Data(contentsOf: folderURL.appending(path: "Index.plist")) else { return nil }
    return WallpaperStoreReader.entries(fromPlist: data)
  }
}
