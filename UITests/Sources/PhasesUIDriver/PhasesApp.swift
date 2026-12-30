import AppKit
import ApplicationServices

/// One test-mode instance of Phases [D-ui-test-mode], driven through the AX
/// API with real mouse and key events [D-ui-test-runner].
@MainActor
public final class PhasesApp {
  public let running: NSRunningApplication
  public let app: AXNode

  private init(running: NSRunningApplication) {
    self.running = running
    app = .application(pid: running.processIdentifier)
  }

  // MARK: - Launch and quit

  /// Launches a new instance in test mode and waits for its window. A
  /// Phases the author is already running is left alone. `imageFolders`
  /// become the image sources, in order [D-ui-test-mode]: one path goes as
  /// is, several as the plist array form of `-PhasesUITestImages`. With
  /// `opensWindow` false, the window stays closed until `reopenWindow()`,
  /// so a test can set things up from the menu before it first opens.
  /// `pausedByOutsideChange` starts it paused by a System Settings change
  /// [D-test-paused-by-outside-change]; `windowSize` makes the window open
  /// at that size instead of the default (`-PhasesUITestWindowSize`),
  /// 100 pt in from the left and 50 pt down from the top of the main
  /// display, shrunk to fit [D-test-window-layout]. `photosLibrary` is the fake
  /// Photos library's folder (`-PhasesUITestPhotos`) and `photosDenied`
  /// makes it refuse access (`-PhasesUITestPhotosDenied YES`)
  /// [D-fake-photos]; both are off unless a test asks. `memoryGB` makes
  /// the low-memory note act as if the Mac had that much memory
  /// (`-PhasesUITestMemoryGB`) [D-test-memory-size]; without it the Mac's
  /// real size applies. `photoCacheFiles` starts the test photo cache with
  /// that many 1 MB placeholders (`-PhasesUITestPhotoCacheFiles`)
  /// [D-test-photo-cache-files].
  public static func launch(
    imageFolders: [URL] = [TestImages.folder],
    opensWindow: Bool = true,
    pausedByOutsideChange: Bool = false,
    windowSize: CGSize? = nil,
    photosLibrary: URL? = nil,
    photosDenied: Bool = false,
    memoryGB: Int? = nil,
    photoCacheFiles: Int? = nil,
    firstLaunch: Bool = false
  ) async throws -> PhasesApp {
    guard AXIsProcessTrusted() else {
      throw UITestFailure("The app running these tests needs Accessibility permission (System Settings › Privacy & Security › Accessibility).")
    }
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.createsNewApplicationInstance = true
    configuration.activates = true
    configuration.arguments = [
      "-PhasesUITestMode", "YES",
      "-PhasesUITestImages", Self.imagesArgument(for: imageFolders),
      "-ApplePersistenceIgnoreState", "YES",
    ]
    if pausedByOutsideChange {
      configuration.arguments += ["-PhasesUITestPausedByOutsideChange", "YES"]
    }
    // [D-first-launch-shows-window] [D-welcome-sheet] The window opens on
    // its own, with the welcome sheet on it.
    if firstLaunch {
      configuration.arguments += ["-PhasesUITestFirstLaunch", "YES"]
    }
    // [D-diagnostics-switch] `PHASES_DIAGNOSTICS=1 swift test` turns on
    // the test copy's diagnostics; the shell can't reach its settings to
    // switch them on there [Q-container-closed-to-tests].
    if ProcessInfo.processInfo.environment["PHASES_DIAGNOSTICS"] == "1" {
      configuration.arguments += ["-PhasesDiagnostics", "YES"]
    }
    // [D-test-window-layout] Phases sizes its own window in test mode and
    // keeps AppKit's saved layout off the real settings.
    if let windowSize {
      configuration.arguments += ["-PhasesUITestWindowSize", "\(Int(windowSize.width))x\(Int(windowSize.height))"]
    }
    if let memoryGB {
      configuration.arguments += ["-PhasesUITestMemoryGB", "\(memoryGB)"]
    }
    if let photoCacheFiles {
      configuration.arguments += ["-PhasesUITestPhotoCacheFiles", "\(photoCacheFiles)"]
    }
    if let photosLibrary {
      configuration.arguments += ["-PhasesUITestPhotos", photosLibrary.path(percentEncoded: false)]
      if photosDenied { configuration.arguments += ["-PhasesUITestPhotosDenied", "YES"] }
    }
    let url = try appURL()
    let running = try await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    let phases = PhasesApp(running: running)
    guard opensWindow else { return phases }
    do {
      if !firstLaunch { try await phases.openWindowFromMenuBar() }
      _ = try await waitFor("the Phases window", timeout: .seconds(15)) { phases.windowIfOpen }
      try await phases.bringToFront()
      // Let the deferred initial focus [D-initial-focus-sidebar] and the
      // first layout pass settle.
      try await Task.sleep(for: .seconds(1))
    } catch {
      phases.quit()
      throw error
    }
    return phases
  }

