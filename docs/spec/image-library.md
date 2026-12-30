# Phases spec: Image library

Part of the Phases specification. [SPEC.md](../SPEC.md) is its front
page: the draft number, the "Design decisions" rules, and the list of
spec files.

What's here: image sources (folders and Photos albums), library order,
the image grid, and how images are named and found again. Photos albums
in detail: [photos.md](photos.md).

## Image library

- `[D-image-sources]` **The library is a list of image sources.** A
  source is a folder, chosen with a standard folder picker, or (from
  draft 54) a Photos album or folder of albums `[D-photos-sources]`. The
  rules in this section are written for folders; "Photos albums" below
  (since the split into files, [photos.md](photos.md)) says where albums
  differ.
  - Settings shows the sources in an **Image Sources** list. Each row has
    two lines:
    - The folder's name, with its own **Include subfolders** switch at
      the end of the line.
    - Its location, a bullet, and how many images it has, in secondary
      text: `~/Pictures/Desktop Pictures • 77 images`
      (`[D-source-location]`). A long location truncates in the middle;
      the count never does. The full location is in a tooltip.
    - *Why:* two lines instead of three keeps the list compact (author,
      2026-11-12). The cost is that a long location shows less of
      itself, hence the truncation rule and the tooltip.
    - A source that can't be opened shows what's wrong ("Not found",
      "No permission", …) and **Locate…** in place of the count (see "A
      source that can't be opened" below, `[D-source-problems]`).
    - A source with items Phases may not read shows how many after the
      count: `~/Pictures/Walls • 77 images • 2 can't be read`
      `[D-refused-shown]`.
  - **Adding, removing, and the context menu.**
    - **+** adds a folder and **−** removes the selected one. They follow
      `[D-sidebar-footer-style]`: each button is a 24 × 23 pt cell and
      the whole cell is clickable, with a divider between them.
    - **Dragging folders** from Finder onto the list adds them, the
      standard Mac way to fill a list (author, 2026-11-12). Each folder
      is added as + would add it. Files and anything else that isn't a
      folder are ignored.
    - **A context menu** on each row: **Show in Finder**, **Locate…**,
      then **Remove**, with a separator above Remove to keep the
      destructive item a little further from the pointer (author,
      2026-11-12). Locate… appears only for a source that can't be
      opened; one that's found has nothing to locate (author,
      2026-11-12). Show in Finder is only for sources in the file
      system (folders). A Photos source gets Remove only
      `[D-photos-sources]`. Remove asks first, as − does. Control-click and
      right-click work on any row, selected or not, as they do in the
      phase list `[D-phase-actions]` (author, 2026-11-12).
  - `[D-empty-sources-add]` **With no sources, the Image Sources box
    offers to add one** (draft 72, `[D-onboarding-light]`). In place of
    the empty list and its + / − bar, the box holds the same prompt as
    the empty grid `[D-empty-grid-add]`: the symbol, **No Images Yet**,
    "Add one or more Photos albums or folders, then pick images for each
    phase." `[D-setup-says-several]`, and
    **Add Photos Album…** and **Add Folder…** side by side, then "Or drag
    folders here." in secondary text `[D-settings-help-size]` under the
    buttons (small text through draft 78).
    - The buttons do what the + menu's items do `[D-photos-sources]`.
      The box then shows the list with the new source selected, and the
      + / − bar under it, as usual.
    - Dropping folders on the box adds them, as dropping them on the
      list does.
    - Without a Photos library (UI test mode without the fake one
      `[D-fake-photos]`), only Add Folder… shows, as in the grid.
    - **One view draws the prompt in both places,** the grid and
      Settings, so the two can't drift apart (author, 2026-11-30). Only
      the drag line is Settings' own: the grid takes no drops.
    - *Why:* Open Settings on the welcome sheet `[D-welcome-open-settings]`
      lands just above this box, and adding a source is the one step a
      new user needs. The line of secondary text it replaces, "No image
      sources. Add one with +, or drag folders here." (drafts up to 71),
      was easy to miss (author, 2026-11-30).
  - **The list is one Tab stop,** like the image grid
    `[D-grid-one-tab-stop]`: Tab moves into it and the next Tab moves
    past it. Up and down arrows move the selection, and ⌫ removes the
    selected source (asking first, as − does). The Include subfolders
    switches are reached by clicking, or through the selected row's
    accessibility actions, not by Tab.
    - *Why:* in testing, Tab moved into the list and never left it
      (author, 2026-11-12).
  - **The sources' order is the library's order,** for the grid and for
    In order. A new source goes at the end. **Dragging rows** up and
    down reorders them, the standard Mac way (author, 2026-11-12).
    - The order belongs to the user. Nothing may assume a source's place
      is fixed: the order is stored as its own list, source IDs say
      nothing about position, and saved selections don't depend on where
      a source sits. Reordering changes which image comes next In order,
      because In order follows library order.
  - Adding a folder that's already a source (the same folder on disk,
    however it was reached) selects the existing row instead of adding a
    second.
  - A folder inside another source is allowed. If that other source
    includes subfolders, its images are listed twice, once per source.
    That's accepted, as two links to one image already are
    `[D-follow-links]`.
  - Removing a source asks first when any phase uses its images, naming
    how many phases. Their selections of its images then show as missing
    (see the last bullet of this section). Adding the folder again later
    makes a new source, so they stay missing.
  - `[D-undo-remove-source]` **Removing a source can be undone** with
    Edit › Undo Remove “<name>” (⌘Z), however it was removed: −, ⌫, or
    the context menu, by mouse or keyboard. Undo puts back the same
    source (same ID, bookmark, location, Include subfolders) at its old
    place in the list, so every phase's selections of its images come
    back. Redo removes it again.
    - Scope: the window's undo, one step per removal, no history beyond
      what Edit › Undo already keeps. Undo follows keyboard focus, so
      after a removal, typing in a text field puts that typing first in
      line for ⌘Z (standard Mac behavior, *recalled*; author accepts it,
      2026-11-12).
    - *Why:* the removal warning only appears when a phase uses the
      source, so undo is the safety net for the rest (author,
      2026-11-12). The warning stays.
  - *Why:* the author wants several sources at once, such as two Photos
    albums and three folders (2026-11-12, issue #33). Folders come first,
    in their own change, because they need no new permissions and the
    existing UI tests can cover them.
- **Include subfolders** (per source, off by default). When on, the folder is
  scanned recursively, skipping hidden folders and packages (app bundles, Photos
  libraries, etc.).
  - *Verified* 2026-11-04; the record is under "Record for "Include subfolders""
    at the end of this file.
- Supported formats: JPEG, PNG, HEIC, TIFF.
- `[D-follow-links]` **Symlinks and Finder aliases count as what they point
  to,** for images and for folders.
  - A link or alias to an image is listed under its own name, in the
    folder that holds it: `_link.png`, or `Winter/_link.png`.
  - A link or alias to a folder counts as a subfolder, even though the file
    system says it's something else (author, 2026-11-04). Phases follows it
    only when Include subfolders is on, and lists its images under the
    link's name, e.g. `Linked/snow.jpg` `[D-source-names]`.
  - The other subfolder rules apply to what a link points to: hidden
    links, and links to hidden folders or packages, are skipped.
  - Broken links and aliases, and ones pointing at anything other than a
    supported image or a folder, are skipped like any other unsupported
    file.
  - A link to something macOS protects (Desktop, Documents, Downloads,
    iCloud Drive, network or removable drives) may make macOS ask for
    permission the first time (*recalled*, not tested with Phases). If
    access is refused, that item is skipped, and the source's Settings row
    says so `[D-refused-shown]` (draft 75; until then it was skipped
    silently, and whether to show it was open, issue #20).
  - In the sandbox (draft 58), a link or alias pointing outside the source
    folder is refused the same way, and the diagnostics log names it
    `[D-links-outside-refused]`.
  - Two links to the same image list it twice, once under each name.
    That's accepted (author, 2026-11-04).
  - *Why:* until draft 35 the scan skipped every symlink and alias, so
    images and folders reached that way never appeared (issue #17;
    *verified* 2026-11-04 by Claude with a test folder: symlinks report
    the type `public.symlink`, aliases `com.apple.alias-file`, and the
    scan didn't descend into a symlinked folder).
  - *Verified* 2026-11-04 by the author, draft 35 build, on the real
    wallpaper folder with Finder aliases: "seems to be working fine."
    Symlinks and loops are covered by the unit tests, not checked by
    hand.
- `[D-scan-each-folder-once]` **Each folder is scanned at most once,**
  identified by where it really is, not the path that reached it. This
  includes the chosen folder itself, so a link back to it, or to a folder
  above it, adds nothing, and the scan always ends.
  - When a folder can be reached both directly and through a link, the
    direct path names it (author, 2026-11-04).
  - When only links reach it, the first one in display order names it
    (top-level first, then Finder sort order).
  - *Why:* following links makes loops possible (a folder linked to itself,
    or A → B → A). Without this rule the scan would never end, or would
    list one folder's images over and over.
- `[D-source-names]` **A saved image is named by its source and its path
  within that source,** e.g. source `K3F9`, image `Winter/snow.jpg`.
  - The source part is an ID Phases makes when the source is added. It's
    not a path, so moving or renaming the folder, or a different home
    folder, doesn't change it.
  - The image part is the path relative to the source's folder, so
    top-level selections stay valid when subfolders are turned on.
    Turning subfolders off makes subfolder images show as missing rather
    than silently dropping them.
  - Saved names hold no path above the source folder (author,
    2026-11-12).
  - Replaces `[D-relative-paths]` (drafts up to 44), which named images
    by their path relative to the one library folder. The image part
    keeps that rule.
  - Settings from draft 44 and earlier aren't converted: the folder has
    to be added again, and phases' old selections show as missing
    (Remove Missing clears them). *Why:* Phases has one user, who can
    reconfigure it easily (author, 2026-11-12). Draft 52 first planned a
    one-time conversion; dropped the same day, before any code shipped.
  - *How* (stored form, not shown to users): `<source ID>:<relative
    path>`. The ID never contains a colon, so the name splits at the
    first one, even when a file name has a colon in it.
- `[D-source-location]` **Each source remembers where its folder is in two
  ways:** a bookmark, which is how Phases finds it, and its location
  relative to the home folder (`~/Pictures/Wallpapers`), shown in Settings
  and used to find it again if the bookmark stops working. A folder
  outside the home folder (another drive) keeps its full path, e.g.
  `/Volumes/Art/Wallpapers`.
  - "Home" is the user's real home folder. A sandboxed app's
    `homeDirectoryForCurrentUser` points into its container instead
    (LEARNINGS.md `[L-sandbox-x0-paths]`).
  - *Why:* nothing saved should depend on the path above the home
    folder (author, 2026-11-12).
- `[D-scoped-bookmarks]` **Source bookmarks are security-scoped,** and
  Phases opens access to a source only while reading from it.
  - *Why:* the author plans to sandbox Phases, where only these bookmarks
    keep access to a folder across launches (*recalled*). They also work
    in an app that isn't sandboxed (*recalled*, to be checked with this
    draft's build). Using them now means the sandbox change doesn't
    rewrite this code. Draft 44 and earlier saved a plain bookmark.
  - *Verified* 2026-11-14; the record is under "Record for `[D-scoped-bookmarks]`"
    at the end of this file.
  - From draft 58 (sandboxed `[D-sandboxed]`), new bookmarks are made
    read-only, to match the read-only folder entitlement
    `[D-sandbox-entitlements]`. Bookmarks saved earlier are kept as they
    are; one that doesn't open in the sandbox shows "Can't open" with
    Locate… `[D-sandbox-settings-move]`.
- **A source that can't be opened** (a drive that isn't connected, a
  folder that was deleted or moved somewhere its bookmark and location
  can't find) shows what's wrong in its Settings row `[D-source-problems]`,
  with a **Locate…** button that picks the folder again and keeps the
  source's ID, so its selections come back. Until then its images count
  as missing.
  - Renaming a folder Phases can still reach updates its row: verified
    2026-11-12 by the author, for a local folder while Phases ran. On a
    file server, a renamed folder showed "Can't open" instead, and
    Locate… brought its phase's selections back (verified, same day).
    The bookmark doesn't follow a rename there (LEARNINGS.md
    `[L-nas-bookmark-rename]`).
- `[D-source-problems]` **A source that can't be opened says why** (draft
  75, GitHub issue #44). The row's short label, in place of the count,
  names the one cause Phases found; a tooltip on it says what happened and
  what to do:

  | Cause | Label | Tooltip |
  |---|---|---|
  | Folder: nothing at its bookmark or saved location | **Not found** | "Phases can't find this folder. It may have been moved, renamed, or deleted, or be on a drive that isn't connected. Use Locate… to choose it again." |
  | Folder: there, but Phases may not read it | **No permission** | "This folder is there, but macOS doesn't let Phases read it. Use Locate… to choose it again, which gives Phases permission." |
  | Photos source, Photos access off | **No Photos access** | "Phases isn't allowed to use Photos. Turn it on in System Settings › Privacy & Security › Photos." |
  | Photos source, album or folder gone | **Not in Photos** | "This album is no longer in Photos. It may have been deleted. Remove it, or add the album again." (folder of albums: "This folder…") |

  - Folders keep **Locate…** for both causes; Photos sources have none, as
    before `[D-photos-sources]`.
  - **How the cause is told:** the folder's bookmark, and failing that
    its saved location, is checked. If either leads to a folder macOS
    refuses to read ("not permitted": `EPERM`/`EACCES`, or a folder
    that's there but can't be listed), the cause is **No permission**;
    otherwise **Not found**. A folder whose own listing is refused during
    a scan, though its bookmark opened, is **No permission** too.
    *Why prefer No permission:* if any route shows the folder exists,
    "not found" would be untrue. Pure, unit-tested (`SourceProblem`).
  - A drive that isn't connected is **Not found**; Phases doesn't mount
    drives to look `[D-source-location]`, and the tooltip names the case.
  - VoiceOver reads the label and the tooltip's text.
  - `[D-problem-info-symbol]` **The label is orange text followed by a
    gray info symbol (`info.circle`), with no warning symbol**, and
    hovering over either shows the tooltip. The same goes for
    `[D-refused-shown]`'s label. The row's second line reads `~/Pictures/Trips
    • Not found ⓘ   Locate…`: bullets separate the pieces of information,
    the info symbol sits tight against its text, and the button (Locate…
    or Grant Access…) is set apart by a wider gap, not a bullet. The
    symbol is hidden from VoiceOver, which already reads the tooltip's
    text with the label.
    - *Why the symbol:* a tooltip on plain text gives no sign that it's
      there (author, 2026-12-03).
    - *Why no warning symbol:* with both, the spacing grouped the warning
      symbol with the path and the text with the info symbol and button;
      the warning symbol was decoration, and the orange words already say
      what's wrong, so nothing depends on color alone. *Why space, not a
      bullet, before the button:* bullets separate information; a button
      after one reads as a third piece of it (author and Claude,
      2026-12-03).
    - *Replaced:* the first build of draft 75, which showed a warning
      symbol before the text and put 4 pt between every item.
  - The empty grid's message, "The image source can't be opened. Check
    Settings.", is unchanged: Settings is where the reason is.
  - *Why:* "Can't open" was true in every case but told the user nothing;
    "the error message should clearly indicate what the truth is, even if
    the resolution is nearly the same action" (author, GitHub issue #44,
    2026-11-22).
  - *Replaced:* drafts up to 73, where every cause showed "Can't open".
    Older mentions of "Can't open" in the spec mean whichever label
    applies.
- `[D-refused-shown]` **Items Phases may not read are shown in Settings,
  not skipped silently** (draft 75; GitHub issues #41 and #20). When a
  scan finds links, aliases, or subfolders macOS refuses to let Phases
  read ("not permitted" `[D-links-outside-refused]`), the source's row
  adds, after its count: `• 2 can't be read`, in orange, followed by the
  info symbol of `[D-problem-info-symbol]`.
  - A tooltip names them, by their path in the source, up to ten, then
    "and 3 more": "Phases isn't permitted to read these, so their images
    aren't shown: _link.png, Winter/old.jpg. Links and aliases that point
    outside the folder can't be read; use Grant Access… to let Phases
    read them, or move the images into the folder." VoiceOver reads the
    same.
  - The images stay out of the grid: there's nothing to show for them.
    No "can't open" tiles. *Why:* a tile per refused link would fill the
    grid with things that can't be selected or set; the row is where
    sources are fixed (Claude's call, author authorized building without
    review, 2026-12-03).
  - The folder itself refused is a source problem, **No permission**
    `[D-source-problems]`, not a count.
  - **Broken links stay silently skipped** (target gone), as any
    unsupported file is `[D-follow-links]`. *Why:* a broken link is the
    user's own leftover, and Finder already marks it; reporting them could
    be a later change if wanted.
  - A **Grant Access…** button follows the note, so the images can show
    `[D-link-access]`.
  - *Why:* in the sandbox every link outside its folder is refused, and
    until draft 75 the image just vanished with no explanation unless
    diagnostics were on (*verified* by the author, 2026-11-22).
- `[D-link-access]` **Grant Access… lets Phases read what a source's
  links point to** (draft 75, GitHub issue #40). In the sandbox a
  source's bookmark covers its own folder only, so a link pointing
  elsewhere is refused `[D-links-outside-refused]`.
  - **Grant Access…** sits after the "can't be read" note
    `[D-refused-shown]`. It opens a folder picker, titled with the
    confirm button **Grant Access** and the message "Choose the folder
    that holds “<first item>”, or one above it, so Phases can read it.",
    starting in the folder that holds the first refused item's target
    (read from the link itself, without following it), else in the
    source's folder.
  - The picked folder's security-scoped, read-only bookmark
    `[D-scoped-bookmarks]` is saved **on the source**, in a list of
    granted folders; picking one already granted, or inside one, adds
    nothing. One grant covers every link into that folder and below, so
    picking a folder above several targets fixes them all.
  - Phases opens a source's granted folders whenever it opens the source
    itself: scanning, thumbnails, and setting the wallpaper. The links
    then show in the grid under their own names, as any link does
    `[D-follow-links]`, and the count drops by what the grant covered.
  - **Per source, not global:** removing the source drops its grants;
    undoing the removal brings them back with it `[D-undo-remove-source]`.
    Two sources linking into one folder each need their own grant.
    *Why:* a grant is tied to the links that needed it, so nothing
    outlives them unseen (Claude's call, 2026-12-03).
  - **A grant that stops working** (folder moved, deleted, or its
    bookmark stale) is simply not opened; the links it covered come back
    as "can't be read", with Grant Access… again. Nothing else shows
    for it. A grant that doesn't help (the picked folder doesn't hold the
    targets) is kept but does nothing; accepted for now.
  - The tooltip of `[D-refused-shown]` then ends "…use Grant Access… to
    let Phases read them, or move the images into the folder."
  - *Why a picker:* macOS grants a sandboxed app access to a folder
    outside its container only through the user picking it (or dropping
    it), *recalled*. Asking per source with one picker, rather than per
    link, keeps it to one step for the usual case of links into one
    place.
  - *Not verified* that a grant made this way lets the scan follow a
    symlink or alias inside the source into the granted folder
    (*hypothesis*: the sandbox checks the resolved path, so it should).
    Hands-on check pending.
  - *Verified* 2026-12-03 by Claude, draft 75 Debug build (sandboxed),
    in test mode on the author's Mac: a source folder in
    `~/Library/Caches/PhasesUITests/` holding `inside.png`, a symlink to
    it, and a symlink to `/tmp/phases-outside/outside.png`. Its row
    read "2 images • 1 can't be read" with Grant Access…; the picker
    opened in `phases-outside` titled "Choose the folder that holds
    “link-outside.png”, or one above it, so Phases can read it."
    Granting it turned the row to "3 images" with no note, and the grid
    showed `link-outside.png`'s thumbnail. In the same launch a missing
    source read **Not found** and `~/Pictures` (no bookmark, outside the
    sandbox) **No permission**, each with Locate… `[D-source-problems]`
    (screenshots seen by Claude, not kept). Not checked: a grant after a
    relaunch (test mode doesn't save sources), undo bringing grants
    back, Photos access off, VoiceOver.
- The Phases window shows the library as a **thumbnail grid**, grouped under a
  heading per source (its folder's name), and under that a heading per
  subfolder when that source includes subfolders. With one source, the
  source heading still shows, so the grid looks the same however many
  sources there are. Click toggles an image in or out
  of the selection, ⇧-click selects a range, plus Select All / Select None buttons
  (in the pinned image header from draft 63, `[D-image-header]`). Every
  heading can collapse `[D-grid-collapse]` (draft 64). A selected image
  sits on a tinted plate `[D-grid-selection-look]` (draft 68).
- `[D-grid-selection-look]` **A selected image sits on a tinted plate,
  and nothing in the grid moves when the selection changes** (GitHub
  issue #3; the author's answers of 2026-11-28).
  - **The plate:** a rounded rectangle in the accent color at 35%
    opacity, behind the image and its file name together, with corners
    concentric with the image's. It reaches 5 pt outside the image's
    cell, into the grid's 12 pt gaps, so two selected neighbours' plates
    sit 2 pt apart.
  - **Every image is inset 4 pt in its cell,** selected or not, so the
    plate shows about 9 pt around a selected image. The inset is the
    same for every image all the time: selecting never shrinks, crops,
    or moves anything.
  - **The checkmark stays,** a white-on-accent `checkmark.circle.fill`
    in the image's top-right corner, always shown, not only with
    Differentiate Without Color. The file name stays too, primary when
    selected and secondary otherwise. Images keep a 1 pt separator edge;
    there's no selection border.
  - **The plate stays colored when the window isn't in front,** unlike
    Finder's selection, which turns gray.
  - **The keyboard cursor ring** `[D-grid-one-tab-stop]` follows the
    plate's outer edge, around image and name, so it surrounds a
    selected image's plate instead of sitting between image and plate.
  - *Why the plate:* until draft 68 a selected image had a 3 pt accent
    border, which is easy to miss against a busy photo (*hypothesis*,
    not measured); a solid patch of color around the image reads at a
    glance whatever the image holds. The checkmark says "this phase uses
    it", which a plate alone doesn't, and covers anyone who can't tell
    the tint apart.
  - *Why it stays colored:* this selection isn't a passing Finder-style
    selection; it's the phase's saved list of images. Going gray in the
    background would make a phase look as if it had lost them.
  - *Why nothing moves:* shrinking selected images to make room for a
    ring was considered and turned down; the grid would jiggle as you
    click, and the plate does the job without resizing (author,
    2026-11-28).
  - *Observed* 2026-11-28 by the author, on the experiment's second
    build (macOS 27.2), and approved: "this is good." Record:
    `[X-grid-selection-plate]`. An earlier try, the UI mockup's plate
    (`[X-ui-mockup]`), had no file names and showed the checkmark only
    with Differentiate Without Color.
- `[D-grid-collapse]` **Every heading in the grid can collapse,** source
  headings and subheadings (subfolders, "Top Level", and the albums of a
  Photos folder) alike, the way Finder's list view folds folders (GitHub
  issue #37; the author's answers of 2026-11-26).
  - **The triangle:** each heading starts with a disclosure triangle,
    pointing right when collapsed and down when expanded, the one Finder
    and System Settings use (`chevron.right`, turned 90° when expanded).
    Clicking the triangle or anywhere on the heading's line toggles it.
    The triangle turns with a short animation; the images below appear
    or go at once.
    - *Why at once:* animating hundreds of thumbnails in a lazy grid may
      stutter (*hypothesis*, not tested). If it doesn't, the author can
      ask for the images to animate too.
  - **Spacing: tight.** Every subheading sits 6 pt below what's above
    it: the source heading, or the section before (its images, or its
    collapsed heading) (author, 2026-11-26). *Why:* the first build put
    the first subheading 6 pt under the source heading but later ones
    about 20 pt apart (*observed* by the author; the 20 is from the
    code: the grid's 12 pt row spacing plus 8 pt). They ought to match,
    "everything tight, not everything loose" (author). A first fix
    loosened them all to 20 pt instead; replaced the same day.
  - **Collapsing a source** hides its subheadings and all its images.
    Its subheadings keep their own state, so expanding the source shows
    them as they were, as Finder does (*recalled*).
  - **Subheadings stay flat.** A subfolder heading names the whole path
    (`Winter/Snow`), and `Winter` and `Winter/Snow` are separate
    headings at the same level, as now. Collapsing `Winter` hides only
    the images directly in `Winter`.
    - *Why:* nesting the headings into a tree would be a grid redesign of
      its own; the author asked for collapsible subfolders, not a tree
      (Claude's reading, for the author to confirm).
  - **⌥-click** on a source heading collapses or expands it and all its
    subheadings together, as ⌥-click does on a Finder triangle
    (*recalled*). On a subheading it does what a plain click does.
    (Claude's proposal, for the author to confirm.)
  - **A collapsed heading shows its count** after its name, in secondary
    text: "12 of 80 selected" when any of its images are selected,
    otherwise "80 images" ("80 photos" for Photos, as in Settings
    `[D-photos-sources]`). A collapsed source counts every image under
    it, its subfolders' too. Expanded headings show no count; their
    images are in view.
    - *Why:* a collapsed section shouldn't hide what's selected in it
      (author, 2026-11-26).
  - **Kept:** the state is saved and stays after the window closes and
    after quitting `[D-grid-collapse-saved]`.
  - **One state for the whole grid,** not per phase or per display tab:
    it's about the library, not a phase. Switching phases or display tabs
    leaves headings as they were.
  - **New sources and subfolders start expanded.** So does a subfolder
    or album that's renamed, since its heading is a new one; accepted.
  - **Select All and Select None act on every image, collapsed or not,**
    and the "9 of 293 selected" count includes collapsed images
    (author, 2026-11-26). *Why:* otherwise collapsing a section would
    quietly change what Select All means.
  - **⇧-click and ⇧-Space skip collapsed images:** a range selects (or
    deselects) only the images showing between the two ends (author,
    2026-11-26). If the last toggled image is now in a collapsed section,
    ⇧-click acts as a plain click, since the range has no visible start
    (Claude's proposal, for the author to confirm).
  - **VoiceOver** reads a heading as a heading with its name, whether
    it's collapsed or expanded, and its count when collapsed; its action
    toggles it. Each heading has an accessibility identifier for the UI
    tests `[D-ui-test-ids]`.
  - **Icons:** source headings keep their symbols: `folder` for a
    folder, `rectangle.stack` for a Photos album (the symbol Photos uses
    for albums, the author's choice 2026-11-26; already used since draft
    54), and `folder` for a Photos folder of albums. Subheadings gain the
    same symbols, in secondary color: `folder` for a subfolder and "Top
    Level", `rectangle.stack` for an album in a Photos folder. (Adding
    them to subheadings is Claude's proposal, so an album reads as an
    album beside its triangle.)
  - *Replaced:* drafts up to 63, where headings couldn't collapse
    (collapsing was set aside from the editor redesign, author,
    2026-11-25).
- `[D-grid-collapse-saved]` **The collapsed headings are saved** in
  UserDefaults with the other settings (see "Persistence"), as a list of
  collapsed headings, each named by its source ID and subheading path
  (`K3F9` for a source, `K3F9:Winter` for a subfolder), never by position
  `[D-image-sources]`. Removing a source leaves its entries, so undoing
  the removal `[D-undo-remove-source]` brings its headings back as they
  were; entries for sources that are gone do nothing.
- `[D-grid-one-tab-stop]` **Keyboard: the thumbnail grid is one Tab stop.**
  Tab moves into the grid and the next Tab moves past it, the way Finder's
  icon view and Photos work. Inside the grid:
  - **The cursor** (the highlighted item) is on an image or a heading.
    Headings are stops in reading order; images in collapsed sections
    are skipped, but the collapsed headings aren't (author, 2026-11-26,
    `[D-grid-collapse]`).
  - **Arrow keys on an image:** left and right step through items in
    order (images and headings), wrapping across rows. Up and down move by
    one row; a heading is a row of its own. Moving onto an image row
    keeps the column the cursor was in, even after passing over
    headings; on a shorter row the cursor lands on its last image.
  - **Arrow keys on a heading,** as in Finder's list view: → expands a
    collapsed heading, and on an expanded one moves to the next item. ←
    collapses an expanded heading, and on a collapsed one moves to the
    previous item. ⌥→ and ⌥← on a source heading expand or collapse it
    with all its subheadings, like ⌥-click (*recalled* from Finder; Claude's
    proposal). Up and down move by one row, as on an image.
  - **Space** toggles the highlighted image, or expands or collapses the
    highlighted heading (author, 2026-11-26). **⇧-Space** on an image
    selects a range from the last toggled image, the same as ⇧-click
    `[D-grid-collapse]`; on a heading it does what Space does.
  - The window scrolls to keep the highlighted item visible.
  - The highlight shows only while the grid has keyboard focus. Clicking an
    image or a heading moves the highlight there and focuses the grid.
  - Collapsing the section the cursor is in (by clicking its heading)
    moves the cursor to that heading.
  - Tabbing into the grid puts the cursor on the first image that
    shows, as before, or on the first heading when every section is
    collapsed. *Added while building* (Claude, 2026-11-26): the approved
    draft didn't say; keeping the first image keeps Space selecting an
    image straight away, as it always has.
  - *Changed in draft 64:* up to draft 63, only images were stops, and up
    and down crossed headings in the same column.
  - Images are not individual Tab stops, and VoiceOver still sees each image
    as a toggleable button with its file name.
  - *Why:* in draft 19 each image was its own button, and Tab couldn't get
    through a grid larger than the window (found in testing, 2026-10-28).
    Making every image a reachable Tab stop would cost one keypress per
    image to get past a large folder. One Tab stop with arrow keys matches
    macOS collection views and adds arrow-key movement. macOS fights the
    per-image approach; see `[Q-lazy-grid-tab]`.
  - *Verified* 2026-10-28 by the author: Tab enters and leaves the grid in
    one stop, arrows (including up/down column math) and ⇧-Space work, and
    the window scrolls to follow the cursor.
- `[D-image-menu]` **Right-clicking an image from a folder offers Show in
  Finder** (draft 81, GitHub issue #45). It opens a Finder window with the
  file selected, as Show in Finder does for a source in Settings
  `[D-image-sources]`. Control-click works too, as for any context menu.
  - It acts on the image clicked, and only that one, and leaves the
    phase's selection alone. *Why:* "selected" in this grid means "used by
    this phase", not "what a command acts on" as in Finder, so acting on
    the selection could open dozens of files.
  - An image reached through a symlink or alias `[D-follow-links]` shows
    the original file, the one Phases reads.
  - A photo from a Photos source has no menu: it has no file to show, and
    a way to show it in Photos isn't known (*recalled*
    `[D-photos-sources]`, not researched).
  - VoiceOver has Show in Finder as an action on the image.
- `[D-grid-release-on-close]` **Closing the Phases window releases the
  grid's thumbnails.** Reopening it loads them again.
  - *Why:* the closed window kept every thumbnail and its view for as
    long as Phases ran: about 25 MB for a 22-image folder (measured
    2026-10-30, LEARNINGS.md `[L-mem-window]`), and more for bigger
    folders. Phases spends most of its life with the window closed.
  - *Cost:* thumbnails reload when the window reopens. Expected to be
    quick, since QuickLook keeps its own thumbnail cache (*recalled*, not
    measured).
- If a selected image is later deleted or renamed, or its source is removed
  or can't be opened, it's skipped and the phase editor marks it as
  missing. A phase with no available images is skipped (the wallpaper
  stays as it is).
  - The editor says how many: "2 selected images are missing", with a
    **Remove Missing** button that takes them out of the selection. The
    line shows only when something is missing; from draft 63 it's in
    the pinned image header, above the count line `[D-image-header]`.

## Record: Image library

*Verified* notes and other evidence moved here, word for word, from the
decisions above when the spec was split into files (2026-11-27), so a
decision reads as its rule and its *Why*. Each decision keeps a dated
pointer to its record here.

### Record for "Include subfolders"

- *Verified* 2026-11-04 by the author (`main` at `3ec6dee`, issue #15), with
  a folder two levels deep: turning the setting on shows the subfolder
  images at once, under one heading per folder path; rotation sets the
  wallpaper correctly for top + first level, top + first + second, first +
  second, and top + second; arrow keys cross subfolder headings. Symlinked
  folders weren't followed at the time (issue #17; this note said #18 by
  mistake until draft 35); see `[D-follow-links]`.

### Record for `[D-scoped-bookmarks]`

- *Verified* 2026-11-14 by the author and Claude, draft 54 build, not
  sandboxed: a security-scoped bookmark reopens a folder after a
  relaunch. With Phases quit, the author renamed `~/Pictures/Desktop
  Pictures X` to `Desktop Pictures Y`, so the saved location led
  nowhere. On relaunch the diagnostics log said "source 2872UXTY found
  by its bookmark (stale)", and the saved location became
  `~/Pictures/Desktop Pictures Y`. Earlier, with Phases running, a
  rename to `Desktop Pictures X` showed up as it happened.
