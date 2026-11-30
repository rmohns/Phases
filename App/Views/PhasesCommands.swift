import SwiftUI

/// [D-app-menu] The menu bar shown while the Phases window is open, trimmed
/// to what applies. Quit, Hide, About, File › Close, Edit, and Window come
/// from SwiftUI's defaults.
struct PhasesCommands: Commands {
  var scheduler: WallpaperScheduler
  @FocusedValue(\.sidebarSelection) private var selection
  @Environment(\.openWindow) private var openWindow
  @Environment(\.dismissWindow) private var dismissWindow

  var body: some Commands {
    // [D-quit-confirm] Only this menu item asks; logout and shutdown don't.
    CommandGroup(replacing: .appTermination) {
      Button("Quit Phases") {
        switch QuitConfirmation.ask(scheduler: scheduler) {
        case .quit: NSApp.terminate(nil)
        case .keepInMenuBar: dismissWindow(id: PhasesWindow.windowID)
        case .cancel: break
        }
      }
      .keyboardShortcut("q")
    }
    // [D-one-window] Settings is a sidebar item, not its own window.
    CommandGroup(replacing: .appSettings) {
      Button("Settings…") {
        openWindow.showPhasesWindow()
        selection?.wrappedValue = .settings
      }
      .keyboardShortcut(",")
    }
    // [D-sidebar-always-visible] No Show/Hide Sidebar, and no toolbar items.
    // macOS keeps the View menu for Enter Full Screen anyway, and it stays
    // [Q-view-menu-fullscreen].
    CommandGroup(replacing: .sidebar) {}
    CommandGroup(replacing: .toolbar) {}
    // No help book, so no "Phases Help". [D-welcome-help-item] The welcome
    // sheet instead, then the GitHub page.
    CommandGroup(replacing: .help) {
      Button("Welcome to Phases") {
        openWindow.showPhasesWindow()
        scheduler.showsWelcome = true
      }
      // [D-github-help-item]
      Link("Phases on GitHub", destination: URL(string: "https://github.com/rmohns/Phases")!)
    }
  }
}

extension FocusedValues {
  /// The Phases window's sidebar selection, for Settings… in the app menu.
  @Entry var sidebarSelection: Binding<SidebarItem?>?
}
