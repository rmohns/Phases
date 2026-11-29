import SwiftUI

/// [D-empty-grid-add] Shown in the phase editor in place of the grid while
/// the library has no image sources: the same Add Photos Album… and Add
/// Folder… as Settings' + menu [D-photos-sources], without leaving the
/// editor.
struct EmptyLibraryPrompt: View {
  var scheduler: WallpaperScheduler
  @State private var isPicking = false
  @State private var isChoosingAlbum = false

  private var library: ImageLibrary { scheduler.library }

  var body: some View {
    VStack(spacing: 6) {
      Image(systemName: "photo.on.rectangle.angled")
        .font(.system(size: 32))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
        .padding(.bottom, 4)
      Text("No Images Yet")
        .font(.headline)
      Text("Add a Photos album or a folder of images to choose from.")
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
      HStack(spacing: 12) {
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
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 40)
    .padding(.horizontal, 20)
    .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
      guard case .success(let url) = result else { return }
      let started = url.startAccessingSecurityScopedResource()
      defer { if started { url.stopAccessingSecurityScopedResource() } }
      _ = library.addFolder(url)
      scheduler.evaluate(reloadingLibrary: false)
    }
    .sheet(isPresented: $isChoosingAlbum) {
      PhotosAlbumSheet(library: library) { collection in
        _ = library.addPhotos(collection)
        scheduler.evaluate(reloadingLibrary: false)
      }
    }
  }
}
