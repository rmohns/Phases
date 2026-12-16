# Phases — Errata

What macOS, SwiftUI, and AppKit do to Phases, and how Phases routes around
it. SPEC.md says what Phases does and why; this file holds everything that
would stop being true if a future macOS fixed the underlying behavior.

- **Sorting test:** if a future macOS fixed the bug, would the line still be
  true? Yes → SPEC.md. No → here.
- Each quirk has a stable `[Q-…]` ID and cites the `[D-…]` decisions it
  shapes. A spec decision that fights the platform points back with one
  line: "macOS fights this; see `[Q-…]`." Code comments carry both tags, so
  searching for either finds the spec, this file, and the code.
- Each quirk carries an evidence label: verified (with date), observed,
  or recalled.
- Only quirks the code on `main` depends on live here. Findings that
  don't shape code go in LEARNINGS.md. Entries move between the two as
  code starts or stops depending on them.
- Quirks of the test tools, rather than of Phases, are in TEST-TOOLS.md
  "Tools" (here until 2026-11-09). What to do when a fixed bug comes
  back is in TESTING.md.
- The rules for all of this (evidence labels, promotion and demotion,
  references by tag `[D-refs-by-id]`) are in CLAUDE.md.

## Quirks

### Wallpaper and menu bar (macOS)

- `[Q-wallpaper-motion-delay]` **After an app sets the wallpaper, macOS
  plays about 0.13 s of its own motion (a shift that settles back)
  somewhere within the next 1.5 s (macOS 27.2).** *Measured* 2026-10-28
  from a 30 fps screen recording of seven Phases changes on one display:
  the motion landed 0.55–0.65 s after the wallpaper was set, just as draft
  21's cover came off. With the cover held 1.5 s, the twitch is gone
  (verified by the author, 2026-10-28), so the motion finishes within that
  time. Whether macOS 27.1 was faster is *unknown*: the draft 5 fix worked
  then with a 0.5 s delay, and the author believes (not certain) that was
  on 27.1. Shaped `[D-cover-settle]` (drafts 5–32); since draft 33 the
  persistent cover keeps it out of view `[D-persistent-cover]`. History in
  "The twitch returns". If
  the twitch comes back again, measure the timing first, the same way (see
  TESTING.md "When a fixed bug comes back"; until 2026-11-09 this pointed
  to "Diagnostic procedures", here).
  - *Correction:* draft 22 first said the wallpaper *appears* 0.55–0.65 s
    after being set, judging by when the menu bar restyled. But the menu
    bar's background restyles when the cover is removed
    (`[Q-menubar-bg-follows-window]`), so that timing only showed the 0.5 s
    cover removal. The motion's timing is measured; the cause of the motion
    is not.
- `[Q-menubar-bg-follows-window]` **The menu bar's background restyles
  when the window under it changes, not when the wallpaper changes (macOS
  27.2).** *Verified* 2026-10-28 by the author with "Show menu bar
  background" on: the background keeps its old color through the fade and
  after the wallpaper is set, and changes when Phases removes its cover.
  This looks like a sibling of `[Q-menubar-restyle-on-app-switch]`, where
  the restyle followed app switching; that link is a guess. Explains the
  cost noted under `[D-cover-settle]`: the background now lags the fade by
  about 1.5 s instead of 0.5 s (verified by the author with draft 22,
  2026-10-28). *Refined* 2026-10-30: with a cover that stays up, the
  background follows the real wallpaper only if the cover is below 100%
  opacity `[Q-opaque-cover-freezes-menubar]`.
- `[Q-opaque-cover-freezes-menubar]` **A fully opaque full-screen cover
  stops the menu bar restyling for new wallpapers; a 99% opaque one
  doesn't (macOS 27.2).** *Measured* 2026-10-30 on one display and three.
  Shapes `[D-cover-opacity]`. Promoted from LEARNINGS.md (2026-10-31); the
  original entry, unchanged:
  - `[L-opaque-cover-freezes-menubar]` **A fully opaque full-screen cover
    stops the menu bar restyling for new wallpapers; a 99% opaque one
    doesn't.** *Measured* from recordings.
    - **100% opaque:** menu bar text stayed one color through every change
      (white in one run, black in another). With "Show menu bar
      background" on, the background kept an earlier image's color through
      changes, app switches, and 15 s.
    - **Control,** without the persistent cover: restyled normally.
    - **99% opaque:** text and background restyled promptly for every
      change, with or without the background setting. No twitch: frames
      before and after each fade matched at noise level (43 dB).
    - **Related:** refines `[Q-menubar-bg-follows-window]` and
      `[Q-menubar-reads-wallpaper]`; possibly related to
      `[Q-menubar-restyle-on-app-switch]`. Fits
      `[L-motion-waits-for-reveal]`: macOS may treat a fully covered
      desktop as not visible.
- `[Q-space-notify-after-swipe]` **macOS announces a Space change only
  after the swipe, about 0.9–1.1 s after the key press, and a wallpaper
  set reaches only the Space showing at that moment (macOS 27.2).**
  *Verified* 2026-10-31 (log timestamps, wallpapers read back per Space).
  So a fade that ends after you've left its Space can't set the wallpaper
  there. Shapes `[D-change-stays-on-its-space]`; see also LEARNINGS.md
  `[L-space-leave-mid-fade]`. Promoted from LEARNINGS.md (2026-10-31); the
  original entry, unchanged:
  - `[L-space-notify-after-swipe]` **`activeSpaceDidChangeNotification`
    arrives after the swipe animation, about 0.9–1.1 s after ⌃←/⌃→, and
    until then `setDesktopImageURL` goes to the Space being left.** A
    change started 0.2 s before a ⌃→ finished its 1 s fade during the
    swipe, and the wallpaper landed on the Space it was made on. *Verified*
    2026-10-31 (log timestamps, one run). Which Space a set reaches when
    the notification arrives mid-fade (a 3 s fade) is untested; it bears on
    `[D-cover-per-space]`.