  /// The value for `-PhasesUITestImages`: the bare path for one folder, an
  /// old-style plist array `("<path 1>", "<path 2>")` for several.
  nonisolated static func imagesArgument(for folders: [URL]) -> String {
    let paths = folders.map { $0.path(percentEncoded: false) }
    guard paths.count != 1 else { return paths[0] }
    let quoted = paths.map {
      "\"" + $0.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
    return "(" + quoted.joined(separator: ", ") + ")"
  }

  /// Force-quits (nothing to save in test mode) and waits for the process
  /// to end.
  public func quit() {
    running.forceTerminate()
    let deadline = Date().addingTimeInterval(5)
    while !running.isTerminated, Date() < deadline {
      RunLoop.current.run(until: Date().addingTimeInterval(0.05))
    }
  }

  /// Closes the window with its close button. Phases then hands focus to
  /// another app [D-close-stays-here]; the window is hidden, not destroyed.
  public func closeWindow() async throws {
    let window = try window()
    guard let close = window.children.first(where: { $0.string(kAXSubroleAttribute) == kAXCloseButtonSubrole }) else {
      throw UITestFailure("No close button; window has: \(window.children.map(\.summary))")
    }
    try await click(close)
    try await waitUntil("the window to close") { windowIfOpen == nil }
  }

  /// [D-test-outside-change-now] Pauses the test-mode instance as if the
  /// wallpaper had just been changed in System Settings. Only a test-mode
  /// launch listens, so a Phases the author is running ignores it.
  public func fakeOutsideChange() {
    DistributedNotificationCenter.default().postNotificationName(
      .init("PhasesUITestOutsideChange"), object: nil, userInfo: nil, deliverImmediately: true
    )
  }

  /// Reopens the window from the menu bar, as on launch.
  public func reopenWindow() async throws {
    try await openWindowFromMenuBar()
    _ = try await waitFor("the Phases window", timeout: .seconds(10)) { windowIfOpen }
    try await bringToFront()
    try await Task.sleep(for: .seconds(1))
  }

  /// Launches Phases again while this instance runs, the way Finder does:
  /// a reopen Apple event, sent to this process only, so a Phases the
  /// author is running is left alone [D-reopen-shows-window].
  public func relaunch() throws {
    let event = NSAppleEventDescriptor(
      eventClass: AEEventClass(kCoreEventClass),
      eventID: AEEventID(kAEReopenApplication),
      targetDescriptor: NSAppleEventDescriptor(processIdentifier: running.processIdentifier),
      returnID: AEReturnID(kAutoGenerateReturnID),
      transactionID: AETransactionID(kAnyTransactionID)
    )
    _ = try event.sendEvent(options: [.noReply], timeout: 5)
  }

  /// Waits for the window to show after `relaunch()`, without opening it
  /// any other way.
  public func waitForWindow() async throws {
    _ = try await waitFor("the Phases window", timeout: .seconds(10)) { windowIfOpen }
  }

  /// Whether Phases has a Dock icon right now [D-dock-while-open].
  public var hasDockIcon: Bool { running.activationPolicy == .regular }

  /// Opens the window the way the author does: a real click on the menu
  /// bar item, then on Open Phases…. AX presses opened it without
  /// activating Phases the way a click does, which skipped the focus bug
  /// its test guards (2026-10-29).
  private func openWindowFromMenuBar() async throws {
    try await chooseMenuItem("Open Phases…")
  }

  /// Clicks the menu bar item, then the menu item titled `title`, with
  /// real clicks, as a person does.
  public func chooseMenuItem(_ title: String) async throws {
    let item = try await waitFor("Phases' menu bar item", timeout: .seconds(10)) {
      app.node("AXExtrasMenuBar")?.children.first
    }
    // Active before the window appears, as after a person's click: macOS
    // picks a window's first focus when it first becomes key
    // [D-initial-focus-sidebar]. Best effort; the click may do it anyway.
    try? await bringToFront()
    try await requireWideMenuBar(item)
    // The menu's items stay in the AX tree while it's closed, at a
    // made-up position, so "found" doesn't mean "open". A click on the
    // menu bar item right after the menu closed sometimes didn't open it
    // (2026-11-07: Pause Schedule, then Open Phases… at (0, 982)). Wait
    // until the item's spot is really ours; if not, click the bar again.
    for attempt in 1...3 {
      try await clickOwnElement(item, what: "the menu bar item")
      let open = try? await waitFor("\(title) in the open menu", timeout: .seconds(2)) {
        item.first { $0.role == kAXMenuItemRole && $0.title == title && isOwnedByUs($0) }
      }
      if let open {
        try await clickOwnElement(open, what: title)
        return
      }
      print("The menu didn't open for \(title) on attempt \(attempt) of 3")
    }
    throw UITestFailure("Phases' menu didn't open with \(title) in 3 clicks on the menu bar item")
  }

  /// Whether the point under `node`'s center belongs to this test instance.
  private func isOwnedByUs(_ node: AXNode) -> Bool {
    guard let frame = node.frame else { return false }
    return ownerPID(at: CGPoint(x: frame.midX, y: frame.midY)) == running.processIdentifier
  }

  /// [D-ui-menubar-wide] Narrow displays can run out of menu bar room and
  /// hide Phases' item, so its menu is only used on a display at least
  /// 1200 pt wide. If the item is on a narrower one, moves the pointer to a
  /// wide display (the active menu bar can follow it) and looks again. No
  /// wide display at all means the setup is wrong: fail and say so aloud.
  private func requireWideMenuBar(_ item: AXNode) async throws {
    let minimumWidth: CGFloat = 1200
    var count: UInt32 = 0
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    CGGetActiveDisplayList(16, &ids, &count)
    let displays = ids.prefix(Int(count)).map(CGDisplayBounds)
    guard let wide = displays.first(where: { $0.width >= minimumWidth }) else {
      let message = "No display is at least \(Int(minimumWidth)) points wide; Phases' menu bar item can't be relied on"
      let say = Process()
      say.executableURL = URL(filePath: "/usr/bin/say")
      say.arguments = ["Robert, the UI tests need a display at least 1200 points wide, and none is connected."]
      try? say.run()
      throw UITestFailure(message)
    }
    func itemDisplay() -> CGRect? {
      guard let frame = item.frame else { return nil }
      return displays.first { $0.contains(CGPoint(x: frame.midX, y: frame.midY)) }
    }
    if let display = itemDisplay(), display.width >= minimumWidth { return }
    try await SyntheticInput.move(to: CGPoint(x: wide.midX, y: wide.midY))
    guard let display = itemDisplay(), display.width >= minimumWidth else {
      throw UITestFailure(
        "Phases' menu bar item is on a display narrower than \(Int(minimumWidth)) points (\(itemDisplay().map { "\($0)" } ?? "none")), and moving the pointer to \(wide) didn't move it; make a wide display's menu bar active"
      )
    }
  }

  /// [D-ui-test-runner] For clicks outside the window (menu bar, menu):
  /// clicks only if the point belongs to this test instance, so a hidden
  /// item `[Q-bartender-menubar]` can't turn into a click on another app.
  /// Rechecks for up to 2 s, rereading the frame each time: right after
  /// the previous test's instance quits, the menu bar is still rearranging
  /// and the point can briefly belong to something else (2026-11-04).
  private func clickOwnElement(_ node: AXNode, what: String) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now + .seconds(2)
    var lastFailure = "no frame"
    while true {
      if let frame = node.frame {
        let point = CGPoint(x: frame.midX, y: frame.midY)
        let owner = ownerPID(at: point)
        if owner == running.processIdentifier {
          try await SyntheticInput.click(at: point)
          return
        }
        lastFailure = "at \(point) belongs to \(Self.describe(owner))"
      }
      guard clock.now < deadline else {
        throw UITestFailure("\(what) isn't this test instance's for 2 s: \(lastFailure) (hidden by a menu bar manager?); sent no click")
      }
      try await Task.sleep(for: .milliseconds(100))
    }
  }

