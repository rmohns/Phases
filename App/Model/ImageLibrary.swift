import AppKit
import Observation
import QuickLookThumbnailing

private let diagLog = Diagnostics.logger("sources")

/// The user's image sources and the images in them [D-image-sources].
/// Images are named by source ID and path within the source
/// [D-source-names].
@MainActor
@Observable
final class ImageLibrary {
  /// The sources in the library's order. The order belongs to the user and
  /// is stored as its own list; nothing may assume a source's place.
  private(set) var sources: [ImageSource] = []
  private(set) var listing = LibraryListing()
  /// Images per source at the last reload.
  private(set) var imageCounts: [String: Int] = [:]
  /// [D-source-problems] Why each source that couldn't be opened at the
  /// last reload couldn't be.
  private(set) var sourceProblems: [String: SourceProblem] = [:]
  /// Sources whose folder couldn't be opened at the last reload.
  var unreachableSources: Set<String> { Set(sourceProblems.keys) }
  /// [D-refused-shown] Per source, the items macOS wouldn't let Phases
  /// read at the last reload, by path in the source, in display order.
  private(set) var refusedItems: [String: [String]] = [:]
  /// Photos sources that are shared albums, at the last reload.
  private(set) var sharedAlbumSources: Set<String> = []

  /// Where each source's folder was found at the last reload.
  @ObservationIgnored private var folderURLs: [String: URL] = [:]
  /// [D-link-access] Each source's granted folders that resolved at the
  /// last reload; opened whenever the source is.
  @ObservationIgnored private var grantedURLs: [String: [URL]] = [:]
  /// Set when the saved list didn't decode, so it isn't overwritten.
  @ObservationIgnored private var isSavingBlocked = false

  /// The Photos library [D-photos-sources]: PhotoKit, or in UI test mode
  /// the fake one [D-fake-photos], or none (test mode without it).
  @ObservationIgnored let photos: PhotosProvider?
  /// [D-photos-cache]
  @ObservationIgnored let photoCache = PhotoCache()
  /// Called after Photos reports a change and the library has reloaded
  /// [D-photos-changes]; the scheduler re-evaluates.
  @ObservationIgnored var onPhotosChange: (() -> Void)?
  /// [D-photos-cache-cleanup] Called after a source is added, removed, or
  /// put back; the scheduler cleans up the photo cache.
  @ObservationIgnored var onSourcesChange: (() -> Void)?
  @ObservationIgnored private var photosChangeTask: Task<Void, Never>?
  @ObservationIgnored private var photoFileNames: [String: String] = [:]
  /// Mirrors the provider's access, so views update when it's answered.
  private(set) var photosAccess = PhotosAccess.notDetermined

  /// [D-grid-collapse] [D-grid-collapse-saved] The grid's collapsed
  /// headings, by `GridOutline.Heading.key`: one state for the whole grid,
  /// kept across launches. Removing a source leaves its entries, so undo
  /// brings its headings back as they were.
  private(set) var collapsedHeadings: Set<String> = [] {
    didSet { SettingsStore.defaults.set(collapsedHeadings.sorted(), forKey: Keys.collapsedHeadings) }
  }

  private enum Keys {
    static let sources = "imageSources"
    static let order = "imageSourceOrder"
    static let collapsedHeadings = "collapsedGridHeadings"
  }

  init() {
    // Read in test mode too: its store lasts while the instance runs
    // [D-ui-test-mode].
    collapsedHeadings = Set(SettingsStore.defaults.stringArray(forKey: Keys.collapsedHeadings) ?? [])
    if UITestMode.isOn {
      // [D-ui-test-mode] The harness's folders, never the user's.
      sources = UITestMode.imageSources
      photos = UITestMode.photosFolder.map { FakePhotosProvider(root: $0, refuses: UITestMode.photosRefused) }
    } else {
      photos = PhotoKitProvider()
      load()
    }
    photosAccess = photos?.access ?? .notDetermined
    photos?.onChange = { [weak self] in self?.photosChanged() }
    reload()
  }

