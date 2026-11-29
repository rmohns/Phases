import AppKit
import SwiftUI

// Mock-up renderer for the Phases welcome sheet, v2 (spec draft 69,
// [D-welcome-sheet]). Not app code.
// Usage: swift welcome-sheet-mockup-v2.swift <AppIcon.icns> <MenuBarIcon.svg> <output.png>

let args = CommandLine.arguments
let appIcon = NSImage(contentsOfFile: args[1]) ?? NSImage(named: NSImage.applicationIconName)!
let menuBarIcon: NSImage = {
    let image = NSImage(contentsOfFile: args[2]) ?? NSImage()
    image.isTemplate = true
    return image
}()
let outPath = args[3]

/// [D-menubar-icon] between two thin lines, like a slice of the menu bar.
struct MenuBarSlice: View {
    var body: some View {
        VStack(spacing: 4) {
            Rectangle().fill(.tint).frame(height: 1)
            Image(nsImage: menuBarIcon)
                .renderingMode(.template)
                .resizable()
                .frame(width: 20, height: 20)
                .foregroundStyle(.tint)
            Rectangle().fill(.tint).frame(height: 1)
        }
        .frame(width: 34)
        .padding(.top, 1)
    }
}

struct FeatureRow<Icon: View>: View {
    var title: String
    var detail: String
    @ViewBuilder var icon: Icon

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            icon.frame(width: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

struct SymbolIcon: View {
    var name: String
    var body: some View {
        Image(systemName: name)
            .font(.system(size: 24))
            .foregroundStyle(.tint)
    }
}

struct WelcomeSheet: View {
    @State private var launchAtLogin = false

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: 80, height: 80)
                .padding(.bottom, 10)
            Text("Welcome to Phases")
                .font(.system(size: 22, weight: .bold))
            Text("Wallpaper for every phase of your day")
                .font(.title3)
                .foregroundStyle(.secondary)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 18) {
                FeatureRow(
                    title: "Your day, in phases",
                    detail: "Morning, Afternoon and Evening are ready to go. Rename them, change their times, start at dawn or dusk, add or remove phases."
                ) { SymbolIcon(name: "sun.horizon") }
                FeatureRow(
                    title: "Add your images",
                    detail: "Choose a Photos album or a folder of files on your Mac, then pick images for each phase. Your wallpaper won\u{2019}t change until you do."
                ) { SymbolIcon(name: "photo.on.rectangle.angled") }
                FeatureRow(
                    title: "Lives in the menu bar",
                    detail: "Close this window and Phases keeps working. Find it in the menu bar, or open Phases from Finder or Spotlight."
                ) { MenuBarSlice() }
            }
            .padding(.top, 26)
            .padding(.horizontal, 8)

            Divider().padding(.top, 24)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Toggle("Launch at Login", isOn: $launchAtLogin)
                        .toggleStyle(.checkbox)
                    Text("You can change this later in Settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 20)
                }
                Spacer()
                // Mock-up only: an offscreen window draws as inactive, so a
                // real default button would render grey. The app uses
                // Button("Open Settings").keyboardShortcut(.defaultAction).
                Text("Open Settings")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: 28)
                    .background(Color(nsColor: .systemBlue), in: .capsule)
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 36)
        .padding(.top, 32)
        .padding(.bottom, 20)
        .frame(width: 500)
        .overlay(alignment: .topLeading) {
            // [D-welcome-close]
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 18))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
                .padding(12)
        }
    }
}

struct SheetCard: View {
    var body: some View {
        WelcomeSheet()
            .background(Color(nsColor: .windowBackgroundColor), in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.separator, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .padding(30)
    }
}

@MainActor
func render(_ appearance: NSAppearance.Name) -> NSBitmapImageRep {
    let host = NSHostingView(rootView: SheetCard()
        .background(appearance == .darkAqua ? Color(white: 0.16) : Color(white: 0.88)))
    host.appearance = NSAppearance(named: appearance)
    let size = host.fittingSize
    let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.borderless], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: appearance)
    window.contentView = host
    host.frame = NSRect(origin: .zero, size: size)
    host.layoutSubtreeIfNeeded()
    window.displayIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    host.display()
    let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
    host.cacheDisplay(in: host.bounds, to: rep)
    return rep
}

MainActor.assumeIsolated {
    NSApplication.shared.setActivationPolicy(.prohibited)
    let light = render(.aqua)
    let dark = render(.darkAqua)
    let w = light.pixelsWide + dark.pixelsWide
    let h = max(light.pixelsHigh, dark.pixelsHigh)
    let combined = NSImage(size: NSSize(width: w, height: h))
    combined.lockFocus()
    light.draw(in: NSRect(x: 0, y: 0, width: light.pixelsWide, height: light.pixelsHigh))
    dark.draw(in: NSRect(x: light.pixelsWide, y: 0, width: dark.pixelsWide, height: dark.pixelsHigh))
    combined.unlockFocus()
    let png = NSBitmapImageRep(data: combined.tiffRepresentation!)!.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: outPath))
    print("wrote \(outPath) \(w)x\(h)")
}
