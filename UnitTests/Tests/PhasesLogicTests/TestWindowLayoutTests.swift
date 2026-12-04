import CoreGraphics
import Testing
@testable import PhasesLogic

/// Where a test-mode window opens `[D-test-window-layout]`.
struct TestWindowLayoutTests {
  @Test func parsesWidthByHeight() {
    #expect(TestWindowLayout.parseSize("1000x700") == CGSize(width: 1000, height: 700))
    #expect(TestWindowLayout.parseSize("730X600") == CGSize(width: 730, height: 600))
    #expect(TestWindowLayout.parseSize(" 900 x 650 ") == CGSize(width: 900, height: 650))
  }

  @Test func rejectsAnythingElse() {
    for text in [nil, "", "1000", "x700", "1000x", "1000x700x3", "wide x tall", "0x700", "-5x700"] as [String?] {
      #expect(TestWindowLayout.parseSize(text) == nil, "\(text ?? "nil")")
    }
  }

  @Test func opensNearTheTopLeft() {
    let visible = CGRect(x: 0, y: 40, width: 2000, height: 1200)
    let frame = TestWindowLayout.frame(size: CGSize(width: 1000, height: 700), in: visible)
    #expect(frame == CGRect(x: 100, y: 40 + 1200 - 50 - 700, width: 1000, height: 700))
  }

  /// A display that isn't at the origin (a second display to the left).
  @Test func followsTheDisplaysOrigin() {
    let visible = CGRect(x: -1500, y: 0, width: 1500, height: 900)
    let frame = TestWindowLayout.frame(size: CGSize(width: 800, height: 600), in: visible)
    #expect(frame.minX == -1400)
    #expect(frame.maxY == 850)
  }

  @Test func shrinksToFit() {
    let visible = CGRect(x: 0, y: 0, width: 900, height: 700)
    let frame = TestWindowLayout.frame(size: CGSize(width: 1000, height: 1104), in: visible)
    #expect(frame == CGRect(x: 100, y: 0, width: 800, height: 650))
  }
}