  /// [D-photos-changes] Photos reports changes in bursts (five in three
  /// minutes for one add and one remove, LEARNINGS.md
  /// `[L-photos-x5-observer]`), so reloads wait for a quiet second.
  private func photosChanged() {
    photosChangeTask?.cancel()
    photosChangeTask = Task { @MainActor [weak self] in
      try? await Task.sleep(for: .seconds(1))
      guard !Task.isCancelled, let self else { return }
      self.reload()
      self.onPhotosChange?()
    }
  }

  /// [D-photos-permission] Asked only from Add Photos Album….
  func requestPhotosAccess() async -> PhotosAccess {
    guard let photos else { return .denied }
    let access = await photos.requestAccess()
    photosAccess = access
    reload()
    return access
  }

  // MARK: - Reading

  var names: [String] { listing.names }
  var groups: [LibraryListing.Group] { listing.groups }

  /// The grid with collapsed headings folded away [D-grid-collapse].
  var outline: GridOutline {
    GridOutline(groups: listing.groups, collapsed: collapsedHeadings)
  }

  /// [D-grid-collapse] Collapses or expands headings in the grid.
  func setCollapsed(_ headings: [GridOutline.Heading], _ isCollapsed: Bool) {
    let keys = headings.map(\.key)
    var updated = collapsedHeadings
    if isCollapsed { updated.formUnion(keys) } else { updated.subtract(keys) }
    if updated != collapsedHeadings { collapsedHeadings = updated }
  }

  func contains(_ name: String) -> Bool {
    listing.contains(name)
  }

  /// How many of `names` are in the library now; missing ones don't count.
  func availableCount(of names: [String]) -> Int {
    names.filter(contains).count
  }

  func url(for name: String) -> URL? {
    listing.url(for: name)
  }

  /// The library image at `url`, following links, or nil if it isn't one.
  /// A photo cache file maps back to its photo [D-photos-cache].
  func name(for url: URL) -> String? {
    listing.name(for: url) ?? photoCache.photoID(forFile: url).flatMap(listing.name(forPhoto:))
  }

  /// Whether `name` is a photo from a Photos source, which has no file
  /// until it's fetched [D-photos-fetch-ahead].
  func isPhoto(_ name: String) -> Bool {
    StoredImageName.source(of: name).flatMap(source(withID:))?.isPhotos ?? false
  }

  /// The photo's ID, if `name` is a photo.
  func photoID(of name: String) -> String? {
    isPhoto(name) ? PhotoImageName.photo(ofStoredName: name) : nil
  }

  /// The photo's cached file as it is now, without fetching.
  func cachedFile(for name: String) -> URL? {
    guard let photos, let photoID = photoID(of: name), let info = photos.photoInfo(photoID) else { return nil }
    return photoCache.file(for: photoID, info: info)
  }

  /// The photo's file, fetching it if needed; nil if it isn't a photo.
  func fetchPhoto(_ name: String) -> Task<URL?, Never>? {
    guard let photos, let photoID = photoID(of: name) else { return nil }
    return photoCache.fetch(photoID, from: photos)
  }

  /// Whether the photo cache has any files, so cleanup still runs after
  /// the last Photos source is removed [D-photos-cache].
  var photoCacheIsEmpty: Bool {
    ((try? FileManager.default.contentsOfDirectory(atPath: photoCache.folder.path(percentEncoded: false))) ?? [])
      .allSatisfy { $0 == "index.json" || $0.hasPrefix(".") }
  }

  /// [D-photos-cache-cleanup] Rule 1's test, or nil while any Photos source
  /// can't be opened (access off, the library not ready), so a passing
  /// failure never empties the cache. With no Photos sources, no file is
  /// in one.
  func photoCacheSourceCheck() -> PhotoCache.SourceCheck? {
    let photoSources = sources.filter(\.isPhotos)
    guard !photoSources.contains(where: { unreachableSources.contains($0.id) }) else { return nil }
    guard let photos else { return photoSources.isEmpty ? { _, _ in false } : nil }
    let inSources = Set(listing.names.compactMap { isPhoto($0) ? PhotoImageName.photo(ofStoredName: $0) : nil })
    return { photoID, fileName in
      guard inSources.contains(photoID), let info = photos.photoInfo(photoID) else { return false }
      // An older file from before an edit is gone too [D-photos-version].
      return PhotoCacheRules.isCurrentFile(fileName, photoID: photoID, modified: info.modified)
    }
  }

