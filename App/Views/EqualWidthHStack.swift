import SwiftUI

/// A row whose items all take the width of the widest one, so buttons
/// with different titles come out the same size [D-empty-grid-add]. An
/// `HStack` gives each its own width.
struct EqualWidthHStack: Layout {
  var spacing: CGFloat = 12

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let cell = cellSize(subviews)
    let count = CGFloat(subviews.count)
    return CGSize(width: cell.width * count + spacing * max(count - 1, 0), height: cell.height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let cell = cellSize(subviews)
    var x = bounds.minX
    for subview in subviews {
      subview.place(
        at: CGPoint(x: x, y: bounds.midY), anchor: .leading,
        proposal: ProposedViewSize(width: cell.width, height: cell.height)
      )
      x += cell.width + spacing
    }
  }

  private func cellSize(_ subviews: Subviews) -> CGSize {
    let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
    return CGSize(width: sizes.map(\.width).max() ?? 0, height: sizes.map(\.height).max() ?? 0)
  }
}
