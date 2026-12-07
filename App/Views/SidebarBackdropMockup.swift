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
  static let brandGap = "mockupSidebarBrandGap"
  static let paddedSides = "mockupSidebarPaddedSides"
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

/// Where the rows layer goes, in the sidebar list's own coordinates.
struct SidebarRowsFrames: Equatable {
  var list: CGRect = .zero
  var brand: CGRect = .zero
  var lastRow: CGRect = .zero

  /// From `gap` under the brand panel (or the list's top, once it has
  /// scrolled away) to `padding` under the last row. As wide as the
  /// panel, or `padding` wider on each side.
  func layerRect(gap: Double, padding: Double, paddedSides: Bool) -> CGRect? {
    guard list != .zero, brand != .zero, lastRow != .zero else { return nil }
    let top = max(brand.maxY + gap, list.minY)
    let bottom = min(lastRow.maxY + padding, list.maxY)
    guard bottom > top else { return nil }
    let side = paddedSides ? padding : 0
    return CGRect(x: brand.minX - list.minX - side, y: top - list.minY, width: brand.width + 2 * side, height: bottom - top)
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
  @AppStorage(SidebarBackdropKeys.brandGap) private var brandGap = 12.0
  @AppStorage(SidebarBackdropKeys.paddedSides) private var paddedSides = true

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
      Picker("Gap Below Brand Panel", selection: $brandGap) {
        ForEach([8.0, 12, 16, 20], id: \.self) { Text("\(Int($0)) pt").tag($0) }
      }
      Picker("Glass Sides", selection: $paddedSides) {
        Text("Padded past the brand panel").tag(true)
        Text("Brand panel's width").tag(false)
      }
    }
  }
}