  /// The process owning the AX element at a screen point, if any.
  private func ownerPID(at point: CGPoint) -> pid_t? {
    var hit: AXUIElement?
    var pid: pid_t = 0
    guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success,
      let hit, AXUIElementGetPid(hit, &pid) == .success
    else { return nil }
    return pid
  }

  private static func describe(_ pid: pid_t?) -> String {
    guard let pid else { return "nothing AX can see" }
    let app = NSRunningApplication(processIdentifier: pid)
    let name = app?.localizedName ?? app?.bundleIdentifier ?? "unknown"
    return "\(name) (pid \(pid))"
  }

  /// `PHASES_APP`, or the newest Debug build Bitrig made for this project,
  /// by the time in its folder's name, refused unless its build number
  /// matches the project's [D-ui-test-build-pick].
  public static func appURL() throws -> URL {
    if let path = ProcessInfo.processInfo.environment["PHASES_APP"] {
      print("Testing \(path) (PHASES_APP; not checked)")
      return URL(filePath: path, directoryHint: .isDirectory)
    }
    // UITests/Sources/PhasesUIDriver/PhasesApp.swift → project folder.
    let project = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().deletingLastPathComponent()
    let builds = project.deletingLastPathComponent().deletingLastPathComponent()
      .appending(path: "Builds/\(project.lastPathComponent)/Apps/Debug/Phases.app")
    let fm = FileManager.default
    let folders = ((try? fm.contentsOfDirectory(atPath: builds.path(percentEncoded: false))) ?? [])
      .filter { fm.fileExists(atPath: builds.appending(path: "\($0)/Phases.app").path(percentEncoded: false)) }
    guard let folder = BuildPick.newest(folderNames: folders), let built = BuildPick.buildTime(folderName: folder) else {
      throw UITestFailure("No built Phases.app under \(builds.path(percentEncoded: false)); build first, or set PHASES_APP.")
    }
    let app = builds.appending(path: "\(folder)/Phases.app")
    let buildNumber = Bundle(url: app)?.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    let projectFile = project.appending(path: "Phases.xcodeproj/project.xcproj")
    let projectNumber = (try? String(contentsOf: projectFile, encoding: .utf8)).flatMap(BuildPick.projectVersion)
    if let mismatch = BuildPick.versionMismatch(built: buildNumber, project: projectNumber) {
      throw UITestFailure("\(mismatch) (\(app.path(percentEncoded: false))) Or set PHASES_APP.")
    }
    print("Testing \(app.path(percentEncoded: false)), build \(buildNumber ?? "?"), built \(built)")
    return app
  }