  /// A file for each image that's on hand now: a folder's file, or a
  /// photo already in the cache [D-photos-fetch-ahead].
  func fileOnHand(for name: String) -> URL? {
    // A photo gone from its album is missing, even with a cached copy
    // [D-photos-fetch-ahead].
    guard contains(name) else { return nil }
    return url(for: name) ?? cachedFile(for: name)
  }

  /// The selected images that still exist, in library order.
  func availableImages(_ selection: [String]) -> [String] {
    listing.available(selection)
  }

  func source(withID id: String) -> ImageSource? {
    sources.first { $0.id == id }
  }

  /// The folder's or album's name, for headings and Settings rows.
  func displayName(of source: ImageSource) -> String {
    if source.isPhotos { return source.title ?? "" }
    let name = (source.location as NSString).lastPathComponent
    return name.isEmpty ? source.location : name
  }

  /// The path within its source, for labels: `Winter/snow.jpg`.
  static func path(of name: String) -> String {
    StoredImageName.path(of: name)
  }

  static func fileName(of name: String) -> String {
    (path(of: name) as NSString).lastPathComponent
  }

  /// The image's file name for its caption: a folder image's own, or a
  /// photo's original file name from Photos, remembered once looked up.
  func fileName(of name: String) -> String {
    guard let photoID = photoID(of: name) else { return Self.fileName(of: name) }
    if let known = photoFileNames[photoID] { return known }
    let fileName = photos?.fileName(ofPhoto: photoID) ?? "Photo"
    photoFileNames[photoID] = fileName
    return fileName
  }

  func reload() {
    var scans: [(sourceID: String, entries: [LibraryListing.Entry])] = []
    var counts: [String: Int] = [:]
    var problems: [String: SourceProblem] = [:]
    var refused: [String: [String]] = [:]
    var renamed = false
    var shared: Set<String> = []
    for source in sources {
      if source.isPhotos {
        // [D-photos-sources] Nil when access is off or the album is gone.
        guard let photosID = source.photosID, let contents = photos?.contents(of: source.kind, id: photosID) else {
          // [D-source-problems]
          problems[source.id] = .forPhotos(accessAllowed: photos?.access == .allowed)
          counts[source.id] = 0
          continue
        }
        // [D-photos-names] Renamed or moved in Photos: rows and headings follow.
        if let index = sources.firstIndex(where: { $0.id == source.id }),
          sources[index].title != contents.title || sources[index].location != contents.location
        {
          sources[index].title = contents.title
          sources[index].location = contents.location
          renamed = true
        }
        if contents.isShared { shared.insert(source.id) }
        let entries = contents.entries
        scans.append((source.id, entries))
        counts[source.id] = entries.count
        continue
      }
      let found = folderURL(for: source)
      guard let folder = found.url else {
        problems[source.id] = found.problem ?? .notFound
        counts[source.id] = 0
        continue
      }
      // [D-follow-links] [D-scan-each-folder-once] [D-scoped-bookmarks]
      // [D-link-access] With the source's granted folders open too, so its
      // links into them can be followed.
      let granted = Self.resolveGrants(of: source)
      grantedURLs[source.id] = granted
      let result = withAccess(to: [folder] + granted) {
        FolderScan.scan(folder, includesSubfolders: source.includesSubfolders)
      }
      // [D-links-outside-refused] Skipped, but named, so a missing image
      // can be explained.
      for name in result.refused {
        diagLog.log("source \(source.id, privacy: .public): not permitted to read \(name.isEmpty ? "the folder" : name, privacy: .public)")
      }
      // [D-source-problems] The folder itself refused is a source problem;
      // [D-refused-shown] anything inside it is counted on the row.
      if result.refused.contains("") {
        problems[source.id] = .notPermitted
        counts[source.id] = 0
        continue
      }
      if !result.refused.isEmpty { refused[source.id] = result.refused }
      let items = result.items
      scans.append((source.id, items.map(LibraryListing.Entry.init)))
      counts[source.id] = items.count
    }
    if renamed { save() }
    listing = LibraryListing(sources: scans)
    imageCounts = counts
    sourceProblems = problems
    refusedItems = refused
    sharedAlbumSources = shared
    photosAccess = photos?.access ?? .notDetermined
  }

