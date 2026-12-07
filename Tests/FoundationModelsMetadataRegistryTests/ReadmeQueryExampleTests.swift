import Foundation
import FoundationModelsMetadataRegistry
import Testing

/// Runs the example of the README section "Metadata and queries". The import is
/// not `@testable`, because a caller has only the public API.
struct ReadmeQueryExampleTests {
  @Test
  func theExampleGivesTheResultsOfItsComments() async throws {
    // README example: start
    struct Message: SearchableMetadata {
      let id: String
      let text: String
      let session: String
      let archived: Bool

      func renderBlock() -> String { text }

      var searchMetadata: SearchMetadata {
        SearchMetadata(
          ["tags": ["chat"], "archived": .bool(archived)],
          references: [
            MetadataReference(noun: "session", id: session, role: MetadataReference.Role.parent)
          ])
      }
    }

    let messages = MetadataSearcher(
      items: [
        Message(id: "m1", text: "The login page is slow.", session: "s1", archived: false),
        Message(id: "m2", text: "Login works again.", session: "s1", archived: false),
        Message(id: "m3", text: "An old login note.", session: "s2", archived: true),
      ],
      mode: .retrieval,
      defaultQuery: try SearchQuery(parsing: "not:archived", timeZone: .current))

    let login = try SearchQuery(parsing: "login #chat", timeZone: .current)
    let groups = try await messages.searchGroups(
      query: login, limit: 10, hitsPerGroup: 3, snippetLength: 80)
    // One group: the session s1, with m1 and m2.

    let archived = try SearchQuery(parsing: "login is:archived", timeZone: .current)
    let old = try await messages.search(query: archived, limit: 10, snippetLength: nil)
    // One match: m3. The query names the key of the default query.
    // README example: end

    #expect(groups.groups.map(\.parent?.id) == ["s1"])
    #expect(Set(groups.groups.flatMap(\.hits).map(\.id)) == ["m1", "m2"])
    #expect(old.hits.map(\.id) == ["m3"])
  }

  /// The example above is the text of the README. The indent is not compared.
  @Test
  func theReadmeHasThisExample() throws {
    let source = try RepositoryFiles.text(
      at: "Tests/FoundationModelsMetadataRegistryTests/ReadmeQueryExampleTests.swift")
    let lines = Self.trimmedLines(source)
    let start = try #require(lines.firstIndex(of: "// README example: start"))
    let end = try #require(lines.firstIndex(of: "// README example: end"))
    let example = lines[(start + 1)..<end].joined(separator: "\n")

    let readme = Self.trimmedLines(try RepositoryFiles.text(at: "README.md"))
    #expect(readme.joined(separator: "\n").contains("```swift\n" + example + "\n```"))
  }

  private static func trimmedLines(_ text: String) -> [String] {
    text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
  }
}