  // MARK: - Reading the window

  /// The Phases window. Found by role, not title: the title follows the
  /// selection ("Afternoon", "Settings").
  private var windowIfOpen: AXNode? {
    app.nodes(kAXWindowsAttribute).first { $0.string(kAXSubroleAttribute) == kAXStandardWindowSubrole }
  }

  public func window() throws -> AXNode {
    guard let window = windowIfOpen else { throw UITestFailure("The Phases window isn't open") }
    return window
  }

  public func element(_ identifier: String) throws -> AXNode {
    guard let node = try window().first(identifier: identifier) else {
      throw UITestFailure("No element with accessibility identifier \"\(identifier)\" [D-ui-test-ids]")
    }
    return node
  }

  public func focusedElement() -> AXNode? {
    app.node(kAXFocusedUIElementAttribute)
  }

  /// The divider between the sidebar and the detail pane.
  public func splitter() throws -> AXNode {
    let window = try window()
    let windowFrame = window.frame ?? .zero
    let splitters = window.descendants().filter { $0.role == kAXSplitterRole }
    guard let splitter = splitters
      .filter({ ($0.frame?.minX ?? 0) > windowFrame.minX + 20 })
      .min(by: { ($0.frame?.minX ?? 0) < ($1.frame?.minX ?? 0) })
    else {
      throw UITestFailure("No sidebar divider found; window has: \(window.children.map(\.summary))")
    }
    return splitter
  }

  /// From the window's left edge to the divider: the sidebar runs the full
  /// window height [D-sidebar-width].
  public func sidebarWidth() throws -> CGFloat {
    guard let windowFrame = try window().frame, let divider = try splitter().frame else {
      throw UITestFailure("Couldn't read the window or divider frame")
    }
    return divider.minX - windowFrame.minX
  }

