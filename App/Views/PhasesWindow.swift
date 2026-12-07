import SwiftUI

/// [D-diagnostics-switch] Window layout: the detail pane's top safe area
/// and the pause banner [D-window-pause-banner].
private let windowDiagLog = Diagnostics.logger("window")

/// The single Phases window [D-one-window]: phases and Settings in the sidebar,
/// the selected item's editor in the detail area.
struct PhasesWindow: View {
  static let windowID = "phases"
  /// [D-window-min-size] The editor pane's minimum width (460 pt through
  /// draft 62, 550 pt until 2026-11-27).
  static let detailMinWidth: CGFloat = 490

  var scheduler: WallpaperScheduler
  @State private var selection: SidebarItem?
  /// [D-grid-release-on-close] False once the window has been closed for a
  /// moment, so SwiftUI drops the detail pane and the grid's thumbnails.
  @State private var holdsDetail = true
  @State private var isOpen = true
  /// [D-brand-egg] Held by the window, not the panel row, so scrolling the
  /// panel away doesn't reset it or its 30-second timer.
  @State private var showsMeme = false
  @FocusState private var sidebarFocused: Bool
  // [X-sidebar-background] Experiment only.
  @AppStorage(SidebarBackdropKeys.image) private var backdropImage = SidebarBackdropImage.lunar1
  @AppStorage(SidebarBackdropKeys.treatment) private var backdropTreatment = SidebarBackdropTreatment.wash
  @AppStorage(SidebarBackdropKeys.strength) private var backdropStrength = 0.35
  @AppStorage(SidebarBackdropKeys.rowsLayer) private var rowsLayer = SidebarRowsLayer.none
  @AppStorage(SidebarBackdropKeys.glassPadding) private var glassPadding = 8.0
  @AppStorage(SidebarBackdropKeys.brandShadow) private var brandShadow = true
  /// [X-sidebar-background] Measured frames. Written here, read only by
  /// `SidebarMockupBackground`; the list's own layout never reads them.
  @State private var mockupLayout = SidebarMockupLayout()
  /// [X-sidebar-background] Whether the rows layer is drawn.
  private var showsRowsLayer: Bool {
    backdropImage != .none && backdropTreatment.isInsideSidebar && rowsLayer != .none
  }
  /// [X-sidebar-background] Glass Padding is the distance from the glass's
  /// edge to the App header's text, at the side, top, and bottom. Measured
  /// in a 2x test-mode screenshot (Claude, 2026-12-07), from the sidebar's
  /// left edge: brand panel and glass edge 16.5 pt, selection highlight
  /// 10 pt, row icons 20.5 pt, headers 14 pt. The highlight and the icons
  /// can't be inset separately, so the whole list is narrowed: by
  /// `padding + 2.5` on each side, the headers land `padding` inside the
  /// glass, the highlight `padding - 4`, and the icons `padding + 6.5`.
  private var mockupListNarrowing: Double { showsRowsLayer ? glassPadding + 2.5 : 0 }
  /// Space under the brand panel, so the gap equals its 16.5 pt side inset:
  /// build 7 measured a 12.5 pt gap with 16 pt here and 8 pt padding, so
  /// the header cell keeps about 4.5 pt above the header's frame.
  private var mockupBrandBottom: Double { showsRowsLayer ? glassPadding + 12 : 8 }
  /// The brand row's bottom inset seemed to change nothing (builds 3–8,
  /// gap 12.5 pt every time), so the App header is padded down instead: the
  /// glass's top is 16.5 pt under the panel, and the header's frame should
  /// start Glass Padding below that; it started 20.5 pt under the panel.
  private func header(_ title: LocalizedStringKey, top: Bool = false) -> some View {
    Text(title).padding(.top, top && showsRowsLayer ? 16.5 + glassPadding - 20.5 : 0)
  }

