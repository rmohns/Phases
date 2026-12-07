import SwiftUI

/// [X-sidebar-background] Experiment only: a lunar photo behind the sidebar,
/// switched live from the Mockup menu. Not for `main`.
enum SidebarBackdropImage: String, CaseIterable, Identifiable {
  case none, lunar1, lunar2, lunar3, lunar4
  var id: Self { self }

  var title: String {
    switch self {
    case .none: "None"
    case .lunar1: "1 · Ridges and shadow"
    case .lunar2: "2 · Rolling slopes"
    case .lunar3: "3 · Limb, dark sky"
    case .lunar4: "4 · Craters, even light"
    }
  }

  var assetName: String? {
    switch self {
    case .none: nil
    case .lunar1: "LunarSidebar1"
    case .lunar2: "LunarSidebar2"
    case .lunar3: "LunarSidebar3"
    case .lunar4: "LunarSidebar4"
    }
  }
}

enum SidebarBackdropTreatment: String, CaseIterable, Identifiable {
  /// The photo as is, inside the sidebar: the baseline.
  case raw
  /// Inside the sidebar, gray, lower contrast, washed toward the window
  /// color (white in Light Mode, black in Dark).
  case wash
  /// Like wash, but inverted in Light Mode: a pale, pencil-like moon.
  case invertedLight
  /// Behind the whole split view, so the glass sidebar draws over it.
  case behindGlass
  var id: Self { self }

  var title: String {
    switch self {
    case .raw: "Raw (inside sidebar)"
    case .wash: "Washed (inside sidebar)"
    case .invertedLight: "Washed, inverted in Light Mode"
    case .behindGlass: "Behind the glass sidebar"
    }
  }

  var isInsideSidebar: Bool { self != .behindGlass }
}

enum SidebarBackdropKeys {
  static let image = "mockupSidebarImage"
  static let treatment = "mockupSidebarTreatment"
  static let strength = "mockupSidebarStrength"
  static let rowsLayer = "mockupSidebarRowsLayer"
  static let glassPadding = "mockupSidebarGlassPadding"
  static let brandShadow = "mockupSidebarBrandShadow"
}

/// The layer under the rows (Settings through the last phase).
enum SidebarRowsLayer: String, CaseIterable, Identifiable {
  case none, wash10, wash5, glassRegular, glassClear, thinMaterial
  var id: Self { self }

  var title: String {
    switch self {
    case .none: "None"
    case .wash10: "Wash to 10%"
    case .wash5: "Wash to 5%"
    case .glassRegular: "Liquid Glass (regular)"
    case .glassClear: "Liquid Glass (clear)"
    case .thinMaterial: "Thin material"
    }
  }

  /// The photo's strength under the rows, for the wash layers.
  var washTarget: Double? {
    switch self {
    case .wash10: 0.10
    case .wash5: 0.05
    default: nil
    }
  }
}

/// [X-sidebar-background] Where things sit in the sidebar, in window
/// coordinates. Written by the rows' geometry callbacks and read only by
/// the background views, never by the list, so a measurement can't feed
/// back into the list's layout. Build 6's did, and AppKit ended the app
/// for needing endless constraint passes (crash report 2026-12-06 22:47).
@Observable final class SidebarMockupLayout {
  private(set) var list: CGRect = .zero
  private(set) var brand: CGRect = .zero
  private(set) var appHeader: CGRect = .zero
  private(set) var settingsIcon: CGRect = .zero
  private(set) var lastRow: CGRect = .zero

  enum Item { case list, brand, appHeader, settingsIcon, lastRow }

