# `[X-cancel-keys]` A default Cancel that still answers Escape and ⌘.

Listed in [EXPERIMENTS.md](../EXPERIMENTS.md) "Other investigations".

- **Question:** in a SwiftUI alert on macOS, which construction makes
  Cancel the default button (Return) while Escape and ⌘. still cancel
  `[D-cancel-keys]`?
- **When, on what:** from 2026-11-28, macOS 27.2. Each candidate is
  built into Phases on the branch and checked by an interface test that
  opens Settings › About › Clear… in UI test mode and presses each key.
- **Branch:** `fix/cancel-keys` (the fix and its experiment share it), archived as tag `archive/fix/cancel-keys`; the fix landed on `main` (draft 67).
- **Outcome:** (b2) works: `NSAlert` with Cancel on Return plus a key monitor for Escape and ⌘. (runs 4 and 5). Neither a SwiftUI alert nor a plain `NSAlert` can do all three (runs 1–3). Promoted to `[Q-one-key-per-button]`. *Then* (2026-11-28, before merging): the author rejected a default Cancel on the Mac's button rules; draft 67 makes Clear Cache the default, a plain `NSAlert` with no monitor, and the quirk was demoted back into this record ("Retired before merging").
- **Findings:** `[L-one-key-per-button]`.

## What started it

Draft 65's Clear… confirmation `[D-cache-in-about]` had
`Button("Cancel", role: .cancel)` with `.keyboardShortcut(.defaultAction)`.
In the installed build, Return cancelled (as the spec asks), but Escape
and ⌘. only beeped (*observed* by the author, 2026-11-28).

*Hypothesis* (Claude, from *recalled* SwiftUI behavior): a SwiftUI
button carries one keyboard shortcut. The cancel role gives Cancel
Escape (and AppKit treats ⌘. as Escape); the explicit `.defaultAction`
replaced it with Return, leaving nothing for Escape.

## Candidates

- **(a)** Clear with `role: .destructive`, Cancel with `role: .cancel`
  and no shortcut of its own. Unknown: whether Clear still becomes the
  default (Return) on macOS.
- **(b)** AppKit's `NSAlert` directly, Cancel first. AppKit gives the
  first button Return and a button titled "Cancel" Escape (*recalled*);
  unknown whether one button gets both.

## Runs

The test: `CancelKeysTests` (UITests), four tests, each launching Phases
in UI test mode with three 1 MB placeholders in the test photo cache
`[D-test-photo-cache-files]`, opening Settings › About › Clear…, and
pressing Escape, ⌘., or Return, or clicking Clear. It also prints the
alert's AX `AXDefaultButton` and `AXCancelButton`.

Along the way (*observed*, 2026-11-28): the alert is an `AXSheet` on the
Phases window, its buttons named by AX description ("Cancel", "Clear"),
not title; `AXScrollToVisible` on the Clear… button didn't scroll the
Settings form, and a wheel scroll with positive lines did.

### Run 1: draft 65 as merged (baseline), 2026-11-28

`Button("Clear")` with no role, then `Button("Cancel", role: .cancel)`
with `.keyboardShortcut(.defaultAction)`.

- AX: default button Cancel, cancel button none.
- Escape: failed (the alert stayed). ⌘.: failed. Return: cancelled,
  passed. Clear: cleared, passed.
- *Verified* by Claude, 2026-11-28: matches the author's report, and
  supports the hypothesis: the alert has no cancel button at all.

### Run 2: candidate (a), 2026-11-28

`Button("Clear", role: .destructive)`, then `Button("Cancel", role:
.cancel)` with no shortcut.

- AX: default button none, cancel button Cancel.
- Escape: cancelled, passed. ⌘.: cancelled, passed. Return: nothing
  (the alert stayed), failed. Clear: cleared, passed.
- *Verified* by Claude, 2026-11-28. So ⌘. follows the alert's cancel
  button, and a destructive Clear isn't the default; but nothing is, so
  (a) can't make Cancel the default. Rejected for `[D-cache-in-about]`.

### Run 3: candidate (b), `NSAlert` as a sheet, Cancel first, 2026-11-28

