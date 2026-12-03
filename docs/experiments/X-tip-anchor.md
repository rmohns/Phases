# `[X-tip-anchor]` Anchoring the first-close tip to the menu bar icon

Part of "Other investigations" in [EXPERIMENTS.md](../EXPERIMENTS.md),
the index of experiments.

- **Question:** can Phases find its menu bar icon's window, so the
  first-close tip `[D-first-close-tip]` can point a popover at it, and
  can it tell when that icon can't be seen? SwiftUI's `MenuBarExtra`
  offers no anchor of its own.
- **When, on what:** from 2026-11-29, macOS 27.2 (the author's Mac),
  Debug builds of `feature/first-run-onboarding`, launched by Claude in
  UI test mode with diagnostics on. Approved by the author
  (2026-11-29: "Set up and run any experiments needed to find the icon
  location"), announcing each run with `say`, as he asked.
- **Branch:** `feature/first-run-onboarding` (the feature branch itself;
  the probe is the tip's own diagnostics, category `onboarding`).
  Squash-merged into `main` as `71a08b0` and archived as the tag
  `archive/feature/first-run-onboarding` (2026-11-29).
- **Outcome:** works on macOS 27.2 with one display: the icon's window
  is found among off-screen spares, and the tip anchors to a stand-in
  window over it so the icon's menu still opens. Promoted to
  `[Q-status-window-spares]` and `[Q-status-window-anchor]`.
- **Findings:** `[L-status-window-spares]`, `[L-status-window-anchor]`
  (both promoted).

## Setup

- *Hypothesis* (Claude, *recalled*, not tested here): `MenuBarExtra`
  puts its icon in an `NSStatusItem`, whose button sits in a window of
  class `NSStatusBarWindow` that's listed in `NSApp.windows`.
- The tip's code (`App/Views/FirstCloseTip.swift`) logs, when it runs,
  every window in `NSApp.windows` (class, frame, visible, occlusion
  state, level), then the icon window it picked and whether
  `Onboarding.iconIsVisible` judged it visible.
- A run: launch the Debug build with `open` (not as a child of Bitrig's
  shell, so the icon isn't subject to `[L-menubar-launcher-setting]`),
  with `-PhasesUITestMode YES -PhasesUITestFirstLaunch YES
  -PhasesDiagnostics YES`. Test mode touches no real wallpaper
  `[D-ui-test-mode]`. Close the welcome sheet with Escape, then the
  window with ⌘W, both through `phases-drive` `[D-input-driver]`; read
  the log; screenshot the menu bar.

## Runs

### Run 1, 2026-11-29 14:35 (Claude)

- Debug build of 14:34, one display (the built-in, 1300 pt wide by the
  screenshots), the author's installed Phases (`/Applications`, pid
  50432) also running, so two Phases icons were in the menu bar.
- The welcome sheet appeared on the window at launch (*verified*,
  screenshot). Its Launch at Login checkbox started ticked: the test
  copy shares the installed Phases' bundle ID, and macOS reported the
  Login Item as already enabled (*inferred* from the code path,
  `LaunchAtLogin.isEnabled`; not checked separately). Escape closed the
  sheet (*verified*, driver plus screenshot).
- ⌘W closed the window; 0.4 s later the tip appeared, arrow pointing
  at the test copy's icon (the second of the two moon icons), and
  focus had gone to Safari, the frontmost app with a window on that
  Space (*verified*, screenshot `3-after-close`).
- **The log listed ten `NSStatusBarWindow`s in `NSApp.windows`**
  (*measured*): one at `{{955, 809}, {36, 42}}`, occlusion 8194
  (visible bit set), and nine parked at `{{0, -42}, {36, 42}}`,
  occlusion 8192 (not visible). All ten said `isVisible = true`, level
  25. The code took the first, which happened to be the real one.
  *Hypothesis*, untested: the parked ones are spares or per-Space
  copies `MenuBarExtra` or AppKit keeps; their number may vary. So
  `isVisible` can't tell them apart; only the occlusion state and the
  frame can.
- A click on an empty part of the menu bar (715, 14) closed the tip:
  the log said "tip closed by a click" at 14:36:13 (*verified*).
- Afterward the installed Phases came forward with its window open.
  That was the author, who opened it and then quit it at 14:36:20
  (*verified*: the system log's `QUITTING: pid=50432`, and the
  author's word). Not caused by the click. Claude then stopped the
  test copy with `kill`.
- **Result:** the hypothesis holds on macOS 27.2: the icon's window can
  be found in `NSApp.windows` and anchors the popover. But "the first
  `NSStatusBarWindow`" isn't safe; the code must pick the one on screen.

### Run 2, 2026-11-29 14:38 (Claude)

- Same setup; the installed Phases had been quit, so one Phases icon.
  The code now picked the first status bar window that's on screen
  (`Onboarding.visibleIcon`), and the tip had a close button (added at
  the author's request mid-run).
- **Nine** `NSStatusBarWindow`s this time, the real one first
  (*measured*). The count varies between launches.
- The tip appeared with its close button, arrow on the icon
  (*verified*, screenshot `r2-tip`).
- A click on the icon's center (973, 14) closed the tip ("tip closed by
  a click") **but didn't open the menu** (*verified*, screenshot
  `r2-icon-click`).
- Control: a second click at the same point, with no tip up, opened the
  menu (*verified*, screenshot `r2-control-click`).
- *Hypothesis:* closing the popover during the click on the icon
  interrupts the icon's own click handling. Next: close the tip after
  the click is handled, not during it.

### Run 3, 2026-11-29 14:39 (Claude): invalid for the icon click

- Close moved to `DispatchQueue.main.async` in the local monitor. Two
  trials.
- The icon sat at x 936–972 this time (it had been 955–991 with the
  installed Phases' icon beside it). The click reused 973 and hit the
  next item, Little Snitch, whose menu opened; Claude's Escape closed it
  (*verified*, screenshot `r3-1-click`, and the author, watching: "the
  floating window was lined up but your click missed and opened the
  next item over").
- What it did show: a click on another app's menu bar item closed the
  tip, through the global monitor (*verified*, log).
- Fix to the procedure: read the icon's frame from the log on each
  launch and click its center.

### Run 4, 2026-11-29 14:40 (Claude)

- Same build as run 3; two trials, each clicking the center read from
  the log (954, 14).
- Both: the tip closed, the menu didn't open (*verified*, screenshots
  `r4-1-click`, `r4-2-click`). Closing after the click didn't help, so
  run 2's hypothesis is wrong.

### Run 5, 2026-11-29 14:41 (Claude)

- Added a log line to the local monitor naming the window each click
  lands in. One trial.
- **No line was logged**: the click on Phases' own icon never reached
  Phases as an ordinary event; only the global monitor (clicks sent to
  other processes) saw it and closed the tip (*verified*, log).
- *Inferred*, not proven: on macOS 27.2 a click on a menu bar item goes
  to another process first (run 1's system log shows `MenuBarAgent`
  tracking Phases' process), which then tells the app to open its
  menu. With the popover attached to the icon's own window, that
  didn't open the menu.
- Next: anchor the popover to a stand-in window instead, the same size
  and place as the icon, transparent and ignoring the mouse.

### Run 6, 2026-11-29 14:42 (Claude)

- Popover anchored to the stand-in (borderless, clear,
  `ignoresMouseEvents`, status bar level). Two trials.
- Both: the tip appeared pointing at the icon (*verified*, screenshot
  `r6-1-tip`); a click on the icon closed the tip **and opened Phases'
  menu** (*verified*, screenshots `r6-1-click`, `r6-2-click`).
- **Result:** the stand-in works on macOS 27.2, one display. Not
  checked: more than one display (which menu bar gets the tip), a
  hidden menu bar, an icon behind the camera housing or in the overflow
  chevron `[L-menubar-overflow]`, a click on the tip's close button
  (any click closes it, so it's expected to), and macOS 26.

### Run 7, 2026-11-29 15:02 (Claude)

- Meant as the two-display check: the author turned on a BetterDisplay
  virtual screen and set the built-in (with the camera housing) back to
  its default resolution. Build of 15:01 (with the navy brand panel).
- **Only one display was online:** `system_profiler` listed just
  "Virtual Display", 3840 × 2160 at a 1920 × 1080 layout, main display;
  the built-in wasn't listed, and `screencapture` returned one image
  (*verified*). So this was a one-display run on a different screen.
- One `NSStatusBarWindow` on screen at `{{1556, 1044}, {36, 42}}`, 1 of
  9, the rest parked at (0, −42) as before (*measured*).
- The tip appeared under the test copy's icon on the virtual display's
  menu bar (*verified*, screenshot `r7-a`).
- Still not checked: two displays at once. Tracked as GitHub issue #53
  (opened 2026-11-29).

### Runs 8 and 9, 2026-12-03 16:41 (Claude, GitHub issue #53)

- **Two displays online at once** (*verified*, `system_profiler` and
  `NSScreen`): LG Ultrawide, main, 2855 × 1195 pt at (0, 0); Cinema HD,
  portrait, 1030 × 1648 pt to its right. Debug build 74 of
  `fix/50-54-test-window-layout`, launched with `open -n … --args
  -PhasesUITestMode YES -PhasesUITestFirstLaunch YES -PhasesDiagnostics
  YES`; the author's own Phases was running too, so two Phases icons
  showed. Done while the author was away, with his go-ahead to drive
  the mouse and keyboard (2026-12-03), each run announced with `say`.
- **Only one menu bar:** the Cinema HD's visible frame equals its whole
  frame, so it has no menu bar (*verified*, `NSScreen.visibleFrame`).
  *Inferred:* "Displays have separate Spaces" is off on this Mac. So
  #53's first question, which of two menu bars gets the tip, couldn't
  come up; checking it needs that setting on (a logout), not done.
- **Run 8, pointer on the LG:** Escape closed the welcome sheet and ⌘W
  the window (both through `phases-drive`). The log listed 9
  `NSStatusBarWindow`s: one on screen at `{{2475, 1163}, {40, 33}}`, 6
  parked at (0, −33), and 2 at `{{3885, 1581}, {40, 33}}`, just off the
  Cinema HD's top right corner, a new parking place for spares
  (*measured*). The icon window picked was the one on screen, "1 of 9".
  The tip's window was 312 × 100 at x 2322–2634, under the icon, and the
  screenshot shows its arrow on the test copy's icon, the second of the
  two Phases icons (*verified*). A click on that icon opened its menu
  and the tip went away (*verified*, screenshot and window list).
- **Run 9, pointer on the Cinema HD:** the same steps, moving the
  pointer back to the Cinema HD (3300, 400) before ⌘W. The tip appeared
  in the same place, under the icon on the LG's menu bar (*verified*,
  window list; same icon window, "1 of 9").
- Still not checked: two menu bars at once (separate Spaces on), a
  hidden menu bar, the icon behind the camera housing or in the
  overflow chevron, macOS 26.
- *Correction, same day, 16:45 (Claude):* the Cinema HD **does** have a
  menu bar. A screenshot of its top edge shows a dimmed menu bar (the
  inactive display's) with Music's menus, an overflow chevron («), and
  one Phases icon, and the window list shows a 30 pt Window Server
  window on top of each display (*verified*). So "only one menu bar"
  and the inference that separate Spaces is off, above, were wrong;
  `visibleFrame` not leaving room for it doesn't mean it isn't there.
  What the runs did show, read again: with two menu bars, the tip went
  to the one where the test copy's icon was on screen, the LG's, with
  the pointer on either display. On the Cinema HD's bar only one Phases
  icon fits; the two spares parked just off its top right corner fit
  the test copy's icon being the one pushed into the overflow there
  (*inferred*, not opened to check). So this is also a first, partial
  look at #53's fourth point: the tip didn't point at the icon in the
  overflow.

## Outcome

- The icon's window is an `NSStatusBarWindow` in `NSApp.windows`, among
  spares parked off screen; the code picks the one on screen. Promoted
  to `[Q-status-window-spares]` (2026-11-29).
- Attached to the icon's own window, the tip blocks the icon's menu;
  attached to a stand-in window over the icon, it doesn't. Promoted to
  `[Q-status-window-anchor]` (2026-11-29).
