import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// A list can change the order of a search, but never remove an item that the
/// embedding alone would give (FoundationModelsAgents, 2026-12-08).
struct NoLostHitTests {
  static let items = [
    QueryItem("code-reviewer", "Reviews code for quality and best practices."),
    QueryItem("internal-helper", "Helps with internal chores."),
    QueryItem("lead", "Leads the team of agents."),
    QueryItem("test-writer", "Writes unit tests for the code that the prompt names."),
    QueryItem("release-manager", "Prepares the release notes for a version."),
  ]

  /// The items that the caller can see: each one but the release manager.
  static let visible: Set = ["code-reviewer", "internal-helper", "lead", "test-writer"]

  /// A searcher whose embedder gives one constant vector for each text, so the
  /// cosine is the same for each item.
  static func constantSearcher(
    items: [QueryItem] = items, queries: [String]
  ) async -> MetadataSearcher<QueryItem> {
    let texts = items.map(\.block) + queries
    let embedder = FakeEmbedder(
      vectorsByText: Dictionary(uniqueKeysWithValues: texts.map { ($0, [0.5, 0.5]) }))
    let searcher = MetadataSearcher(items: items, mode: .retrieval, embedder: embedder)
    await searcher.waitForEmbeddings()
    return searcher
  }

  @Test func aQueryWithNoWordOfAnyItemGivesEachItemWithAConstantEmbedding() async throws {
    let query = "prepare the release notes for a version"
    let searcher = await Self.constantSearcher(queries: [query])

    let page = try await searcher.search(
      query: .gmt(query), limit: 10, snippetLength: nil, visible: { Self.visible.contains($0) })

    #expect(Set(page.hits.map(\.id)) == Self.visible)
  }

  /// With a constant embedding the cosine list ties each item. A tie gives no
  /// item a better place, so the item with the words of the query is first.
  @Test func aCosineTieDoesNotPutAnItemWithNoWordFirst() async throws {
    let items = [
      QueryItem("first-agent", "An agent of an agent-folder test. You are an agent of a test."),
      QueryItem("later-agent", "Translates the documents into French. You are an agent of a test."),
    ]
    let query = "translate the documents"
    let searcher = await Self.constantSearcher(items: items, queries: [query])

    let page = try await searcher.search(query: .gmt(query), limit: 10, snippetLength: nil)

    #expect(page.hits.first?.id == "later-agent")
    #expect(Set(page.hits.map(\.id)) == ["first-agent", "later-agent"])
  }

  /// With no vector yet (the first search does not wait for the embed), a query
  /// in the words of a hidden agent still gives each visible agent that a word
  /// of the query finds.
  @Test func theAgentsCaseWithNoVectorYet() async throws {
    let searcher = MetadataSearcher(
      items: AgentSearchReproTests.library, mode: .retrieval, onDiagnostic: { _ in })
    let page = try await searcher.search(
      query: .gmt("prepare the release notes for a version"), limit: 10, snippetLength: nil,
      visible: { Self.visible.contains($0) })

    #expect(Set(page.hits.map(\.id)) == Self.visible)
  }
}
