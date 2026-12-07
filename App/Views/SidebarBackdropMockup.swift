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
        ForEach([0.15, 0.25, 0.35, 0.5, 0.7], id: \.self) { Text("\(Int($0 * 100))%").tag($0) }
      }
    }
  }
}
