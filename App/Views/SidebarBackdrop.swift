import SwiftUI

/// [D-sidebar-glass] [D-brand-drawn-behind] [Q-measured-frames-loop] Where things sit in the
/// sidebar, in window coordinates. Written by the rows' geometry callbacks
/// and read only by the background views, never by the list, so a
/// measurement can't feed back into the list's layout: in
/// [X-sidebar-background] build 6 one did, and AppKit ended the app for
/// needing endless constraint passes (crash report 2026-12-06 22:47).
@Observable final class SidebarLayout {
  private(set) var list: CGRect = .zero
  private(set) var brand: CGRect = .zero
  private(set) var appHeader: CGRect = .zero
  private(set) var settingsIcon: CGRect = .zero
  private(set) var lastRow: CGRect = .zero

  enum Item { case list, brand, appHeader, settingsIcon, lastRow }

  /// Stores a frame only when it moved by half a point or more.
  func set(_ item: Item, _ frame: CGRect) {
    let path: ReferenceWritableKeyPath<SidebarLayout, CGRect> = switch item {
    case .list: \.list
    case .brand: \.brand
    case .appHeader: \.appHeader
    case .settingsIcon: \.settingsIcon
    case .lastRow: \.lastRow
    }
    let old = self[keyPath: path]
    let moved = abs(old.minX - frame.minX) + abs(old.minY - frame.minY) + abs(old.width - frame.width) + abs(old.height - frame.height)
    if moved >= 0.5 { self[keyPath: path] = frame }
  }

  /// The brand panel, in the list's coordinates.
  var brandRect: CGRect? {
    guard list != .zero, brand != .zero else { return nil }
    return brand.offsetBy(dx: -list.minX, dy: -list.minY)
  }

  /// [D-sidebar-glass] As wide as the brand panel, from the side inset
  /// below it to `padding` below the last row, clipped to the list.
  func glassRect(padding: Double) -> CGRect? {
    guard list != .zero, brand != .zero, appHeader != .zero, lastRow != .zero else { return nil }
    // The author's rule: the gap under the brand panel equals its side inset.
    let top = max(brand.maxY + (brand.minX - list.minX), list.minY)
    let bottom = min(lastRow.maxY + padding, list.maxY)
    guard bottom > top else { return nil }
    return CGRect(x: brand.minX - list.minX, y: top - list.minY, width: brand.width, height: bottom - top)
  }

  /// The numbers [D-sidebar-glass]'s rules are checked against, for the log.
  func summary(padding: Double) -> String {
    guard list != .zero, brand != .zero, appHeader != .zero, settingsIcon != .zero, lastRow != .zero else { return "incomplete" }
    let side = brand.minX - list.minX
    let glassTop = appHeader.minY - padding
    return String(
      format: "list x %.1f w %.1f | brand x %.1f w %.1f maxY %.1f | side inset %.1f | gap %.1f (want = side inset) | icon in glass %.1f, header in glass %.1f (want %.0f) | last row maxY %.1f",
      list.minX, list.width, brand.minX, brand.width, brand.maxY, side, glassTop - brand.maxY,
      settingsIcon.minX - brand.minX, appHeader.minX - brand.minX, padding, lastRow.maxY
    )
  }
}

private let sidebarLog = Diagnostics.logger("sidebar")

/// [D-sidebar-backdrop] [D-sidebar-glass] [D-brand-drawn-behind]
/// [D-brand-shadow] Everything drawn behind the sidebar's rows: the photo,
/// the brand panel's shadow, the brand panel itself, and the glass. The
/// only views that read `SidebarLayout`. Draws nothing for None.
struct SidebarBackground<BrandPanel: View>: View {
  var layout: SidebarLayout
  var photo: SidebarPhoto
  var padding: Double
  /// [D-brand-drawn-behind] The brand panel, drawn here at full width over
  /// the list's narrowed spacer row. Its edges sit outside the narrowed
  /// list, so it takes clicks there itself; the spacer takes the rest. Same
  /// tap either way [D-brand-egg].
  @ViewBuilder var brandPanel: BrandPanel

  var body: some View {
    if photo != .none {
      ZStack {
        SidebarBackdrop(photo: photo)
        BrandPanelShadow(rect: layout.brandRect)
        if let rect = layout.brandRect {
          brandPanel
            .frame(width: rect.width, height: rect.height)
            .offset(x: rect.minX, y: rect.minY)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .accessibilityHidden(true)
        }
        SidebarGlass(rect: layout.glassRect(padding: padding))
      }
      .onChange(of: layout.summary(padding: padding), initial: true) { _, summary in
        sidebarLog.log("sidebar layout: \(summary, privacy: .public)")
      }
    }
  }
}

/// [D-sidebar-glass] Liquid Glass (regular) under the rows, the brand
/// panel's width, with its 10 pt corners.
private struct SidebarGlass: View {
  var rect: CGRect?

  var body: some View {
    if let rect {
      Color.clear
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 10))
        .frame(width: rect.width, height: rect.height)
        .offset(x: rect.minX, y: rect.minY)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }
}

/// [D-sidebar-backdrop] The photo, filling the sidebar: grayscale, contrast
/// 0.7, washed toward the window's color until `photo.strength` remains.
private struct SidebarBackdrop: View {
  var photo: SidebarPhoto
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    if let name = photo.assetName {
      GeometryReader { proxy in
        Image(name)
          .resizable()
          .scaledToFill()
          .saturation(0)
          .contrast(0.7)
          .overlay((colorScheme == .light ? Color.white : Color.black).opacity(1 - photo.strength))
          .frame(width: proxy.size.width, height: proxy.size.height)
          .clipped()
      }
      .ignoresSafeArea()
      // [D-sidebar-photo-picker] A new choice crossfades in.
      .id(photo)
      .transition(.opacity)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }
}

/// [D-brand-shadow] A shadow like the glass's, cast by a shape under the
/// brand panel. Drawn in the list's background, not on the panel's row, so
/// the row's cell can't clip it.
private struct BrandPanelShadow: View {
  var rect: CGRect?
  /// Like the glass's, the shadow goes when the window isn't in front.
  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    if let rect, appearsActive {
      RoundedRectangle(cornerRadius: 10)
        .fill(.background)
        .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
        .frame(width: rect.width, height: rect.height)
        .offset(x: rect.minX, y: rect.minY)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }
}
