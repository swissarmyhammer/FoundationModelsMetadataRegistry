import Foundation
import FoundationModelsExtras
// The SPI types of a measurement are public types too, so they are named here.
@_spi(Measurement) import FoundationModelsMetadataRegistry
import FoundationModelsRanker
import Testing

/// A public type of the registry must not have the name of a public type of
/// FoundationModelsExtras or FoundationModelsRanker.
///
/// A catalog package imports the registry, Extras and the Ranker together. Two
/// public types with one name make each unqualified use of that name ambiguous
/// in the package, which is a compile error there (Extras `SearchPage`,
/// 2026-12-08). Extras cannot see this package, so the check is here.
///
/// The check is the COMPILER: this file imports the three modules, as a catalog
/// package does, and names each public type of the registry with no module. A
/// clash with Extras or the Ranker makes the name ambiguous, and this test
/// target does not build. The compiler reads the checked-out dependencies, so
/// the check follows each pin move. The second test keeps the list whole: it
/// reads the sources of the registry and fails when a public type is not named
/// here.
@Suite struct PublicNameClashTests {
  /// An item for the generic types.
  struct Item: SearchableMetadata {
    let id: String
    func renderBlock() -> String { id }
  }

  /// Each public top-level type of the registry, by its name, named with no
  /// module.
  static let namedTypes: [String: Any.Type] = [
    "CatalogName": CatalogName.self,
    "CatalogPersistence": CatalogPersistence.self,
    "DecisionConfig": DecisionConfig.self,
    "DecisionTierUnavailable": DecisionTierUnavailable.self,
    "MetadataDiagnostic": MetadataDiagnostic.self,
    "MetadataIndex": MetadataIndex<Item>.self,
    "MetadataParent": MetadataParent.self,
    "MetadataReference": MetadataReference.self,
    "MetadataScalar": MetadataScalar.self,
    "MetadataSearcher": MetadataSearcher<Item>.self,
    "MetadataValue": MetadataValue.self,
    "RetrievalExplanation": RetrievalExplanation.self,
    "SearchableMetadata": (any SearchableMetadata).self,
    "SearchableSession": SearchableSession.self,
    "SearchCursor": SearchCursor.self,
    "SearchCursorMismatch": SearchCursorMismatch.self,
    "SearchDateRange": SearchDateRange.self,
    "SearchGroup": SearchGroup<Item>.self,
    "SearchGroupPage": SearchGroupPage<Item>.self,
    "SearchHit": SearchHit<Item>.self,
    "SearchMetadata": SearchMetadata.self,
    "SearchMode": SearchMode.self,
    "SearchPage": SearchPage<Item>.self,
    "SearchQuery": SearchQuery.self,
    "SearchQueryError": SearchQueryError.self,
    "SearchSignal": SearchSignal.self,
    "SearchSnippet": SearchSnippet.self,
    "SearchTier": SearchTier.self,
    "SearchWork": SearchWork.self,
    "SharedCatalogEmbedding": SharedCatalogEmbedding<Item>.self,
    "SStem": SStem.self,
    "StoredCatalogDropReason": StoredCatalogDropReason.self,
    "TargetVisibility": TargetVisibility.self,
  ]

  /// The deprecated public types of the registry, by their names. They are
  /// named with no module in `namesOfDeprecatedTypes()`.
  static let deprecatedNames: Set = ["Weights"]

  /// Names each deprecated public type with no module, for the compiler check
  /// only: nothing calls it. A declaration marked deprecated can name a
  /// deprecated type with no warning, and the compiler still checks that the
  /// name is not ambiguous.
  @available(*, deprecated, message: "only for the compiler check of the names")
  static func namesOfDeprecatedTypes() -> [Any.Type] {
    [Weights.self]
  }

  /// The names of the public top-level types in the sources of the registry.
  static func publicTypeNames() throws -> Set<String> {
    let sources = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
      .appendingPathComponent("Sources/FoundationModelsMetadataRegistry")
    let declaration = try Regex(
      #"^public (?:[a-z]+ )*(?:struct|enum|class|actor|protocol|typealias) ([A-Za-z_][A-Za-z0-9_]*)"#
    ).anchorsMatchLineEndings()
    var names: Set<String> = []
    let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
    for case let file as URL in files where file.pathExtension == "swift" {
      let text = try String(contentsOf: file, encoding: .utf8)
      for match in text.matches(of: declaration) {
        if let name = match.output[1].substring { names.insert(String(name)) }
      }
    }
    return names
  }

  @Test func eachPublicTypeIsNamedWithNoModule() throws {
    let names = try Self.publicTypeNames()

    #expect(!names.isEmpty)
    #expect(
      names == Set(Self.namedTypes.keys).union(Self.deprecatedNames),
      "add each new public type to `namedTypes`, and remove each removed one")
  }
}