  /// Whether the source is a shared album, for its Settings row.
  func isSharedAlbum(_ source: ImageSource) -> Bool {
    sharedAlbumSources.contains(source.id)
  }

  func thumbnail(for name: String, size: CGSize, scale: CGFloat) async -> NSImage? {
    if let photos, let photoID = photoID(of: name) {
      return await photos.thumbnail(photoID: photoID, size: size, scale: scale)
    }
    guard let url = url(for: name) else { return nil }
    // [D-scoped-bookmarks] [D-link-access] The source and its granted folders.
    let sourceID = StoredImageName.source(of: name)
    let scopes = (sourceID.flatMap { folderURLs[$0] }.map { [$0] } ?? []) + (sourceID.flatMap { grantedURLs[$0] } ?? [])
    let opened = scopes.filter { $0.startAccessingSecurityScopedResource() }
    defer { opened.forEach { $0.stopAccessingSecurityScopedResource() } }
    let request = QLThumbnailGenerator.Request(
      fileAt: url,
      size: size,
      scale: scale,
      representationTypes: .thumbnail
    )
    let representation = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
    return representation?.nsImage
  }

  /// Runs `body` with every reachable source open [D-scoped-bookmarks],
  /// for work that reads image files, such as setting the wallpaper.
  func withAccessToAllSources<T>(_ body: () throws -> T) rethrows -> T {
    // [D-link-access] Granted folders too.
    let scopes = sources.compactMap { folderURLs[$0.id] } + sources.flatMap { grantedURLs[$0.id] ?? [] }
    let opened = scopes.filter { $0.startAccessingSecurityScopedResource() }
    defer { opened.forEach { $0.stopAccessingSecurityScopedResource() } }
    return try body()
  }

  // MARK: - Changing sources

  enum AddResult: Equatable {
    case added(String)
    /// The folder is already a source [D-image-sources].
    case existing(String)
  }

  /// Adds `url` as a new source at the end, or finds the source it already is.
  @discardableResult
  func addFolder(_ url: URL) -> AddResult {
    for source in sources {
      if let folder = folderURLs[source.id], FolderScan.isSameFolder(folder, url) {
        return .existing(source.id)
      }
    }
    let source = ImageSource(
      id: ImageSource.makeID(avoiding: Set(sources.map(\.id))),
      bookmark: Self.scopedBookmark(for: url),
      location: SourceLocation.string(for: url)
    )
    sources.append(source)
    folderURLs[source.id] = url
    save()
    reload()
    onSourcesChange?()
    return .added(source.id)
  }

  /// Adds a Photos album or folder of albums as a new source at the end, or
  /// finds the source it already is [D-photos-sources].
  @discardableResult
  func addPhotos(_ collection: PhotosCollection) -> AddResult {
    if let existing = sources.first(where: { $0.isPhotos && $0.photosID == collection.id }) {
      return .existing(existing.id)
    }
    let source = ImageSource(
      id: ImageSource.makeID(avoiding: Set(sources.map(\.id))),
      kind: collection.sourceKind,
      location: collection.location,
      photosID: collection.id,
      title: collection.title
    )
    sources.append(source)
    save()
    reload()
    onSourcesChange?()
    return .added(source.id)
  }

  /// Reorders sources, as `List`'s move does [D-image-sources]. Changes
  /// the library's order and nothing else.
  func moveSources(fromOffsets offsets: IndexSet, toOffset destination: Int) {
    sources.move(fromOffsets: offsets, toOffset: destination)
    save()
    reload()
  }

  /// Where the source's folder was found at the last reload.
  func folder(of id: String) -> URL? {
    folderURLs[id]
  }

