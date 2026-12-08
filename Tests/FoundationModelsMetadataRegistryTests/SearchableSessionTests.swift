import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// `SearchableSession` gives one key for each flat filter of a session list,
/// and `SearchMetadata.noun(_:id:name:)` gives the one form of a reference to
/// another noun.
@Suite struct SearchableSessionTests {
  static let sessionID = "01JF0000000000000000000001"
  static let parentID = "01JF0000000000000000000002"
  static let starterID = "01JF0000000000000000000003"

  /// 2026-12-01T00:00:00Z, in seconds since the reference date of `Date`.
  static let created = Date(timeIntervalSince1970: 1_796_083_200)

  /// A session from the JSON form of `SessionSummary`, so that the tests need no
  /// `ULID` module.
  static func session(_ members: String = "") throws -> SearchableSession {
    let start = created.timeIntervalSinceReferenceDate
    let json = """
      {"id": "\(sessionID)", "agentID": "default", "workingDirectory": "file:///Users/a/work",
       "tags": ["red", "blue"], "kind": "subagent", "state": "needsInput", "origin": "tool",
       "createdAt": \(start), "updatedAt": \(start + 86_400), "isLive": false,
       "lastSummary": "zebra summary", "recap": "yak recap"\(members)}
      """
    return SearchableSession(try JSONDecoder().decode(SessionSummary.self, from: Data(json.utf8)))
  }

  /// The first page of a list filter over sessions.
  static func page(_ filter: String, _ sessions: [SearchableSession]) throws -> Page<
    SearchableSession
  > {
    try SearchQuery.listPage(
      of: sessions, filter: filter, order: nil, request: PageRequest(size: nil, cursor: nil),
      list: "sessions", timeZone: .gmt)
  }

  /// The ids of the sessions that a list filter keeps.
  static func ids(_ filter: String, _ sessions: [SearchableSession]) throws -> [String] {
    try page(filter, sessions).items.map(\.id)
  }

  @Test func theIdIsTheTextOfTheULID() throws {
    #expect(try Self.session().id == Self.sessionID)
  }

  @Test(arguments: [
    "id:\(sessionID)", "workingDirectory:/Users/a/work", "#red", "tags:blue", "kind:subagent",
    "state:needsInput", "origin:tool", "agent:default", "agent.id:default",
    "created:2026-12-01", "updated:2026-12-02",
  ])
  func eachKeyFindsTheSession(filter: String) throws {
    #expect(try Self.ids(filter, [Self.session()]) == [Self.sessionID])
  }

  @Test(arguments: [
    "title:Plan", "name:Plan", "agent:Helper", "agent.name:Helper", "agent:default",
    "parentID:\(parentID)", "startedBy:\(starterID)", "pinnedAt:2026-12-01",
    "lastUsedAt:2026-12-01",
  ])
  func eachSetValueFindsTheSession(filter: String) throws {
    let start = Self.created.timeIntervalSinceReferenceDate
    let session = try Self.session(
      """
      , "title": "Plan", "agentName": "Helper", "parentID": "\(Self.parentID)",
      "startedBy": "\(Self.starterID)", "pinnedAt": \(start), "lastUsedAt": \(start)
      """)

    #expect(try Self.ids(filter, [session]) == [Self.sessionID])
  }

  @Test func theIdOfTheAgentIsNotItsName() throws {
    let session = try Self.session(#", "agentName": "Helper""#)

    #expect(try Self.ids("agent.name:default", [session]).isEmpty)
    #expect(try Self.ids("agent.id:Helper", [session]).isEmpty)
  }

  @Test func aValueThatIsNotSetGivesNoKey() throws {
    let keys = try Self.session().searchMetadata.values.keys

    for key in ["title", "name", "agent.name", "parentid", "startedby", "pinnedat", "lastusedat"] {
      #expect(!keys.contains(key))
    }
  }

  @Test(arguments: ["lastSummary:zebra", "recap:yak", "slug:x", "archivedAt:2026-12-01"])
  func aLongTextOrAnOldFormIsNotAKey(filter: String) throws {
    let page = try Self.page(filter, [Self.session(#", "archivedAt": 0"#)])

    #expect(page.items.isEmpty)
    #expect(page.unknownKeys.count == 1)
  }

  @Test func aSessionInTheTrashIsHiddenUntilAFilterNamesTrashed() throws {
    let start = Self.created.timeIntervalSinceReferenceDate
    let trashed = try Self.session(", \"trashedAt\": \(start)")

    #expect(try Self.ids("#red", [trashed]).isEmpty)
    #expect(try Self.ids("is:trashed", [trashed]) == [Self.sessionID])
    #expect(try Self.ids("not:trashed", [Self.session()]) == [Self.sessionID])
    #expect(try Self.page("is:trashed", [Self.session()]).unknownKeys.isEmpty)
  }

  @Test func theBlockIsTheTitleOrTheShortID() throws {
    let untitled = try Self.session()

    #expect(try Self.session(#", "title": "Plan""#).renderBlock() == "Plan")
    #expect(untitled.renderBlock() == untitled.summary.shortID)
    #expect(untitled.renderBody(from: untitled.renderBlock()) == nil)
  }

  @Test func aNounGivesItsIdItsNameAndBoth() {
    #expect(
      SearchMetadata.noun("agent", id: "a1", name: "Helper") == [
        "agent": ["a1", "Helper"], "agent.id": "a1", "agent.name": "Helper",
      ])
    #expect(SearchMetadata.noun("agent", id: "a1", name: nil) == ["agent": ["a1"], "agent.id": "a1"])
    #expect(SearchMetadata.noun("agent", id: "a1", name: "  ") == ["agent": ["a1"], "agent.id": "a1"])
  }
}
