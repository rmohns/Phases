# Phases

Wallpaper for every phase of your day.

Phases is a macOS menu bar app that changes your desktop wallpaper on a
schedule. You split the day into phases, such as "Morning", "Dusk", and
"Night", give each one some images from a folder or Apple Photos albums, 
and Phases switches between them at the right time, with a crossfade.

It's a personal project and still in active development.

![The Phases window, editing a Dusk phase that starts an hour before dusk and picks randomly from selected images](docs/images/phases-window-dark-phase-edit_67.png)

## What it does

1. **Changes your Mac wallpaper on a schedule.** A Phase can start at a 
   clock time, at civil dawn or dusk (calculated on your Mac, no network 
   calls), or at dawn or dusk plus an offset. One phase is always active.
2. **Image Rotation.** Within a phase, Phases can change to the next image every
   few minutes or hours, in order or randomly.
3. **Light and Dark Mode.** A phase can apply only in Light or only in Dark
   Mode, so you can have darker images whenever Dark Mode is on.
4. **Multiple displays.** Every display can share one set of images, or a
   display can have its own (ultrawide images for an ultrawide, portrait
   images for a portrait monitor). Settings survive unplugging and
   reconnecting.
5. **Crossfades.** macOS has no transition for wallpapers set by apps, so
   Phases fades the new image in itself. It respects Reduce Motion in macOS's
   Accessibility settings.
6. **Puts your wallpaper back.** By default, quitting restores the
   wallpaper you had before Phases started.
7. **Respects your privacy.** Phases doesn't collect any data from you. Ever.

Phases lives in the menu bar. Everything else is in one window, opened from 
the menu. While that window is open, Phases shows a Dock icon, appears in ⌘Tab, 
and has a normal menu bar with Quit.

![The Phases settings window, showing image sources, transition options, and location info for dusk and day time lookup](docs/images/phases-window-light-settings.png)

### Non-goals
- Phases is not a wallpaper library.
- Phases is not a front end to photo services like Unsplash.
- Phases is not a subscription service.


### Privacy and permissions

- **Fully sandboxed.** I believe apps have no business nosing around my
  Mac. So Phases runs in a macOS sandbox, which prevents it from accessing
  anything except the images you want it to use.
- **No network access, analytics, or accounts.**
- **Location** is requested only when a phase first uses dawn or dusk, and
  only to calculate those times. Clock-time phases work without it.
  - Phases uses Apple's Location Services to privately request this. 
- **No screen recording.** Crossfades are drawn from the image files, not
  creepy background screenshots of your desktop.
- **Launch at Login is off** until you turn it on, either with the
  checkbox on the welcome screen or in Settings, which asks before
  registering. It uses a standard Login Item; Phases installs no launch
  agents, daemons, or helpers.

### Requirements

- macOS 26 or later
- A folder of images (JPEG, PNG, HEIC, or TIFF) or an Apple Photos album.

### Getting started

