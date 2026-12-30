import SwiftUI

/// [D-empty-grid-add] [D-empty-sources-add] Shown while the library has no
/// image sources: in the phase editor in place of the grid, and in Settings
/// in place of the Image Sources list. The same Add Photos Album… and Add
/// Folder… as Settings' + menu [D-photos-sources]. One view for both places,
/// so they can't drift apart.
struct EmptyLibraryPrompt: View {
  var scheduler: WallpaperScheduler
  /// Settings' box takes dropped folders; the grid doesn't.
  var showsDropHint = false
  /// The new source's ID, so Settings can select its row.
  var onAdded: (String) -> Void = { _ in }
  @State private var isPicking = false
  @State private var isChoosingAlbum = false

  private var library: ImageLibrary { scheduler.library }

  var body: some View {
    VStack(spacing: 6) {
      Image(systemName: "photo.on.rectangle.angled")
        .font(.system(size: 32))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
        // The symbol's weight sits right of its frame's center (the angled
        // photo behind sticks out to the right); centered on its frame it
        // looks too far right (author, 2026-11-30).
        .offset(x: -3)
        .padding(.bottom, 4)
      Text("No Images Yet")
        .font(.headline)
      // [D-setup-says-several]
      Text("Add one or more Photos albums or folders, then pick images for each phase.")
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
      // The same size, whatever their titles' lengths.
      EqualWidthHStack(spacing: 12) {
        // With no Photos library to offer (test mode without the fake one
        // [D-fake-photos]), only folders, as in Settings.
        if library.photos != nil {
          Button { isChoosingAlbum = true } label: {
            Text("Add Photos Album…").frame(maxWidth: .infinity)
          }
          .accessibilityIdentifier("emptyAddPhotosAlbum")
        }
        Button { isPicking = true } label: {
          Text("Add Folder…").frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("emptyAddFolder")
      }
      .controlSize(.large)
      .fixedSize()
      .padding(.top, 12)
      if showsDropHint {
        // [D-settings-help-size]
        Text("Or drag folders here.")
          .foregroundStyle(.secondary)
          .padding(.top, 4)
      }
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 40)
    .padding(.horizontal, 20)
    .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
      guard case .success(let url) = result else { return }
      let started = url.startAccessingSecurityScopedResource()
      defer { if started { url.stopAccessingSecurityScopedResource() } }
      added(library.addFolder(url))
    }
    .sheet(isPresented: $isChoosingAlbum) {
      PhotosAlbumSheet(library: library) { collection in
        added(library.addPhotos(collection))
      }
    }
  }

  private func added(_ result: ImageLibrary.AddResult) {
    switch result {
    case .added(let id), .existing(let id):
      onAdded(id)
    }
    scheduler.evaluate(reloadingLibrary: false)
  }
}
