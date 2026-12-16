import Foundation

/// [D-sidebar-photo-picker] [D-sidebar-backdrop] The photo behind the
/// sidebar, chosen in Settings › Appearance. Pure, so the unit tests reach
/// it [D-tests-unhosted].
enum SidebarPhoto: String, CaseIterable, Identifiable {
  case none, lunar1, lunar2, lunar3, lunar4
  var id: Self { self }

  /// The theme is on until someone turns it off.
  static let defaultChoice = SidebarPhoto.lunar1

  /// The photos, in menu order, after None and its divider.
  static var photos: [SidebarPhoto] { allCases.filter { $0 != .none } }

  /// A stored name no build knows, such as a photo removed later, reads as
  /// the default; so does nothing stored.
  init(stored name: String?) {
    self = name.flatMap(SidebarPhoto.init(rawValue:)) ?? Self.defaultChoice
  }

  var title: String {
    switch self {
    case .none: "None"
    case .lunar1: "Lunar 1"
    case .lunar2: "Lunar 2"
    case .lunar3: "Lunar 3"
    case .lunar4: "Lunar 4"
    }
  }

  /// The asset catalog name; nil for None.
  var assetName: String? { self == .none ? nil : rawValue }

  /// 0…1: how much of the photo survives the wash. Each photo carries its
  /// own; the test photos all start at 20 % until tuned one by one.
  var strength: Double {
    switch self {
    case .none: 0
    case .lunar1, .lunar2, .lunar3, .lunar4: 0.2
    }
  }
}