1. **Install.** Download the latest Phases from
   [Releases](https://github.com/rmohns/Phases/releases) and move it to
   your Applications folder. It's notarized by Apple, so it opens like
   any other app.
2. **Open it.** A welcome screen explains the basics. Tick **Launch at
   Login** there if you want Phases to start with your Mac, then click
   **Open Settings**.
3. **Add your images.** Under Image Sources, add a folder or a Photos
   album. Your wallpaper doesn't change until a phase has images.
4. **Pick images for each phase.** Phases starts with Morning, Afternoon,
   and Evening. Select a phase in the sidebar and choose its images. Rename
   phases, change when they start (a clock time, or dawn or dusk), or add
   and remove them.
5. **Close the window.** Phases keeps working in the menu bar. Click its
   moon icon to see what's showing, pause, or open the window again. You
   can also open Phases from Finder or Spotlight.

The welcome screen is always available under **Help › Welcome to Phases**.

---

## Building Phases
Phases is built with [Bitrig](https://bitrig.app). The project is
`Phases.xcodeproj`, in the JSON project format Xcode 27 introduced; the
easiest way to build it is to open the repository in Bitrig.

### CLAUDE.md
CLAUDE.md provides instructions to Bitrig + Claude Code. If you want to
build Phases with an LLM, _you_ should read it, too. It is designed to
ensure Claude doesn't randomly change things on you, and to minimize
hallucination effects. I require it to use a spec-before-build workflow, 
use branches sanely to segment work, cite its sources and checks its own
claims, never delete anything we learn, not to override design decisions, 
and maintain project documentation.


### Unit tests
The unit tests are a separate Swift package. In Bitrig, run them from the
repository root with:

```sh
bitrig test -package UnitTests
```

They don't need Bitrig or the Xcode project, though:

```sh
cd UnitTests
swift test
```

Unit tests never launch Phases, so running them doesn't touch your
wallpaper.

### UI Tests
A simple UI Driver is included in the repo. Bitrig uses this and the 
framework in [docs/TESTING.md](docs/TESTING.md) to drive the mouse
and keyboard to check for regressions and interface bugs.

---

## Known limitations

- **Only the current Space.** macOS has no public way for an app to set the
  wallpaper on every Space, so Phases changes only the active Space on each
  display.
- **macOS Aerials can't be restored.** If you were using an Aerial or other
  system wallpaper before Phases, that display's wallpaper is left in its 
  last state.
- **The menu bar can lag.** It sometimes blinks at the end of a change, or
  keeps its old style until you switch apps. That's macOS behavior Phases
  can't fix (reported to Apple: [rdar://FB25326597](https://openradar.me/radar?id=EhAKBVJhZGFyEICAgMbWm_8J)).

--- 

## Documentation

### Design specification

- **[SPEC.md](docs/SPEC.md)** says what Phases does and why. Deliberate
  decisions carry a `[D-…]` tag, which also appears in the code that
  enforces them.
- **[ERRATA.md](docs/ERRATA.md)** records what macOS, SwiftUI, and AppKit do to
  Phases and how it works around them. Each quirk has a `[Q-…]` tag.
    - *Commentary:* It turns out that SwiftUI really, really, _really_ 
      doesn't actually want to make Mac apps. It wants to make iPhone 
      apps that run on a Mac. Consequently, ERRATA.md documents a _lot_ 
      of workarounds required to make Phases truly a Mac-native, 
      Mac-assed application.  
      I've tried to balance modern UI with long-standing Mac OS conventions. 
      I even fed the LLM vintage Apple Human Interface Guidelines from
      1992 and 1997. 

### Testing

- **[TESTING.md](docs/TESTING.md)** covers *how* Phases is tested: the unit
  and UI tests, the hands-on checks, and what to do when a fixed bug
  comes back.
- **[TEST-TOOLS.md](docs/TEST-TOOLS.md)** covers the *tools* those tests
  use: the input driver, the launch arguments that exist only for tests,
  diagnostic logging, and the tools' own quirks.

### Project learnings and hidtory
These exist to help preserve things I learned along the way, and to prevent
the LLM from re-covering old ground when debugging.

- **[LEARNINGS.md](docs/LEARNINGS.md)** is a short digest of what we've
  run into that isn't documented elsewhere: experiment results,
  approaches tried and rejected, measurements, and open questions. Each
  finding has an `[L-…]` tag. When one starts shaping the code, it moves
  to ERRATA.md.
- **[EXPERIMENTS.md](docs/EXPERIMENTS.md)** is the full record behind
  that digest: each experiment's question, setup, runs, and numbers,
  under an `[X-…]` tag.
- **[HISTORY.md](docs/HISTORY.md)** is a curated change log of Phases'
  development. It's not automatically updated.

Search for a tag to find the spec, the workaround, the code, and its tests
together. If you're changing behavior, read the decision first; the spec
gets updated before the code does.

Diagnostic logging is built in and off by default. See "Diagnostics" in
docs/TEST-TOOLS.md for how to turn it on.

---

## Why this exists

My friends share sky photos in a `cloud-game` channel on our Discord server.
Some of them are pretty amazing. I wanted my Mac’s screens to feature them, 
but I also like different desktop pictures at different times of day, and I 
like variety.

That inspired this little Mac utility. It scratches an itch. It supports sets 
of wallpapers that activate at arbitrary times of day, including dawn & dusk 
with optional offsets, and sets can apply to macOS’s Light or Dark appearance 
(or neither). It can shuffle, or not. It can have different sets for each 
screen, or not. It can crossfade, or not. And I put a lot of work into making
this a real, native Mac app that long-time Mac users will find familiar and
easy to use.

It isn’t the best app ever, but it’s mine, so I like it. Maybe you’ll find it 
useful too. Enjoy.


## Copyright and license

Phases' specification, design decisions, icon, and branding ©2026 Robert Mohns.
You may use the specification under the terms of the [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) license. 
The icon is goofy but mine; ditto the choice of name. That's mine.

The code is generated by AI LLM, and thus cannot be copyrighted in the US by 
anyone.