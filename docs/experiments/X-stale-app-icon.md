# `[X-stale-app-icon]` Old app icon in the brand panel after an icon change

Part of "Other investigations" in [EXPERIMENTS.md](../EXPERIMENTS.md), the index of
experiments. Moved here word for word from EXPERIMENTS.md on
2026-11-27, when each record got its own file.
The group's introduction there applies to this record too; copied
here so the record reads on its own:

> Until 2026-11-09 this section was called "Open questions"; most of what
> it held has since been answered. What's still open is under "Still
> open" at its end.


- **Question:** after the switch to the Icon Composer icon (`70390c6`),
  why did the sidebar brand panel show the old PNG icon while the About
  panel showed the new one?
- **When, on what:** 2026-11-14, macOS 27.2, Debug build launched by
  `bitrig preview` from Bitrig's DerivedData.
- **Branch:** `feature/icon-composer-icon` (archived as tag
  `archive/feature/icon-composer-icon`).
- **Outcome:** a stale icon cache outside Phases (hypothesis); fixed by
  refreshing the bundle's date and registration. No code change.
  Run 2 (2026-11-29): refreshing the date alone (`touch`) was enough;
  try that first.
- **Findings:** `[L-stale-app-icon]`.

- **What was seen:** the brand panel (`PhasesWindow.swift`,
  `Image(nsImage: NSApp.applicationIconImage)`) showed the old PNG
  (white crescents, filled mountains); About showed the new Liquid
  Glass icon. Observed by the author, who picked the old PNG out of a
  side-by-side with the new icon's flat fallback.
- **Ruled out:** the running bundle held only the new icon:
  `AppIcon.icns` (its 256 px image is the new artwork, flattened) and
  `Assets.car` built 21:13, with `CFBundleIconFile` and
  `CFBundleIconName` both `AppIcon`. No old PNG anywhere in it.
  Verified by Claude (2026-11-14), by extracting the `.icns` with
  `iconutil` and listing `Assets.car` with `assetutil`.
- **Clue:** the `Phases.app` folder's own modification date was
  Oct 25, though its contents were rebuilt that day. Bitrig rebuilds
  into the same folder, so the folder never looks new. Verified by
  Claude (`ls -la`, 2026-11-14).
- **Hypothesis:** macOS caches an app's icon by bundle path and folder
  date (recalled, not tested here), so `applicationIconImage` returned
  the cached old icon. About reads the compiled assets directly.
- **What fixed it:** `touch Phases.app`, then
  `lsregister -f Phases.app`, then a relaunch from Bitrig. The author
  confirmed the brand panel then showed the new icon (2026-11-14).
  Only one run, so which of the two steps mattered isn't known.

## Run 2, 2026-11-29 (the author)

- After the switch to the Luna icon (draft 70, `71a08b0`), Phases
  launched with the old icon in the Dock, the About panel, and the
  sidebar brand panel. This time About was stale too, unlike run 1
  (*observed* by the author).
- **`touch Phases.app` alone fixed it**, with no `lsregister`, then a
  relaunch (*observed* by the author, 2026-11-29). So in run 1 the
  `touch` was probably the step that mattered; that fits the folder-date
  hypothesis above, still not proven.
- Which copy was launched (Bitrig's build folder or another) wasn't
  recorded.
- **Next time:** try `touch Phases.app` and a relaunch first; add
  `lsregister -f` only if that doesn't do it (author, 2026-11-29).

## Run 3, 2026-11-29 (Claude and the author)

- After the Luna & Stars icon (`e696d19`, branch `brand-panel-update`,
  tag `archive/brand-panel-update`),
  Claude ran `touch` before the author launched, to head off the stale
  icon. The experiment build `[X-brand-plate-material]` still showed an
  old icon in the brand panel (*observed* by the author, by screenshot).
- **Claude touched the wrong folder.** In Bitrig's build folder,
  `Apps/Debug/Phases.app` is not the app: it's a folder holding one
  subfolder per build (named like `1796008891349-F02F415A`), each with
  the real `Phases.app` inside (*verified* by Claude with `ls`,
  2026-11-29). Touching the outer folder changes nothing macOS reads.
  The experiment's build was also a new subfolder made after that
  touch.
- Claude then touched the real bundle,
  `Apps/Debug/Phases.app/<newest build>/Phases.app`. Whether that fixed
  the icon after a relaunch: *pending* (author to report).
  - *Result:* it didn't. The relaunched build still showed the old icon
    (*observed* by the author, 2026-11-29): "touch alone isn't enough
    for the one launched from Bitrig."
- For the next build (draft 71's brand panel, build folder
  `1796010319743-230CCC5A`), Claude touched the bundle inside it and ran
  `lsregister -f` on it, both after the build and before the author's
  launch (exit 0, *verified* by Claude, 2026-11-29). Result: *pending*
  (author to report).
  - *Result:* the Bitrig-launched build was still stale (*observed* by
    the author, 2026-11-29). The author then installed the build in
    `/Applications` and touched it there to get the right icon for
    reviewing the panel.
  - *Correction (Claude, 2026-11-29):* Claude, measuring the author's
    screenshots by eye, took the panel's icon to be a stale image
    filling its 68 pt frame and blamed it for the panel's uneven
    spacing. The author's screenshots were of the `/Applications` copy,
    which showed the right icon; the spacing was the layout's own
    fault, fixed by `[D-brand-spacing]`.
- **What landed:** from draft 71 Phases reads its own icon from
  `AppIcon.icns` in the bundle `[D-icon-from-bundle]`, so the brand
  panel and welcome sheet no longer depend on macOS's icon cache. The
  Dock and About still do.
- **Next time:** touch the bundle inside the newest build subfolder
  (`ls -t Apps/Debug/Phases.app | head -1`), after the build that will
  be launched, not before it.
