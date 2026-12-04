# `[X-test-window-layout]` Test mode guarding its own window layout

Part of "UI tests on the sandboxed build" in
[EXPERIMENTS.md](../EXPERIMENTS.md), the index of experiments.

- **Question:** with the harness unable to reach the sandboxed app's
  settings (`[Q-container-closed-to-tests]`), can test-mode Phases keep
  AppKit's saved window frame and sidebar layout off the real settings
  itself, and open the window at the size a test asks for (GitHub
  issues #50, #54)?
- **When, on what:** 2026-12-03, macOS 27.2, the author's Mac with two
  displays online (LG Ultrawide, main; Cinema HD, portrait). Debug
  builds 74 of `fix/50-54-test-window-layout`, launched by the UI tests
  with `PHASES_DIAGNOSTICS=1`. By Claude, with the author's go-ahead to
  drive the mouse and keyboard while he was away (2026-12-03), each run
  announced with `say`.
- **Branch:** `fix/50-54-test-window-layout` (the fix branch itself;
  the probe is the `test layout` diagnostics, category `sidebar`).
- **Outcome:** works. Run 1 showed turning off the window's autosave when
  it opens isn't enough on its own; with the launch-time guard added
  (`TestLayoutGuard`), run 2's seven launches left both keys unchanged.
  Shapes `[D-test-window-layout]`; the late autosave name is
  `[Q-autosave-named-late]` (TEST-TOOLS.md).
- **Findings:** `[L-old-harness-leaked-layout]`,
  `[L-autosave-named-late]` (promoted).

## Run 1: autosave turned off when the window opens (commit `e2a81bc`)

`swift test --filter PauseBannerTests`, 4 tests, 4 launches; all
passed (*verified*). From the log:

- **Launch 1** found the real window frame key at
  `954 307 730 712 0 0 2580 1049` and the split view key at a 240 +
  490 pt sidebar and detail, 712 pt tall. The window's autosave name was
  still `""` when the probe ran. The probe set the frame to 960 × 680 at
  (183, 434).
- **Launches 2–4** found the frame key at `183 434 960 680 0 0 2855
  1164`: launch 1's test frame, so it **had been saved into the real
  settings** (*verified*). Their autosave name was `"phases"` at open;
  clearing it worked: launch 2 opened at 730 × 600 and the key still
  read 960 × 680 at launches 3 and 4 (*verified*).
- So SwiftUI can give the window its autosave name *after* the view
  moves into it, at least on some launches, and AppKit then saves the
  current frame (*verified* once; why only launch 1 is not known.
  *Hypothesis:* the first open after a new build, or a timing race).
- The split view's autosave name was `"phases,
  SidebarNavigationSplitView"` at every open and clearing it held: its
  key never changed (*verified*, 4 launches).
- **The value launch 1 found** was 730 pt wide, the width
  `PauseBannerTests` asks for, on a 2580 × 1049 screen frame that
  matches neither display now. *Observed:* it looks like a test's
  frame saved by the old harness (#54's suspicion), not the author's
  own; not proven. That value is now gone, replaced by launch 1's
  960 × 680; the author's Phases will open at that size next time.

## Run 2: plus the launch-time guard (build after `e2a81bc`)

`TestLayoutGuard` records both keys at `applicationWillFinishLaunching`
and, on every `UserDefaults.didChangeNotification` in the process, puts
back any that changed.

- `PauseBannerTests` (4 launches) then `PHASES_UI_SLOW=1
  SidebarTests` (3 launches, each dragging the divider far left and
  right): all passed (*verified*).
- All 7 launches recorded the same values at launch (*verified*), so
  nothing any of them did reached the real keys. The guard logged no
  put-backs: the late autosave name didn't recur in these 7 launches,
  so **the guard's put-back path hasn't been exercised in a run**
  (*not verified*).
- The windows opened at the asked sizes: 730 × 600 and 1000 × 680
  (*verified*, app log), and the sidebar test didn't need to widen its
  window through AX (*verified*, no "The window opened …" line).

## Run 3: the whole fast suite (after `2971524`)

`swift test` in `UITests/`, 55 tests, 629 s, two displays online:
54 passed (*verified*).

- `selectAllSelectsBothSources` passed. It had failed since 2026-11-25
  with Select All "outside the window" (`[L-select-all-outside-window]`);
  with the window now opening at a known 960 × 680, it's in reach
  (*verified* once; that the window size was the cause fits but isn't
  proven).
- `shiftClickRangeSkipsCollapsedImages` (#51) passed at 960 × 900. Run
  alone first at 960 × 680, it failed with Test Image 01's tile at
  y 811–907.5, outside the window (*verified*); at 960 × 900 it passed,
  and with `GridOutline.range` broken locally (every image, collapsed
  or not) it failed on both expectations (*verified*), so it still
  guards the rule.
- `noSourcesHidesTheEmptyHeader` failed: the image header was there.
  The test's own comment says it assumes one display, and with two the
  header holds the display tabs `[D-display-tabs-visibility]`, so the
  app did what the spec says (*inferred* from the spec, not looked at on
  screen). The test now runs only with one display.

### Run 4, 2026-12-03 evening (Claude, GitHub issue #51)

- *Why:* the author pointed out that a 960 × 900 window can't fit on a
  shorter screen (his was 845 pt tall at the time): the window is
  shrunk to fit `[D-test-window-layout]`, and the tile would fall
  outside it again (*inferred* from run 3's numbers, not run on a short
  screen). The test now scrolls the tile into the window with the
  driver's new `PhasesApp.scrollIntoView` instead of asking for a tall
  window.
- Debug build 74, author's go-ahead, announced with `say`:
  - At the default 960 × 680: passed (*verified*).
  - At 960 × 480, a local edit to stand in for a short screen: passed
    (*verified*).
  - With `GridOutline.range` broken locally (every image, collapsed or
    not), at 960 × 680: failed on both expectations (*verified*), so it
    still guards the rule. Both local edits reverted.
