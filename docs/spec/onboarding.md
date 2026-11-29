# Phases spec: Onboarding

Part of the Phases specification. [SPEC.md](../SPEC.md) is its front
page: the draft number, the "Design decisions" rules, and the list of
spec files.

What's here: what a new user sees the first time they use Phases: the
welcome sheet and the menu bar tip shown the first time the window
closes. The empty image grid's buttons, also part of getting started,
are in [phase-editor.md](phase-editor.md) `[D-empty-grid-add]`.

## Onboarding

Draft 69 (author, 2026-11-29, branch `feature/first-run-onboarding`).

- `[D-onboarding-light]` **Onboarding is light: one sheet, one tip,
  and empty states that do the work.** No multi-page tours, no coach
  marks pointing around the window.
  - *Why:* the author dislikes such tours as a user (2026-11-29), and
    people click through them without reading (*recalled*, Claude). A
    new user needs exactly one thing to get started, an image source
    `[D-starter-phases]`; the empty grid offers it where it's needed
    `[D-empty-grid-add]`, so it still works for someone who closed the
    sheet without reading it.

### Welcome sheet

- `[D-welcome-sheet]` **The first launch shows a welcome sheet on the
  Phases window.** The window opens as `[D-first-launch-shows-window]`
  says, and the sheet appears on it at once. Only on a first launch, as
  that decision defines it: someone updating Phases never sees it.
  - It's a sheet on the one window `[D-one-window]`, not a window of its
    own.
  - Mock-up: `docs/images/mockups/welcome-sheet-v2.png` (from its
    script beside it; the app icon in it is a placeholder until the new
    artwork arrives).
  - **Top to bottom, centered:**
    1. The close button `[D-welcome-close]`, in the sheet's top-left
       corner (not centered).
    2. The app icon, about 80 pt.
    3. **Welcome to Phases**, bold, about 22 pt.
    4. The tagline, "Wallpaper for every phase of your day", secondary.
    5. Three rows, each a symbol in the accent color on the left and a
       bold title over a line or two of secondary text:
       - `sun.horizon` · **Your day, in phases** · "Morning, Afternoon
         and Evening are ready to go. Rename them, change their times,
         start at dawn or dusk, add or remove phases."
       - `photo.on.rectangle.angled` · **Add your images** · "Choose a
         Photos album or a folder of files on your Mac, then pick images
         for each phase. Your wallpaper won't change until you do."
       - Phases' menu bar icon `[D-menubar-icon]` between two thin
         horizontal lines, like a slice of the menu bar · **Lives in the
         menu bar** · "Close this window and Phases keeps working. Find
         it in the menu bar, or open Phases from Finder or Spotlight."
    6. A divider, then one line: the **Launch at Login** checkbox
       `[D-welcome-login]` on the left, with "You can change this later
       in Settings." under it in small secondary text; **Open Settings**
       on the right.
  - The row text is the author's (2026-11-29). The rows name what a new
    user would otherwise trip over: nothing happens without images, and
    closing the window doesn't quit.
  - `[D-welcome-open-settings]` **Open Settings is the default button**
    (Return). It closes the sheet and selects Settings in the sidebar,
    where Image Sources is the first section after the pause switch
    `[D-settings-order]`.
    - *Why not "Get Started":* it's vague. "Open Settings" says what
      happens next and takes the user to the step they need (author,
      2026-11-29).
  - **Accessibility:** the three rows each read as one element (title,
    then text). The decorative menu bar slice is labeled "Phases menu
    bar icon". Initial focus is on Open Settings; with Full Keyboard
    Access, Tab reaches the checkbox and the close button.
  - **Text sizes:** the sheet uses system text styles and grows with
    them; at the largest sizes the rows scroll rather
    than push the buttons off the sheet.
- `[D-welcome-close]` **The sheet also closes with a close button,
  Escape, or ⌘. (Command-period),** leaving the selection where it was
  (the first phase). The close button is the SF Symbol
  `xmark.circle.fill`, secondary color, in the top-left corner, with the
  accessibility label "Close".
  - *Why:* the sheet has no Cancel button, so `[D-cancel-keys]` alone
    wouldn't cover it, but a sheet that ignores Escape and ⌘. is broken
    on the Mac (author, 2026-11-29). The close button makes the way out
    visible; top-left is where the Mac puts a window's close button.
  - None of the three is a Cancel: the Launch at Login checkbox still
    applies `[D-welcome-login]`.
- `[D-welcome-login]` **The Launch at Login checkbox, off by default.
  Ticking it is consent** `[D-login-consent]`: when the sheet closes,
  however it closes, Phases registers itself as a Login Item, with no
  second confirmation.
  - *Why no confirmation:* `[D-login-consent]` is about the user's
    choice, and an unticked checkbox, ticked by the user, beside a line
    saying it can be changed later, is that choice (author, 2026-11-29).
    The confirmation exists for the Settings switch, where turning it on
    could be a stray click.
  - *Why "Launch at Login":* the same words as the Settings switch, so
    the user can find it again (author, 2026-11-29).
  - It's applied when the sheet closes, not when ticked, so unticking
    before closing does nothing.
  - If macOS needs approval or registration fails, Settings shows the
    usual approval or error line `[D-login-consent]`; Open Settings
    takes the user straight there.
- **Showing it again:** not in this draft (open question for the
  author: a Help menu item "Welcome to Phases"?).

### First close: the menu bar tip

- `[D-first-close-tip]` **The first time the Phases window closes after
  a first launch, a popover points at Phases' menu bar icon:**
  - **Text:** **Phases is still running** (bold), then "Click here to
    open Phases, change your wallpaper now, or pause it."
  - It's anchored to the menu bar icon, arrow pointing up at it.
  - It goes away on the next click anywhere, including on the icon
    (which then opens the menu as usual), or after 15 seconds.
  - **Once per user, ever.** Phases records that it was shown. Only a
    user whose first launch was on draft 69 or later sees it: someone
    updating Phases already knows where it lives.
  - "Closes" means the window closing by any route: the close button,
    ⌘W, or **Keep in Menu Bar** in the quit alert `[D-quit-confirm]`.
    Minimizing doesn't count `[D-dock-while-open]`. Quitting doesn't
    count, so the tip waits for the first close after a later launch
    that opens the window.
  - **When the icon can't be seen** (the menu bar is hidden, or the icon
    is hidden behind the camera housing or by the user), the tip is
    skipped and counts as shown. *Hypothesis:* Phases can tell whether
    its icon is on screen; to check when it's built.
  - It doesn't take focus: closing the window still hands focus to the
    current Space's app `[D-close-stays-here]`.
  - *Why:* a menu bar app that vanishes when its window closes looks like
    it quit, and the menu bar icon is easy to miss (author, 2026-11-29;
    the same worry as GitHub issue #14 `[D-first-launch-shows-window]`).
  - *How:* the menu bar icon is a SwiftUI `MenuBarExtra`, which offers
    no way to anchor a popover to it. *Hypothesis:* the icon's own
    window can be found through AppKit and used as the anchor; if
    macOS fights it, the workaround goes in ERRATA.md.