  var body: some View {
    NavigationSplitView {
      List(selection: $selection) {
        // [D-brand-scrolls] First list item, so it scrolls away with long
        // phase lists; never pinned.
        // [X-sidebar-background] Option A: with the glass, a spacer here and
        // the panel drawn behind the list at full width.
        SidebarBranding(
          scheduler: scheduler, showsMeme: $showsMeme,
          drawsPanel: !showsRowsLayer, widenedBy: mockupListNarrowing
        )
          .selectionDisabled()
          .listRowSeparator(.hidden)
          // [D-brand-inset] [Q-list-row-padding] Sides line up with the traffic lights and row
          // icons; top lines up with the detail form's first row.
          // [X-sidebar-background] More space below with the glass.
          .listRowInsets(EdgeInsets(top: 20, leading: 3, bottom: mockupBrandBottom, trailing: 3))
          // [X-sidebar-background] Experiment only: the drawn panel's frame,
          // the spacer's widened by the narrowing.
          .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            mockupLayout.set(.brand, frame.insetBy(dx: -mockupListNarrowing, dy: 0))
          }

        // [D-settings-at-top] Above the phases, so it's never pushed offscreen.
        Section {
          Label("Settings", systemImage: "gearshape")
            // [X-sidebar-background] Where the icon starts; the last row when
            // there are no phases.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
              mockupLayout.set(.settingsIcon, frame)
              if scheduler.phasesByTime.isEmpty { mockupLayout.set(.lastRow, frame) }
            }
            .tag(SidebarItem.settings)
        } header: {
          header("App", top: true)
            // [X-sidebar-background] The glass's top follows the header's text.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { mockupLayout.set(.appHeader, $0) }
        }
        Section {
          ForEach(scheduler.phasesByTime) { phase in
            PhaseRow(
              phase: phase,
              isActive: phase.id == scheduler.activePhase?.id,
              isSelected: selection == .phase(phase.id),
              sidebarFocused: sidebarFocused,
              availability: scheduler.location.availability(of: phase)
            )
              // [X-sidebar-background] Experiment only.
              .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                if phase.id == scheduler.phasesByTime.last?.id { mockupLayout.set(.lastRow, frame) }
              }
              // [X-sidebar-background] Outermost, after the experiment's
              // modifiers: under them, clicks on phase rows selected nothing.
              .tag(SidebarItem.phase(phase.id))
              // [D-phase-actions] Acts on the row clicked, selected or not.
              .contextMenu {
                Button("Duplicate") { duplicatePhase(phase.id, scheduler: scheduler, selection: &selection) }
                // [D-phase-turn-off]
                Button(phase.isOn ? "Turn Off" : "Turn On") { scheduler.togglePhase(id: phase.id) }
                Divider()
                Button("Delete") { deletePhase(phase.id, scheduler: scheduler, selection: &selection) }
              }
          }
        } header: {
          header("Phases")
        }
      }
      // [X-sidebar-background] Narrowed inside the photo, which stays full width.
      .padding(.horizontal, mockupListNarrowing)
      // [X-sidebar-background] [D-brand-egg] Clicks on the drawn panel's
      // edges land on the list's row, outside the spacer's cell; catch them
      // here. Read at click time, so the list doesn't depend on the layout.
      .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded { tap in
        if showsRowsLayer && mockupLayout.brand.contains(tap.location) { showsMeme = true }
      })
      // [X-sidebar-background] Experiment only.
      .scrollContentBackground(backdropImage != .none && backdropTreatment.isInsideSidebar ? .hidden : .automatic)
      .background {
        SidebarMockupBackground(
          layout: mockupLayout, image: backdropImage, treatment: backdropTreatment,
          strength: backdropStrength, rowsLayer: rowsLayer, padding: glassPadding, brandShadow: brandShadow
        ) {
          SidebarBranding(scheduler: scheduler, showsMeme: $showsMeme)
        }
      }
      .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { mockupLayout.set(.list, $0) }
      // [D-ui-test-ids]
      .accessibilityIdentifier("sidebar")
      .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { top in
        windowDiagLog.log("sidebar top safe area \(top, privacy: .public) pt, paused=\(scheduler.isPaused, privacy: .public)")
      }
      .safeAreaInset(edge: .bottom, spacing: 0) {
        // [D-sidebar-footer-view] [Q-safe-area-inset-refresh] Its own view with
        // a binding, so it refreshes when the selection changes.
        SidebarFooter(scheduler: scheduler, selection: $selection)
      }
      // [D-initial-focus-sidebar] Set in onAppear below.
      .focused($sidebarFocused)
      // [D-sidebar-width] Opens at the 240 pt minimum; widens to 320 pt.
      .navigationSplitViewColumnWidth(min: 240, ideal: 240, max: 320)
      .background {
        // [D-window-helper-order] Toolbar, then sidebar limits, in one helper
        // [Q-split-item-rewrite].
        WindowLayoutConfigurator(
          sidebarMinWidth: 240, sidebarMaxWidth: 320,
          onOpen: windowOpened, onClose: windowClosed
        )
      }
      // [D-sidebar-always-visible] [Q-sidebar-collapse] No toggle button; the configurator above
      // stops drags from collapsing it.
      .toolbar(removing: .sidebarToggle)
    } detail: {
      if holdsDetail {
        // [D-window-pause-banner] Above every selection's view; stays put
        // while the form scrolls. A stack, not `.safeAreaInset`, whose
        // content may not refresh with the pause [Q-safe-area-inset-refresh].
        // (The shift up under the toolbar, first blamed on the inset, was
        // the reason text's `.fixedSize` [Q-fixed-size-text-rigid-split].)
        VStack(spacing: 0) {
          PauseBanner(scheduler: scheduler)
          detail
        }
          .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { top in
            windowDiagLog.log("detail top safe area \(top, privacy: .public) pt, paused=\(scheduler.isPaused, privacy: .public)")
          }
          // [D-window-min-size] The editor never gets narrower than this,
          // whatever the sidebar's width. The frame is what the window's
          // `.contentMinSize` sees; the column width alone didn't stop the
          // draft 63 editor, a scroll view, from being clipped.
          .frame(minWidth: Self.detailMinWidth)
          .navigationSplitViewColumnWidth(min: Self.detailMinWidth, ideal: 720)
      }
    }
    // [X-sidebar-background] Experiment only.
    .background {
      if backdropTreatment == .behindGlass {
        SidebarBackdrop(image: backdropImage, treatment: backdropTreatment, strength: backdropStrength)
      }
    }
    // [D-window-min-size]
    .frame(minHeight: 480)
    // [D-app-menu] For Settings… in the app menu.
    .focusedSceneValue(\.sidebarSelection, $selection)
    // [D-brand-egg] The meme reverts after 30 seconds. Held here, not on the
    // panel row, so the timer survives the panel scrolling away. A revert
    // by any other route changes the id and cancels the sleep.
    .task(id: showsMeme) {
      guard showsMeme else { return }
      try? await Task.sleep(for: .seconds(30))
      if !Task.isCancelled { showsMeme = false }
    }
    // [D-brand-egg] Whatever changes the panel's thumbnail also clears the meme.
    .onChange(of: scheduler.currentImageName) { showsMeme = false }
    // [D-welcome-sheet] On a first launch and from Help › Welcome to Phases.
    .sheet(isPresented: showsWelcome) {
      WelcomeSheet(scheduler: scheduler) { selection = .settings }
    }
    .onAppear {
      windowOpened()
      scheduler.library.reload()
      if selection == nil {
        selection = (scheduler.activePhase ?? scheduler.phasesByTime.first).map { .phase($0.id) } ?? .settings
      }
      // [D-initial-focus-sidebar] [Q-default-focus-loses] Otherwise macOS focuses the phase's Name
      // field on open and selects its text. Deferred a pass so the editor
      // exists first; `.defaultFocus` alone lost to the field.
      DispatchQueue.main.async { sidebarFocused = true }
    }
  }

  @ViewBuilder private var detail: some View {
    switch selection {
    case .settings:
      SettingsView(scheduler: scheduler)
    case .phase(let id) where scheduler.phases.contains(where: { $0.id == id }):
      PhaseEditor(scheduler: scheduler, phaseID: id)
        .id(id)
    default:
      ContentUnavailableView(
        "No Phase Selected",
        systemImage: "sun.horizon",
        description: Text("Select a phase, or add one with the + button.")
      )
    }
  }

  private var showsWelcome: Binding<Bool> {
    Binding { scheduler.showsWelcome } set: { scheduler.showsWelcome = $0 }
  }

  private func windowOpened() {
    isOpen = true
    holdsDetail = true
  }

  /// [D-grid-release-on-close] Waits out the close before emptying the pane,
  /// so nothing visibly blanks; a reopen in the meantime keeps it.
  private func windowClosed() {
    isOpen = false
    // [D-brand-egg] The window's state outlives a close, so reset explicitly.
    showsMeme = false
    // [D-first-close-tip]
    FirstCloseTip.windowClosed()
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
      if !isOpen { holdsDetail = false }
    }
  }
}

