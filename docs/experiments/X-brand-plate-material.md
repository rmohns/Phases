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
- **Setup:** the sidebar shows several brand panels stacked, one per
  plate, each with a small caption naming it, all over the same current
  wallpaper (or the navy default). The meme click works on the first
  one only. The plate's color scheme is forced dark so the white tagline
  stays readable in Light Mode too (a choice for this test, not yet a
  decision).
- **Outcome:** pending.
- **Findings:** none yet.

## Runs

1. Build 1 (2026-11-29): plates are `.ultraThinMaterial`, `.thinMaterial`,
   `.glassEffect(.regular)`, `.glassEffect(.clear)`, each in a 7 pt
   rounded rectangle, forced dark. The bottom gradient
   `[D-brand-legibility]` is removed. Built cleanly with `bitrig preview`
   (*verified* by Claude, 2026-11-29); the look is not yet seen.
