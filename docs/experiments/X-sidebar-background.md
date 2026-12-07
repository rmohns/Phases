# `[X-sidebar-background]` A lunar photo behind the sidebar

Part of "Sidebar background" in [EXPERIMENTS.md](../EXPERIMENTS.md),
the index of experiments.

- **Question:** can a lunar photo sit behind the sidebar as a branding
  element without hurting the rows' legibility, and which image and
  treatment work in Light and Dark Mode: inside the sidebar (raw,
  washed, washed and inverted in Light Mode) or behind the Liquid Glass
  sidebar?
- **When, on what:** 2026-12-06, macOS 27.2 (macOS 27.3 SDK), by Claude, at
  the author's request ("I'd like to see some mock-ups"). Debug build
  from `bitrig preview`.
- **Branch:** `experiment/sidebar-background`, cut from `main` at
  `3d2cc13`. Not to be merged; a chosen design goes to `main` through a
  spec change in `docs/spec/window.md`.
- **Setup:** four vertical lunar crops supplied by the author (405 × 986,
  320 × 1100, 417 × 1166, 365 × 1329 px), in the asset catalog as
  `LunarSidebar1`–`4`, scaled to fill. A temporary **Mockup** menu picks
  the image (or None), the treatment, and the washed photo's strength
  (15–70 %), stored in UserDefaults so the choice survives relaunches.
  - *Washed:* grayscale, contrast 0.7, then white (Light Mode) or black
    (Dark Mode) laid over at 1 − strength.
  - *Inverted in Light Mode:* the same, with the photo's tones inverted
    in Light Mode only, so the dark moon becomes pale.
  - *Behind the glass sidebar:* the raw photo as the whole split view's
    background, with the sidebar's own background left alone. Whether
    the glass sidebar shows it at all is part of the question
    (hypothesis: it does, blurred, because macOS 26's sidebar floats
    over the window's content; *recalled*, not tested).
- **Outcome:** open.
- **Findings:** none yet.

## Runs

1. Build 1 (2026-12-06): built cleanly with `bitrig preview` (*verified*
   by Claude, 2026-12-06). Not launched by Claude; the look is not yet
   seen.
   - Seen by the author (*observed*, 2026-12-06): Washed looks good at
     15–25 % strength; the best strength varies by image. Text and glyphs
     over the photo can get hard to read.
   - The author is considering several images chosen in Settings,
     including no custom image (an idea, not a decision).
2. Build 2 (2026-12-06), at the author's suggestion: a layer under the
   list's rows only (Settings through the last phase), so the photo
   shows around the brand panel and below the rows but less behind
   text. Mockup menu › Under the Rows: none, a stronger wash bringing
   the photo down to 10 % or 5 %, Liquid Glass (regular or clear), or
   the classic thin material. The layer is a rounded rectangle matching
   the brand panel's width and 10 pt corners, placed from the rows'
   measured frames.
   - Seen by the author (*observed*, 2026-12-06), with about a dozen
     phases so the list scrolls the brand panel offscreen: the layer
     tracks the rows correctly. Liquid Glass (regular) works well. It
     needs padding inside it (perhaps the same as the gap between the
     sidebar's edges and its content) and more space between it and the
     brand panel. Tuning each image's strength is left for later.
3. Build 3 (2026-12-06): Mockup menu › Glass Padding (0, 6, 8, 10,
   12 pt) and Gap Below Brand Panel (8, 12, 16, 20 pt). The padding
   grows the layer outward past the rows; the brand panel's row inset
   below grows by the gap plus the padding, pushing the rows down. Glass
   Sides picks whether the padding also widens the layer past the brand
   panel's edges or the layer keeps the panel's width.
