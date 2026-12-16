import Testing
@testable import PhasesLogic

/// [D-sidebar-photo-picker]
struct SidebarPhotoTests {
  @Test func nothingStoredReadsAsLunar1() {
    #expect(SidebarPhoto(stored: nil) == .lunar1)
  }

  @Test func anUnknownStoredNameReadsAsTheDefault() {
    #expect(SidebarPhoto(stored: "lunar9") == .lunar1)
    #expect(SidebarPhoto(stored: "") == .lunar1)
  }

  @Test func storedNamesRoundTrip() {
    for photo in SidebarPhoto.allCases {
      #expect(SidebarPhoto(stored: photo.rawValue) == photo)
    }
    #expect(SidebarPhoto(stored: "none") == SidebarPhoto.none)
  }

  @Test func menuOffersNoneThenLunar1To4() {
    #expect(SidebarPhoto.allCases.map(\.title) == ["None", "Lunar 1", "Lunar 2", "Lunar 3", "Lunar 4"])
    #expect(SidebarPhoto.photos == [.lunar1, .lunar2, .lunar3, .lunar4])
  }

  @Test func assetNamesAreLunar1To4AndNoneHasNone() {
    #expect(SidebarPhoto.none.assetName == nil)
    #expect(SidebarPhoto.photos.map(\.assetName) == ["lunar1", "lunar2", "lunar3", "lunar4"])
  }

  @Test func eachPhotoHasAStrengthInTheChosenRange() {
    for photo in SidebarPhoto.photos {
      #expect((0.15...0.25).contains(photo.strength))
    }
  }
}
