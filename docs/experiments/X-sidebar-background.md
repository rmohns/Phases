# `[X-sidebar-background]` A lunar photo behind the sidebar

Part of "Sidebar background" in [EXPERIMENTS.md](../EXPERIMENTS.md),
the index of experiments.

- **Question:** can a lunar photo sit behind the sidebar as a branding
  element without hurting the rows' legibility, and which image and
  treatment work in Light and Dark Mode: inside the sidebar (raw,
  washed, washed and inverted in Light Mode) or behind the Liquid Glass
  sidebar?
- **When, on what:** 2026-12-06, macOS 27.2 (macOS 27.3 SDK), by Claude, at
  the author's request ("I'd like to see some mock-ups"). Debug build
  from `bitrig preview`.
- **Branch:** `experiment/sidebar-background`, cut from `main` at
  `3d2cc13`. Not to be merged; a chosen design goes to `main` through a
  spec change in `docs/spec/window.md`.
  - *Update 2026-12-16 (Claude):* archived as the tag
    `archive/experiment/sidebar-background` and deleted. The chosen look
    landed on `main` as `4a11ff6` (draft 78), from the branch
    `feature/lunar-sidebar`, archived as `archive/feature/lunar-sidebar`.
- **Setup:** four vertical lunar crops supplied by the author (405 × 986,
  320 × 1100, 417 × 1166, 365 × 1329 px), in the asset catalog as
  `LunarSidebar1`–`4`, scaled to fill. A temporary **Mockup** menu picks
  the image (or None), the treatment, and the washed photo's strength
  (15–70 %), stored in UserDefaults so the choice survives relaunches.
  - *Washed:* grayscale, contrast 0.7, then white (Light Mode) or black
    (Dark Mode) laid over at 1 − strength.
  - *Inverted in Light Mode:* the same, with the photo's tones inverted
    in Light Mode only, so the dark moon becomes pale.
  - *Behind the glass sidebar:* the raw photo as the whole split view's
    background, with the sidebar's own background left alone. Whether
    the glass sidebar shows it at all is part of the question
    (hypothesis: it does, blurred, because macOS 26's sidebar floats
    over the window's content; *recalled*, not tested).
- **Outcome:** paused at a checkpoint (2026-12-07): the design is
  written up as proposed decisions in `docs/spec/window.md` "Sidebar
  background" (`[D-sidebar-backdrop]`, `[D-sidebar-glass]`,
  `[D-brand-drawn-behind]`, `[D-brand-shadow]`), the Mockup menu is gone,
  and the chosen look is fixed in code. Next: the author's final photos
  and a picker in Settings. Branch pushed to `origin` and `github`, not
  merged or archived.
  - *Update 2026-12-16 (Claude):* the chosen look went to `main` through
    `feature/lunar-sidebar` (draft 78), with the Settings picker
    `[D-sidebar-photo-picker]` and the four test photos as Lunar 1–4. The
    four findings were promoted to `[Q-geometry-after-tag]`,
    `[Q-negative-row-inset-ignored]`, `[Q-highlight-past-content]`, and
    `[Q-row-bottom-inset-ignored]`, and the build 6 crash became
    `[Q-measured-frames-loop]`.
- **Findings:** `[L-geometry-after-tag]`, `[L-negative-row-inset-ignored]`,
  `[L-highlight-past-content]`, `[L-row-bottom-inset-ignored]`.

## Runs

1. Build 1 (2026-12-06): built cleanly with `bitrig preview` (*verified*
   by Claude, 2026-12-06). Not launched by Claude; the look is not yet
   seen.
   - Seen by the author (*observed*, 2026-12-06): Washed looks good at
     15–25 % strength; the best strength varies by image. Text and glyphs
     over the photo can get hard to read.
   - The author is considering several images chosen in Settings,
     including no custom image (an idea, not a decision).
