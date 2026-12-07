# Resume prompt: sidebar background `[X-sidebar-background]`

Written 2026-12-07 by Claude at the author's request, to paste into a new
conversation. Part of the record [X-sidebar-background.md](X-sidebar-background.md).

---

We're picking up the sidebar background work on the branch
`experiment/sidebar-background` (pushed to `origin` and `github`; not
merged, don't merge or delete it). Check it out first.

**What it is:** a decorative lunar photo behind the Phases sidebar, with
the App and Phases rows on a Liquid Glass panel over it. Read
`docs/spec/window.md` "Sidebar background" (proposed decisions
`[D-sidebar-backdrop]`, `[D-sidebar-glass]`, `[D-brand-drawn-behind]`,
`[D-brand-shadow]`), the record `docs/experiments/X-sidebar-background.md`
(runs 1–11), and the LEARNINGS entries `[L-geometry-after-tag]`,
`[L-negative-row-inset-ignored]`, `[L-highlight-past-content]`,
`[L-row-bottom-inset-ignored]` before changing code.

**Current state (verified 2026-12-07):**
- The photo is washed (grayscale, contrast 0.7, faded toward white or
  black) to 20 %; the rows sit on Liquid Glass (regular) the brand
  panel's width, 16.5 pt below it, with 8 pt padding; the highlight sits
  inside the glass because the list is narrowed.
- With the glass on, the brand panel is drawn behind the list over an
  empty spacer row; a click anywhere on it still shows the meme.
- Its shadow hides when the window isn't in front.
- The temporary Mockup menu is gone; the look is fixed in
  `PhasesWindow` (photo 1, 20 %). Code: `App/Views/PhasesWindow.swift`,
  `App/Views/SidebarBackdropMockup.swift`; photos `LunarSidebar1`–`4` in
  the asset catalog are placeholders.
- A click probe, `UITests/Tests/PhasesUITests/SidebarBackgroundProbe.swift`,
  runs with `PHASES_PROBE=1 swift test --filter SidebarBackgroundProbe`
  in `UITests/` (hands-on: ask first). It checks row clicks and the
  meme from the panel's middle and edge.
- Watch: never put `.onGeometryChange` after `.tag` on a `ForEach` row
  (it breaks selection), and never let a measured frame feed the list's
  own layout (it crashed Phases with a layout loop).

**Next steps:**
1. Add the author's final sidebar photos to the asset catalog, each with
   its own wash strength (15–25 % looked right; it varies per photo),
   checked in Light and Dark Mode.
2. Add a picker in the Settings pane to choose the sidebar photo,
   including **None** (no photo and no glass: the sidebar as on
   `main`). Spec first: write where it goes in `[D-settings-order]` and
   how it's stored, for the author's approval, before code.
3. Then the usual path to `main`: a feature branch, the spec's draft
   number, ERRATA promotions for the learnings the code depends on, UI
   tests, and the author's yes to merge.
