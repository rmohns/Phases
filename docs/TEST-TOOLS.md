# Phases — Test tools

The tools Phases is tested with, and what we know about them: the input
driver, diagnostic logging, test-only launch arguments, the quirks of
the tools themselves, and ad hoc techniques for driving and measuring
the Mac. TESTING.md is the test process: what to check, when, and how a
run goes. Sorting test: is this about how a tool works, or about what we
do with it? A tool → here. What we do → TESTING.md.

Decisions here carry `[D-…]` tags and follow the same approval rules as
TESTING.md's. Tool quirks keep the `[Q-…]` tags they had in ERRATA.md,
and findings keep their `[L-…]` tags, so code comments still find them.
Until 2026-11-09 this content was split across TESTING.md "Shared
tools", ERRATA.md "Tools", and LEARNINGS.md "Driving and measuring the
Mac in tests" (tag `archive/docs-before-refactor`).

## Shared tools

Used by both groups. Reference, not steps.

### Input driver

- `[D-input-driver]` **All mouse and keyboard driving goes through
  `PhasesUIDriver`'s `SyntheticInput`** (author, 2026-11-06): the UI
  tests, and one-off driving from the shell with `phases-drive`. No
  new input helpers; if something's missing (a key, a right-click), add
  it to `SyntheticInput` and `phases-drive`.
  - From `UITests/`: `swift run phases-drive where`,
    `… move <x> <y>`, `… click <x> <y>`, `… rightclick <x> <y>` (from
    2026-12-30, for `[D-image-menu]`),
    `… key tab|down|right|x|escape|return|period|w [shift] [cmd] [opt] [ctrl]` (period and the Escape and Return keys from 2026-11-28, for `[D-cancel-keys]`; W from 2026-11-29, so ⌘W can close the window for `[D-first-close-tip]`; modifiers are pressed
    around the key `[D-input-modifier-keys]`), and `… flags`, which sends
    no input and prints the modifiers the system reads as held.
  - From 2026-11-30, `… photos-library` and `… launch`, which send no
    input either: a test-mode copy to look at `[D-review-launch]`.
  - From 2026-11-25 (Phase editor checks): `… wheel <x> <y> <lines>`, a
    mouse wheel's line scroll, vertical only; and `… swipe <x> <y>
    <pixels>`, a sideways two-finger swipe (continuous pixel deltas with
    began/changed/ended phases, no momentum). `wheel` lands: it scrolled
    the phase editor (2026-11-25, *observed*). `swipe` hasn't been shown
    to land: it didn't scroll the display tabs, and whether a real
    trackpad would have is unknown (TESTING.md "Phase editor checks",
    Runs). Treat a `swipe` no-op as unproven, not as a finding.
    Points are global, top-left origin, the same as accessibility
    positions. It's a hands-on check `[D-hands-on-checks]`; prove each
    action landed `[D-input-lands]`.
  - *Why:* on 2026-11-06 Claude wrote a throwaway CGEvent helper to
    click in System Settings instead of using the driver, then lost time
    working out whether the helper was why the click failed. A tool with
    a history is easier to trust and fix. `phases-drive` exists because
    `SyntheticInput` could only run inside `swift test`, which made a
    one-off helper look easier.
  - Its functions are `package` access, so the tests and `phases-drive`
    can call them and nothing outside `UITests/` can.
- `[D-input-modifier-keys]` **A modifier is pressed as a key of its own,
  down before the key it modifies and up after it, the way a keyboard
  sends it** (Robert, 2026-11-24, GitHub issue #39).
  `SyntheticInput.press(_:modifiers:)` takes any of Control, Option,
  Shift and Command (`SyntheticInput.Modifier`; left-hand key codes 59,
  58, 56, 55). It posts each modifier's key down in that order, each
  carrying the flags held so far, then the key down and up with all of
  them, then the modifiers up in reverse, each carrying what's still
  held. After its 0.15 s pause it reads
  `CGEventSource.flagsState(.hidSystemState)` and throws if any modifier
  still reads held, so every press checks itself, modified or not.
  `SyntheticInput.heldModifiers()` is that read on its own.
  - *Why:* until 2026-11-24 the driver had only Shift, set as a flag on
    the key's own down and up; Shift itself was never pressed. In
    MDPrinter's copy of this driver (copied from Phases at `a5d06e9`),
    the same pattern with Control left the system holding Control after
    a synthetic ⌃Esc, and left clicks went out as Control-clicks
    (*verified* in MDPrinter, 2026-11-15, by Claude). It matters in
    Phases: the image grid reads `NSEvent.modifierFlags` on a click to
    extend a range (`App/Views/ImageGrid.swift`), so a stuck Shift could
    make a test pass or fail for the wrong reason. The only modified
    press in the tests is Shift-Tab in `FocusTests`.
  - *Verified* 2026-11-24 by Claude (`phases-drive` built from `main` at
    `257a247` and from the fix branch, tag `archive/fix/driver-shift-key`, keys typed into a scratch
    TextEdit file, modifiers read with `phases-drive flags`):
    - **The old driver left Shift held.** After its Shift-X the system
      read Shift held, still held 1 s later. Its next plain X typed a
      capital X and left Shift held too: the old unmodified press set no
      flags of its own, so the event took the stuck state from its
      source and passed it on.
    - **The new driver leaves nothing held.** Shift, Command, Option and
      Control alone, then Shift-Option, Control-Option and
      Command-Shift, each read "none" afterward. The typed text matched:
      X for Shift, ≈ for Option, ˛ for Shift-Option, nothing for the
      Command and Control presses. Its first plain press after the old
      driver's stuck Shift cleared it, since it sets empty flags
      explicitly.
    - The 0.15 s pause was long enough for the read to show the release
      on all 11 presses. That's one run, not a timing guarantee.
  - *Related, open:* MDPrinter's copy also sets `mouseEventClickState`
    to 1 on mouse down, up and drag events, because without it AppKit
    saw `clickCount` 0 there. Phases' clicks don't set it; whether they
    need to hasn't been checked (GitHub issue #39).
    - *Correction,* 2026-11-25, Claude, from MDPrinter's own records:
      **that AppKit saw `clickCount` 0 in MDPrinter is unsupported.** It
      appears only in a code comment in MDPrinter's `e40eef1` and in
      issue #39, with no run, log or measurement behind it. MDPrinter's
      one recorded click count, in its divider experiment, is
      `mouseDown` with `clickCount` **1**. Its `e40eef1` landed 25 s
      after the divider fix (`c6efa3d`, an `NSSplitView` setting), so
      the click state was likely a suspect in that hunt, ruled out
      without the comment being updated (*hypothesis*). "The same gap
      MDPrinter found", below, rests on that claim; what's verified is
      only that a created mouse up has click state 0. What AppKit
      receives hasn't been measured in either app.
    - *Verified* 2026-11-25 by Claude (macOS 27.2, events created and
      read back, never posted, so no input was sent): a mouse event made
      the way `SyntheticInput.post(_:at:)` makes it, with
      `CGEvent(mouseEventSource:mouseType:…)`, has `mouseEventClickState`
      1 for left mouse down and left mouse dragged, and **0 for left
      mouse up** (and for mouse moved). A `.hidSystemState` source gives
      the same values. So Phases' clicks go out with click state 0 on the
      up, the same gap MDPrinter found. Still open: whether the window
      server rewrites it on posting, and whether anything in Phases
      reads it. *Recalled, not tested here:* buttons, list rows and
      text fields act on mouse down or track the press themselves, which
      fits the 2026-11-24 fast suite passing its clicks. Nothing in Phases
      asks for a double click. The surface at risk is SwiftUI's
      `onTapGesture`, the image grid's tile click
      (`App/Views/ImageGrid.swift`), which no UI test clicks; that it
      reads the click count on mouse up is a hypothesis.
    - *Answered* 2026-11-25 by Claude: **not needed.** A tile click
      toggled the tile with click state 0 on mouse up, the same as with
      1 (*verified*, UI test runs with Robert's go-ahead). The driver
      stays as it is. Revisit if a test ever needs a double click.
      `[L-click-state-not-needed]`, record `[X-click-state]`.
    - *Superseded the same day:* Robert chose to set it anyway; see
      `[D-input-click-state]`, next.
- `[D-input-click-state]` **Mouse down, up and drag carry click state 1,
  a single click, the way a mouse sends them** (Robert, 2026-11-25).
  `SyntheticInput.post(_:at:)` sets `mouseEventClickState` to 1 on left
  mouse down, up and dragged; mouse moved is left alone. Taken from
  MDPrinter's copy of this driver (`e40eef1` there, 2026-11-15).
  - *Why:* left alone, a created mouse up has click state 0 (*verified*,
    above). Nothing is known to fail because of it: Phases' clicks
    worked without it (`[L-click-state-not-needed]`), and MDPrinter's
    claim that AppKit read `clickCount` 0 is unsupported (correction,
    above). So this is a precaution: it costs nothing, and no one has to
    rediscover the gap if a control that reads the click count, or a
    double click, ever needs testing (Robert's reasoning). That a real
    mouse's up carries click state 1 is *recalled*, not measured here.
  - *Checked:* the experiment's tile test passed with click state 1
    (`[X-click-state]` run 9).

### Diagnostics

- `[D-diagnostics-switch]` **Diagnostic logging is built in and off by
  default.** Every build is the same; logging is switched on at launch,
  not compiled in or out.
  - Turn on (then quit and relaunch Phases):
    `defaults write com.robertmohns.phases PhasesDiagnostics -bool true`
  - Turn off: the same with `-bool false`, or `defaults delete … PhasesDiagnostics`.
  - The bundle ID is `com.robertmohns.phases` from draft 59 `[D-bundle-id]`.
    Builds from draft 58 and earlier use Bitrig's placeholder,
    `app.bitrig.new.ecd0db30-b411-4419-8736-9fe3d1c96268`; a command with
    the wrong ID changes nothing the running Phases reads.
  - Sandboxed (draft 58 `[D-sandboxed]`): once the container exists,
    `defaults` for the bundle ID reads and writes the container's copy,
    which is the one the sandboxed Phases reads, so the commands above
    don't change (*verified* for `defaults import`, 2026-11-12; *inferred*
    for `write`, `[D-sandbox-settings-move]`). Before the first sandboxed
    launch they write `~/Library/Preferences`, which macOS then moves in.
  - **The container can't be listed from Terminal,** even with `sudo`
    (*observed* by the author, 2026-11-22). As I remember it (*recalled*,
    not tested here), macOS protects other apps' containers through
    privacy permissions (TCC), not file permissions, so `sudo` doesn't
    help; giving Terminal Full Disk Access in System Settings › Privacy &
    Security would. Without that, read settings with `defaults read` for
    the bundle ID, and diagnostics through the log.
  - Categories added in draft 58: `restore` (the wallpaper store read for
    Aerials, and each display restored or left alone on Quit, with why
    `[D-store-unreadable-safe]`), `store` ("can't read the wallpaper
    store" at launch), and under `sources`, links and folders Phases wasn't
    permitted to read `[D-links-outside-refused]` and bookmarks it
    couldn't make.
  - Read: `/usr/bin/log show --last 30m --style compact --predicate 'subsystem == "PhasesDiag"'`
    (in zsh, plain `log` is a shell builtin; use the full path).
  - Code: `App/Model/Diagnostics.swift`. Get a logger with
    `Diagnostics.logger("category")`; guard any extra work done only to
    build a log line with `Diagnostics.isEnabled`. Add new diagnostic
    lines this way instead of writing new logging from scratch.
  - *Why a launch switch, not a build flag:* switching needs a relaunch,
    not a rebuild, and the logging code is compiled in every build, so
    it can't silently stop compiling. When off, each call is a disabled
    `os.Logger` call, which skips building its message (*recalled*,
    standard `os.Logger` behavior). No extra observers or timers run for
    logging alone.
  - *Why:* the 2026-10-28 sidebar investigation needed logging twice,
    and it was written from scratch both times (author's request).
  - Currently instrumented: the sidebar limits (`[D-sidebar-limits-watch]`,
    category `sidebar`), and covers (category `cover`: each cover made,
    removed and why, redrawn or resized, held pending, and set on
    returning to its Space; `[D-persistent-cover]`), Space catch-ups
    (category `spaces`, from draft 76: on each Space change, every
    display's reported wallpaper, its target, whether a cover is on the
    Space, and whether it's caught up `[D-sync-spaces]`; from draft 77
    also the catch-up after a display change `[D-screen-change-catch-up]`),
    display changes (category `screens`, from draft 77: each
    `didChangeScreenParametersNotification` with every screen's name and
    UUID, and "catch-up after display change" when that check runs), the
    wallpaper store (category `store`, from draft 77: for each store write,
    the entry counts, how many outside changes the rule found, the newest
    "last set" time seen, and the screens; then every entry added, removed,
    or changed, and Phases' own recent sets; "phases-set NOT NOTED" when a
    set's display has no UUID `[X-display-plug-store]`), and window layout
    (category `window`: the sidebar's and detail pane's top safe area,
    where the pause banner sits and when it goes
    `[D-window-pause-banner]`; under `sidebar`, the title area's height
    when the toolbar is installed, and each scroll view's top inset and
    scroll position when the window becomes key or the helper runs,
    logged only when they change). What to log when chasing a platform bug is in
    TESTING.md "When a fixed bug comes back" (until 2026-11-09, ERRATA.md
    "Diagnostic procedures").
  - *Verified* 2026-10-28: with the switch on, a relaunch logged the
    sidebar's limit passes, restores, and resizes. The off state is
    consistent but not proven: nothing was logged between that build's
    launch and the switch going on, but the window may not have been
    opened then.

### Launch arguments

Both last one launch only (launch arguments, not saved settings), so
neither can leak into normal use.

- `[D-test-no-location-prompt]` **Test launches can skip the location
  prompt.** Launching with `--args -PhasesNoLocationPrompt YES` makes
  Phases never ask for location; if permission was never decided, solar
  phases fall back as they do when it's denied.
  - *Why:* each rebuild asks for location again, and the prompt sat over
    the screen during UI test runs, where it could catch clicks (author,
    2026-10-29).
- `[D-ui-test-mode]` **Test mode: one launch that touches nothing real.**
  Used by the Interface tests. Launching with `--args -PhasesUITestMode
  YES` makes Phases:
  - never change the wallpaper: no crossfade, no wallpaper calls, and no
    restore point captured or restored;
  - keep its settings in a separate store (the bundle ID plus `.uitest`),
    erased at every test-mode launch and seeded with three clock-time
    phases (Morning 7:00, Afternoon 12:00, Evening 18:00), so the user's
    phases are never read or changed and every test starts from the same
    list. Deleting phases can never run out;
  - use the image folder given by `-PhasesUITestImages <path>` (the
    harness makes one with 60 images and a long name; it and every other
    folder the harness makes, the fake Photos library included, live in
    `~/Library/Caches/PhasesUITests/`, the one folder a Debug build's
    sandbox lets Phases read for tests `[D-debug-test-folder]`; until
    draft 62 they were in the runner's temporary folder) as its one image
    source, or several folders given as a list,
    `-PhasesUITestImages '("<path 1>", "<path 2>")'`, as its sources in
    that order `[D-image-sources]` (draft 52). The harness makes a second,
    small folder for the tests that need two sources;
  - `[D-fake-photos]` never touch the Photos library (draft 54). With
    `-PhasesUITestPhotos <path>`, Phases uses a **fake Photos library**
    made from a folder the harness builds: each subfolder is an album, a
    subfolder of subfolders is a folder of albums, and a folder named
    `Shared` holds shared albums. Photo IDs are made from the file names.
    Everything above PhotoKit (the Add Photos Album… sheet, rows,
    headings, counts, saved names, In order, the cache and fetching
    ahead) runs as it would for real; only the PhotoKit calls are
    replaced. `-PhasesUITestPhotosDenied YES` makes the fake library
    refuse access. Without `-PhasesUITestPhotos`, test mode has no
    Photos library at all and never asks for access.
    - *Why:* every new build asks for Photos access again
      `[L-photos-new-build-asks]`, and the real library is the author's.
      Real PhotoKit is checked by hand (TESTING.md "Photos checks").
  - leave the window closed at launch, as usual. The UI tests open it the
    way the author does, from the menu bar item's Open Phases…, through
    AX actions. *Why:* opening it at launch instead skipped the focus and
    sidebar-watch bugs, so their tests passed with the fixes removed
    (2026-10-29). If Phases still isn't frontmost
    `[Q-launch-activate-refused]`, the tests bring it forward through the
    AX API;
  - never ask for location `[D-test-no-location-prompt]`;
  - never count as a first launch `[D-first-launch-shows-window]`, even
    though its store starts empty, unless launched with
    `-PhasesUITestFirstLaunch YES` as well. That switch makes the launch
    a first launch, so a test can check the window opens on its own.
    *Why:* every test-mode launch starts with no settings, so without
    this every test would start with the window already open.
  - `[D-test-paused-by-outside-change]` start paused as if the
    wallpaper had just been changed in System Settings, when launched
    with `-PhasesUITestPausedByOutsideChange YES` as well, with no
    notification. Ignored outside test mode. *Why:* the pause banner's
    layout bug showed only with this pause's two-line reason; the menu
    pause's one line never triggered it, and a real outside change
    would mean changing the real wallpaper (author's approval,
    2026-11-07, GitHub issue #30).
  - `[D-test-outside-change-now]` pause as if the wallpaper had just
    been changed in System Settings, at any moment, when the test posts
    the distributed notification `PhasesUITestOutsideChange` (the
    driver's `fakeOutsideChange()`). As with the launch switch above:
    no notification, and nothing changes but the pause. Only a
    test-mode launch listens for it. *Why:* from draft 61 the banner
    shows only for an outside-change pause `[D-window-pause-banner]`,
    so the test that pauses and resumes 20 times needs to cause one
    again and again without relaunching (author's approval, 2026-11-24).
    - *Right after launch, one post can be lost:* posted as soon as
      `launch(opensWindow: false)` returned, the pause never arrived
      (*verified* by Claude, 2026-11-24; the cause, probably Phases not
      listening yet, is a hypothesis). A test that fakes one before the
      window opens posts until the menu bar item's AX **title** reads
      "Phases, paused"; its AX description is empty (*verified* the same
      day).
  - `[D-test-memory-size]` act as if the Mac had `<n>` GB of memory,
    when launched with `-PhasesUITestMemoryGB <n>` as well (a whole
    number of GB, 1024³ bytes each). Only the low-memory note
    `[D-low-memory-note]` reads it; the About section's Memory line
    `[D-memory-in-about]` is Phases' own use, not the Mac's, and isn't
    faked. Ignored outside test mode. *Why:* on any one Mac the note
    either always or never shows, so without it a UI test couldn't check
    both sides. Faking the Mac's memory rather than moving the 16 GB line
    tests the real threshold (author asked for a way to test it,
    2026-11-24, GitHub issue #2).
  - `[D-test-photo-cache-files]` start the test photo cache with `<n>`
    placeholder files of 1 MB each, as if just fetched, when launched
    with `-PhasesUITestPhotoCacheFiles <n>` as well. Written after the
    launch cleanup `[D-photos-cache-cleanup]`, so it keeps them; any
    earlier test cache files are deleted first. Ignored outside test
    mode, which never touches the user's cache. *Why:* About's Photos
    Cache line `[D-cache-in-about]` shows only with something to show,
    and a Clear… test needs files whose disappearance tells Clear from
    Cancel. The app is sandboxed, so the test can't put files in its
    cache itself (`[D-cancel-keys]`, Claude, 2026-11-28; approved by the
    author, 2026-11-28).
  - `[D-test-window-layout]` keep AppKit's saved window frame and
    sidebar layout off the real settings, and open the window at a known
    size (draft 74, GitHub issues #50 and #54). AppKit keeps both in the
    app's normal settings (`NSWindow Frame phases`, `NSSplitView Subview
    Frames phases, SidebarNavigationSplitView`), outside the separate
    store. When the window first opens, test-mode Phases itself:
    - turns off the window's frame autosave and the split view's
      autosave, so nothing the test does to the window is saved; the
      split view's is cleared again on every resize, in case SwiftUI
      rebuilds it `[Q-split-item-rewrite]`;
    - and, as a backstop, records both keys at launch, before any window
      opens, and puts them back whenever anything in the process changes
      them, since SwiftUI can name the window for autosave after the
      first step `[Q-autosave-named-late]`;
    - sets the window to the size given by `-PhasesUITestWindowSize
      <width>x<height>` (points, e.g. `1000x700`), or to the window's
      default 960 × 680 without it, placed 100 pt in from the left and
      50 pt down from the top of the main display's visible frame (the
      one with the menu bar), shrunk to fit. Pure math in
      `TestWindowLayout`, unit-tested;
    - opens the sidebar at its default 240 pt `[D-sidebar-width]`, not
      the author's saved width.
    - With diagnostics on, the `sidebar` category logs the saved layout
      keys as found at open and after each resize (`test layout: …`), so
      a run can show they didn't change. `PHASES_DIAGNOSTICS=1 swift
      test …` makes the harness launch its copies with `-PhasesDiagnostics
      YES`, since the shell can't switch diagnostics on in the container
      `[Q-container-closed-to-tests]`.
    - The harness passes `windowSize:` as `-PhasesUITestWindowSize` and
      touches no settings itself. `[D-review-launch]` copies get the same
      protection, at the default size.
    - *Why:* the harness used to record, clear, and restore the two keys
      from outside (`SavedLayout`, below), but since the sandbox (draft
      58) it can't reach the app's settings in its container
      `[Q-container-closed-to-tests]`: a test's `windowSize` was ignored
      (#50: asked 1000 × 1104, got 751 × 645) and the protection was
      probably gone (#54). Only the app can reach its own settings.
    - *Replaced* (drafts up to 73): AppKit's own saved window frame and
      sidebar layout live in the normal settings, outside the separate
      store. The UI tests record both before each launch, clear them so
      the test starts from the defaults, and put them back after
      quitting. A test can ask for a window size instead of the default;
      the harness then saves that frame in place of the cleared one
      before launch, and the same restore puts the author's back (added
      2026-11-07, author's request, for the pause banner's line wrap).
    - *Why (still holds):* on 2026-10-29 a revert-and-check run collapsed
      the sidebar, AppKit saved that, and the author's own Phases window
      would have opened with no sidebar and no way to reopen it. The key
      was reset by hand.
  - *Cost:* while tests run, two Phases icons can show in the menu bar.

### Review launches

- `[D-review-launch]` **A test-mode copy for a person to look at, from
  one command** (author, 2026-11-30). Two `phases-drive` commands, run
  from `UITests/`:
  - `swift run phases-drive photos-library` makes the fake Photos
    library `[D-fake-photos]` afresh and prints its path:
    `~/Library/Caches/PhasesUITests/Phases UI Test Photos Library`. It's
    the UI tests' own (`TestImages.Photos`): `Beach` (3 images),
    `Mountains` (2), a folder `Trips` holding `Iceland` (2) and `Japan`
    (1), `Empty` (none), and the shared album `Family` (2), each image a
    plain colored tile. One definition serves both, so the tests' counts
    and what a reviewer sees can't drift apart.
  - `swift run phases-drive launch [options]` launches a new copy of the
    newest Debug build in test mode `[D-ui-test-mode]`, picked and
    checked the way the UI tests pick theirs `[D-ui-test-build-pick]`
    (the build number must match the project's), or the build given by
    `--app <path>`. Options:
    - `--new-user`: what a new user has: a first launch (the window
      opens with the welcome sheet), no image sources, and the fake
      Photos library.
    - `--first-launch`, `--no-images`, `--photos`: each part on its own.
      Without `--no-images`, the copy starts with the UI tests' folder
      of 60 images as its source.
  - **It drives nothing:** no accessibility, no mouse or keyboard, no
    waiting for the window. So it isn't a hands-on check
    `[D-hands-on-checks]`, and needs no go-ahead; driving the copy
    afterward is.
  - **It waits until the copy quits.** The copy keeps its window layout
    off the real settings itself `[D-test-window-layout]` (draft 74).
    Until then the command recorded, cleared and restored the layout
    keys around the copy's life, as the UI tests did, which from Bitrig's
    shell probably didn't reach a sandboxed build's settings
    (`[Q-container-closed-to-tests]`, 2026-11-30 addition).
  - Test mode only: the fake library is never read outside it, and test
    mode never touches the real wallpaper. A check that needs album
    images on the real wallpaper would need a new switch; not wanted for
    now (author, 2026-11-30).
  - Like any test-mode launch, the copy has its own settings, erased at
    each launch, and a second Phases icon shows in the menu bar while
    the author's Phases runs.
  - *Why:* reviewing onboarding (2026-11-30) took a hand-typed `open`
    command with three launch arguments, and the first try left out the
    fake Photos library, so the empty grid offered only Add Folder… and
    the author couldn't tell whether that was a bug. The library existed
    only as a side effect of a UI test run.

## Tools

- `[Q-system-events-ax]` **System Events (AppleScript) doesn't report
  SwiftUI button descriptions (macOS 27).** *Verified* 2026-10-28: for the
  + / − buttons, System Events' `description` returned only "button" and
  found no AXDescription, while the AX API (`AXUIElementCopyAttributeValue`)
  read "Add Phase" / "Delete Phase" from the same buttons. Check
  accessibility labels with the AX API or Accessibility Inspector, not
  System Events. Whether an icon-only `Label` wrapped in
  `.frame`/`.contentShape` loses its title on its own is *unverified*;
  `[D-footer-ax-labels]` sets the label explicitly either way.
- `[Q-undo-menu-ax]` **Edit › Undo and Redo, read through the AX API,
  don't match what the menu shows, and a menu that wasn't opened by a
  click keeps stale enabled states (macOS 27.2).** On screen, after
  removing an image source, the item reads Undo Remove “<folder>”, and
  a long folder name is truncated in the middle, which can cut "Remove"
  itself; how much depends on the screen (*verified* 2026-11-12 by the
  author, on screen). Through AX the items read plain "Undo" and
  "Redo", open or closed. Redo read disabled right after an undo until
  the Edit menu was opened with a real click; opening it with an AX
  press didn't refresh it (*verified* 2026-11-12, four runs of
  `undoPutsBackASourceRemovedWithTheMouse`, LEARNINGS.md
  `[L-closed-menu-stale]`).
  - *Workaround:* the undo test chooses menu items with real clicks,
    through `PhasesApp.chooseMenuItem` `[D-input-driver]`, and matches
    only "Undo" or "Redo" plus enabled, never the action name. Phases
    leaves macOS's truncation alone (author, 2026-11-12).
- `[Q-bitrig-test-targets]` **`bitrig test` doesn't see test targets in
  Project.json projects** ("has no test targets", *verified* 2026-10-28),
  and there's no generated Xcode project to hand to `xcodebuild`. That's
  why the unit tests are a Swift package run with `swift test` (see
  TESTING.md). *Re-verified* 2026-10-29 with a
  `bundle.ui-testing` target and a scheme naming it in `testTargets`: same
  message. So the Interface tests drive the app through the AX API instead of
  XCUITest `[D-ui-test-runner]`.
  - *Update 2026-11-22, draft 59:* the project is now `Phases.xcodeproj`
    `[D-xcode-project]`. `bitrig test` reports "The scheme 'Phases' has
    no tests", and `bitrig test -package UnitTests` reports that
    `Phases.xcodeproj` doesn't build the package (*verified* 2026-11-22 by
    Claude). Neither is the old Project.json refusal: an Xcode project can
    take a test target. Whether to add one is GitHub issue #42.
  - *Update 2026-11-24 (GitHub issue #42):* `bitrig test -package
    UnitTests` runs the unit tests once `Phases.xcodeproj` lists
    `UnitTests/` as a plain folder reference in its file tree
    (`{ "path": "UnitTests" }` in `project.xcproj`, added with
    `xcrun xcodeproj group add-file UnitTests --group /`). Xcode then
    loads the package and makes a `PhasesLogicTests` scheme for it; the
    app links nothing from it, and the app's build only resolves it
    (*verified* 2026-11-24 by Claude: 209 tests in 26 suites passed
    through `bitrig test`, the same as `swift test`; a following `bitrig
    build` of Phases compiled none of the package). What didn't work,
    same day:
    - A package dependency reference (`xcrun xcodeproj pkg add-local
      UnitTests`, a `"packages"` entry): Bitrig reported "xcodebuild found
      none of the package's test targets ('PhasesLogicTests')", and
      xcodebuild said the scheme "is not currently configured for the
      build-for-testing action" (*verified*).
    - The same, plus a library product in `Package.swift`: Xcode then
      listed a `PhasesLogic` scheme, but `-package` failed the same way,
      and `bitrig test -scheme PhasesLogic` found no tests (*verified*).
      Renaming the package to match its folder changed nothing
      (*verified*).
    - With the folder reference, the product isn't needed (*verified*),
      so `Package.swift` declares none (only its comment changed).
      *Explanation (hypothesis, from
      the results):* a dependency reference only exposes a package's
      products, while a folder reference opens the whole package, as a
      package dragged into Xcode's navigator does.
  - *Side effect:* the test build runs Xcode's App Intents metadata step
    on the package's test bundle (`PhasesLogicTests-product`), which logs
    the "Metadata extraction skipped" warning (*verified* 2026-11-24). A
    package can't set Xcode build settings, so the app target's fix for
    that warning (GitHub issue #46) doesn't reach it. Harmless.
  - The UI tests stay a separate package run with `swift test`: they
    drive the app through the AX API by design `[D-ui-test-runner]`.
- `[Q-bitrig-build-dates]` **File dates in Bitrig's Builds folder don't
  say which build is newest.** Every `Phases.app` bundle carries one
  date (12:36:03 on 2026-11-03; Nov 22 12:55:28 on 2026-11-24), whatever
  build it came from (*verified* both days, `stat`). The executable
  inside is no better: when a build doesn't relink it, the copy keeps
  the earlier build's date. On 2026-11-24 the build in folder
  `1795550139491-…` (made 14:55:39) had an executable dated 14:44:22,
  the same as the build before it (*verified* 2026-11-24 by Claude,
  `stat`). The folder names do carry the build time, as milliseconds
  since 1970 (`1795549462628` is 14:44:22.628 that day, matching its
  build log), *verified* 2026-11-24 for all three builds present. Why
  the dates are flattened is not known (*hypothesis:* Bitrig copies
  earlier builds into the workspace keeping their dates). Bitrig keeps
  a build's app until three newer builds replace it (per
  `bitrig --help`). Shapes `[D-ui-test-build-pick]`.
- `[Q-container-closed-to-tests]` **The sandboxed Phases can't read the
  harness's temporary folders, and the harness can't write into
  Phases' container.** Folders passed by launch argument, with no
  bookmark, show "Can't open" (*verified* 2026-11-24, screenshot; 11 of 32
  fast-suite tests failed). From the shell the tests run in (Bitrig is
  the responsible app), every list or write inside
  `~/Library/Containers/com.robertmohns.phases/Data` fails with
  "Operation not permitted", with no prompt and nothing logged, while
  writing in `~/Library/Caches` works (*verified* 2026-11-24 by Claude).
  *Explanation (recalled):* since macOS 14 an app's container is closed
  to other apps without Full Disk Access, consent, or the same signing
  team. Shapes `[D-debug-test-folder]`. Record: EXPERIMENTS.md
  `[X-ui-tests-sandboxed]` (promoted from `[L-ui-tests-sandboxed]`,
  2026-11-24).
  - *Added 2026-11-30 (Claude):* reading goes no better. From Bitrig's
    shell, with Claude Code's shell sandbox on or off, `defaults read
    com.robertmohns.phases <key>` says the domain isn't found and
    `~/Library/Preferences/com.robertmohns.phases.plist` is empty, while
    the container exists (*verified*). So the UI tests' `SavedLayout`,
    which records, clears and restores the window frame and sidebar keys
    through the same preferences calls, probably reads and writes that
    empty file, not the container the sandboxed app reads (*inferred*,
    not tested). If so, a test-mode copy's window frame can land in the
    author's real settings. Not checked; the 2026-10-29 sidebar incident
    the keys guard against was before the sandbox. `[D-review-launch]`
    uses the same `SavedLayout`, so it's no better or worse. GitHub
    issue #54.
  - *Added 2026-12-03 (Claude):* `SavedLayout` is gone; test-mode Phases
    guards its own layout keys from inside the container
    `[D-test-window-layout]`.

- `[Q-autosave-named-late]` **SwiftUI can give the Phases window its
  frame autosave name after the window's views are in it, and AppKit
  then saves the current frame** (macOS 27.2). In run 1 of
  `[X-test-window-layout]` the name was still empty when the sidebar
  probe moved into the window on one launch of four; the probe's
  test-size frame then landed in the real `NSWindow Frame phases` key
  (*verified* 2026-12-03 by Claude, from the app's log). On the other
  three the name was already `phases` and clearing it held. Why only
  one launch is not known. Shapes `[D-test-window-layout]`: test mode
  also records both layout keys at launch and puts them back whenever
  they change (`TestLayoutGuard`). Promoted from
  `[L-autosave-named-late]` (2026-12-03).

- `[Q-launch-activate-refused]` **A menu bar app launched in the
  background can't bring itself to the front with `NSApp.activate()`
  (macOS 27.2).** *Verified* 2026-10-29: in test mode, Phases called it
  when its window appeared, and the active app (Bitrig) stayed frontmost.
  Cooperative activation (macOS 14 and later) only hands focus over when
  the active app yields it (*recalled* explanation). Setting the app's AX
  frontmost attribute from the UI tests worked on the first try in 9 of 9
  launches the same day. Synthetic clicks don't count either: opening the
  window by real clicks on the menu bar item and Open Phases… still left
  Phases inactive when the window appeared (2026-10-29). So a UI test
  can't reproduce a first open, and the first-open half of
  `[D-initial-focus-sidebar]` stays a manual check. Shapes
  `[D-ui-test-runner]`.
  - *Verified* 2026-11-06 by the author, draft 43 build
    (`spec/starter-phases`): it happens on a real Finder launch too. With
    the test-mode switches saved in Phases' settings, a double-click in
    Finder made a first launch `[D-first-launch-shows-window]`: the window
    opened but stayed behind the frontmost app. Launched from Bitrig's
    shell (`open -n`), same result. So it isn't only an artifact of
    launching from Bitrig. Why `NSApp.activate()` is refused even when
    the user launched the app is not yet known; the window is opened
    from the menu bar icon's `.task` at launch, possibly before the
    launch has finished (*hypothesis*).
  - *Timing ruled out, workaround found:* *verified* 2026-11-06 on
    `experiment/first-launch-activation` (Finder launches by the author
    plus the diagnostics log). The menu bar icon's `.task` does run
    about 3 ms before `applicationDidFinishLaunching`, but opening the
    window after the launch finished changed nothing: Phases stayed
    inactive, Finder frontmost, at +0.5 s and +2 s. Then calling
    `NSRunningApplication.current.activate(from:)` with the app that was
    frontmost (Finder) returned true and brought Phases and its window
    to the front, in 2 of 2 launches. The deprecated
    `activate(ignoringOtherApps:)` wasn't tried (author's preference).
    Shapes `[D-first-launch-shows-window]`; see "First launch comes to
    the front" under "Workarounds".
  - *Verified* 2026-11-08 (draft 50 build, the author's click plus the
    diagnostics log): **a launch by a click on the pause notification
    is refused too.** The click launched Phases, the window was built
    (toolbar installed, banner laid out), and it stayed behind the
    frontmost app; ⌘Tab showed it there. So a notification click goes
    through the same `activate(from:)` routine as the first launch
    `[D-notice-opens-window]`.
  - A relaunch while running is granted activation without help
    `[D-reopen-shows-window]`. During the experiment, one double-click
    looked like a success only because Phases hadn't quit (window
    closed), so it was a relaunch. Quit from the app menu between
    first-launch checks.
- `[Q-closed-window-keeps-focus]` **Closing the Phases window only hides
  it; on reopen it still has whatever had focus, with the text cursor and
  selection where they were (macOS 27.2).** *Verified* 2026-10-29 by the
  author's hand check on a build without `[D-initial-focus-sidebar]`:
  leave the cursor in the Name field, close, reopen from the menu, and
  the next keypress renames the phase. The focus log agreed (the field's
  editor had focus 0.3 s after reopening). With the fix, focus goes back
  to the sidebar on every open, reopens included (UI test, same day).
  That a hidden window keeps its first responder is standard AppKit
  behavior as recalled, not checked in documentation.

## Driving and measuring the Mac in tests

How the experiment's UI runs were done, for next time. Test-suite
techniques belong in TESTING.md; these are the ad hoc ones. (Moved here
from LEARNINGS.md on 2026-11-09; the experiments they came from are in
EXPERIMENTS.md.)

- `[L-nswindow-screen-rect]` **`NSWindow(contentRect:…, screen:)` reads
  the rect relative to that screen, not in global coordinates.** A
  harness window meant for the built-in display (global x −1396) landed
  at −2908, off the display, shifted by the screen's own −1512 origin.
  *Measured* 2026-10-30. Pass global coordinates without `screen:`.
- `[L-test-window-height]` **A borderless 240 pt harness window came out
  241 pt tall on two displays** (240 on the third), leaving a 1 pt strip
  of window background: the white line seen across the color-test panes.
  *Measured* 2026-10-30; why macOS added the point is unknown. Fill the
  whole content view, or skip edge rows when comparing pixels.
- `[L-memory-tools]` **Measuring memory:** `footprint -p <pid>` (what
  Activity Monitor shows), `vmmap --summary` (look for "Malloc Large
  (empty)"), `heap` (live objects by class), `malloc_history <pid>
  <address>` and `-allBySize` (who allocated it; needs the app launched
  with `MallocStackLogging=1`, which adds 16–64 MB of its own), `leaks`.
  All work on the installed build because it carries `get-task-allow`.
  Changes were made by clicking the menu bar item's Change Now with real
  mouse events, positions read through System Events.

- `[L-twitch-measurement]` **Measuring a twitch:** record with
  `screencapture -v -V <seconds> -x out.mov` (60 fps, variable frame rate;
  no permission prompt, since the shell already had Screen Recording
  access, 2026-10-29). Per-frame differences with ffmpeg's `tblend`
  difference plus `signalstats` (average luma) over a region with no
  windows find motion; `psnr` between two frames tells a real shift
  (about 26 dB) from noise (about 43 dB). Tiling menu bar crops at 4
  frames per second shows restyle timing. *Verified* 2026-10-30.
  The recording only adds frames when the screen changes (a few per
  second while still, up to 60 during motion), so a twitch can't fall
  between frames, but frame counts aren't a time base: use the frame
  timestamps. Recording several displays at once starves the encoder;
  record one at a time (`-D<n>`, where 1 is the main display, which isn't
  the same numbering as `NSScreenNumber`).
- `[L-settings-panes]` **Opening System Settings panes directly:**
  `open "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension"`
  (Menu Bar, including "Show menu bar background") and
  `…com.apple.Desktop-Settings.extension` (Desktop & Dock, including Stage
  Manager). Toggle positions depend on where the window lands, so read
  its position with System Events and check a screenshot before
  clicking. Turning Stage Manager on the first time shows an intro sheet
  with its own Turn On button. Verify the result
  (`defaults read com.apple.WindowManager GloballyEnabled` for Stage
  Manager, or a screenshot) and put every setting back after the test.
  *Verified* 2026-10-30.
- `[L-synthetic-clicks]` **Synthetic input that works:** CGEvent clicks
  on a menu bar extra need about 60 ms between mouse down and up, or the
  menu opens but the item doesn't fire. ⌃← and ⌃→ to switch Spaces need
  the Secondary Fn and Numeric Pad flags set along with Control. Read
  the menu bar item's position from accessibility each time; it moves as
  other items come and go. Check what's under the pointer
  (`CGWindowListCopyWindowInfo`) before each click. *Verified*
  2026-10-30. See also "Open here" in ERRATA.md on System Events clicks.
- `[L-cover-check-driving]` **What the 2026-11-03 cover checks needed.**
  - **Change Now's fade starts 0.6–1.15 s after the click** (decode), so
    "⌃→ 0.3 s into the fade" has to be timed from the cover window
    appearing (poll `CGWindowListCopyWindowInfo`), not from the click
    (`[L-swipe-before-cover]`).
  - **Random picks often repeat a Space's current image,** which makes a
    trial uninformative; read the wallpaper first and repeat.
  - **The 30-minute rotation** fired mid-trial at 11:00; pause the
    schedule for the run (Change Now still works) and put it back.
  - **Transition is a segmented picker:** AX radio buttons "None" and
    "Crossfade". Reduce Motion is the `AX_REDUCE_MOTION` checkbox on
    `x-apple.systempreferences:com.apple.Accessibility-Settings.extension?Motion`
    (not the Display pane, macOS 27.2).
  - **The test build asks for location** (its own signature), a prompt
    left unanswered on screen.
  - *Verified* 2026-11-03.
- `[L-no-fullscreen-apps]` Activity Monitor doesn't support full screen
  (it only zooms); use Calendar to test full screen. Author, 2026-10-30.