2. Build 2 (2026-12-06), at the author's suggestion: a layer under the
   list's rows only (Settings through the last phase), so the photo
   shows around the brand panel and below the rows but less behind
   text. Mockup menu › Under the Rows: none, a stronger wash bringing
   the photo down to 10 % or 5 %, Liquid Glass (regular or clear), or
   the classic thin material. The layer is a rounded rectangle matching
   the brand panel's width and 10 pt corners, placed from the rows'
   measured frames.
   - Seen by the author (*observed*, 2026-12-06), with about a dozen
     phases so the list scrolls the brand panel offscreen: the layer
     tracks the rows correctly. Liquid Glass (regular) works well. It
     needs padding inside it (perhaps the same as the gap between the
     sidebar's edges and its content) and more space between it and the
     brand panel. Tuning each image's strength is left for later.
3. Build 3 (2026-12-06): Mockup menu › Glass Padding (0, 6, 8, 10,
   12 pt) and Gap Below Brand Panel (8, 12, 16, 20 pt). The padding
   grows the layer outward past the rows; the brand panel's row inset
   below grows by the gap plus the padding, pushing the rows down. Glass
   Sides picks whether the padding also widens the layer past the brand
   panel's edges or the layer keeps the panel's width.
   - Seen by the author (*observed*, 2026-12-06, window screenshot, Light
     Mode, lunar image, Washed, Liquid Glass (regular) under the rows,
     sides padded): the glass reads well; the rows sit on a pale frosted
     plate and the photo shows around and below it. The author's rules
     for the next build: the glass is the brand panel's width; the gap
     between the brand panel and the glass equals the panel's inset
     from the sidebar's sides; the App and Phases list is inset inside
     the glass. The brand panel should cast a shadow like the glass's.
4. Build 4 (2026-12-06): the glass is always the brand panel's width.
   The gap is measured (the panel's left edge minus the list's left
   edge), replacing the Gap menu. The rows and section headers are
   inset by Glass Padding through the list's horizontal
   `.contentMargins(for: .scrollContent)`; the brand panel's row insets
   shrink by the same amount (3 − padding, negative, which
   `[Q-list-row-padding]` says is honored) to stay where it was.
   Hypothesis, not tested: the content margins move the selection
   highlight in with the rows. The brand panel's shadow (black 18 %,
   10 pt radius, 3 pt down, an estimate of the glass's) is cast by a
   shape in the list's background at the panel's measured frame, so
   the row's cell can't clip it; Mockup › Brand Panel Shadow turns it
   off.
   - Seen by the author (*observed*, 2026-12-06, window screenshot, Light
     Mode): the glass's width and gap are right and the brand shadow
     shows, but the rows and headers are not inset (about 13 pt from the
     window edge, as in build 3, measured by Claude from the
     screenshot at about 1.53 px per pt), and clicking Settings or a
     phase does nothing. No selection highlight shows, though Settings
     was the selected item. The brand panel sat where it did in build 3,
     so the content margins seem to have moved its cell in by the
     padding while the rows didn't move (a reading of one screenshot,
     not measured twice). Hypothesis, not tested: the content margins
     cause both the missing inset and the dead clicks.
5. Build 5 (2026-12-06): Mockup › Inset Rows By picks the method: each
   row's `.listRowInsets(.horizontal, 3 + padding)` (macOS 26 and
   later) with the section headers padded by the same amount (the
   default), build 4's content margins, or no inset. With Under the
   Rows and Brand Panel Shadow also in the menu, the author can
   switch one thing at a time to find what stops the clicks.
   - Before build 5 was looked at, the author pointed out (2026-12-06)
     that builds 4 and 5 measure the inset from the sidebar list's edge,
     not the glass's. Right for the inset: build 5's row inset was a
     fixed 11 pt against an unknown default, so the rows might barely
     move. It doesn't explain the dead clicks, which stay open.
