import AppKit
import SwiftUI

// Mock-up renderer for the Phases welcome sheet. Not app code.
// Usage: swift welcome.swift <AppIcon.icns> <output.png>

let args = CommandLine.arguments
let icon = NSImage(contentsOfFile: args[1]) ?? NSImage(named: NSImage.applicationIconName)!
let outPath = args[2]

struct FeatureRow: View {
    var symbol: String
    var title: String
    var detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(.tint)
                .frame(width: 36)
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

struct WelcomeSheet: View {
    var icon: NSImage
    @State private var launchAtLogin = false

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: icon)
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
                    symbol: "sun.horizon",
                    title: "Your day, in phases",
                    detail: "Morning, Afternoon, and Evening are ready to go. Rename them, change their times, or start one at dawn or dusk."
                )
                FeatureRow(
                    symbol: "photo.on.rectangle.angled",
                    title: "Add your images",
                    detail: "Choose a folder or a Photos album, then pick images for each phase. Your wallpaper won't change until you do."
                )
                FeatureRow(
                    symbol: "menubar.rectangle",
                    title: "Lives in the menu bar",
                    detail: "Close this window and Phases keeps working. Find it in the menu bar, or open Phases again."
                )
            }
            .padding(.top, 26)
            .padding(.horizontal, 8)

            Divider().padding(.top, 24)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Toggle("Open Phases when you log in", isOn: $launchAtLogin)
                        .toggleStyle(.checkbox)
                    Text("You can change this later in Settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 20)
                }
                Spacer()
                // Mock-up only: an offscreen window draws as inactive, so the
                // real default button would render grey. The app would use
                // Button("Get Started").keyboardShortcut(.defaultAction).
                Text("Get Started")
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
    }
}

/// A plain sheet card: window background, rounded corners, hairline border.
struct SheetCard: View {
    var icon: NSImage
    var body: some View {
        WelcomeSheet(icon: icon)
            .background(Color(nsColor: .windowBackgroundColor), in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.separator, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .padding(30)
    }
}

@MainActor
func render(_ appearance: NSAppearance.Name) -> NSBitmapImageRep {
    let host = NSHostingView(rootView: SheetCard(icon: icon)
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
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    let light = render(.aqua)
    let dark = render(.darkAqua)
    let w = light.pixelsWide + dark.pixelsWide
    let h = max(light.pixelsHigh, dark.pixelsHigh)
    let combined = NSImage(size: NSSize(width: w, height: h))
    combined.lockFocus()
    light.draw(in: NSRect(x: 0, y: 0, width: light.pixelsWide, height: light.pixelsHigh))
    dark.draw(in: NSRect(x: light.pixelsWide, y: 0, width: dark.pixelsWide, height: dark.pixelsHigh))
    combined.unlockFocus()
    let tiff = combined.tiffRepresentation!
    let png = NSBitmapImageRep(data: tiff)!.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: outPath))
    print("wrote \(outPath) \(w)x\(h)")
}
