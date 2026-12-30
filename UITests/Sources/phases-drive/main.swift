import CoreGraphics
import Foundation
import PhasesUIDriver

// [D-input-driver] Mouse and keyboard driving from the shell, through the
// same SyntheticInput the UI tests use. Hands-on: ask first, with spoken
// warnings [D-hands-on-checks], and prove each action landed
// [D-input-lands].
//
//   swift run phases-drive where            pointer position
//   swift run phases-drive move <x> <y>     global points, top-left origin
//   swift run phases-drive click <x> <y>
//   swift run phases-drive rightclick <x> <y>
//   swift run phases-drive key tab|down|right|x|escape|return|period|w [shift] [cmd] [opt] [ctrl]
//   swift run phases-drive flags            modifiers the system reads as held
//                                           (sends no input)
//
// [D-review-launch] Not input: a test-mode copy of Phases to look at.
//   swift run phases-drive photos-library   make the fake Photos library
//                                           afresh, print its path
//   swift run phases-drive launch [--new-user] [--first-launch] [--no-images]
//                                 [--photos] [--app <path>]
//                                           waits until the copy quits

// One line at a time, even into a file or pipe, so `launch`'s pid shows
// while it waits.
setvbuf(stdout, nil, _IOLBF, 0)

func pointer() -> CGPoint { CGEvent(source: nil)?.location ?? .zero }

func point(_ args: ArraySlice<String>) -> CGPoint? {
  guard args.count >= 2, let x = Double(args[args.startIndex]), let y = Double(args[args.startIndex + 1]) else { return nil }
  return CGPoint(x: x, y: y)
}

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(2)
}

func describe(_ modifiers: [SyntheticInput.Modifier]) -> String {
  modifiers.isEmpty ? "none" : modifiers.map(\.description).joined(separator: ", ")
}

let usage = "usage: phases-drive where | move <x> <y> | click <x> <y> | rightclick <x> <y> | wheel <x> <y> <lines> | swipe <x> <y> <pixels> | key tab|down|right|x|escape|return|period|w [shift] [cmd] [opt] [ctrl] | flags | photos-library | launch [--new-user] [--first-launch] [--no-images] [--photos] [--app <path>]"
let modifierNames: [String: SyntheticInput.Modifier] = ["shift": .shift, "cmd": .command, "opt": .option, "ctrl": .control]

let args = CommandLine.arguments.dropFirst()
let before = pointer()
switch args.first {
case "where":
  print("pointer \(Int(before.x)),\(Int(before.y))")
case "move":
  guard let target = point(args.dropFirst()) else { fail("usage: move <x> <y>") }
  try await SyntheticInput.move(to: target)
  print("move from \(Int(before.x)),\(Int(before.y)) to \(Int(target.x)),\(Int(target.y)); reads back \(Int(pointer().x)),\(Int(pointer().y))")
case "click":
  guard let target = point(args.dropFirst()) else { fail("usage: click <x> <y>") }
  try await SyntheticInput.click(at: target)
  print("click at \(Int(target.x)),\(Int(target.y))")
case "rightclick":
  guard let target = point(args.dropFirst()) else { fail("usage: rightclick <x> <y>") }
  try await SyntheticInput.rightClick(at: target)
  print("right-click at \(Int(target.x)),\(Int(target.y))")
case "key":
  let keys: [String: SyntheticInput.Key] = [
    "tab": .tab, "down": .downArrow, "right": .rightArrow, "x": .x,
    "escape": .escape, "return": .returnKey, "period": .period, "w": .w,
  ]
  guard let name = args.dropFirst().first, let key = keys[name] else { fail(usage) }
  var modifiers = Set<SyntheticInput.Modifier>()
  for word in args.dropFirst(2) {
    guard let modifier = modifierNames[word] else { fail("unknown modifier \(word); \(usage)") }
    modifiers.insert(modifier)
  }
  let ordered = SyntheticInput.Modifier.allCases.filter(modifiers.contains)
  try await SyntheticInput.press(key, modifiers: modifiers)
  print("key \(name) with \(describe(ordered)); held afterward: \(describe(SyntheticInput.heldModifiers()))")
case "wheel":
  let rest = Array(args.dropFirst())
  guard rest.count == 3, let target = point(rest.prefix(2)), let lines = Int32(rest[2]) else {
    fail("usage: wheel <x> <y> <lines>")
  }
  try await SyntheticInput.wheel(at: target, lines: lines)
  print("wheel at \(Int(target.x)),\(Int(target.y)), \(lines) lines")
case "swipe":
  let rest = Array(args.dropFirst())
  guard rest.count == 3, let target = point(rest.prefix(2)), let pixels = Int32(rest[2]) else {
    fail("usage: swipe <x> <y> <pixels>")
  }
  try await SyntheticInput.swipe(at: target, pixels: pixels)
  print("swipe at \(Int(target.x)),\(Int(target.y)), \(pixels) px sideways")
case "flags":
  print("held: \(describe(SyntheticInput.heldModifiers()))")
case "photos-library":
  // Touching it makes it afresh [D-fake-photos].
  print(TestImages.Photos.library.path(percentEncoded: false))
case "launch":
  var options = ReviewLaunch.Options()
  var app: URL?
  var rest = Array(args.dropFirst())[...]
  while let word = rest.popFirst() {
    switch word {
    case "--new-user": options = .newUser
    case "--first-launch": options.firstLaunch = true
    case "--no-images": options.imageFolders = []
    case "--photos": options.photosLibrary = TestImages.Photos.library
    case "--app":
      guard let path = rest.popFirst() else { fail("usage: launch … --app <path>") }
      app = URL(filePath: path, directoryHint: .isDirectory)
    default: fail("unknown option \(word); \(usage)")
    }
  }
  let url: URL
  do { url = try app ?? PhasesApp.appURL() } catch { fail("\(error)") }
  try await ReviewLaunch.launchAndWait(url, options: options) { running in
    print("launched pid \(running.processIdentifier) with \(ReviewLaunch.arguments(options).joined(separator: " "))")
    print("waiting for it to quit, then restoring the saved window layout keys, as the UI tests do")
  }
  print("quit; layout keys restored")
default:
  fail(usage)
}
