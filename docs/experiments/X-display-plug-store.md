# `[X-display-plug-store]` A display plugged or unplugged read as an outside change

Part of "Other investigations" in [EXPERIMENTS.md](../EXPERIMENTS.md), the index of
experiments. The group's introduction there applies to this record too;
copied here so the record reads on its own:

> Until 2026-11-09 this section was called "Open questions"; most of what
> it held has since been answered. What's still open is under "Still
> open" at its end.

- **Question:** what does macOS write to the wallpaper store when a
  display connects or disconnects, and which part of it does
  `[D-outside-change-rule]` count as a pick? (Long-standing bug: plugging
  or unplugging a display pauses Phases with the outside-change notice,
  *observed* by the author; GitHub issue #59, opened 2026-12-16.)
- **When, on what:** from 2026-12-16, macOS 27.2.1; the author's displays
  (LG Ultrawide, Cinema HD, and the built-in). Debug build of
  `experiment/display-plug-store`, cut from `main` at `3d2cc13`
  (draft 76, which includes `[D-sync-spaces]`).
- **Branch:** `experiment/display-plug-store` (tag
  `archive/experiment/display-plug-store`); the fix,
  `fix/display-plug-pause` (tag `archive/fix/display-plug-pause`),
  GitHub issue #59.
- **Outcome:** run 1 answered it: none of the four hypotheses. On
  unplug macOS swaps the remaining entries back to older saved values,
  `LastSet` going *backward*; on replug it swaps them forward again, and
  the forward swap reads as a pick. Promoted to
  `[Q-display-plug-swaps-entries]` (2026-12-16), with the fix in draft 77
  (`[D-outside-change-rule]`, `[D-screen-change-catch-up]`) on branch
  `fix/display-plug-pause`. Run 3 checked the fix: no pause, and the
  Cinema caught up (2026-12-16).
- **Findings:** `[L-display-plug-swaps-entries]`.

## Hypotheses going in

Claude, 2026-12-16, from reading the code and the store; none tested.

1. **New entries stamped "now".** A connecting display gets store entries
   whose `LastSet` is the current time rather than a copy of an old one,
   so they pass the "set later than anything in the earlier reading" test
   from `[Q-new-space-copies-entry]` (`OutsideChangeRule.swift`).
   - Weak support (*observed* 2026-12-16 in a read-only reading of the
     store): many per-Space entries have `LastSet` and `LastUse` about
     6 ms apart. *Correction, same day:* `[X-new-space-pauses]` saw the
     same pattern on 2026-11-07 and left it unexplained; it may be
     Phases' own sets, so it supports this hypothesis no more than any
     other.
2. **Spaces moving on unplug.** When a display goes, macOS moves its
   Spaces to a remaining display, which would add per-display entries
   for that display, possibly stamped "now". *Observed* once: Space
   `7BDB3B2B` has an entry for `FF407E21` last set 2026-12-15 19:30 and
   one for `37D8832A` last set 2026-12-16 15:45. Not lined up with a plug.
3. **macOS sets its own image first.** On connect macOS puts up the
   display's remembered (or default) wallpaper, writing the store with a
   file Phases didn't just set, or a system wallpaper, which `isOwn`
   never matches.
4. **Phases' own set goes unnoted.** `noteOwnSet` returns silently when
   `screen.displayUUID` is nil, which could happen mid-reconfiguration;
   the write that follows then counts.

## Setup

- **Instrumentation** (diagnostics on, `[D-diagnostics-switch]`):
  - category `store`: for every store write, a `diff:` line (entry counts,
    how many outside changes the rule found, the newest `LastSet` in the
    earlier reading, and the screens with their UUIDs), then one line per
    entry added, removed, or changed (image or system, file name,
    `LastSet`), then the own-set list with ages. `LastUse`-only writes
    show as a `diff:` line with no entry lines. A
    `phases-set NOT NOTED` line tests hypothesis 4.
  - category `screens`: each `didChangeScreenParametersNotification`,
    with the screens and UUIDs at that moment.
  - The existing `outside change on …` line marks each false pause.
- **Store snapshots:** `tools/snapshot-store.sh` copies `Index.plist`
  (read only) each time its modification time changes, checking every
  0.1 s, into `~/Library/Logs/PhasesExperiments/X-display-plug-store/`
  with `events.log`. Outside the project because the store names the
  author's photo paths.
- **Runner:** `tools/display-plug-run.sh` turns diagnostics on, quits the
  installed Phases, starts the snapshots, launches the newest Debug build, takes typed notes (time-stamped into `events.log`), and
  on a blank Return stops everything, saves the diagnostics log next to the
  snapshots, turns diagnostics off, and reopens the installed Phases.

## Procedure

The author does the plugging; nothing drives the mouse or keyboard.
Phases resumed (not paused) before each step, and at least 15 s between
steps so each write stands alone. Note the clock time of each plug.

1. Unplug one external display. Note whether Phases paused.
2. Resume if paused. Plug it back in. Note whether Phases paused.
3. Repeat 1–2 once more.
4. If the setup allows, the same with the second external display.

## Runs

### Run 1, 2026-12-16 11:56–11:58 local (16:56–16:58 UTC)

Run by the author with `tools/display-plug-run.sh`, Debug build
`4545244`; read by Claude from `diagnostics.log` and `events.log` in
`~/Library/Logs/PhasesExperiments/X-display-plug-store/run-20261216-115649/`
(18 store snapshots kept there). Displays: LG Ultrawide
(`FF407E21`, display 2) and Cinema HD (`8B2A22B6`, display 3); the
built-in wasn't in use. The author's notes are typed after each step, so
they trail the log by 10–30 s.

- **Launch (11:56:53):** Phases set both displays; the store writes that
  followed matched the own-set list (0.2–0.3 s old) and didn't count.
  *Verified* (log).
- **Cinema HD unplugged (11:57:02), replugged (11:57:35):** two and two
  store writes, **no entry changed** (only `LastUse`, which the reader
  doesn't keep); no outside change. Author's note: the LG's resolution
  changed to a remembered one and back. *Verified* (log).
- **LG unplugged (11:57:56):** six store writes within 1.4 s, entry count
  unchanged at 1168, nothing added or removed. Three keys were rewritten
  to **older** values, with older `LastSet` times (*verified*, log):
  - `space/7BDB3B2B/default`: Phases' 16:56:53 image → an image last set
    2026-11-10.
  - `display/8B2A22B6` (the Cinema, still connected): Phases' 16:56:53
    image → one last set 2026-12-09.
  - `space/D37B581D/default`: 2026-12-10 → 2026-12-09.
  - `space//default` (a Space with an empty ID): 2026-10-30 → 2026-10-03.
  - The rule skips a `LastSet` that moved backward, so no pause, but the
    watcher's last reading now holds the old values.
- **LG replugged (11:58:16):** seven store writes within 1.5 s. The same
  keys swapped back to exactly the values they held before the unplug,
  `LastSet` included (16:56:53, 2026-12-10, 2026-10-30). Each is later
  than the swapped-in value the watcher last saw, so the rule counted four
  outside changes across three writes: "all displays" twice (from the
  `default` entries), and the Cinema once. Phases paused. *Verified*
  (log). `space//default` flipped back and forth twice more within
  0.3 s.
- **What the hypotheses predicted, and what happened:**
  1. "now" stamps: no. No `LastSet` was the current time; every value
     was one seen before.
  2. new entries on Space moves: no. Nothing added or removed.
  3. macOS sets its own image: partly. It brings back saved entries,
     but they're old sets (Phases' own, in the replug case), not a fresh
     set.
  4. own set not noted: no `NOT NOTED` line; Phases set nothing during
     the plugs.
- **Not checked** (at first): whether the Cinema actually *showed* the 2026-12-09
  image between the LG unplug and replug.
  - *Added 2026-12-16:* it did. "The cinema display did switch to old
    wallpaper" (*observed* by the author, asked after the run). So the
    swap isn't only bookkeeping: macOS puts the old wallpaper on screen,
    and Phases, whose record still named its own image, left it there. Its cover had been removed at
  the Cinema's own unplug (11:57:03) and not put back at its replug, and
  the Space catch-up check at 11:58:16 read `desktopImageURL`, which
  `[Q-wallpaper-store]` says can't be trusted. *Hypothesis:* macOS keeps
  wallpaper per display arrangement and puts the old arrangement's back.
- **Not checked:** the built-in display, a cold plug of a display the
  store has never seen, and a plug while a Space other than the one the
  run started on is showing.

### Run 2, 2026-12-16 12:32–12:33 local (17:32–17:33 UTC): meant as the fix's check, ran the old build

Run by the author with `tools/display-plug-run.sh`, meant to check draft
77 (`be4ad58`); read by Claude from
`run-20261216-123237/`. LG Ultrawide unplugged about 12:32:49 and
replugged about 12:33:04.

- **It ran the old build.** `run.txt` names `1797440038320-D2D534F2`,
  run 1's build (build number 76); the log says `newestOld=` and has no
  "catch-up after display change" line. The runner sorted builds by the
  date of the inner `Phases.app` folder, which keeps an old date; the
  draft 77 build (`1797442132815-E3F7DEB1`, build 77, built 12:28) was
  passed over. *Verified* (the folders, `CFBundleVersion`, the log).
  Fixed the same day: the runner picks the newest folder by name (a
  millisecond timestamp) and prints the build number.
- **So it's a second reproduction on the old build** (*verified*, log):
  the same four keys as run 1 (`space/7BDB3B2B/default`,
  `display/8B2A22B6`, `space/D37B581D/default`, `space//default`)
  swapped to the same older values on unplug, within 0.9 s of the
  display change, and back on replug, within 1.3 s. On replug two keys
  also flipped old → new → old → new over 0.3 s. The old rule found six
  outside changes in five writes and paused Phases.
- **What draft 77's rule would have done** (*checked by reading* the
  logged values against the rule, not run): the newest "last set" seen
  was 17:32:39.378 (Phases' launch set); no value written during the
  plugs was later, so nothing would count.
- The log's `diff <private>` lines: the entry's kind (added, removed,
  changed) was logged without `privacy: .public` and redacted. Fixed the
  same day.

### Run 3, 2026-12-16 12:35–12:36 local (17:35–17:36 UTC): draft 77's check, passed

Run by the author with `tools/display-plug-run.sh`, build 77
(`1797442461858-AAEF9182`, `be4ad58` plus the logging fix); read by
Claude from `run-20261216-123523/`. Phases not paused at the start. LG
Ultrawide unplugged about 12:35:38.9, replugged about 12:35:50.4.

- **No outside change** at any store write: every `diff:` line says
  `outside=0`, and Phases didn't pause (*verified*, log). The unplug
  swapped the same keys as runs 1 and 2 to the same older values; the
  replug swapped them forward, with the same flipping, and none was later
  than the newest time seen (17:35:25.390, then 17:35:43.493 after the
  catch-up's set).
- **The catch-up ran and fixed the Cinema** (*verified*, log):
  "catch-up after display change" at 12:35:42.161, 3.0 s after the last
  screen change (12:35:39.149). `desktopImageURL` for the Cinema reported
  `Ergo Proxy Re-L wallhaven-eo71eo.jpg`, not Phases' image, so Phases
  set its image there (cover made, `phases-set` at 12:35:43.330). Its
  store write was recognised as Phases' own. The Cinema returned to
  Phases' image (*observed* by the author, visual check, 2026-12-16).
- **The Cinema reported the LG's Space's image.** Ergo Proxy is what the
  unplug swapped into `space/7BDB3B2B/default` (the LG's Space), not the
  Cinema's own `display/8B2A22B6` entry (which got Peter Lik), and the
  catch-up's set landed in a new-looking entry, `space/7BDB3B2B/8B2A22B6`.
  So after the unplug the Cinema was showing the LG's Space
  (*inferred* from the log; it fits macOS moving a removed display's
  Spaces to a remaining one, hypothesis 2's mechanism, though not its
  store prediction).
- **After the replug** two catch-ups ran (12:35:53.966 and 12:35:58.099,
  a second screen change at 12:35:55.061 restarting the wait); both found
  both displays already showing Phases' images and left them alone
  (*verified*, log).
- **Conclusion:** draft 77 fixes both bugs on this setup. Not covered:
  the built-in display, unplugging the Cinema with the LG kept (it swapped
  nothing in run 1), Keep all Spaces in sync turned off, and a plug while
  paused.