  /// Stores a frame only when it moved by half a point or more.
  func set(_ item: Item, _ frame: CGRect) {
    let path: ReferenceWritableKeyPath<SidebarMockupLayout, CGRect> = switch item {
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

  /// As wide as the brand panel, from the side inset below it to
  /// `padding` below the last row, clipped to the list.
  func layerRect(padding: Double) -> CGRect? {
    guard list != .zero, brand != .zero, appHeader != .zero, lastRow != .zero else { return nil }
    // The author's rule: the gap under the brand panel equals its side inset.
    let top = max(brand.maxY + (brand.minX - list.minX), list.minY)
    let bottom = min(lastRow.maxY + padding, list.maxY)
    guard bottom > top else { return nil }
    return CGRect(x: brand.minX - list.minX, y: top - list.minY, width: brand.width, height: bottom - top)
  }

  /// The numbers the author's rules are checked against, for the log.
  func summary(padding: Double) -> String {
    guard list != .zero, brand != .zero, appHeader != .zero, settingsIcon != .zero, lastRow != .zero else { return "incomplete" }
    let side = brand.minX - list.minX
    let glassTop = appHeader.minY - padding
    return String(
      format: "list x %.1f w %.1f | brand x %.1f w %.1f maxY %.1f | side inset %.1f | gap %.1f (want = side inset) | icon in glass %.1f, header in glass %.1f (want %.0f) | header top pad %.0f | last row maxY %.1f",
      list.minX, list.width, brand.minX, brand.width, brand.maxY, side, glassTop - brand.maxY,
      settingsIcon.minX - brand.minX, appHeader.minX - brand.minX, padding, padding, lastRow.maxY
    )
  }
}

private let mockupLog = Diagnostics.logger("mockup")

/// [X-sidebar-background] Everything drawn behind the sidebar's rows: the
/// photo, the brand panel's shadow, and the rows layer. The only views that
/// read `SidebarMockupLayout`.
struct SidebarMockupBackground<BrandPanel: View>: View {
  var layout: SidebarMockupLayout
  var image: SidebarBackdropImage
  var treatment: SidebarBackdropTreatment
  var strength: Double
  var rowsLayer: SidebarRowsLayer
  var padding: Double
  var brandShadow: Bool
  /// [X-sidebar-background] Option A: the brand panel, drawn here at full
  /// width over the list's narrowed spacer row. Its edges sit outside the
  /// narrowed list, so it takes clicks there itself; the spacer takes the
  /// rest. Same tap either way [D-brand-egg].
  @ViewBuilder var brandPanel: BrandPanel

  var body: some View {
    let showsLayer = image != .none && treatment.isInsideSidebar && rowsLayer != .none
    ZStack {
      if treatment.isInsideSidebar {
        SidebarBackdrop(image: image, treatment: treatment, strength: strength)
      }
      if showsLayer && brandShadow {
        BrandPanelShadow(rect: layout.brandRect)
      }
      if showsLayer, let rect = layout.brandRect {
        brandPanel
          .frame(width: rect.width, height: rect.height)
          .offset(x: rect.minX, y: rect.minY)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
          .accessibilityHidden(true)
      }
      if showsLayer {
        SidebarRowsLayerView(layer: rowsLayer, rect: layout.layerRect(padding: padding), strength: strength)
      }
    }
    .onChange(of: layout.summary(padding: padding), initial: true) { _, summary in
      mockupLog.log("sidebar layout: \(summary, privacy: .public)")
    }
  }
}

/// The layer itself, drawn in the list's background above the photo.
struct SidebarRowsLayerView: View {
  var layer: SidebarRowsLayer
  var rect: CGRect?
  /// The photo's strength under the general wash.
  var strength: Double
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    if let rect, layer != .none {
      let shape = RoundedRectangle(cornerRadius: 10)
      content(shape)
        .frame(width: rect.width, height: rect.height)
        .offset(x: rect.minX, y: rect.minY)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder private func content(_ shape: RoundedRectangle) -> some View {
    switch layer {
    case .none:
      EmptyView()
    case .wash10, .wash5:
      // Photo × (1 − a) = target, on top of the general wash.
      let target = layer.washTarget ?? 0
      let a = strength > target ? 1 - target / strength : 0
      shape.fill((colorScheme == .light ? Color.white : Color.black).opacity(a))
    case .glassRegular:
      Color.clear.glassEffect(.regular, in: shape)
    case .glassClear:
      Color.clear.glassEffect(.clear, in: shape)
    case .thinMaterial:
      shape.fill(.thinMaterial)
    }
  }
}

/// The photo with the chosen treatment, filling whatever it's given.
struct SidebarBackdrop: View {
  var image: SidebarBackdropImage
  var treatment: SidebarBackdropTreatment
  /// 0…1: how much of the photo survives the wash.
  var strength: Double
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    if let name = image.assetName {
      GeometryReader { proxy in
        photo(name)
          .frame(width: proxy.size.width, height: proxy.size.height)
          .clipped()
      }
      .ignoresSafeArea()
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  @ViewBuilder private func photo(_ name: String) -> some View {
    let base = Image(name).resizable().scaledToFill()
    switch treatment {
    case .raw, .behindGlass:
      base
    case .wash:
      washed(base, invert: false)
    case .invertedLight:
      washed(base, invert: colorScheme == .light)
    }
  }

  private func washed(_ base: some View, invert: Bool) -> some View {
    let isLight = colorScheme == .light
    return Group {
      if invert {
        base.saturation(0).contrast(0.7).colorInvert()
      } else {
        base.saturation(0).contrast(0.7)
      }
    }
    .overlay((isLight ? Color.white : Color.black).opacity(1 - strength))
  }
}

/// The Mockup menu: pick the image, treatment, and wash strength.
struct SidebarBackdropCommands: Commands {
  @AppStorage(SidebarBackdropKeys.image) private var image = SidebarBackdropImage.lunar1
  @AppStorage(SidebarBackdropKeys.treatment) private var treatment = SidebarBackdropTreatment.wash
  @AppStorage(SidebarBackdropKeys.strength) private var strength = 0.35
  @AppStorage(SidebarBackdropKeys.rowsLayer) private var rowsLayer = SidebarRowsLayer.none
  @AppStorage(SidebarBackdropKeys.glassPadding) private var glassPadding = 8.0
  @AppStorage(SidebarBackdropKeys.brandShadow) private var brandShadow = true

  var body: some Commands {
    CommandMenu("Mockup") {
      Picker("Sidebar Image", selection: $image) {
        ForEach(SidebarBackdropImage.allCases) { Text($0.title).tag($0) }
      }
      .pickerStyle(.inline)
      Divider()
      Picker("Treatment", selection: $treatment) {
        ForEach(SidebarBackdropTreatment.allCases) { Text($0.title).tag($0) }
      }
      .pickerStyle(.inline)
      Divider()
      Picker("Photo Strength (washed)", selection: $strength) {
        ForEach([0.15, 0.2, 0.25, 0.35, 0.5, 0.7], id: \.self) { Text("\(Int($0 * 100))%").tag($0) }
      }
      Picker("Under the Rows", selection: $rowsLayer) {
        ForEach(SidebarRowsLayer.allCases) { Text($0.title).tag($0) }
      }
      Picker("Glass Padding", selection: $glassPadding) {
        ForEach([0.0, 6, 8, 10, 12], id: \.self) { Text("\(Int($0)) pt").tag($0) }
      }
      Toggle("Brand Panel Shadow", isOn: $brandShadow)
    }
  }
}

/// A shadow like the glass layer's, cast by a shape under the brand panel.
/// Drawn in the list's background, not on the panel's row, so the row's
/// cell can't clip it.
struct BrandPanelShadow: View {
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

extension View {
  /// A row's horizontal insets, or the list's own insets when nil.
  @ViewBuilder func mockupRowInsets(_ inset: Double?) -> some View {
    if let inset {
      listRowInsets(.horizontal, inset)
    } else {
      self
    }
  }
}
