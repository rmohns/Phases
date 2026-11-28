# `[X-grid-selection-plate]` A tinted plate behind selected grid images

Part of "Grid selection look (issue #3)" in [EXPERIMENTS.md](../EXPERIMENTS.md), the index of
experiments.

- **Question:** does a tinted plate behind each selected image (with the
  checkmark kept) show which images a phase uses more clearly than
  `main`'s 3 pt accent border, without anything in the grid moving or
  resizing? (GitHub issue #3, "Image Grid: Better show which images are
  selected"; the issue has no body.)
- **When, on what:** started 2026-11-28, macOS 27.2, Phases on `main`
  as of `253f9a1`.
- **Branch:** `experiment/3-grid-selection-plate`, tag
  `archive/experiment/3-grid-selection-plate` (throwaway; the code
  landed from `feature/3-grid-selection-look`, tag
  `archive/feature/3-grid-selection-look`).
- **Outcome:** build 2 approved by the author (2026-11-28); it became
  draft 68's `[D-grid-selection-look]`.
- **Findings:** `[L-grid-selection-plate]`.

## Starting point

- `main` (`253f9a1`), `ThumbnailCell` in `App/Views/ImageGrid.swift`: a
  selected image gets a 3 pt `.tint` border (1 pt `.separator`
  otherwise), a white-on-tint `checkmark.circle.fill` in its top-right
  corner, and its file name turns from secondary to primary. The
  keyboard cursor is a 3 pt `keyboardFocusIndicatorColor` ring 4 pt
  outside the image. Read from the code, 2026-11-28, by Claude.
- The earlier try was the UI mockup `[X-ui-mockup]` (tag
  `archive/experiment/ui-mockup`, `App/Mockup/MockImageGrid.swift`):
  every image always inset 7 pt in its cell, a `.tint.opacity(0.35)`
  rounded plate (radius 9) filling that inset when selected, no file
  names, and a checkmark only with Differentiate Without Color on. The
  images never shrank; the inset was constant. Read from the tag,
  2026-11-28, by Claude. (The author remembered it as the compact-editor
  branch with a wider border and images that shrank when selected; the
  compact-editor tag has `main`'s look.) The mockup's layout as a whole
  was dropped `[L-classic-mac-layout]`, but the plate wasn't judged on
  its own.

## Constraints from the author (2026-11-28)

- No grid jiggle: nothing resizes or moves when an image is selected.
  Shrinking selected images is overkill if the plate does the job; the
  point is the visual cue.
- Judge by eye on a throwaway build first, then write the spec decision
  and merge the code.

## Build 1 (2026-11-28, Claude)

- The plate is drawn as a background that reaches 5 pt outside the cell
  (image and file name together), into the grid's 12 pt gaps, so the
  layout is exactly `main`'s: same cell sizes, same spacing, same column
  count. Neighbouring plates are 2 pt apart.
- Plate: `.tint.opacity(0.35)`, corner radius 11 (the image's 6 plus
  the 5 pt reach, so the corners are concentric).
- The selected image's 3 pt tint border is gone (the plate replaces it);
  every image keeps the 1 pt separator edge.
- Checkmark badge kept, always shown, as on `main`.
- File names kept; primary when selected, secondary otherwise, as on
  `main`.
- The keyboard cursor ring moves out to the plate's edge (around image
  and name, 5 pt out), so it surrounds the plate rather than sitting
  between image and plate.
- The plate stays colored when the window isn't in front: the selection
  is the phase's saved image list, not a passing Finder-style selection.

## Build 2 (2026-11-28, Claude)

- The author, looking at build 1: "Maybe we should crop the thumbnails a
  little to make that plate visually larger."
- Read as a constant inset, so the no-jiggle rule holds: every image,
  selected or not, now sits 4 pt inside its cell (image and file name
  together). The plate still reaches 5 pt outside the cell, so it shows
  9 pt around a selected image instead of 5. Every thumbnail is 8 pt
  narrower and, at 16:10, 5 pt shorter; nothing changes size when the
  selection changes. Cell sizes, grid spacing, and column count are
  unchanged.

## Outcome (2026-11-28)

- The author, looking at build 2: "this is good. write it into the
  spec, commit, merge and push." Observed by eye on macOS 27.2; nothing
  measured.
- Build 2 landed unchanged as draft 68's `[D-grid-selection-look]`
  (`docs/spec/image-library.md`), with the code comment retagged from
  this record to the decision.