  /// The sidebar's rows: the branding panel, Settings, and the phases.
  public func sidebarRows() throws -> [AXNode] {
    let sidebar = try element("sidebar")
    let outline = sidebar.role == kAXOutlineRole ? sidebar
      : sidebar.first { $0.role == kAXOutlineRole || $0.role == kAXTableRole } ?? sidebar
    let rows = outline.nodes(kAXRowsAttribute)
    return rows.isEmpty ? outline.descendants(maxDepth: 3).filter { $0.role == kAXRowRole } : rows
  }

  public func row(named name: String) throws -> AXNode? {
    try sidebarRows().first { $0.allText.contains(name) }
  }

  public func selectedRowText() throws -> String? {
    try sidebarRows().first(where: \.isSelected)?.allText
  }

  // MARK: - Driving the window

  /// [D-ui-test-runner] Every input goes through here: no click or key
  /// unless the test instance is frontmost.
  private func ensureFrontmost() async throws {
    if NSWorkspace.shared.frontmostApplication?.processIdentifier != running.processIdentifier {
      try await bringToFront()
    }
    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == running.processIdentifier else {
      throw UITestFailure("Test instance of Phases isn't frontmost; sent no input")
    }
  }

  /// Phases can't take focus on its own at launch: macOS's cooperative
  /// activation only hands it over when the active app yields. Tries the AX
  /// frontmost attribute, then NSRunningApplication, then LaunchServices.
  private func bringToFront() async throws {
    let isFront = { NSWorkspace.shared.frontmostApplication?.processIdentifier == self.running.processIdentifier }
    let attempts: [() -> Void] = [
      { AXUIElementSetAttributeValue(self.app.element, kAXFrontmostAttribute as CFString, kCFBooleanTrue) },
      { self.running.activate() },
      {
        guard let url = self.running.bundleURL else { return }
        let open = Process()
        open.executableURL = URL(filePath: "/usr/bin/open")
        open.arguments = ["-a", url.path(percentEncoded: false)]
        try? open.run()
        open.waitUntilExit()
      },
    ]
    for (index, attempt) in attempts.enumerated() {
      attempt()
      if (try? await waitUntil("Phases to come to the front", timeout: .seconds(1.5), isFront)) != nil {
        print("Phases brought to the front by attempt \(index + 1) of \(attempts.count)")
        return
      }
    }
    throw UITestFailure("Couldn't bring the test instance of Phases to the front")
  }

  private func center(of node: AXNode) throws -> CGPoint {
    guard let frame = node.frame else { throw UITestFailure("No frame for \(node.summary)") }
    guard try window().frame?.contains(CGPoint(x: frame.midX, y: frame.midY)) == true else {
      throw UITestFailure("\(node.summary) is outside the window; sent no click")
    }
    return CGPoint(x: frame.midX, y: frame.midY)
  }

  /// Scrolls the detail pane down with the wheel, a few lines at a time,
  /// until `find` returns an element whose center is at least 40 pt inside
  /// the window, and returns it. So a test doesn't depend on the screen
  /// being tall enough to show the element unscrolled (GitHub issue #51).
  public func scrollIntoView(_ what: String, find: () -> AXNode?) async throws -> AXNode {
    try await ensureFrontmost()
    let window = try window().frame ?? .zero
    let pane = CGPoint(x: window.maxX - window.width * 0.3, y: window.midY)
    for _ in 0..<40 {
      if let node = find(), let frame = node.frame,
        window.insetBy(dx: 0, dy: 40).contains(CGPoint(x: frame.midX, y: frame.midY))
      {
        return node
      }
      try await SyntheticInput.wheel(at: pane, lines: 3)
      try await Task.sleep(for: .seconds(0.2))
    }
    throw UITestFailure("\(what) never scrolled into the window")
  }

  public func click(_ node: AXNode) async throws {
    try await ensureFrontmost()
    try await SyntheticInput.click(at: try center(of: node))
  }

  /// A ⇧-click or ⌥-click on the node's center (draft 64,
  /// [D-grid-collapse]).
  public func click(_ node: AXNode, modifiers: Set<SyntheticInput.Modifier>) async throws {
    try await ensureFrontmost()
    try await SyntheticInput.click(at: try center(of: node), modifiers: modifiers)
  }

