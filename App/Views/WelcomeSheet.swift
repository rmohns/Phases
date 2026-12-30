import SwiftUI

/// [D-welcome-sheet] The welcome sheet on the Phases window: what Phases
/// is, the one step it needs (images), and where it lives once the window
/// closes. Shown on a first launch and from Help › Welcome to Phases
/// [D-welcome-help-item].
struct WelcomeSheet: View {
  var scheduler: WallpaperScheduler
  /// Called after the sheet closes with Open Settings
  /// [D-welcome-open-settings].
  var openSettings: () -> Void
  @State private var launchAtLogin: Bool

  init(scheduler: WallpaperScheduler, openSettings: @escaping () -> Void) {
    self.scheduler = scheduler
    self.openSettings = openSettings
    // [D-welcome-help-item] Starts ticked when Launch at Login is already on.
    _launchAtLogin = State(initialValue: scheduler.launchAtLogin.isEnabled)
  }

  var body: some View {
    VStack(spacing: 0) {
      VStack(spacing: 0) {
        header
        rows
          .padding(.top, 26)
          .padding(.horizontal, 8)
      }
      .padding(.horizontal, 36)
      .padding(.top, 32)
      .padding(.bottom, 24)

      Divider()
        .padding(.horizontal, 36)
      footer
        .padding(.horizontal, 36)
        .padding(.top, 16)
        .padding(.bottom, 20)
    }
    .frame(width: 500)
    .fixedSize(horizontal: false, vertical: true)
    .overlay(alignment: .topLeading) { closeButton }
    .accessibilityIdentifier("welcomeSheet")
  }

  private var header: some View {
    VStack(spacing: 0) {
      // [D-icon-from-bundle]
      Image(nsImage: BundleAppIcon.image)
        .resizable()
        .frame(width: 80, height: 80)
        .accessibilityHidden(true)
        .padding(.bottom, 10)
      Text("Welcome to Phases")
        .font(.title.bold())
        .accessibilityAddTraits(.isHeader)
      Text("Wallpaper for every phase of your day")
        .font(.title3)
        .foregroundStyle(.secondary)
        .padding(.top, 2)
    }
    .multilineTextAlignment(.center)
  }

  private var rows: some View {
    VStack(alignment: .leading, spacing: 18) {
      WelcomeRow(
        title: "Your day, in phases",
        detail: "Morning, Afternoon and Evening are ready to go. Rename them, change their times, start at dawn or dusk, add or remove phases."
      ) {
        WelcomeSymbol(name: "sun.horizon")
      }
      // [D-setup-says-several]
      WelcomeRow(
        title: "Add your images",
        detail: "Add one or more Photos albums or folders, then pick images for each phase from any of them. Your wallpaper won’t change until you do."
      ) {
        WelcomeSymbol(name: "photo.on.rectangle.angled")
      }
      WelcomeRow(
        title: "Lives in the menu bar",
        detail: "Close this window and Phases keeps working. Find it in the menu bar, or open Phases from Finder or Spotlight."
      ) {
        MenuBarSlice()
      }
    }
  }

  private var footer: some View {
    HStack(alignment: .firstTextBaseline) {
      VStack(alignment: .leading, spacing: 2) {
        // [D-welcome-login] The Settings switch's own words.
        Toggle("Launch at Login", isOn: $launchAtLogin)
          .toggleStyle(.checkbox)
          .accessibilityIdentifier("welcomeLaunchAtLogin")
        Text("You can change this later in Settings.")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(.leading, 20)
          .accessibilityHidden(true)
      }
      Spacer()
      // [D-welcome-open-settings]
      Button("Open Settings") { close(openingSettings: true) }
        .keyboardShortcut(.defaultAction)
        .controlSize(.large)
        .accessibilityIdentifier("welcomeOpenSettings")
    }
  }

  /// [D-welcome-close] Escape and ⌘. come with `.cancelAction`, as in the
  /// Add Photos Album sheet [D-cancel-keys].
  private var closeButton: some View {
    Button { close(openingSettings: false) } label: {
      Label("Close", systemImage: "xmark.circle.fill")
        .labelStyle(.iconOnly)
        .font(.system(size: 18))
        .symbolRenderingMode(.hierarchical)
        .foregroundStyle(.secondary)
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .keyboardShortcut(.cancelAction)
    .accessibilityIdentifier("welcomeClose")
    .padding(12)
  }

  /// [D-welcome-login] However the sheet closes, a ticked checkbox is consent.
  private func close(openingSettings: Bool) {
    if Onboarding.registersLoginItem(checkboxTicked: launchAtLogin, alreadyEnabled: scheduler.launchAtLogin.isEnabled) {
      scheduler.launchAtLogin.enable()
    }
    scheduler.showsWelcome = false
    if openingSettings { openSettings() }
  }
}

/// One of the welcome sheet's three rows: an icon, then a bold title over
/// secondary text. Read by VoiceOver as one element.
private struct WelcomeRow<Icon: View>: View {
  var title: LocalizedStringKey
  var detail: LocalizedStringKey
  @ViewBuilder var icon: Icon

  var body: some View {
    HStack(alignment: .top, spacing: 14) {
      icon
        .frame(width: 36)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.headline)
        Text(detail)
          .font(.callout)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct WelcomeSymbol: View {
  var name: String

  var body: some View {
    Image(systemName: name)
      .font(.system(size: 24))
      .foregroundStyle(.tint)
  }
}

/// [D-welcome-sheet] Phases' menu bar icon [D-menubar-icon] between two thin
/// lines set close to it, like a slice of the menu bar.
private struct MenuBarSlice: View {
  private static let icon: NSImage = {
    let image = NSImage(named: "MenuBarIconLuna") ?? NSImage()
    image.isTemplate = true
    return image
  }()

  var body: some View {
    VStack(spacing: 1) {
      Rectangle().fill(.tint).frame(height: 1)
      Image(nsImage: Self.icon)
        .renderingMode(.template)
        .resizable()
        .frame(width: 24, height: 24)
        .foregroundStyle(.tint)
      Rectangle().fill(.tint).frame(height: 1)
    }
    .frame(width: 34)
    .padding(.top, 2)
  }
}
