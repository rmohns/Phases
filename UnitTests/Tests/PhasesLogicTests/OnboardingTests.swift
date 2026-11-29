import CoreGraphics
import Testing
@testable import PhasesLogic

/// The welcome sheet's Launch at Login checkbox `[D-welcome-login]` and
/// the first-close tip's visibility check `[D-first-close-tip]`.
struct OnboardingTests {
  @Test func tickedRegisters() {
    #expect(Onboarding.registersLoginItem(checkboxTicked: true, alreadyEnabled: false))
  }

  @Test func untickedDoesNothing() {
    #expect(!Onboarding.registersLoginItem(checkboxTicked: false, alreadyEnabled: false))
  }

  /// Help › Welcome to Phases with Launch at Login already on
  /// `[D-welcome-help-item]`: nothing to register again.
  @Test func alreadyOnIsLeftAlone() {
    #expect(!Onboarding.registersLoginItem(checkboxTicked: true, alreadyEnabled: true))
  }

  /// Unticking in the sheet never turns it off; that's Settings' job.
  @Test func untickingWhileOnDoesNotUnregister() {
    #expect(!Onboarding.registersLoginItem(checkboxTicked: false, alreadyEnabled: true))
  }

  static let screens = [
    CGRect(x: 0, y: 0, width: 1512, height: 982),
    CGRect(x: 1512, y: 0, width: 2560, height: 1440),
  ]

  @Test func anIconInTheMenuBarIsVisible() {
    let icon = CGRect(x: 1200, y: 945, width: 30, height: 37)
    #expect(Onboarding.iconIsVisible(iconFrame: icon, screenFrames: Self.screens, isOnScreen: true))
  }

  @Test func anIconOnTheSecondDisplayIsVisible() {
    let icon = CGRect(x: 3800, y: 1416, width: 30, height: 24)
    #expect(Onboarding.iconIsVisible(iconFrame: icon, screenFrames: Self.screens, isOnScreen: true))
  }

  @Test func anIconMacOSSaysIsOffScreenIsHidden() {
    let icon = CGRect(x: 1200, y: 945, width: 30, height: 37)
    #expect(!Onboarding.iconIsVisible(iconFrame: icon, screenFrames: Self.screens, isOnScreen: false))
  }

  @Test func anIconOffEveryDisplayIsHidden() {
    let icon = CGRect(x: -500, y: 3000, width: 30, height: 24)
    #expect(!Onboarding.iconIsVisible(iconFrame: icon, screenFrames: Self.screens, isOnScreen: true))
  }

  /// `[X-tip-anchor]` run 1: spares parked at (0, -42) and not on screen,
  /// with the real icon among them `[Q-status-window-spares]`.
  @Test func theIconIsTheVisibleStatusWindowNotTheFirst() {
    let spare = Onboarding.IconCandidate(frame: CGRect(x: 0, y: -42, width: 36, height: 42), isOnScreen: false)
    let icon = Onboarding.IconCandidate(frame: CGRect(x: 955, y: 809, width: 36, height: 42), isOnScreen: true)
    let screens = [CGRect(x: 0, y: 0, width: 1300, height: 851)]
    #expect(Onboarding.visibleIcon(among: [spare, spare, icon, spare], screenFrames: screens) == 2)
  }

  @Test func onlySparesMeansNoIcon() {
    let spare = Onboarding.IconCandidate(frame: CGRect(x: 0, y: -42, width: 36, height: 42), isOnScreen: false)
    #expect(Onboarding.visibleIcon(among: [spare, spare], screenFrames: Self.screens) == nil)
  }

  @Test func aZeroSizedIconIsHidden() {
    let icon = CGRect(x: 1200, y: 945, width: 0, height: 37)
    #expect(!Onboarding.iconIsVisible(iconFrame: icon, screenFrames: Self.screens, isOnScreen: true))
  }
}