/// The + / − bar pinned below the sidebar list.
private struct SidebarFooter: View {
  var scheduler: WallpaperScheduler
  @Binding var selection: SidebarItem?

  var body: some View {
    VStack(spacing: 0) {
      Divider()
      // [D-sidebar-footer-style] [Q-borderless-pressed-state] System Settings'
      // Login Items layout:
      // 24 × 23 pt cells split by a 16 pt divider.
      HStack(spacing: 0) {
        Button {
          selection = .phase(scheduler.addPhase().id)
        } label: {
          cell("Add Phase", systemImage: "plus")
        }
        // [D-footer-ax-labels] [Q-system-events-ax] The wrapped icon-only Label doesn't pass its
        // title through, so name the button explicitly.
        .accessibilityLabel("Add Phase")
        .accessibilityIdentifier("addPhase")
        divider
        Button {
          guard let id = selectedPhaseID else { return }
          deletePhase(id, scheduler: scheduler, selection: &selection)
        } label: {
          cell("Delete Phase", systemImage: "minus")
        }
        .accessibilityLabel("Delete Phase")
        .accessibilityIdentifier("deletePhase")
        .disabled(selectedPhaseID == nil)
        divider
        // [D-phase-actions] Commands for the selected phase; the rows'
        // context menu lists the same ones.
        Menu {
          Button("Duplicate") {
            guard let id = selectedPhaseID else { return }
            duplicatePhase(id, scheduler: scheduler, selection: &selection)
          }
          // [D-phase-turn-off]
          Button(selectedPhase?.isOn == false ? "Turn On" : "Turn Off") {
            guard let id = selectedPhaseID else { return }
            scheduler.togglePhase(id: id)
          }
        } label: {
          cell("Phase Actions", systemImage: "ellipsis")
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Phase Actions")
        .accessibilityIdentifier("phaseActions")
        .disabled(selectedPhaseID == nil)
        Spacer()
      }
      .buttonStyle(.borderless)
    }
  }

  private var divider: some View { ListFooter.divider }

  private func cell(_ title: LocalizedStringKey, systemImage: String) -> some View {
    ListFooter.cell(title, systemImage: systemImage)
  }

  private var selectedPhaseID: Phase.ID? {
    if case .phase(let id) = selection { id } else { nil }
  }

  private var selectedPhase: Phase? {
    selectedPhaseID.flatMap { id in scheduler.phases.first { $0.id == id } }
  }
}

/// Decorative "mini screen" at the top of the sidebar: the app icon and
/// tagline over the current wallpaper, or the icon's gradient before any is applied.
private struct SidebarBranding: View {
  var scheduler: WallpaperScheduler
  @Binding var showsMeme: Bool
  /// [X-sidebar-background] False for option A's spacer row: same size,
  /// tap, and accessibility, but nothing drawn; the panel is drawn behind
  /// the list instead, `widenedBy` wider on each side than this row.
  var drawsPanel = true
  var widenedBy: CGFloat = 0
  @State private var wallpaper: NSImage?
  @Environment(\.displayScale) private var displayScale

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 10)
    Color.clear
      .aspectRatio(16 / 10, contentMode: .fit)
      .frame(maxWidth: .infinity)
      .background {
        if !drawsPanel {
          EmptyView()
        } else if showsMeme {
          // [D-brand-egg] The meme alone: no icon, text, or gradient.
          Image("VibeCodingMeme")
            .resizable()
            .scaledToFill()
        } else if let wallpaper {
          // [D-brand-legibility] No overall dimming; a gradient behind the
          // tagline only.
          Image(nsImage: wallpaper)
            .resizable()
            .scaledToFill()
            .overlay {
              LinearGradient(
                stops: [.init(color: .black.opacity(0.55), location: 0), .init(color: .clear, location: 0.55)],
                startPoint: .bottom,
                endPoint: .top
              )
            }
        } else {
          // [D-brand-layout] The Luna app icon's navy field (its Icon
          // Composer fill, sRGB 0.020, 0.118, 0.243), lighter at the top as
          // Icon Composer's automatic gradient draws it. Through draft 68, a
          // blue-to-indigo gradient from the old icon.
          LinearGradient(
            colors: [Color(red: 0.075, green: 0.215, blue: 0.392), Color(red: 0.020, green: 0.118, blue: 0.243)],
            startPoint: .top,
            endPoint: .bottom
          )
        }
      }
      .overlay {
        if !showsMeme && drawsPanel {
          brandText
        }
      }
      .clipShape(shape)
      .overlay(shape.strokeBorder(drawsPanel ? AnyShapeStyle(.separator) : AnyShapeStyle(.clear)))
      .animation(.smooth, value: wallpaper)
      .animation(.smooth, value: showsMeme)
      .task(id: scheduler.currentImageName) {
        guard let name = scheduler.currentImageName else {
          wallpaper = nil
          return
        }
        if let image = await scheduler.library.thumbnail(for: name, size: CGSize(width: 240, height: 150), scale: displayScale) {
          wallpaper = image
        }
      }
      // [D-brand-egg] A click while it shows does nothing (the timer keeps
      // running); no pointer change, no selection change.
      .contentShape(shape)
      .onTapGesture { showsMeme = true }
      // [X-sidebar-background] As wide and tall as the panel drawn behind,
      // so its tap area reaches the panel's edges; laid out at the row's width.
      .padding(.horizontal, -widenedBy)
      .accessibilityElement(children: .ignore)
      .accessibilityAddTraits(.isButton)
      .accessibilityLabel(showsMeme
        ? "Meme: three women in a convertible. Get in loser, we're going vibe coding."
        : "Phases. Wallpaper for every phase of your day")
      .accessibilityHint(showsMeme ? "" : "Get in.")
      .accessibilityAction { showsMeme = true }
  }

  private var brandText: some View {
    // [D-brand-layout] No name (the title bar has it), a 68 pt icon, and the
    // two-line tagline with a chosen break, straight on the wallpaper.
    // [D-brand-spacing] Icon and tagline spaced as one centered group, 7 pt
    // apart, measured from the icon's visible tile: the icon's layout box
    // is trimmed by its transparent margin.
    let iconSize: CGFloat = 68
    return VStack(spacing: 7) {
      // [D-icon-from-bundle]
      Image(nsImage: BundleAppIcon.image)
        .resizable()
        .frame(width: iconSize, height: iconSize)
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
        .padding(.top, -iconSize * BundleAppIcon.marginTopFraction)
        .padding(.bottom, -iconSize * BundleAppIcon.marginBottomFraction)
      // [D-brand-fixed-text] Fixed sizes: a decorative, fixed-shape panel.
      // Sidebar list rows default to one line, which would cut this off
      // at the line break; allow both lines explicitly.
      Text("Wallpaper for every\nphase of your day")
        .font(.system(size: 12, weight: .regular))
        .tracking(0.3)
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .fixedSize()
        .foregroundStyle(.white)
        // [D-brand-legibility] With the bottom gradient, keeps it readable.
        .shadow(color: .black.opacity(0.5), radius: 3, y: 1)
    }
    .padding(.horizontal, 10)
  }
}

