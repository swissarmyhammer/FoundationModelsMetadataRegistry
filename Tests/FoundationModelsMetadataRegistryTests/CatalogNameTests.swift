import Testing

@testable import FoundationModelsMetadataRegistry

/// The name rule of a catalog item (Agent Skills specification).
@Suite struct CatalogNameTests {
  /// The longest valid name.
  static let longest = String(repeating: "a", count: CatalogName.maxCharacters)

  @Test(arguments: ["a", "no-push", "a1-b2", "9", longest])
  func aValidName(name: String) {
    #expect(CatalogName.isValid(name))
  }

  @Test(arguments: ["", "-a", "a-", "a--b", "A", "a_b", "é", "a b", "١", longest + "a"])
  func anInvalidName(name: String) {
    #expect(!CatalogName.isValid(name))
  }
}
