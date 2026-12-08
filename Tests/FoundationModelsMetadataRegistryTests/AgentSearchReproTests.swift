import Foundation
import FoundationModelsExtras
import FoundationModelsMetadataRegistry
import Testing

// The standalone repro of FoundationModelsAgents (2026-12-08): a copy of its search
// (Tool/AgentSearch.swift:244) with no Agents code. It was red at registry 7b6da5a
// (rule (B) of f0b4e98 lost each visible agent) and green at 7dcd617.

/// One agent, as FoundationModelsAgents gives it to the registry.
struct ReproAgent: SearchableMetadata {
  let id: String
  let description: String
  let body: String

  /// The frontmatter keys of the agent, as the agents package gives them.
  var searchMetadata: SearchMetadata {
    SearchMetadata(["name": .text(id), "description": .text(description), "enabled": .bool(true)])
  }

  /// The id, then the description on the next line.
  func renderBlock() -> String {
    [id, description].joined(separator: "\n")
  }

  /// The body of the agent file.
  func renderBody(from block: String) -> String? {
    body
  }
}

/// The scripted embedding of the agents tests: the same vector for each text.
struct ConstantEmbedder: PooledEmbedding {
  /// The value of each component.
  static let component: Float = 0.5

  /// The count of the components of the scripted embedding of the agents tests.
  static let dimension = 8

  func embed(texts: [String]) async throws -> [[Float]] {
    texts.map { _ in [Float](repeating: Self.component, count: Self.dimension) }
  }
}

@Suite("Agents search repro")
struct AgentSearchReproTests {
  /// Gives the ids of a search in retrieval mode, as AgentSearch does.
  static func ids(of query: String, in agents: [ReproAgent], visible: Set<String>) async throws
    -> [String]
  {
    let searcher = MetadataSearcher(
      index: MetadataIndex(items: agents), mode: .retrieval, embedder: ConstantEmbedder(),
      selection: nil)
    let parsed = try SearchQuery(parsing: query, timeZone: .current)
    return try await searcher.search(
      query: parsed, filter: nil, limit: 10, snippet: nil, cursor: nil,
      visible: { visible.contains($0) }
    ).hits.map(\.id)
  }

  /// The model-visible agents and the hidden release-manager of the agents fixture library.
  static let library = [
    ReproAgent(
      id: "code-reviewer",
      description: "Reviews code for quality and best practices. This is the project copy.",
      body: "You are a code reviewer. Read the code and give specific feedback."),
    ReproAgent(
      id: "lead",
      description: "Divides a task and gives the parts to the code-reviewer and the test-writer.",
      body: "You are the lead. Divide the task into a review part and a test part."),
    ReproAgent(
      id: "test-writer", description: "Writes unit tests for the code that the prompt names.",
      body: "You are a test writer. Write unit tests for this code."),
    ReproAgent(
      id: "internal-helper",
      description: "Collects the facts that other agents need. Only a model starts it.",
      body:
        "You are a helper. Collect the facts that the prompt asks for. Give them as a short list."),
    ReproAgent(
      id: "release-manager",
      description: "Prepares the release notes for a version. Only a user starts it.",
      body: "You are a release manager. Write the release notes for this version."),
  ]

  @Test(
    "a query in the words of a hidden agent gives each visible agent (the constant embedding ranks them)"
  )
  func hiddenWordsGiveEachVisibleAgent() async throws {
    let visible: Set = ["code-reviewer", "internal-helper", "lead", "test-writer"]

    let found = try await Self.ids(
      of: "prepare the release notes for a version", in: Self.library, visible: visible)

    #expect(Set(found) == visible)
  }

  @Test("the agent whose description holds the query words comes first")
  func theMatchingAgentComesFirst() async throws {
    let agents = [
      ReproAgent(
        id: "first-agent", description: "An agent of an agent-folder test.",
        body: "You are an agent of a test."),
      ReproAgent(
        id: "later-agent", description: "Translates the documents into French.",
        body: "You are an agent of a test."),
    ]

    let found = try await Self.ids(
      of: "translate the documents", in: agents, visible: ["first-agent", "later-agent"])

    #expect(found.first == "later-agent", "\(found)")
  }
}