`addButton("Cancel")` then `addButton("Clear")` (destructive),
`beginSheetModal`. (A first build failed: a compiler crash on an
assignment to a shadowed `if let`, Claude's slip, not part of the
question; that run retested run 2's build and isn't counted.)

- AX: default button none, cancel button none (NSAlert doesn't report
  them).
- Escape: cancelled, passed. ⌘.: cancelled, passed. Return: nothing,
  failed. Clear: cleared, passed.
- *Verified* by Claude, 2026-11-28: NSAlert gives a button titled
  "Cancel" Escape even when it's first, in place of Return. One button,
  one key equivalent, here too.

Next, (b2): Cancel takes Return (`keyEquivalent = "\r"`, so it's the
blue default), and a local key monitor, only while this alert is up,
sends Escape and ⌘. to Cancel.

### Run 4: candidate (b2), 2026-11-28

`NSAlert` sheet; Cancel first with `keyEquivalent = "\r"`, Clear
destructive with none; a local `keyDown` monitor, scoped to the alert's
window and removed when it ends, clicks Cancel on Escape or ⌘..

- Escape, ⌘., Return: each cancelled. Clear: cleared. All four passed.
- *Verified* by Claude, 2026-11-28.

### Run 5: control, (b2) with the monitor disabled, 2026-11-28

The monitor's guard forced false, Escape and ⌘. tests only.

- Escape: failed. ⌘.: failed. So the monitor is what makes them work;
  with Return on Cancel, nothing else answers them.
- *Verified* by Claude, 2026-11-28. The code was then put back to run 4's.

## Retired before merging: draft 67, 2026-11-28

The author reviewed run 4's dialog hands-on and rejected the layout, not
the keys: Cancel first and default (blue) with a red Clear at the right
breaks the Mac's button rules (action at the right as the default,
Cancel immediately to its left), and red on a harmless action read as
danger it doesn't carry (author, 2026-11-28). Draft 67 makes **Clear
Cache** the rightmost default, Cancel to its left, no red
`[D-cache-in-about]`. That's a plain `NSAlert`, which gives Cancel
Escape and ⌘. by itself (run 3), so the key monitor went, and the
quirk entry below no longer shaped code. It's moved here word for word
from ERRATA.md, where it had been added on this branch only (it never
reached `main`).

- `[Q-one-key-per-button]` **An alert button answers one key, so a
  default Cancel loses Escape and ⌘. (SwiftUI and AppKit, macOS 27.2).**
  *Verified* 2026-11-28 by Claude with `CancelKeysTests`
  (`[X-cancel-keys]` runs 1–5):
  - SwiftUI: `.keyboardShortcut(.defaultAction)` on a `.cancel` button
    gives it Return in place of Escape; the alert then has no cancel
    button, and Escape and ⌘. beep (found by the author on draft 65's
    Clear…). Without that shortcut, a `.destructive` Clear isn't the
    default, but nothing is: Return does nothing.
  - AppKit: `NSAlert` gives a button titled "Cancel" Escape even when
    it's the first button, in place of Return.
  - ⌘. follows whatever button holds Escape.
  - *How Phases routes around it* `[D-cancel-keys]`: the Clear…
    confirmation is an `NSAlert` sheet whose Cancel takes Return
    (`keyEquivalent = "\r"`), plus a local key monitor, scoped to the
    alert's window and removed when it ends, that clicks Cancel on
    Escape or ⌘. (`ClearCacheConfirmation`). Without the monitor, Escape
    and ⌘. fail again (run 5). Dialogs whose Cancel isn't the default
    keep the plain `.cancel` role, which answers both.

Draft 67's checks are in run 6.

### Run 6: draft 67, 2026-11-28

`NSAlert` sheet; **Clear Cache** added first (rightmost, default),
**Cancel** second; no destructive marking, no key equivalents set, no
monitor. `CancelKeysTests`, all six tests (12 cases), build 67.

- Clear…: Escape and ⌘. cancelled; Return and a click on Clear Cache
  cleared. The other four dialogs: Escape and ⌘. cancelled. All passed.
- *Verified* by Claude, 2026-11-28: as run 3 predicted, NSAlert gives
  the "Cancel" button Escape and ⌘. by itself when it isn't the default.
