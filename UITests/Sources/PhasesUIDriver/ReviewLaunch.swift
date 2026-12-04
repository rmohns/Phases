import AppKit

/// [D-review-launch] A test-mode copy of Phases [D-ui-test-mode] for a
/// person to look at, launched from the shell with `phases-drive launch`.
/// Unlike `PhasesApp.launch`, it drives nothing: no accessibility, no
/// input, no waiting for the window. The copy runs until it's quit, and
/// the command waits with it.
public enum ReviewLaunch {
  public struct Options {
    /// Counts as a first launch: the window opens with the welcome sheet
    /// `-PhasesUITestFirstLaunch` [D-welcome-sheet].
    public var firstLaunch = false
    /// The image sources it starts with; none for a new user.
    public var imageFolders: [URL] = [TestImages.folder]
    /// The fake Photos library [D-fake-photos], or none.
    public var photosLibrary: URL?

    public init() {}

    /// What a new user has: a first launch, no image sources, and a
    /// Photos library to add albums from.
    public static var newUser: Options {
      var options = Options()
      options.firstLaunch = true
      options.imageFolders = []
      options.photosLibrary = TestImages.Photos.library
      return options
    }
  }

  /// The launch arguments, the same switches the UI tests pass.
  public static func arguments(_ options: Options) -> [String] {
    var arguments = ["-PhasesUITestMode", "YES", "-ApplePersistenceIgnoreState", "YES"]
    if !options.imageFolders.isEmpty {
      arguments += ["-PhasesUITestImages", PhasesApp.imagesArgument(for: options.imageFolders)]
    }
    if options.firstLaunch { arguments += ["-PhasesUITestFirstLaunch", "YES"] }
    if let photos = options.photosLibrary {
      arguments += ["-PhasesUITestPhotos", photos.path(percentEncoded: false)]
    }
    return arguments
  }

  /// Launches a new instance of `app` (another Phases already running is
  /// left alone), calls `launched` with it, then waits until it quits.
  ///
  /// The copy keeps AppKit's saved window layout off the real settings
  /// itself, and opens at the default size [D-test-window-layout].
  @MainActor
  public static func launchAndWait(
    _ app: URL, options: Options, launched: (NSRunningApplication) -> Void
  ) async throws {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.createsNewApplicationInstance = true
    configuration.activates = true
    configuration.arguments = arguments(options)
    let running = try await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
    launched(running)
    // kill(pid, 0) fails once the process is gone. Polled rather than
    // observed: a command-line tool's run loop isn't guaranteed to deliver
    // NSRunningApplication's updates.
    while kill(running.processIdentifier, 0) == 0 {
      try await Task.sleep(for: .seconds(1))
    }
  }
}