6. Build 6 (2026-12-06): with Row insets, the Settings icon's and App
   header's window positions are measured and their insets adjusted
   until each starts Glass Padding inside the brand panel's left edge
   (within 0.5 pt; insets clamped to 0–40 pt). The phase rows take the
   Settings row's inset. Content margins and Not inset are unchanged.
   - Seen by the author (*observed*, 2026-12-06, window screenshot, Light
     Mode): icons about 2 pt inside the glass, headers further in.
     Headers also need the same inset from the glass's top, and the
     bottom spacing should match (looks right for now). Clicks still
     select nothing, so no selection highlight; no Mockup inset choice
     brings them back. Glass Padding only moves the glass's bottom edge.
     The brand shadow looks right but should go when the window isn't
     in front, as the glass's does.
   - **Phases crashed** (crash report `Phases-2026-12-06-224755.ips`,
     read by Claude): `EXC_BREAKPOINT` from an AppKit exception thrown
     in `-[NSWindow(NSDisplayCycle) _postWindowNeedsUpdateConstraints]`,
     reached from `NSHostingView.layout` → SwiftUI graph invalidation →
     `setNeedsUpdateConstraints`. That is AppKit giving up on a window
     whose layout never settles (*verified* from the report's
     backtrace; the exception's message isn't in the report, and that
     this is its cause is *recalled* AppKit behavior). Hypothesis:
     builds 2–6 fed measured frames into `PhasesWindow`'s `@State`, which
     the list's own rows read (insets, and in build 6 the alignment
     loop), so each layout pass changed the list and started another.
     Hypothesis, not tested: the same churn rebuilt rows between mouse
     down and up, which is why clicks did nothing.
   - The author also saw a macOS prompt, "“anim4” would like to control
     this Mac". Not from Claude: nothing Claude ran drives the Mac, no
     process named anim4 was running (*verified* with `ps`, 2026-12-06),
     and the only file by that name found was the author's
     `~/Auto-Optimized Screenshots/anim4.png`.