  /// Clicks `distance` points past the node's trailing edge, level with its
  /// middle, for a control that's hidden from accessibility on purpose
  /// (the name row's pencil, `[D-name-row]`). Refuses a point outside the
  /// window.
  public func click(rightOf node: AXNode, by distance: CGFloat) async throws {
    try await ensureFrontmost()
    guard let frame = node.frame else { throw UITestFailure("No frame for \(node.summary)") }
    let point = CGPoint(x: frame.maxX + distance, y: frame.midY)
    guard try window().frame?.contains(point) == true else {
      throw UITestFailure("\(distance) pt right of \(node.summary) is outside the window; sent no click")
    }
    try await SyntheticInput.click(at: point)
  }

  /// Resizes the window through AX, keeping its top-left corner, and waits
  /// until it reads back that size (within a point). A saved frame alone
  /// isn't enough: the window may open at its minimum instead.
  public func setWindowSize(_ size: CGSize) async throws {
    let window = try window()
    var wanted = size
    guard let value = AXValueCreate(.cgSize, &wanted) else { throw UITestFailure("Couldn't make an AX size") }
    let error = AXUIElementSetAttributeValue(window.element, kAXSizeAttribute as CFString, value)
    guard error == .success else { throw UITestFailure("Resizing the window failed: AX error \(error.rawValue)") }
    do {
      try await waitUntil("the window to be \(Int(size.width)) × \(Int(size.height))") {
        guard let frame = try? self.window().frame else { return false }
        return abs(frame.width - size.width) <= 1 && abs(frame.height - size.height) <= 1
      }
    } catch {
      let frame = try? self.window().frame
      throw UITestFailure(
        "Asked for a \(Int(size.width)) × \(Int(size.height)) window; it reads \(frame.map { "\($0)" } ?? "no frame")"
      )
    }
  }

  /// Chooses a main menu item with real clicks, the way a person does: a
  /// click on the menu's title in the menu bar, then on the item whose
  /// title starts with `prefix`. Real clicks because a closed menu's items
  /// keep their last title and enabled state, even when opened through AX
  /// (ERRATA.md `[Q-undo-menu-ax]`). Returns the item's title as
  /// shown. Each click lands only on this instance's own element.
  @discardableResult
  public func chooseMenuItem(menu: String, startingWith prefix: String) async throws -> String {
    try await ensureFrontmost()
    let bar = try await waitFor("the menu bar", timeout: .seconds(5)) { app.node("AXMenuBar") }
    let title = try await waitFor("the \(menu) menu", timeout: .seconds(5)) {
      bar.children.first { $0.title == menu }
    }
    try await clickOwnElement(title, what: "the \(menu) menu")
    let item = try await waitFor("“\(prefix)…” in the \(menu) menu", timeout: .seconds(5)) {
      title.first { $0.role == kAXMenuItemRole && ($0.title ?? "").hasPrefix(prefix) && $0.isEnabled }
    }
    let shown = item.title ?? prefix
    try await clickOwnElement(item, what: "“\(shown)”")
    return shown
  }

  /// Opens the menu of the button with this accessibility identifier and
  /// chooses the item whose title starts with `prefix`, with real clicks
  /// (a menu opened through AX keeps stale items, as in
  /// `chooseMenuItem` [Q-undo-menu-ax]). The item's click lands only on this
  /// instance's own element. Returns the item's title as shown.
  @discardableResult
  public func chooseMenuButtonItem(_ identifier: String, startingWith prefix: String) async throws -> String {
    let button = try element(identifier)
    try await click(button)
    // Let the menu open before reading its items' frames.
    try await Task.sleep(for: .milliseconds(500))
    let matches: (AXNode) -> Bool = {
      $0.role == kAXMenuItemRole && ($0.title ?? "").hasPrefix(prefix) && $0.isEnabled
        && ($0.frame.map { $0.width > 0 && $0.height > 0 } ?? false)
    }
    let item: AXNode
    do {
      item = try await waitFor("“\(prefix)…” in the \(identifier) menu", timeout: .seconds(5)) {
        button.first(where: matches) ?? app.first(where: matches)
      }
    } catch {
      // Say what the menu did hold, so a failure can be read without a rerun.
      let shown = button.descendants().filter { $0.role == kAXMenuItemRole }
        .map { "“\($0.title ?? "")”\($0.isEnabled ? "" : " (dimmed)")\(($0.frame?.width ?? 0) > 0 ? "" : " (no frame)")" }
      throw UITestFailure(
        "Timed out waiting for “\(prefix)…” in the \(identifier) menu; it holds \(shown.isEmpty ? "no items" : shown.joined(separator: ", ")); button \(button.summary)"
      )
    }
    let shown = item.title ?? prefix
    try await clickOwnElement(item, what: "“\(shown)”")
    // Let the menu finish closing: a click on another pop-up while it
    // faded out opened nothing (a guess from 2026-11-25's run; TESTING.md
    // "Phase editor tests", Runs).
    try await waitUntil("the \(identifier) menu to close", timeout: .seconds(2)) {
      button.first { $0.role == kAXMenuItemRole && ($0.frame.map { $0.width > 0 } ?? false) } == nil
    }
    try await Task.sleep(for: .milliseconds(400))
    return shown
  }