  /// Removes the source. Selections of its images then show as missing;
  /// adding the folder again makes a new source.
  /// Returns what undo needs to put it back [D-undo-remove-source].
  @discardableResult
  func removeSource(_ id: String) -> (source: ImageSource, index: Int)? {
    guard let index = sources.firstIndex(where: { $0.id == id }) else { return nil }
    let source = sources.remove(at: index)
    folderURLs[id] = nil
    grantedURLs[id] = nil
    save()
    reload()
    onSourcesChange?()
    return (source, index)
  }

  /// [D-undo-remove-source] Puts a removed source back at its old place,
  /// with its ID, so phases' selections of its images come back.
  func restoreSource(_ source: ImageSource, at index: Int) {
    guard !sources.contains(where: { $0.id == source.id }) else { return }
    sources.insert(source, at: min(index, sources.count))
    save()
    reload()
    onSourcesChange?()
  }

  func setIncludesSubfolders(_ isOn: Bool, for id: String) {
    guard let index = sources.firstIndex(where: { $0.id == id }) else { return }
    sources[index].includesSubfolders = isOn
    save()
    reload()
  }

  /// Points a source at `url`, keeping its ID so its selections come back.
  func locate(_ id: String, at url: URL) {
    guard let index = sources.firstIndex(where: { $0.id == id }) else { return }
    sources[index].bookmark = Self.scopedBookmark(for: url)
    sources[index].location = SourceLocation.string(for: url)
    folderURLs[id] = url
    save()
    reload()
  }

  /// [D-link-access] Where Grant Access… starts: the folder holding the
  /// first refused item's target, else the source's folder.
  func grantStartFolder(for id: String) -> URL? {
    guard let folder = folderURLs[id] else { return nil }
    guard let first = refusedItems[id]?.first else { return folder }
    return withAccess(to: folder) { FolderScan.grantStartFolder(forRefused: first, in: folder) }
  }

  /// [D-link-access] Saves `url` as one of the source's granted folders,
  /// unless it's one already or inside one, then reloads.
  func grantAccess(_ id: String, to url: URL) {
    guard let index = sources.firstIndex(where: { $0.id == id }) else { return }
    if (grantedURLs[id] ?? []).contains(where: { FolderScan.isWithin(url, $0) }) {
      diagLog.log("source \(id, privacy: .public): \(url.lastPathComponent, privacy: .public) is already granted")
      return
    }
    guard let data = Self.scopedBookmark(for: url) else { return }
    sources[index].grantedFolders.append(data)
    diagLog.log("source \(id, privacy: .public): granted \(url.lastPathComponent, privacy: .public)")
    save()
    reload()
  }

