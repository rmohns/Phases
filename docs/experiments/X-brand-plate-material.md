# `[X-brand-plate-material]` Which Apple material for the brand panel's tagline plate?

Part of "Brand panel plate material" in [EXPERIMENTS.md](../EXPERIMENTS.md),
the index of experiments.

- **Question:** the brand panel is being redesigned for the Luna & Stars
  icon (branch `brand-panel-update`): no "Phases" name, a 68 pt icon, and
  the tagline (12 pt Regular, 0.3 pt tracking) on a small rounded frosted
  plate, with 12 pt padding at the sides and 5 pt above and below. The
  mockups drew the frost with a stand-in (a darkened blur), because
  `ImageRenderer` doesn't draw system materials. How do Apple's real
  materials look there, side by side: the classic SwiftUI materials
  (macOS 12 and later, *recalled*) and Liquid Glass `.glassEffect`
  (macOS 26 and later, *recalled*)?
- **When, on what:** 2026-11-29, macOS 27.2, by Claude, at the author's
  request ("Make the throwaway experiment please, so we can see them
  side by side"). Debug build from `bitrig preview`.
- **Branch:** `experiment/brand-plate-material`, cut from
  `brand-panel-update` at `e696d19` (the new icon). Not to be merged; the
  chosen material goes into the spec change on `brand-panel-update`.
  Archived as tag `archive/experiment/brand-plate-material`; the
  redesign branch as tag `archive/brand-panel-update` (both 2026-11-29,
  after draft 71's squash merge).
- **Setup:** the sidebar shows several brand panels stacked, one per
  plate, each with a small caption naming it, all over the same current
  wallpaper (or the navy default). The meme click works on the first
  one only. The plate's color scheme is forced dark so the white tagline
  stays readable in Light Mode too (a choice for this test, not yet a
  decision).
- **Outcome:** Liquid Glass (regular) chosen by the author
  (2026-11-29: "I think Liquid Glass regular is a fine choice"); it goes
  into the spec change on `brand-panel-update` as draft 71's
  `[D-brand-layout]`.
  - *Later (2026-11-29):* the plate was built (commit `7689f81` on
    `brand-panel-update`), then dropped before merging: after a mockup
    with no plate and draft 70's bottom gradient, the author chose that
    instead. Draft 71 as merged has no plate; `[D-brand-layout]` keeps
    the history.
- **Findings:** `[L-brand-plate-material]`.

## Runs

1. Build 1 (2026-11-29): plates are `.ultraThinMaterial`, `.thinMaterial`,
   `.glassEffect(.regular)`, `.glassEffect(.clear)`, each in a 7 pt
   rounded rectangle, forced dark. The bottom gradient
   `[D-brand-legibility]` is removed. Built cleanly with `bitrig preview`
   (*verified* by Claude, 2026-11-29); the look is not yet seen.
   - Seen by the author in a window screenshot (*observed*, 2026-11-29),
     over a dark red stage-photo wallpaper: both classic materials,
     forced dark, came out as near-opaque dark brown plates, little of
     the wallpaper showing through; the two looked almost the same. Both
     Liquid Glass plates were lighter and showed the wallpaper's color,
     with a bright rim; clear was a little more see-through than
     regular. The tagline read well on all four.
   - The panels showed an old app icon, not Luna & Stars: the stale icon
     cache again `[L-stale-app-icon]`, not this experiment's doing.