  /// Right-clicks `node` and returns its context menu's items, or none if no
  /// menu opens within `timeout` [D-image-menu].
  public func openContextMenu(on node: AXNode, timeout: Duration = .seconds(2)) async throws -> [AXNode] {
    try await ensureFrontmost()
    try await SyntheticInput.rightClick(at: try center(of: node))
    // Only items really on screen: a closed menu's items can stay in the
    // tree at a made-up position.
    let shown = {
      self.app.descendants().filter { $0.role == kAXMenuItemRole && ($0.title ?? "") != "" && self.isOwnedByUs($0) }
    }
    return (try? await waitFor("a context menu", timeout: timeout) { shown().isEmpty ? nil : shown() }) ?? []
  }

  /// Clicks an item of an open context menu.
  public func chooseContextMenuItem(_ item: AXNode) async throws {
    try await clickOwnElement(item, what: item.title ?? "the menu item")
  }

  /// Clicks `inset` points in from the node's top-left corner instead of its
  /// center, for checking that a control's whole frame responds. Refuses a
  /// point outside the node or outside the window.
  public func click(_ node: AXNode, insetFromTopLeft inset: CGPoint) async throws {
    try await ensureFrontmost()
    guard let frame = node.frame else { throw UITestFailure("No frame for \(node.summary)") }
    let point = CGPoint(x: frame.minX + inset.x, y: frame.minY + inset.y)
    guard frame.contains(point) else {
      throw UITestFailure("\(inset) in from the top-left is outside \(node.summary); sent no click")
    }
    guard try window().frame?.contains(point) == true else {
      throw UITestFailure("\(node.summary) is outside the window; sent no click")
    }
    try await SyntheticInput.click(at: point)
  }

  /// Drags the sidebar divider so it ends `x` points from the window's left
  /// edge (the window may stop it short).
  public func dragDivider(toWindowX x: CGFloat) async throws {
    try await ensureFrontmost()
    let start = try center(of: try splitter())
    guard let windowFrame = try window().frame else { throw UITestFailure("No window frame") }
    try await SyntheticInput.drag(from: start, to: CGPoint(x: windowFrame.minX + x, y: start.y))
  }

  public func press(_ key: SyntheticInput.Key, modifiers: Set<SyntheticInput.Modifier> = []) async throws {
    try await ensureFrontmost()
    try await SyntheticInput.press(key, modifiers: modifiers)
  }

  // MARK: - Screenshots

  /// Saves the window to `UITests/Screenshots/` for the author to review.
  /// Needs Screen Recording permission for the app running the tests.
  @discardableResult
  public func screenshot(_ name: String) throws -> URL {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    let ours = info.filter {
      ($0[kCGWindowOwnerPID as String] as? pid_t) == running.processIdentifier
        && ($0[kCGWindowLayer as String] as? Int) == 0
    }
    let area: ([String: Any]) -> CGFloat = { entry in
      let bounds = entry[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
      return (bounds["Width"] ?? 0) * (bounds["Height"] ?? 0)
    }
    guard let windowID = ours.max(by: { area($0) < area($1) })?[kCGWindowNumber as String] as? Int else {
      throw UITestFailure("Couldn't find the Phases window to capture")
    }
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().appending(path: "Screenshots", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false))
      .replacingOccurrences(of: ":", with: "")
    let url = folder.appending(path: "\(stamp) \(name).png")
    let capture = Process()
    capture.executableURL = URL(filePath: "/usr/sbin/screencapture")
    capture.arguments = ["-x", "-o", "-l\(windowID)", url.path(percentEncoded: false)]
    try capture.run()
    capture.waitUntilExit()
    guard capture.terminationStatus == 0, FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
      throw UITestFailure("screencapture failed; does the test runner have Screen Recording permission?")
    }
    return url
  }
}