- `[Q-set-target-decided-late]` **A wallpaper set made early in a Space
  swipe can land on the arrival Space, even while the departing Space's
  windows still report `isOnActiveSpace` true and `desktopImageURL(for:)`
  still returns the departing Space's image (macOS 27.2).** *Measured*
  2026-11-03: 3 of 19 trials with the set 0.25–0.48 s after ⌃→; sets
  from 0.1 s before to 0.45 s after the key press otherwise landed on the
  departing Space. Likely (*inference*): the set call returns at once and
  the wallpaper agent picks the Space when it handles it. Corrects the
  "until then" in `[Q-space-notify-after-swipe]`. Shapes
  `[D-reset-on-quick-return]`; the rejected pre-set check is LEARNINGS.md
  `[L-swipe-set-read]`. Promoted from LEARNINGS.md (2026-11-03); the
  original entry, unchanged:
  - `[L-swipe-set-race]` **A fade that ends during the swipe can still set
    the wallpaper on the arrival Space, even though the cover says its own
    Space is showing.** Cover check 5, draft 33 Release build, 2026-11-03,
    macOS 27.2, ultrawide with three Spaces, 1 s fade, ⌃→ sent 0.4 s after
    the cover window appeared (about 0.7 s into the fade). *Measured* (log,
    wallpapers read back per Space, recordings).
    - **Trial 6 of 6 informative ones:** fade ended about 0.25 s after the
      key press; no "pending" line, so `isOnActiveSpace` was still true
      and Phases set the wallpaper then. Space 2 read back the new image
      and Space 1 its old one. The recording shows Space 2 settle on its
      own image after the swipe, then hard-cut to the new one under 0.5 s
      later: the `[L-space-leave-mid-fade]` symptom.
    - **The other five** (trials 2, 4, 5, 8, 9) landed on Space 1: four set
      directly (fade ending 0.1–0.45 s after the key press), one through
      the pending path. Trials 2 and 4 had the same 0.25 s timing as the
      failure, so it isn't a clean threshold.
    - **So:** during roughly the first half-second of a swipe, the
      `isOnActiveSpace` answer and the Space `setDesktopImageURL` targets
      can disagree. Corrects the *recalled* reading of
      `[Q-space-notify-after-swipe]` that sets go to the Space being left
      until the notification. Cause not established; no fix tried
      (author's rule: diagnose and explain first).
    - **Notification timing:** in all six trials the "Space left" removal
      logged 0.51–0.53 s after the key press, against 0.9–1.1 s on
      2026-10-31. Unexplained; synthetic ⌃→ both times.
- `[Q-menubar-reads-wallpaper]` **macOS picks the menu bar's text color and
  shadow from the actual wallpaper, ignoring windows above it.** *Verified*
  2026-10-26 in draft 4 testing: setting the wallpaper at the start of a
  fade switched the menu bar immediately, while the screen still showed
  the old image (most visible going from light to dark). Shapes
  `[D-fade-in]`; history in "Why fade in, not fade out".
- `[Q-menubar-blank]` **The menu bar blanks for about 0.1 s when the
  wallpaper changes.** *Verified* 2026-10-26 as macOS behavior:
  frame-by-frame recordings of a change made in System Settings show the
  same thing. The menu bar keeps its old styling for a couple of frames,
  disappears for 2–3 frames, then returns restyled. `[D-fade-in]` keeps the
  menu bar steady during the fade and limits this to the one blink at the
  end. Not fixable by Phases.
- `[Q-menubar-restyle-on-app-switch]` **macOS sometimes doesn't restyle the
  menu bar after a wallpaper change until the frontmost app changes (macOS
  27.0.1).** *Verified* in a recording of System Settings' own 5-second
  shuffle: the menu bar's styling changed when apps were switched, not when
  the wallpaper changed. Bug or design decision is unknown. Phases could
  force a restyle by briefly activating itself, but `[D-no-focus-steal]`
  rules that out. Reported to Apple: **FB25326597** (2026-10-27).
- `[Q-bartender-menubar]` **Bartender (menu bar manager) caused additional
  odd menu bar behavior during testing.** Observed, not characterized. Not
  a Phases issue; rule it out before chasing menu bar glitches.
- `[Q-screen-params-notification]`
  **`NSApplication.didChangeScreenParametersNotification` fires for more
  than display changes (macOS 27.2).** *Verified* 2026-10-28 by the author:
  hiding or showing the Dock, and toggling System Settings › Menu Bar ›
  "Show menu bar background", each started a Phases crossfade, which only
  that notification could trigger. The likely reason, that these change
  each screen's visible frame, is *recalled*, not checked. Display UUIDs
  don't change. Shapes `[D-screen-change-no-reroll]`.
- `[Q-wallpaper-store]` **No public API reports a wallpaper picked in
  System Settings, and `desktopImageURL(for:)` can't be trusted to name
  it (macOS 27.2).** Phases reads macOS's private store instead,
  `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`
  (*verified* 2026-11-06 by Claude, author picking, `[L-store-watch]`):
  - It holds Desktop entries for all displays, per display, and per Space
    (a Space's default and its per-display entries). Each has a provider
    (`com.apple.wallpaper.choice.image` for stills), a nested
    Configuration property list naming the file, `LastSet`, and `LastUse`.
  - A pick moves `LastSet` on the showing Space's entries only; each Space
    keeps its own. Opening or quitting System Settings and switching
    Spaces move only `LastUse`.
  - macOS replaces the file on every write (a folder `write` plus a
    `delete` of the old file), so watching the file loses it; watch the
    folder. The write lands about 0.25–1 s after a set.
  - For an Aerial, the entry names no file and `desktopImageURL` reports
    `DefaultDesktop.heic`. After a Space switch, `desktopImageURL` kept
    reporting the other Space's image (*observed*).
  - Undocumented: a macOS update could move or reshape it, which would
    silently turn detection off (nothing reads as a change). Shapes
    `[D-outside-change-rule]`; `[D-aerials-untouched]` reads the same file.
- `[Q-new-space-copies-entry]` **A new Space's store entries are copies of
  the display's, old "last set" time included, and Space entries are
  never removed (macOS 27.2).** Making a desktop in Mission Control or
  taking an app full screen adds a `default` entry and one per display,
  each with the display's image and its `LastSet` unchanged; only
  `LastUse` is the time the Space was made. The store held 381 Spaces,
  many long gone (*verified* 2026-11-07 by Claude, reading the store
  after the author's tests, `[L-new-space-pauses]`). Read naively, a new
  Space looks like a pick on every display, which paused Phases (GitHub
  issue #29). Shapes `[D-outside-change-rule]`: a new entry counts only
  when it's set later than everything in the earlier reading.
- `[Q-display-plug-swaps-entries]` **Unplugging a display swaps the
  store's remaining entries back to older saved values, and replugging
  swaps them forward again, `LastSet` included (macOS 27.2.1).** Nothing
  is added or removed and nothing is stamped "now"; every value written is
  one the store held before. *Verified* 2026-12-16 by Claude from the
  diagnostics log of the author's run (`[X-display-plug-store]` run 1, LG
  Ultrawide and Cinema HD): unplugging the LG changed four entries,
  including the Cinema's own `Displays` entry and two Space defaults, to
  images last set between 2026-10-03 and 2026-12-09; replugging put back
  exactly the values from before. The writes ended 1.4 s (unplug) and
  1.6 s (replug) after `didChangeScreenParametersNotification`.
  - **It shows on screen:** with the LG unplugged, the Cinema showed the
    image last set 2026-12-09 instead of Phases' (*observed* by the
    author, 2026-12-16).
  - What the remaining display shows after the unplug is the removed
    display's Space: in run 3 the Cinema reported the image swapped into
    the LG's Space default, and Phases' set landed in that Space's entry
    for the Cinema (*inferred* from the log, 2026-12-16).
  - Unplugging and replugging the Cinema itself changed no entry (only
    `LastUse`) (*verified*, same run). What makes one display's plug swap
    and not another's is unknown; *hypothesis:* macOS keeps wallpaper per
    display arrangement, and only some arrangements have saved values.
  - The saved values aren't in `Index.plist`: its top-level keys are
    `AllSpacesAndDisplays`, `SystemDefault`, `Spaces`, and `Displays`
    (*observed* 2026-12-16). Where macOS keeps them is unknown.
  - Shapes `[D-outside-change-rule]` (a change counts only when newer than
    any "last set" time seen, so the swap forward isn't a pick) and
    `[D-screen-change-catch-up]` (Phases puts its image back after the
    swap). Until draft 77 the replug paused Phases with the outside-change
    notice.
- `[Q-store-kind-lastset]` **In the wallpaper store, `LastUse` says
  nothing about which entry is showing; `LastSet` marks the latest pick
  (macOS 27.2).** *Verified* 2026-11-27 by Claude, from the author's
  `plutil -p` dump of the store taken after two picks (Sandbox check 2,
  GitHub issue #43, `[X-43-aerial-kind]`): one write stamped the same
  `LastUse` on every entry that could apply to the built-in display,
  among them still-image entries of two Spaces last set on Nov 13 and
  Nov 23. Only the Aerial's entries carried the pick's `LastSet`.
  - The Aerial picked (the first in System Settings' Aerial row, San
    Francisco sunset) is stored with provider `default`, not an
    Aerial-specific name (*verified*, same dump). Phases treats every
    provider other than `com.apple.wallpaper.choice.image` as a system
    wallpaper, so this changes nothing.
  - **A pick on one display also stamps the showing Space's `Default`
    entry** with that pick and its `LastSet` (*verified* 2026-11-27 by
    Claude from the diagnostics log, run 4 of `[X-43-aerial-kind]`: an
    Aerial picked on the virtual display made `Space ACE71C78 Default` the
    latest-set entry for the built-in, which showed a still picked 11 s
    earlier). So a Space default speaks for the last display picked on,
    not for every display.
  - Shapes `[D-aerials-untouched]`: `SystemWallpaperCheck` ranks only the
    display's own entries (`Displays`, and each Space's per-display
    entry), falling back to the all-displays and Space defaults only when
    the display has none, and takes the one with the latest `LastSet`,
    with `LastUse` only breaking ties. Until 2026-11-27 it took the latest
    `LastUse` across all of them, and Quit put a still frame over an
    Aerial (regressions list). That no display ever lacks its own entry
    is *not* known; the fallback keeps the old behavior for that case.
  - **Known limit, accepted; not a bug to fix** (author, 2026-11-27). The
    store doesn't say which Space is showing, and no public API does
    (*recalled*). So if a still was picked on *another* Space later than
    the Aerial on the showing Space, that still's entry wins, the display
    reads as an image, and Quit restores a still frame over the Aerial.
    Ranking by `LastUse` had the same blind spot, and worse. Fixing it
    would need a reliable way to tell the showing Space, which macOS
    doesn't offer. `SystemWallpaperCheckTests/knownLimitAStillPickedLaterOnAnotherSpaceWins`
    pins the behavior down so a later change to it is deliberate.
  - The diagnostics log names the deciding entry for each display
    whenever Phases reads kinds (`restore`: "display N kind …: <entry>,
    <provider>, set …, used … (of M entries)").
- `[Q-cover-image-copied]` **Core Animation copies every CGImage set as a
  layer's `contents`, a full-screen copy per cover, and the copy outlives
  the window; an IOSurface it shows as is (macOS 27.2).** *Measured*
  2026-10-30 in a throwaway harness and in Phases' own memory runs. No byte
  order, color space, or alignment avoided the copy. Why CA copies is a
  *guess* (WindowServer composites out of process, so ordinary app memory
  has to be moved somewhere it can share). Shapes `[D-cover-iosurface]`
  and `[D-memory-flat]`. Promoted from LEARNINGS.md (2026-10-30); the
  original entry, unchanged:
  - `[L-mem-ca-copy-test]` **Core Animation copied every CGImage we gave
    it, whatever its format; an IOSurface it used as is.** Throwaway
    harness (not Phases): an offscreen borderless window, no Dock icon, one
    layer whose `contents` is a 2880 × 2160 Display P3 wallpaper decoded
    exactly as `CrossfadeController.loadImage` does, on the built-in
    display ("Color LCD"); `malloc_history` checked for
    `create_image_by_rendering`. *Measured* 2026-10-30, macOS 27.2:

    | Contents | CA copy (24.9 MB) | Footprint |
    |---|---|---|
    | `loadImage` result as is (XRGB, big-endian, Display P3) | yes | 91 MB |
    | redrawn as BGRA little-endian, same color space | yes | 114 MB |
    | redrawn as XRGB in the screen's color space | yes | 115 MB |
    | redrawn as BGRA in the screen's color space | yes | 115 MB |
    | IOSurface (BGRA), image drawn into it | **no** | 67 MB |

    (The redrawn rows also hold the harness's redraw buffer, hence the
    higher totals.) So neither byte order nor color space avoids the copy,
    and our rows were already 64-byte aligned, which rules out the
    alignment cause reported elsewhere (SDWebImage PR #3559, *not Apple*).
    Apple's `CALayer.contents` page names only CGImage and NSImage and
    says nothing about copies; `contentsFormat` is only "a hint" (read
    2026-10-30). Why CA copies a CGImage: on macOS another process
    (WindowServer) composites the screen, and an image in ordinary app
    memory has to be moved into memory it can share (*guess*; fits the
    IOSurface result, not confirmed by Apple). Apple's local docs (read
    2026-10-30) support the premise without stating the copy: NSView
    `layerUsesCoreImageFilters` says "In macOS 10.9 and later, AppKit
    prefers to render layer trees out-of-process", and the IOSurface
    framework is "a framebuffer object suitable for sharing across process
    boundaries". No Apple page found says CGImage contents are copied, or
    lists which contents CA can use without copying. `kIOSurfaceColorSpace`
    exists, but its page has no description. Not tested: whether colors
    stay right without tagging the IOSurface's color space, and whether
    the copy also happens for images smaller than the screen (since
    answered: see `[L-mem-iosurface-color]`).
- `[Q-iosurface-color-tag]` **Core Animation treats an IOSurface with no
  color space attached as already in the display's color space (macOS
  27.2).** Untagged, colors were off by up to 56 of 255 whenever the
  image's space differed from the display's; with `kIOSurfaceColorSpace`
  set to the image's ICC data, within 5 of 255 on all three of the
  author's displays. *Measured* 2026-10-30. Shapes `[D-cover-iosurface]`.
  Promoted from LEARNINGS.md (2026-10-30); the original entry, unchanged:
  - `[L-mem-iosurface-color]` **An IOSurface needs its color space
    attached, or colors come out wrong; attached, it matches the CGImage
    and still isn't copied.** Visible harness window on the built-in
    display (Color LCD), four panes showing the same wallpaper, captured
    with `screencapture -R` and compared pixel by pixel against the
    CGImage pane. *Measured* 2026-10-30, macOS 27.2:

    | Pane (sRGB image, 2560 × 1440) | vs CGImage: mean, max difference (of 255) |
    |---|---|
    | IOSurface, image's pixels, no color space attached | 1.08, **56** |
    | IOSurface, image's pixels, `kIOSurfaceColorSpace` = image's ICC data | 0.06, 1 |
    | IOSurface, drawn in the screen's color space, nothing attached | 0, 0 |

    So CA treats an untagged surface as already in the display's space.
    Converting to the screen's space happens to work, but only for that
    display's current profile; tagging is the general answer. With a
    Display P3 image all three matched exactly, because Color LCD is
    practically Display P3, so P3 images can't show the difference on
    this display. *Measured.* `malloc_history` on the offscreen harness:
    the tagged surface still has no `create_image_by_rendering` copy
    (footprint 48 MB against 62 MB for the CGImage). *Measured.* The same
    run shows CA copies images smaller than the screen too: 2560 × 1440
    on a 3024 × 1964 display. *Measured.*
    **Same test on the other two displays** (the author's displays have
    different color spaces, so nothing may assume P3). Captures there come
    back sRGB. Max difference against the CGImage pane, of 255:

    | Display | Image | Untagged | Tagged | Screen-space, untagged |
    |---|---|---|---|---|
    | Built-in (Color LCD) | sRGB | 56 | 1 | 0 |
    | Built-in (Color LCD) | Display P3 | 0 | 0 | 0 |
    | LG Ultrawide | Display P3 | 38 | 5 | 0 |
    | LG Ultrawide | sRGB | 0 | 0 | 0 |
    | Cinema HD | Display P3 | 45 | 2 | 0 |
    | Cinema HD | sRGB | 0 | 0 | 0 |

    Untagged is wrong whenever the image's space differs from the
    display's; tagged is within rounding on every display. *Measured*
    2026-10-30. Screen-space drawing is exact, but it's tied to one
    display's profile at drawing time: a cover moved to another display,
    or a profile change (Night Shift isn't one, *recalled*), would need a
    redraw (*inference*). A first Cinema HD run was invalid (the window
    was wider than the display, so panes didn't line up) and was redone.
- `[Q-status-window-spares]` **A `MenuBarExtra` app has several
  `NSStatusBarWindow`s in `NSApp.windows`, only one of them the icon
  (macOS 27.2).** The rest are parked off screen at (0, −42), 36 × 42
  pt, and their occlusion state says not visible; all of them report
  `isVisible = true`. Ten were listed on one launch, nine on later ones
  (*measured* 2026-11-29 by Claude, `[X-tip-anchor]` runs 1–6). So the
  first one isn't safe to use, and `isVisible` can't tell them apart.
  Shapes `[D-first-close-tip]`: `Onboarding.visibleIcon` picks the
  first that's on screen by occlusion state and lies on a display.
  Why the spares exist is a *hypothesis*, untested (copies AppKit or
  SwiftUI keeps, perhaps per Space).
- `[Q-status-window-anchor]` **A popover attached to the menu bar icon's
  own window stops a click on the icon from opening its menu (macOS
  27.2).** The click closed the popover (through a global event
  monitor; it never reached Phases as an ordinary event) and the menu
  didn't open: 3 of 3 trials, against 1 of 1 opening with no popover
  up (*verified* 2026-11-29 by Claude, `[X-tip-anchor]` runs 2, 4, 5).
  Closing the popover after the click was handled didn't help (run 4).
  Shapes `[D-first-close-tip]`: the tip anchors to a stand-in window
  instead, the icon's size and place, borderless, clear, ignoring the
  mouse, at status bar level; with it the menu opened 2 of 2 times
  (run 6). *Inferred*: the click goes to another process first
  (`MenuBarAgent` tracks Phases in the system log) and the app opens
  its menu on its say-so; why the popover blocks that is unknown.

### Sandbox (macOS)

Added 2026-11-22 with draft 58 `[D-sandboxed]`. None of these has been
seen in the shipping sandboxed build yet: Phases hasn't been launched
sandboxed since round B of `[X-33-sandbox]`. What the shipping build
needs checked is in the morning report and TESTING.md "Hands-on checks"
once run.

- `[Q-sandbox-container-home]` **In the sandbox, "home" is the
  container.** `homeDirectoryForCurrentUser` and `NSHomeDirectory()` both
  give `~/Library/Containers/<bundle ID>/Data`; `getpwuid` still gives
  the real home (*verified* 2026-11-12 by Claude, round B probe, macOS
  27.2; promoted from `[L-sandbox-x0-paths]`, 2026-11-22). So anything
  Phases reads in the real home is found through `getpwuid`
  (`SourceLocation.realHome`): the wallpaper store
  (`SystemWallpaperCheck.storeFolder`, used by `SystemWallpaperInspector`
  and `WallpaperStoreWatcher`) and saved locations `[D-source-location]`.
  Through the container home, the store reads as "no such file," which is
  why `[D-store-unreadable-safe]` exists.
- `[Q-sandbox-store-exception]` **The wallpaper store needs a temporary
  exception, and the exception needs a development team.** Through the
  real home, the sandbox refuses the store ("you don't have permission",
  *verified* 2026-11-12, round B). Phases carries
  `temporary-exception.files.home-relative-path.read-only` for
  `/Library/Application Support/com.apple.wallpaper/Store/`
  `[D-sandbox-entitlements]`.
  - Bitrig wouldn't build that exception, or the Photos entitlement,
    without a team ("No development team is available", *verified*
    2026-11-12, three builds; promoted from `[L-sandbox-team-needed]`,
    2026-11-22). With the author's team saved for the project, the build
    signs and carries every entitlement (*verified* 2026-11-22 by Claude:
    `bitrig build` succeeded, `codesign -d --entitlements -` lists all
    six keys, TeamIdentifier Y382W2CA47).
  - Home-relative paths are taken from the real home, not the container
    (*recalled*, not yet tested). The folder, with a trailing slash, is
    granted rather than `Index.plist` alone because macOS replaces the
    file on every write and Phases watches the folder `[Q-wallpaper-store]`;
    whether a file-only exception would also allow opening the folder for
    events is *untested*.
  - If the read still fails (exception ignored, a future macOS moving the
    store), `[D-store-unreadable-safe]` keeps Aerials safe and the
    diagnostics log says "can't read the wallpaper store" (categories
    `restore` and `store`).
- `[Q-sandbox-set-unreadable-file]` **macOS sets a wallpaper file that the
  sandboxed app can't read.** A sandboxed build put back a wallpaper from
  `~/Pictures`, outside its container and never granted, with no error,
  and it showed on screen (*verified* 2026-11-12 by the API, and on screen
  by the author; promoted from `[L-sandbox-x4-container-wallpaper]`,
  2026-11-22). Shapes `[D-restore-file-check]`: a file Phases isn't
  allowed to `stat` is restored anyway, and only "no such file" skips it.
  Also why a pending cover returning to its Space needs no source access
  `[D-change-stays-on-its-space]`.
  - Whether the sandbox refuses `stat` itself on such a file (or only
    reads) is *untested*; the code handles both.

### Window, sidebar, and toolbar (SwiftUI and AppKit)

- `[Q-split-item-rewrite]` **`NavigationSplitView` rewrites its sidebar's
  AppKit split view item some time after the window opens, ignoring
  `.navigationSplitViewColumnWidth` (macOS 27.2).** *Verified* 2026-10-28
  from diagnostic logging: the item's minimum thickness went back to
  140 pt, its maximum to unspecified, and `canCollapse` to true, 1.5–28 s
  after Phases set them, on the same item object. The sidebar has
  `.navigationSplitViewColumnWidth(min: 240, ideal: 240, max: 320)`, yet
  the values SwiftUI wrote match none of it, so on macOS 27.2 that modifier
  isn't reaching the item either. What triggers the rewrite is *unknown*.
  Shapes `[D-window-helper-order]`, `[D-sidebar-always-visible]`, and
  `[D-sidebar-limits-watch]`; workaround in "Sidebar limits".
  - *Trigger, partly found* 2026-10-29: in UI tests the rewrite didn't
    happen with the window left alone for 30 s, but did once the detail
    pane had switched between Settings and phases (limits gone, sidebar
    collapsible). Which switch triggers it isn't isolated.
  - If the limits vanish again: TESTING.md "When a fixed bug comes back".
- `[Q-sidebar-collapse]` **A sidebar's minimum width doesn't stop it
  collapsing, and SwiftUI can't make it non-collapsible.** macOS snaps a
  sidebar shut when its divider is dragged past the minimum; since Phases'
  sidebar opens at its minimum, a short leftward drag closed it
  (*reproduced* 2026-10-28). SwiftUI has no API to stop this (*recalled*;
  none found). Shapes `[D-sidebar-always-visible]`; workaround in "Sidebar
  limits".
- `[Q-no-items-no-toolbar]` **A SwiftUI window with no toolbar items gets
  no toolbar at all, so `.windowToolbarStyle(.unified)` has no effect and
  the title bar stays short (macOS 27).** *Verified* 2026-10-28: after
  removing the sidebar toggle and adding `.windowToolbarStyle(.unified)`,
  the title bar stayed short in a screenshot, and the AX API listed no
  toolbar on the window. Shapes `[D-tall-toolbar]`.
- `[Q-empty-toolbar-66pt]` **An empty unified `NSToolbar` makes the title
  area 66 pt tall (macOS 27).** *Verified* 2026-10-28 from diagnostic
  logging: the window's title area went from 32 pt (no toolbar) to 66 pt
  the moment an empty `NSToolbar` with `.unified` style was attached, and
  stayed there. That's taller than Notes' toolbar (about 50 pt in a
  screenshot). Setting the toolbar's `displayMode` to `.iconOnly` brought
  it to 52 pt (verified 2026-10-28). The theory that the default display
  mode reserves a row for item labels is not confirmed in Apple
  documentation. Affects `[D-tall-toolbar]`. *Confirmed* 2026-10-29 by
  the UI tests: removing `.iconOnly` alone brings back exactly 66 pt.
  If the toolbar grows tall again: TESTING.md "When a fixed bug comes
  back".
- `[Q-list-row-padding]` **The sidebar list adds about 14–16 pt of its own
  padding inside a row's insets (macOS 27).** *Measured* 2026-10-28 from a
  2× screenshot with the tall toolbar: the red traffic light and the row
  icons' left edges sit about 19–20 pt from the window's left edge. Negative
  row insets are honored if ever needed (verified 2026-10-28). Recheck if a
  macOS update moves the traffic lights or row icons. Affects
  `[D-brand-inset]`; numbers in "Branding panel insets".
  - *Correction 2026-12-07 (Claude, macOS 27.2):* the brand panel's
    negative side insets had no effect in a sidebar list narrowed with
    `.padding(.horizontal)` `[L-negative-row-inset-ignored]`. Whether
    they're ignored everywhere now is untested. Measured the same day
    from 2× test-mode screenshots: the brand panel's edges at 16.5 pt
    and row icons at 20.5 pt from the sidebar's left edge, not 19–20
    `[L-highlight-past-content]`.
- `[Q-geometry-after-tag]` (was `[L-geometry-after-tag]`, promoted 2026-12-16) **In a sidebar `List`, `.onGeometryChange`
  placed after `.tag` on a `ForEach` row hides the tag from the list's
  selection: clicks on those rows select nothing, and setting the
  selection to one of them shows no highlight (macOS 27.2).** A row
  outside the `ForEach` (Settings) with the same order kept working;
  right-click menus kept working. Moving `.tag` after the
  `.onGeometryChange` fixed it. *Verified* 2026-12-07 by Claude, four
  runs of a click probe in test mode: `main` (all clicks select), the
  experiment (phase clicks fail), `.tag` outermost (all select),
  `.tag` under `.onGeometryChange` alone (phase clicks fail). Record:
  `[X-sidebar-background]`.
- `[Q-negative-row-inset-ignored]` (was `[L-negative-row-inset-ignored]`, promoted 2026-12-16) **The brand panel's negative side row
  insets had no effect in a list narrowed with `.padding(.horizontal)`,
  with or without `.scrollClipDisabled()`: the panel moved in by the
  narrowing as if its insets were still 3 pt.** *Observed* 2026-12-07 by
  Claude in two window screenshots (macOS 27.2). Seems to contradict
  `[Q-list-row-padding]`'s "negative row insets are honored" (verified
  2026-10-28); untested whether they're ignored everywhere now or only
  in this setup. Shapes the sidebar background `[D-sidebar-glass]` `[D-brand-drawn-behind]`. Record: `[X-sidebar-background]`.
- `[Q-highlight-past-content]` (was `[L-highlight-past-content]`, promoted 2026-12-16) **The sidebar's selection highlight runs
  about 6.5 pt outside a row whose side insets are 3 pt, so it can't
  sit inside a panel as wide as the brand panel without narrowing the
  whole list.** Measured 2026-12-07 by Claude from 2x test-mode
  screenshots: from the sidebar's edge, brand panel 16.5 pt, highlight
  10 pt, row icons 20.5 pt, section headers 14 pt. Per-row
  `.listRowInsets` move the content, not the highlight (author's
  screenshot, build 7). Shapes the sidebar background `[D-sidebar-glass]` `[D-brand-drawn-behind]`. Record: `[X-sidebar-background]`.
- `[Q-row-bottom-inset-ignored]` (was `[L-row-bottom-inset-ignored]`, promoted 2026-12-16) **Changing the brand row's bottom
  `.listRowInsets` value didn't move the rows below it:** the gap from
  the panel to the App header's frame stayed 20.5 pt with bottom insets
  of 16 and 20 pt, and Glass Padding, which fed that inset, moved only
  the glass's bottom edge. *Observed* 2026-12-06 to 2026-12-07 (author's
  report, Claude's measurements from two screenshots), macOS 27.2.
  Hypotheses, not tested: the inset is ignored, or the row's height is
  cached once laid out. Worked around by padding the App header
  `[D-sidebar-glass]`. Shapes the sidebar background `[D-sidebar-glass]` `[D-brand-drawn-behind]`. Record: `[X-sidebar-background]`.
- `[Q-measured-frames-loop]` **Feeding a sidebar row's measured frame
  back into the list's own layout crashed Phases: AppKit gave up on a
  window whose layout never settled (macOS 27.2).** *Verified* from the
  crash report's backtrace (`Phases-2026-12-06-224755.ips`, read by
  Claude): an AppKit exception in
  `-[NSWindow(NSDisplayCycle) _postWindowNeedsUpdateConstraints]`, from
  `NSHostingView.layout` through SwiftUI graph invalidation. That the
  measured frames were the cause is a hypothesis, not tested: builds 2–6
  of `[X-sidebar-background]` wrote them to `@State` the rows read, and
  build 7 onward, which kept them out of the list's layout, didn't crash.
  Shapes `[D-sidebar-glass]` and `[D-brand-drawn-behind]`: `SidebarLayout`
  is written by the rows' geometry callbacks and read only by the
  background views. Record: `[X-sidebar-background]`.
- `[Q-safe-area-inset-refresh]` **Content in a List's `.safeAreaInset` may
  not refresh when the parent view's state changes (macOS).** *Recalled*,
  not verified against Apple documentation or a bug report. Matches the
  draft 13 bug where − stayed disabled; moving the bar into its own view
  with a binding fixed it (fix verified by the author, 2026-10-28). Shaped
  `[D-sidebar-footer-view]`.
- `[Q-fixed-size-text-rigid-split]` **Text with `.fixedSize(horizontal:
  false, vertical: true)` in a `NavigationSplitView` column can make the
  whole split view a fixed height taller than the window when the text
  wraps; SwiftUI then centers it, so its top runs up under the toolbar
  and off the window (macOS 27.2).** *Verified* 2026-11-07 by Claude
  from the diagnostics log and the author's screen recordings (promoted
  from LEARNINGS.md `[L-pause-banner-rigid-split]`):
  - With the pause banner's two-line reason, the split view was 943 pt
    tall at every window size while paused, in a 583–848 pt space; with
    a one-line reason, or without the `.fixedSize`, it followed the
    window. The window's own sizes and `contentMinSize` stayed normal.
  - It showed when the window opened already paused, not when the
    banner appeared in an open window.
  - Why 943 pt, and why a one-line reason never triggered it, are
    unexplained.
  - Shapes `[D-window-pause-banner]`: the reason text wraps without
    `.fixedSize`. Wraps to two lines at the 460 pt minimum editor width,
    not cut off (*verified*, log and the author's screenshot).
- `[Q-tint-on-highlight]` **On a selected sidebar row, accent-colored
  text vanishes into the colored highlight, and SwiftUI doesn't tell the
  row it's on one (macOS 27.2).** *Verified* 2026-11-06 by Claude, window
  screenshots and diagnostics log, Highlight Color blue (promoted from
  LEARNINGS.md `[L-tint-on-highlight]`, `[L-background-prominence-mac-list]`,
  `[L-row-selection-focus]`):
  - An explicit `.tint` style keeps the accent color on the highlight,
    which is the same color, so the text can't be seen. Hierarchical
    styles (`.primary`, `.secondary`) turn white there on their own.
  - `backgroundProminence` stays `.standard` on a selected `List` sidebar
    row, so a style switched on `.increased` never switches.
  - The highlight is colored only when the row is selected, the window
    is in front, and the sidebar has focus; otherwise it's grey. Phases
    owns all three (its `selection`, `appearsActive`, its `sidebarFocused`
    focus state), so the row works it out itself (`SidebarHighlight`).
  - How it was found: issue #22 experiment, branch
    `experiment/active-badge-highlight`, runs 1–6; the run notes that
    didn't move here are in LEARNINGS.md "Sidebar rows". The author then
    checked every Highlight Color in dark and light mode on the draft 45
    build (*verified* 2026-11-06). Not tried: moving focus out of the
    sidebar with Tab.
  - Shapes `[D-active-badge]`. Recheck if a macOS update starts reporting
    `backgroundProminence` for sidebar rows; that would be the simpler
    route.
- `[Q-default-focus-loses]` **`.defaultFocus` on the sidebar List doesn't
  stop macOS from focusing the first text field when the window opens
  (macOS 27).** *Verified* 2026-10-28 by the author, across several
  relaunches: with `.focused` + `.defaultFocus` on the List (draft 18), the
  phase's Name field still opened focused with its text selected. The AX
  API confirmed it: the focused element is the Name text field, with all
  of its text selected (2026-10-28). Moving focus one run-loop pass after
  `onAppear`, once the phase editor is in place, works: the AX API then
  reports the sidebar outline as focused (verified 2026-10-28). That fits a
  timing cause (the editor appears after SwiftUI applies default focus),
  but the cause itself is unproven. Shapes `[D-initial-focus-sidebar]`.
- `[Q-lazy-grid-tab]` **Tab can't reach buttons in a `LazyVGrid` that
  haven't been created yet, and the Form doesn't scroll to follow Tab
  (macOS 27).** *Partly verified* 2026-10-28 from a screen recording: Tab
  visited only the on-screen thumbnails (including two half-visible ones,
  without scrolling), then wrapped to the sidebar. The cause (lazy grids
  only create views near the visible area, and only existing views are in
  the Tab order) is *recalled*, not proven. Shaped `[D-grid-one-tab-stop]`,
  whose cursor scrolling uses a `ScrollViewReader` around the grouped Form
  (verified 2026-10-28).
- `[Q-borderless-pressed-state]` **Borderless buttons show their pressed
  state only by darkening the icon (macOS 27).** *Verified* 2026-10-28 by
  holding the mouse down and measuring screenshots: Phases' + went from
  0.53 to 0.18 gray; System Settings' Login Items + went from 0.52 to 0.35.
  There's no background or whole-area highlight, and the change sits under
  the mouse pointer, so it's easy to miss. Earlier macOS versions
  highlighted the whole button more clearly (author's recollection). Same
  as Apple's own +/− bars, so Phases matches it for now
  `[D-sidebar-footer-style]`.
  - **Possible future TODO:** revisit (a) a custom pressed state that
    highlights the whole 24 × 23 pt cell, and (b) how the system style
    behaves on earlier macOS versions Phases supports (deployment target is
    macOS 26; only macOS 27 was tested).
- `[Q-regular-activation-menubar]` **Switching from accessory to regular
  and activating in the same pass can leave the app frontmost without its
  menu bar.** *Recalled*, not yet seen in Phases: a long-standing AppKit
  report that after `setActivationPolicy(.regular)` plus `activate()`, the
  window comes forward but the menu bar still shows the previous app's
  menus until you switch away and back. Commonly cited fixes: set the
  policy first and activate on the next run-loop pass, or activate another
  app (e.g. the Dock) and then this one. Watch for it in testing
  `[D-dock-while-open]`.
- `[Q-accessory-focus-handoff]` **Switching back to accessory hands focus
  to the most recently used app, even on another Space.** *Verified*
  2026-10-29 (author's report): closing the Phases window activated the
  next app in the recent-apps order and switched to that app's Space. A
  quitting app gets a gentler handoff (an app on the current Space, else
  Finder; recalled, matches Contacts). Shapes `[D-close-stays-here]`.
- `[Q-activate-switches-space]` **Activating an app whose only window is
  on another Space switches to that Space, whatever triggered it.**
  *Verified* 2026-10-29 (author's report): with the Phases window on
  another Space, "Open Phases…", the Dock icon, and ⌘Tab all switched
  Spaces. That's the Mission Control setting "When switching to an
  application, switch to a Space with open windows for the application"
  (on by default, recalled). A window can opt out with
  `NSWindow.CollectionBehavior.moveToActiveSpace`, but that applies to
  every activation, Dock and ⌘Tab included. Shapes `[D-open-here]`.
- `[Q-closed-window-keeps-space]` **A closed SwiftUI `Window` comes back
  on the Space it was closed on.** *Verified* 2026-10-29 (author's report,
  confirmed in the diagnostics log: `visible=false onActiveSpace=false`
  on reopening). SwiftUI keeps the closed window and re-shows it, and a
  hidden window keeps its Space, so reopening switches to that Space.
  Shapes `[D-open-here]`.
- `[Q-view-menu-fullscreen]` **Emptying SwiftUI's View menu doesn't remove
  it: macOS adds Enter Full Screen, so a one-item View menu remains (macOS
  27.2).** *Verified* 2026-10-29: with the `.sidebar` and `.toolbar` command
  groups replaced by nothing, the View menu held only a separator and a
  disabled Enter Full Screen (author's report, confirmed by reading the menu
  bar through System Events). SwiftUI has no API to remove a whole standard
  menu (recalled). Removing it from `NSApp.mainMenu` doesn't work cleanly
  either: the menu still showed, then vanished once the menus were clicked
  (*verified* 2026-10-29, author). Shapes `[D-app-menu]`, which keeps the
  menu; see "View menu removal" under "Design history".
- `[Q-reopen-ignores-closed-window]` **Launching Phases while it runs
  activates it but shows nothing if the window is closed or was never
  opened (macOS 27.2, SwiftUI `Window` with
  `.defaultLaunchBehavior(.suppressed)`).** *Verified* 2026-11-03 from the
  diagnostics log (Claude, relaunching with `open`) and seen by the
  author: the reopen call does reach a menu bar accessory, and
  activation is granted (a relaunch isn't a background launch, so
  `[Q-launch-activate-refused]` doesn't apply), but neither AppKit nor
  SwiftUI re-shows the window, and focus leaves the user's app for
  nothing. An open or minimized window is handled on its own. Shapes
  `[D-reopen-shows-window]`; see "Relaunch opens the window" under
  "Workarounds". Experiment record: `[L-reopen-event]`, now in
  EXPERIMENTS.md `[X-reopen-window]` (in LEARNINGS.md until 2026-11-09).
- `[Q-settings-popup-look]` **SwiftUI draws System Settings' pop-up look
  (no box, the chevron in a circle) only for a menu picker inside a
  grouped `Form` (macOS 27.2).** *Verified* by Claude 2026-11-26 in a
  test copy's screenshots. Outside a grouped `Form`, a menu `Picker`
  draws the gray-box pop-up by default and with `.glass` or
  `.accessoryBar`; `.borderless` drops the box but leaves a bare
  chevron with no circle and no highlight under the pointer; `.plain`
  shows only the text; and a custom `ButtonStyle` is ignored. Wrapping a
  picker in its own small grouped `Form` drew the form's row box and
  margins around it. Inside the `Form` it isn't an AppKit pop-up button
  at all: listing the window's `NSPopUpButton`s found the others but not
  that one, so SwiftUI draws it itself. Record: EXPERIMENTS.md
  `[X-settings-popup-look]`.
  - **AppKit gets most of the way** (*verified* by Claude 2026-11-26,
    test-copy screenshots and the accessibility tree): an
    `NSPopUpButton` with `bezelStyle = .flexiblePush` and
    `showsBorderOnlyWhileMouseInside = true` draws System Settings' box
    and chevron under the pointer, every point of it opens the menu (9
    of 9 clicks across it), and the menu opens over the control with the
    checked item on the control's own y. The settings came from Apple
    Developer Forums thread 788097 (a reply not from Apple, unconfirmed
    there).
  - **But on macOS 26 and later it draws no chevron at rest,** only the
    text (*verified* 2026-11-26 on macOS 27.2; the same thread's reply
    says it did before macOS 26, *recalled* there, not checked here).
  - **And it's as wide as its longest item,** as any `NSPopUpButton`
    (*verified*: 213 pt for Change images whether it showed "Only when
    the phase starts" or "minutes").
  - Shapes `[D-editor-popups]`: `SettingsPopUp` wraps that button,
    draws the resting chevron and circle over it in SwiftUI (no hit
    testing, hidden under the pointer), and narrows the button to its
    current item (`FittingPopUpButton`, 96 pt for "minutes").
  - *Correction* (Claude, 2026-11-26): this entry first said the look
    was drawn on a SwiftUI `Menu` label. That version had dead zones and
    opened like a pull-down, and was replaced the same day; see the
    record.
- An alert button answers one key, so a default Cancel loses Escape
  and ⌘.: Demoted to `[L-one-key-per-button]` (2026-11-28); the entry,
  `[Q-one-key-per-button]`, is in `[X-cancel-keys]`.

### Build (Xcode)

- `[Q-app-intents-metadata]` **Xcode runs its App Intents metadata step
  on every app build and warns when the app doesn't use App Intents
  (Xcode 27.3 beta, 27C5035i).** The step, `ExtractAppIntentsMetadata`,
  logged "Metadata extraction skipped, no AppIntents.framework dependency
  found" on every Debug and Release build, incremental ones included
  (*verified* 2026-11-24 by Claude, from Bitrig's build logs; GitHub
  issue #46). Phases has no App Intents (*verified* 2026-11-24, by
  searching the code for `import AppIntents`).
  - *Workaround:* the Phases target sets `LM_SKIP_METADATA_EXTRACTION =
    YES` (both configurations), a setting Xcode's build system reads
    (found in SwiftBuild's `SWBCore`, 2026-11-24) that drops the step.
    With it, the build log has neither the step nor the warning
    (*verified* 2026-11-24 by Claude, `bitrig build`). The other
    candidate, `LM_FILTER_WARNINGS` (`--quiet-warnings`), would still
    run the step for nothing.
  - *If Phases ever adopts App Intents* (Shortcuts, Siri, Spotlight
    actions), remove the setting first, or Xcode won't extract the
    intents' metadata and the system won't find them (*recalled*, not
    tested). Shapes `[D-xcode-project]`.
  - *Not ours:* the build log's other warning, xcodebuild's "Using the
    first of multiple matching destinations", comes from how Bitrig
    calls xcodebuild, not from the project (*observed* 2026-11-24).

## Workarounds

How the tagged decisions route around the quirks above.

### Persistent cover

`[D-persistent-cover]` keeps the cover up after a crossfade instead of
removing it after a settle delay.

- *Opacity:* 0.99, because a fully opaque cover freezes the menu bar's
  styling `[Q-opaque-cover-freezes-menubar]` `[D-cover-opacity]`.
- *Spaces:* covers don't join every Space; a settled cover is removed on
  `activeSpaceDidChangeNotification` once its window reports
  `isOnActiveSpace` false `[D-cover-per-space]`.
- *Leaving mid-fade:* the end of a fade checks `isOnActiveSpace` per
  cover and holds the set for covers whose Space has gone, finishing it
  when the Space shows again `[Q-space-notify-after-swipe]`
  `[D-change-stays-on-its-space]`. Whether `isOnActiveSpace` and the set
  agree during the swipe itself, before macOS announces it, is untested.
- Code: `App/Model/CrossfadeController.swift`.

### Tall toolbar

`[D-tall-toolbar]` keeps a full-height unified toolbar with no items.

- *How:* `.windowToolbarStyle(.unified)` alone did nothing
  `[Q-no-items-no-toolbar]`. The window's AppKit `NSToolbar` is therefore
  created by hand, empty, with the unified style, when SwiftUI hasn't made
  one. It's set to icon-only display, which brought the title area from
  66 pt down to the standard 52 pt `[Q-empty-toolbar-66pt]` (verified from
  diagnostic logging and a screenshot, 2026-10-28).
- **Status: appears fixed, cause not proven.** Icon-only fixed the height,
  which fits the label-row theory; nobody confirmed that theory in Apple
  documentation. If the toolbar grows tall again, see "Diagnostic
  procedures".
- Code: `App/Views/WindowLayoutConfigurator.swift`, `installToolbar`.

### Initial focus

`[D-initial-focus-sidebar]`: the window moves focus to the sidebar list one
run-loop pass after it appears, once the phase editor is in place, because
`.defaultFocus` loses to the Name field `[Q-default-focus-loses]`. Code:
`PhasesWindow.onAppear`.

### Open here

`[D-open-here]`: settled 2026-10-29 (last item below). Tests run 2026-10-29 with diagnostics
and a probe that reads the active Space ID and whether the window is on
screen.

- **Test method matters.** Clicking the menu through System Events
  accessibility actions doesn't let Phases activate at all (Finder stayed
  frontmost, no Space switch), so those runs prove nothing. Real mouse
  events (CGEvent) at the menu item's position do. *Verified* 2026-10-29.
- **Temporary `.moveToActiveSpace` (on, `orderFront`, off, then activate):
  failed.** *Verified* 2026-10-29 with real clicks: "Open Phases…" on
  another Space switched to the window's Space, same as before the fix;
  `isOnActiveSpace` stayed false right after `orderFront`.
- **Order out, activate, `makeKeyAndOrderFront`: failed.** *Verified*
  2026-10-29 with real clicks: switched to the window's Space;
  `isOnActiveSpace` false after re-showing. macOS keeps a hidden window's
  Space.
- **`.moveToActiveSpace` on until `didBecomeActiveNotification`, then
  off: failed.** *Verified* 2026-10-29 with real clicks and the location
  prompt off `[D-test-no-location-prompt]`: switched to the window's
  Space; `isOnActiveSpace` false once active.
- **Not SwiftUI's `openWindow`.** *Verified* 2026-10-29: bringing the
  existing window forward with `makeKeyAndOrderFront` instead (flag on
  until active) still switched Spaces.
- **`.moveToActiveSpace` left on: works.** *Verified* 2026-10-29: "Open
  Phases…" on another Space kept the user there and brought the window;
  a Dock click did the same (expected with the flag left on). The flag
  survived to activation, so SwiftUI doesn't reset it. But the window
  was still off the active Space at `didBecomeActive`: the move happens
  *after* activation, which is why turning the flag off there failed.
- **Flag on until the window arrives (occlusion turns visible on the
  active Space), or until Phases resigns active: works; this is the
  fix.** *Verified* 2026-10-29 with real clicks: "Open Phases…" on Space
  B stayed on B and the window came; the log showed "flag off (arrived)";
  a Dock click from a third Space then switched to the window's Space as
  usual. ⌘Tab not driven in the test (it goes through the same
  activation path as the Dock, recalled).
- **Closed window:** the flag now applies to a closed window too
  `[Q-closed-window-keeps-space]`. *Verified* 2026-10-29 with real
  clicks: open on A, ⌘W, switch to B, "Open Phases…" → window on B, no
  switch; the open-window run passed again in the same session.
- **Dock click:** went to the window's Space in every real-click run, as
  intended.

Code: `App/Model/WindowSpaceMover.swift`.

### Close stays here

`[D-close-stays-here]`: on `willClose`, before dropping to accessory,
Phases yields activation to the app chosen by `HandoffChoice` and
activates it. *Verified* 2026-10-29 with real clicks: Phases window on
Space A, Calculator on B as the most recent app, Dock click back to
Phases, ⌘W → stayed on A, focus to the app with a window on A (Bitrig).
Finder fallback with Finder's only window on another Space: no Space
switch. *Verified* 2026-10-29 (author, by hand); Finder seems to be
treated specially because it owns the desktop on every Space (recalled
explanation). UI test rerun the same day: same pass. Code:
`App/Model/FocusHandoff.swift`, `App/Model/HandoffChoice.swift`.

### Relaunch opens the window

`[D-reopen-shows-window]`: an app delegate (`ReopenHandler`) answers
`applicationShouldHandleReopen` by posting a notification and returning
`false`, so AppKit does nothing of its own. The menu bar icon's view
(`MenuBarLabel`) receives it and runs the shared opening routine
(`OpenWindowAction.showPhasesWindow()`), because only a SwiftUI view can
call `openWindow`, and the menu bar icon is the one view alive while the
window is closed. The delegate routes every case, minimized and open
included, so the relaunch always behaves like "Open Phases…",
`[D-open-here]` included. *Verified* 2026-11-03 on
`experiment/reopen-window` (tag `archive/experiment/reopen-window`):
never opened, closed, minimized, and closed on another Space all ended with the window visible, key, on the current
Space, and Phases regular (log and author's eyes; `[L-reopen-event]`
runs 5a–5c and 6).

### First launch comes to the front

`[D-first-launch-shows-window]` `[Q-launch-activate-refused]`: the menu
bar icon's view (`MenuBarLabel`) starts the first-launch window from its
`.task`, through `FirstLaunchWindow.open`. That waits until the app
delegate (`ReopenHandler`) reports `applicationDidFinishLaunching`,
notes the frontmost app, runs the shared opening routine
(`showPhasesWindow()`), and then calls
`NSRunningApplication.current.activate(from:)` with the noted app.
*Verified* 2026-11-06 for Finder launches (see the quirk), and again by
the author on the shipping code (`fix/14-first-launch-front`, test mode
with the first-launch switch, one Finder double-click): the window opened
in front, and Quit Phases quit. Not yet
checked: launches from Spotlight, the Dock, or Terminal, and whether the
wait for the launch to finish is needed (it was kept because that's
what was tested). The author will check Spotlight and the Dock with a
copy in Applications.

### Branding panel insets

`[D-brand-inset]` lines the panel up with the traffic lights and row icons.

- *How:* the row inset is +3 pt on each side; the system list adds about
  14–16 pt of its own padding inside it `[Q-list-row-padding]`, putting the
  panel's edges about 19–20 pt from the window edge.
- **Top edge:** the row's top inset is 20 pt (measured: the form starts
  about 16 pt lower than the panel did with a 4 pt inset), so the panel's
  top lines up with the first grouped row in the detail form.
  - From draft 63 the phase editor is a scroll view, not a form, so its
    first row (the name row) gets the same 20 pt as top padding in
    `PhaseEditor.swift`. *Observed* 2026-11-25 by Claude, one test-mode
    screenshot: the panel's top and the name text's top within about
    3 pt. Settings is still a form and unchanged.
- Recheck both if a macOS update moves the traffic lights, row icons, or
  form.

### Sidebar limits

`[D-sidebar-always-visible]`, `[D-sidebar-width]`, `[D-window-helper-order]`,
and `[D-sidebar-limits-watch]` together keep the sidebar between 240 and
320 pt and stop it collapsing, despite `[Q-sidebar-collapse]` and
`[Q-split-item-rewrite]`.

- **Works around SwiftUI on purpose.** SwiftUI has no way to stop a sidebar
  from collapsing, so Phases reaches past `NavigationSplitView` to the
  AppKit `NSSplitViewController` SwiftUI happens to use for it, and changes
  that controller's sidebar item: not collapsible, with its minimum and
  maximum thickness set from `[D-sidebar-width]`, so dragging stops at
  240 pt. This relies on undocumented internals and **may break in a
  future macOS update**. If it does, the sidebar simply becomes collapsible
  again (nothing worse). All of it is in
  `App/Views/WindowLayoutConfigurator.swift`; check there first if the
  sidebar starts collapsing after an OS update.
- **One helper, in a fixed order** `[D-window-helper-order]`: the helper
  attaches the toolbar first, then, one run-loop pass later, sets the
  sidebar limits. The run-loop pass was meant to cover a split view rebuild
  after the toolbar is attached; that theory was later disproved (see
  "Sidebar limits: history").
- **Watching the limits** `[D-sidebar-limits-watch]`: event-driven only, no
  polling or timers. A key-value observer on the split view item fires when
  anything sets its minimum, maximum, or collapse settings; if a value
  differs from Phases', it's set back (setting it again fires the observer
  once more, finds it correct, and stops). As a backstop, the same check
  runs on the sidebar's own split view resize notification, which also
  re-attaches the observer if SwiftUI ever swaps in a new item. Both go
  away when the window closes. Idle cost is zero.
  - *Verified* 2026-10-28 by the author (drags across two launches) and the
    diagnostic log: `NSSplitViewItem` does send key-value notifications for
    all four properties, and the observer caught every rewrite. In one
    window SwiftUI rewrote the limits in two bursts about 15 s after
    opening; each property was put back once, with no loop (10 restores in
    total). The resize backstop never had to act, and the item was never
    swapped. It stays in as cheap insurance.
  - Seen once, not fixed: one resize reported the sidebar at 230.5 pt, just
    under the minimum, 54 ms *after* the limits were set and about 120 ms
    after the helper joined the window (possibly before the window was on
    screen). The split view hadn't yet applied its new minimum. How long it
    lasted is unknown, because the diagnostic log only records changes. It
    was back in range by the author's first drag, since no later resize
    was out of range. No one noticed it on screen.

## Design history

### Why fade in, not fade out

Draft 4 did the reverse of `[D-fade-in]`: it covered the screen with the
*outgoing* image, set the new wallpaper immediately, and faded the cover
out. Testing found two problems:

1. **Flash and twitch.** The new wallpaper could reach the screen before the
   cover did, briefly showing the new image (and macOS's own
   wallpaper-change motion) before the fade. Draft 4.1 worked around this
   by waiting for the cover to be on screen and suppressing window
   resize/appear animations.
2. **Menu bar blink.** The menu bar follows the actual wallpaper, not the
   windows above it `[Q-menubar-reads-wallpaper]`. Setting the wallpaper at
   the start of the fade switched the menu bar immediately, while the
   screen still showed the old image (most visible going from light to
   dark).

Fading the new image in and setting the wallpaper at the end fixes both:
the wallpaper changes behind an identical image, and the menu bar switches
once, at the end, just as it does when changing wallpaper in System
Settings. The menu bar's own switch is still instant; macOS doesn't animate
it `[Q-menubar-blank]`. The draft 4.1 workarounds were removed as no longer
needed.

### The twitch returns

Demoted to `[L-twitch-returns]` (2026-11-09): moved to EXPERIMENTS.md
`[X-cover-settle]`, since the settle delay it explains `[D-cover-settle]`
left `main` in draft 33.

### Sidebar collapse: first version

The first version of `[D-sidebar-always-visible]` (2026-10-28) let the
sidebar collapse and reopened it right away. In testing, the sidebar
flickered closed and open on every mouse move during the drag, and the
240 pt minimum stopped working (it shrank to about 90 pt). Replaced with the
non-collapsible split view item (see "Sidebar limits").

### Sidebar limits: history

- **Two helpers, varying order.** With separate toolbar and sidebar
  helpers, the order they ran in varied by launch. Suspected (not proven):
  when the sidebar limits went on first, attaching the toolbar rebuilt the
  split view and wiped them, so the sidebar could be dragged to any width
  (regression found in review, 2026-10-28; didn't reproduce in a logged run
  where the toolbar went first). Merged into one helper, toolbar first
  `[D-window-helper-order]`.
- **"Appears fixed, cause not proven."** With the merged helper, one logged
  launch kept the limits on a single split view through 520 resizes, with
  drags stopping at exactly 240 and 320 pt (2026-10-28). The original
  failure was never caught in a log, so the ordering theory was
  unconfirmed.
- **Regressed 2026-10-28 (draft 22 build).** The sidebar again dragged from
  very narrow to very wide (found by the author). No window or sidebar code
  had changed since the merged helper; that build only touched the
  crossfade and scheduler. So the bug was intermittent, and the ordering
  fix hadn't removed it. The unit tests all passed but couldn't see this.
  - A suspect from reading the code was a silent skip: the helper's delayed
    pass running before the split view was ready. **Ruled out by the log**
    (zero skips across three windows, 2026-10-28).
  - **Cause found (logged 2026-10-28, three windows over two launches):**
    the helper applies the limits every time, and they take effect (min
    240, max 320, not collapsible). Then, 1.5–28 s later, SwiftUI writes
    its own defaults back onto the **same** split view item
    `[Q-split-item-rewrite]`. The split view, its controller, and the item
    never change. So the limits hold for a few seconds after opening and
    then vanish, which is why it looked intermittent. The author's
    recording shows both results: the sidebar collapsing to nothing, and
    widening until the form is pushed out of the window.
  - This also means the ordering theory was wrong, or at most incidental.
    The 520-resize run that "confirmed" it probably ended before SwiftUI's
    rewrite.
  - Fixed by `[D-sidebar-limits-watch]` (see "Sidebar limits").

### View menu removal

`[D-app-menu]` `[Q-view-menu-fullscreen]`, draft 26 only.

- Draft 26 removed the one-item View menu from `NSApp.mainMenu` itself,
  picking it by contents (only separators and `toggleFullScreen:` items)
  and redoing it whenever the menu bar changed (`NSMenu.didAddItemNotification`
  and key-value observing on `mainMenu`).
- In use, the View menu still appeared in the menu bar, then disappeared
  the moment the author clicked into the menus (2026-10-29). Why it showed
  at all is *unknown*; most likely SwiftUI or AppKit put it back and the
  removal only ran once a menu event changed the menu again (a guess,
  not tested).
- Dropped in draft 27: a menu that vanishes under the pointer is worse than
  a View menu with one disabled item.

## Regressions found so far

Bugs found in testing and fixed, oldest first, with how a test could guard
each one (see "Interface tests" in TESTING.md). UI tests live in
`UITests/Tests/PhasesUITests/`, unit tests in `UnitTests/Tests/`. Design changes made after
review (menu bar icon legibility, sidebar width limits, branding panel
dimming) aren't listed; neither is the unreproduced black desktop (see
"Known issues" in SPEC.md). Entries marked *git only* were found in the
commit history, not in the spec.

Every new regression gets a row here and a guard: a test that fails without
the fix, or, if none is practical, the reason and the manual procedure
(standing rule in CLAUDE.md, 2026-10-29).

| Found | What broke | Fix | Guarded by |
|---|---|---|---|
| 2026-10-25 | Long image folder names in Settings were truncated badly (*git only*, commit 4e86957) | Middle truncation, full path in a tooltip | `AppearanceTests/imageFolderNameScreenshot` (AX full name, plus a screenshot for review) |
| 2026-10-26 (draft 4) | Crossfade flashed the new image and twitched before fading; menu bar blinked to the new styling at the start | Fade the new image in and set the wallpaper at the end `[D-fade-in]` | Not suited to XCUITest (frame timing); checked with frame-by-frame recordings. Twitch returned on macOS 27.2 (see the draft 21 row below) |
| 2026-10-27 (draft 10) | Branding tagline cut off after its first line, because sidebar rows default to one line (*git only*, commit 58555d3) | Allow two lines on the tagline | `AppearanceTests/brandingPanelScreenshot` (screenshot for review; the panel's AX label is fixed text) |
| 2026-10-28 | Dragging the sidebar divider past its minimum collapsed the sidebar, with no way to reopen it; the first fix flickered and broke the 240 pt minimum `[Q-sidebar-collapse]` | Non-collapsible split view item `[D-sidebar-always-visible]` | `SidebarTests/dividerDraggedFarLeftKeepsSidebarOpen` |
| 2026-10-28 (draft 13) | − did nothing: it started disabled and never re-enabled when a phase was selected `[Q-safe-area-inset-refresh]` | +/− bar as its own view bound to the selection `[D-sidebar-footer-view]` | `PhaseListTests/deleteRemovesANewlyAddedPhase` (adds a phase, then deletes it) |
| 2026-10-28 (draft 15) | Deleting a phase always selected the first phase | Select the next phase down `[D-delete-selects-next]` | `PhaseListSelectionTests` (unit test); `PhaseListTests/deletingAMiddlePhaseSelectsTheOneBelow` |
| 2026-10-28 (draft 17; draft 18's fix didn't work) | The Name field had focus with its text selected when the window opened, so any keypress renamed the phase `[Q-default-focus-loses]` | Move focus to the sidebar a run-loop pass after the window appears `[D-initial-focus-sidebar]` | `FocusTests/typingAfterReopeningDoesNotRenameThePhase` (reopen path `[Q-closed-window-keeps-focus]`; failed without the fix, passed with it, 2026-10-29). First open: manual only `[Q-launch-activate-refused]`: open from the menu, type a letter |
| 2026-10-28 (draft 19) | Tab visited only the on-screen thumbnails, didn't scroll, then jumped back to the sidebar `[Q-lazy-grid-tab]` | Grid is one Tab stop with an arrow-key cursor `[D-grid-one-tab-stop]` | `ImageGridNavigationTests` (unit test); `FocusTests/gridIsOneTabStopAndArrowsScroll` |
| 2026-10-28 | Title bar became short and crowded after the sidebar toggle was removed; then the fix made it 66 pt tall `[Q-no-items-no-toolbar]` `[Q-empty-toolbar-66pt]` | Hand-made empty unified toolbar, icon-only `[D-tall-toolbar]` | `AppearanceTests/toolbarIs52PointsTall` (AX toolbar frame; matching AppKit's measure is unverified). Cause of the 66 pt only theorized |
| 2026-10-28 | Sidebar could be dragged far below 240 pt and far above 320 pt again, right after the toolbar helper was added | One helper, toolbar first, then sidebar limits `[D-window-helper-order]` | `SidebarTests/dividerStaysWithin240To320`. Appeared fixed; the real cause was found later (draft 22 row) |
| 2026-10-28 (draft 21, macOS 27.2) | The crossfade twitch returned: the cover was removed while macOS was still showing the new wallpaper `[Q-wallpaper-motion-delay]` | Settle delay raised from 0.5 s to 1.5 s `[D-cover-settle]`; see "The twitch returns" | Not suited to XCUITest (frame timing); checked with frame-by-frame recordings |
| 2026-10-28 (draft 21) | Hiding the Dock or toggling "Show menu bar background" crossfaded to a new image `[Q-screen-params-notification]` | Screen changes run the normal check instead of re-applying `[D-screen-change-no-reroll]` | `WallpaperCheckTests` (unit test; check pulled out into `WallpaperCheck`). The handler's wiring to that check isn't tested |
| 2026-10-28 (draft 22) | Sidebar width limits gone again: drags from very narrow to very wide | Cause logged: SwiftUI rewrites the split view item's limits seconds after the window opens `[Q-split-item-rewrite]`. Fix: watch the item and put the limits back `[D-sidebar-limits-watch]`; verified 2026-10-28 | `SlowSidebarTests` (`PHASES_UI_SLOW=1`) and `SidebarTests/dividerStaysWithin240To320`, both switching the detail pane before dragging; failed without the watch (sidebar collapsed), passed with it, 2026-10-29 |
| 2026-10-29 (found by the UI tests) | A long image folder name squeezed Settings' Choose… button to a 16 pt sliver: the name's `.layoutPriority(1)` takes its full width first | `.fixedSize()` on Choose… | `AppearanceTests/imageFolderNameScreenshot` (button at least 60 pt); failed on the old build at 16 pt, passed on the fix, 2026-10-29 |
| 2026-11-07 (draft 48, issue #29) | An app going full screen, or a new desktop in Mission Control, paused Phases as if a wallpaper had been picked `[Q-new-space-copies-entry]` | A new store entry counts only when set later than everything in the earlier reading `[D-outside-change-rule]` | `OutsideChangeRuleTests/newSpaceCopyingTheDisplayDoesNotCount` (unit test); failed on the old rule, passed on the fix, 2026-11-07. The watcher's wiring to the rule isn't tested; hands-on check: full screen and a new desktop don't pause, a pick on a fresh desktop does (*verified* 2026-11-07 by the author, draft 48 build) |
| 2026-11-07 (draft 49, issue #30) | Opening the window while paused by an outside change drew everything shifted up: the banner above the window, the branding panel under the traffic lights `[Q-fixed-size-text-rigid-split]` | No `.fixedSize` on the banner's reason text | `PauseBannerTests/windowOpenedWhilePausedByOutsideChangeStartsBelowTheToolbar` (700 × 600 pt window, `[D-test-paused-by-outside-change]`); failed on the old build (both checks; one element 93.5 pt above the window's top), passed on the fix, 2026-11-07 |
| 2026-11-27 (draft 64, issue #43, Sandbox check 2) | With an Aerial on one display and a still picked on the other, Quit restored `DefaultDesktop.heic` over the Aerial instead of leaving it alone: the display was read as a still image `[Q-store-kind-lastset]`. A first fix showed a second case: an Aerial picked on one display made the other display, showing a still, read as a system wallpaper | Decide each display's kind by its own store entries (Space defaults only as a fallback), taking the latest `LastSet`, not `LastUse` | `SystemWallpaperCheckTests/anAerialPickOutranksOlderStillsUsedSince` and `anotherDisplaysPickInTheSpaceDefaultDoesNotDecide` (unit tests); each failed with its part of the fix taken out, passed with it, 2026-11-27 (Claude). Hands-on: TESTING.md "Sandbox checks" 2, both ways round |
