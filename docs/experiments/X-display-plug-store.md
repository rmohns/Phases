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
  *observed* by the author, no GitHub issue yet.)
- **When, on what:** from 2026-12-16, macOS 27.2.1; the author's displays
  (LG Ultrawide, Cinema HD, and the built-in). Debug build of
  `experiment/display-plug-store`, cut from `main` at `3d2cc13`
  (draft 76, which includes `[D-sync-spaces]`).
- **Branch:** `experiment/display-plug-store` (archive tag to come).
- **Outcome:** in progress.
- **Findings:** none yet.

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

(none yet)