  /// [D-link-access] The granted folders whose bookmarks still lead to a
  /// folder; one that stopped working is just not opened.
  private static func resolveGrants(of source: ImageSource) -> [URL] {
    source.grantedFolders.compactMap { data in
      var isStale = false
      guard let url = try? URL(
        resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI, .withoutMounting],
        bookmarkDataIsStale: &isStale
      ) else {
        diagLog.log("source \(source.id, privacy: .public): a granted folder's bookmark doesn't resolve")
        return nil
      }
      return url
    }
  }

  // MARK: - Finding folders

  /// The source's folder, from its bookmark, else its saved location
  /// [D-source-location]; with no URL, why neither led to a folder Phases
  /// can read [D-source-problems].
  private func folderURL(for source: ImageSource) -> (url: URL?, problem: SourceProblem?) {
    if let url = folderURLs[source.id], Self.isFolder(url) { return (url, nil) }
    folderURLs[source.id] = nil
    var bookmarkState: SourceProblem.FolderState?
    if let data = source.bookmark {
      var isStale = false
      // Without mounting: an unreachable source is retried at every reload.
      if let url = try? URL(
        resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI, .withoutMounting],
        bookmarkDataIsStale: &isStale
      ) {
        let state = withAccess(to: url) { SourceProblem.state(of: url) }
        if state == .readable {
          diagLog.log("source \(source.id, privacy: .public) found by its bookmark\(isStale ? " (stale)" : "", privacy: .public)")
          folderURLs[source.id] = url
          // The folder may have moved or been renamed: keep the location
          // shown in Settings, and the fallback below, up to date.
          if isStale || SourceLocation.string(for: url) != source.location {
            update(source.id, at: url)
          }
          return (url, nil)
        }
        bookmarkState = state
      } else {
        bookmarkState = .missing
      }
    }
    let url = SourceLocation.url(for: source.location)
    let locationState: SourceProblem.FolderState? = source.location.isEmpty ? nil : SourceProblem.state(of: url)
    // [D-sandboxed] Without a working bookmark the sandbox grants no access
    // to the folder, so it shows No permission with Locate… rather than
    // looking empty. Unsandboxed, a folder found here can be listed.
    guard locationState == .readable else {
      let problem = SourceProblem.forFolder(bookmark: bookmarkState, location: locationState)
      diagLog.log(
        "source \(source.id, privacy: .public) can't be opened: \(problem.label, privacy: .public) (bookmark \(String(describing: bookmarkState), privacy: .public), location \(String(describing: locationState), privacy: .public))"
      )
      return (nil, problem)
    }
    diagLog.log("source \(source.id, privacy: .public) found by its location, not its bookmark")
    folderURLs[source.id] = url
    // Outside test mode, a bookmark that stopped working is remade from
    // the location that still does.
    if !UITestMode.isOn { update(source.id, at: url) }
    return (url, nil)
  }

  /// A fresh bookmark and location for a source found at `url`.
  private func update(_ id: String, at url: URL) {
    guard let index = sources.firstIndex(where: { $0.id == id }) else { return }
    if let data = withAccess(to: url, { Self.scopedBookmark(for: url) }) {
      sources[index].bookmark = data
    }
    sources[index].location = SourceLocation.string(for: url)
    save()
  }

  private static func isFolder(_ url: URL) -> Bool {
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: url.path(percentEncoded: false), isDirectory: &isDirectory)
      && isDirectory.boolValue
  }

  /// [D-scoped-bookmarks] Read-only, matching the read-only folder
  /// entitlement [D-sandbox-entitlements].
  private static func scopedBookmark(for url: URL) -> Data? {
    do {
      return try url.bookmarkData(
        options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
        includingResourceValuesForKeys: nil, relativeTo: nil
      )
    } catch {
      diagLog.log("can't make a bookmark for \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
      return nil
    }
  }

  /// [D-scoped-bookmarks] Access is open only while reading.
  private func withAccess<T>(to url: URL, _ body: () throws -> T) rethrows -> T {
    let started = url.startAccessingSecurityScopedResource()
    defer { if started { url.stopAccessingSecurityScopedResource() } }
    return try body()
  }

  /// Several scopes at once [D-link-access].
  private func withAccess<T>(to urls: [URL], _ body: () throws -> T) rethrows -> T {
    let opened = urls.filter { $0.startAccessingSecurityScopedResource() }
    defer { opened.forEach { $0.stopAccessingSecurityScopedResource() } }
    return try body()
  }

  // MARK: - Persistence

  /// Draft 44's one-folder settings aren't read: the author re-adds the
  /// folder (2026-11-12, `[D-source-names]`).
  private func load() {
    let defaults = SettingsStore.defaults
    guard let data = defaults.data(forKey: Keys.sources) else { return }
    guard let saved = try? JSONDecoder().decode([ImageSource].self, from: data) else {
      // Keep the data rather than overwrite it at the next save.
      diagLog.error("image sources: saved list didn't decode; not saving over it")
      isSavingBlocked = true
      return
    }
    let order = defaults.stringArray(forKey: Keys.order) ?? []
    sources = order.compactMap { id in saved.first { $0.id == id } }
      + saved.filter { !order.contains($0.id) }
  }

  private func save() {
    guard !isSavingBlocked else { return }
    guard !UITestMode.isOn else { return }
    let defaults = SettingsStore.defaults
    if let data = try? JSONEncoder().encode(sources) {
      defaults.set(data, forKey: Keys.sources)
    }
    defaults.set(sources.map(\.id), forKey: Keys.order)
  }
}