7. Build 7 (2026-12-06): measured frames go into an `@Observable`
   `SidebarMockupLayout` held by the window but read only by the
   background views; a frame is stored only when it moves by half a
   point or more. The list's insets are fixed numbers from Glass
   Padding, never measured: rows `3 + padding` (assuming the rows' own
   inset is 3 pt, like the brand panel's `[D-brand-inset]`), headers
   `padding + 2`, the brand panel's bottom `padding + 8`. The glass's
   top follows the App header's text (`padding` above it) and its bottom
   the last row (`padding` below). The brand shadow hides when the
   window isn't in front (`appearsActive`). The Inset Rows By menu is
   gone. A `mockup` diagnostics line logs the measured side inset, gap,
   and insets, to set the guesses from real numbers.
   - Turning diagnostics on from Claude's shell failed: `defaults
     write` can't write the sandboxed container from there ("Could not
     write domain …/Containers/com.robertmohns.phases/…"), *verified*
     2026-12-06.
   - Seen by the author (*observed*, 2026-12-06, two window screenshots,
     Light and Dark Mode): no crash reported. Settings can be selected
     and its icon is inset inside the glass; the phase rows are not
     inset (icons about 3 pt inside the glass's edge, as before). The
     blue selection highlight runs past the glass's sides instead of
     sitting inside it. The glass starts too close below the brand
     panel. Right-clicking a phase opens its menu (with a focus ring on
     the row); **left-clicking a phase still selects nothing**.
   - `defaults write com.robertmohns.phases PhasesDiagnostics -bool
     true` failed in the author's own Terminal too, with the same
     "Could not write domain …/Containers/…" error (*observed*,
     2026-12-06). Matches TEST-TOOLS.md's note that the container can't
     be reached from Terminal. `-PhasesDiagnostics YES` as a launch
     argument reaches `UserDefaults.standard` instead; `PhasesApp` in
     the input driver already passes it.
8. Hands-on run (2026-12-07, approved by the author: "yes! I approve!"),
   Claude, test-mode copies through the input driver, a throwaway click
   probe (`UITests/Tests/PhasesUITests/SidebarBackgroundProbe.swift`,
   run only with `PHASES_PROBE=1`): open the window, then click
   Afternoon, Settings, Evening, checking the selected row through AX
   and taking a window screenshot after each.
   - The first run was cut short when the author quit the test copy;
     rerun.
   - Build 7: nothing selected at open; Afternoon and Evening clicks
     selected nothing; Settings selected (*verified*). Matches the
     author's report.
   - `main` (`3d2cc13`): Evening (active) selected at open; all three
     clicks selected (*verified*).
   - Build 7 with the phase rows' `.tag` moved outermost: all three
     selected, Evening at open (*verified*).
   - `.tag` moved only above the `.onGeometryChange`: phase clicks fail
     again (*verified*). Cause found: `[L-geometry-after-tag]`. Builds 2
     on had `.onGeometryChange` after `.tag` on the phase rows, so
     clicks were likely dead from build 2; the layout-loop hypothesis
     for the dead clicks was wrong. (The crash still was a layout loop.)
   - Diagnostics' `mockup` lines didn't show in `log show` from Claude's
     shell (no output at all for subsystem `PhasesDiag`); why is
     unknown. Measured from screenshots instead.
   - Build 7 screenshot (2x), from the sidebar's left edge: brand panel
     and glass 16.5 pt (both sides); gap brand → glass 12.5 pt; highlight
     10 pt (6.5 pt outside the glass); Settings icon 31 pt, phase icons
     20.5 pt (so per-row insets reached Settings but not the phase rows,
     cause unknown); App header 24 pt with its 10 pt padding.
9. Build 8 (2026-12-07): per-row insets dropped. The list is narrowed by
   `padding + 2.5` each side so the highlight sits inside the glass; the
   brand panel gets side insets of `3 − narrowing` to stay put; the
   space below it is `padding + 12` for a 16.5 pt gap. Probe: all clicks
   select (*verified*). Screenshot: the brand panel moved in with the
   list (27 pt from the edge), so the glass, which follows its width,
   did too; the highlight is still 6.5 pt outside it. Adding
   `.scrollClipDisabled()` changed nothing (*observed*, one screenshot
   each): `[L-negative-row-inset-ignored]`, `[L-highlight-past-content]`.
10. Build 9, option A (2026-12-07, chosen by the author: "let's go for
    A", and the meme click "should stay where it is"): with the glass,
    the list's brand row is an empty spacer (same tap and accessibility,
    nothing drawn), and the panel is drawn in the list's background at
    the spacer's frame widened by the narrowing. The list is narrowed by
    `padding + 2.5` a side. The glass's top is the brand panel's bottom
    plus its side inset (the author's rule); the App header gets
    `16.5 + padding − 20.5` pt of top padding, since the brand row's
    bottom inset never changed the gap (12.5 pt in builds 7 and 8 with
    16 and 20 pt insets, *observed* from two screenshots).
    - Probe, run 1: row clicks select; a click in the panel's middle
      shows the meme; one 4 pt in from its left edge doesn't
      (*verified*). That spot is inside the narrowed list but outside
      the spacer's cell, so the list's row takes it; widening the
      spacer's tap shape past its cell didn't help (*verified*, run 2).
    - Run 3: a `SpatialTapGesture` on the list, in global coordinates,
      shows the meme when the tap is inside the drawn panel's frame. All
      probes pass: row clicks, the meme from the middle and from the
      edge (*verified*).
    - Run 3 screenshot (2x, Dark Mode, Settings selected), from the
      sidebar's left edge: brand panel and glass 16.5 pt, right side
      the same; gap 17 pt; highlight 20.5 pt (4 pt inside the glass);
      headers 8 pt inside the glass, the App header's text 7.5 pt below
      its top; icons 14.5 pt inside; last row's text about 11.5 pt above
      the glass's bottom (*measured* by Claude).
11. Checkpoint (2026-12-07, the author's request): the Mockup menu is
    removed and its choices fixed in `PhasesWindow`: photo 1, Washed at
    20 %, Liquid Glass (regular) under the rows, 8 pt padding, brand
    shadow on. The click probe stays in `UITests/` (it runs only with
    `PHASES_PROBE=1`). The spec gets the proposed "Sidebar background"
    decisions. A resume note for the next session is in
    `docs/experiments/X-sidebar-background-resume.md`.