/// [D-delete-selects-next] Deleting the selected phase selects the one that
/// takes its place, or the one above if it was last. Deleting another
/// phase leaves the selection alone [D-phase-actions].
@MainActor private func deletePhase(_ id: Phase.ID, scheduler: WallpaperScheduler, selection: inout SidebarItem?) {
  let next = PhaseListSelection.afterDeleting(id, from: scheduler.phasesByTime.map(\.id))
  scheduler.deletePhase(id: id)
  if selection == .phase(id) {
    selection = next.map { .phase($0) } ?? .settings
  }
}

/// [D-duplicate-phase] The copy is selected once made.
@MainActor private func duplicatePhase(_ id: Phase.ID, scheduler: WallpaperScheduler, selection: inout SidebarItem?) {
  if let copy = scheduler.duplicatePhase(id: id) {
    selection = .phase(copy.id)
  }
}

enum SidebarItem: Hashable {
  case phase(Phase.ID)
  case settings
}

private struct PhaseRow: View {
  var phase: Phase
  var isActive: Bool
  var isSelected: Bool
  var sidebarFocused: Bool
  var availability: PhaseAvailability
  @Environment(\.appearsActive) private var windowInFront

  /// [D-active-badge] [Q-tint-on-highlight] The row's text color on the
  /// colored highlight, where the accent color would vanish.
  private var badgeStyle: AnyShapeStyle {
    SidebarHighlight.isColored(isSelected: isSelected, windowInFront: windowInFront, sidebarFocused: sidebarFocused)
      ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint)
  }

  var body: some View {
    Label {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 4) {
          Text(phase.name)
            // [D-phase-cant-run] Dimmed when the phase can't run.
            .foregroundStyle(availability.isDisabled ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
          if isActive {
            Text("Active")
              .font(.caption2.weight(.semibold))
              .foregroundStyle(badgeStyle)
          }
        }
        HStack(spacing: 4) {
          Text(phase.trigger.summary)
          if let symbol = phase.appearance.systemImage {
            Image(systemName: symbol)
              .accessibilityLabel("\(phase.appearance.title) Mode only")
          }
          // [D-row-status-not-cause] The status only; the phase editor names
          // the cause. [D-phase-turn-off] "Off". No warning symbol (draft 45).
          if let status = availability.rowStatus {
            Text(status)
          }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
      }
    } icon: {
      Image(systemName: phase.trigger.kind.systemImage)
        .opacity(availability.isDisabled ? 0.5 : 1)
    }
    .padding(.vertical, 2)
    .accessibilityElement(children: .combine)
  }
}
