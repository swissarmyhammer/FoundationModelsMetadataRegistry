import Foundation
import FoundationModelsExtras

/// A session of FoundationModelsExtras as an item of a catalog: the one set of
/// session keys for each package that searches or lists sessions.
///
/// It wraps `SessionSummary` and does not conform it directly: the id of a
/// summary is a `ULID`, and a second `id` of type `String` would make
/// `summary.id` ambiguous in each host. A host maps a page of these items to
/// its own items with `Page.map`.
///
/// The keys (decision of the coordinator, 2026-12-08):
///
/// | Key | Value |
/// |---|---|
/// | `id` | the session id (each item has it) |
/// | `name`, `title` | the title, when the session has one |
/// | `agent`, `agent.id`, `agent.name` | `SearchMetadata.noun(_:id:name:)` of the agent |
/// | `workingDirectory` | the path of the working folder |
/// | `tags` | the tags |
/// | `kind`, `state`, `origin` | the raw value |
/// | `parentID`, `startedBy` | the session id, when it is set |
/// | `created`, `updated` | `createdAt`, `updatedAt` |
/// | `pinnedAt`, `lastUsedAt` | the date, when it is set |
/// | `trashed` | `true` when the session has a `trashedAt` (`Trash.metadataKey`) |
///
/// The long texts (the slug, the recap and the last summary) are not keys: the
/// host keeps them as the body of its own search item.
public struct SearchableSession: SearchableMetadata, Equatable {
  /// The noun of the agent of a session, for the keys of
  /// `SearchMetadata.noun(_:id:name:)`.
  public static let agentNoun = "agent"

  /// The keys of a session that are not general keys of `SearchMetadata.Key`.
  public enum Key {
    /// The title of the session. It is also `SearchMetadata.Key.name`.
    public static let title = "title"

    /// The path of the working folder.
    public static let workingDirectory = "workingDirectory"

    /// The kind of the session (`SessionKind`).
    public static let kind = "kind"

    /// The work state of the session (`SessionState`).
    public static let state = "state"

    /// How the session started (`SessionDirectoryOrigin`).
    public static let origin = "origin"

    /// The id of the parent session.
    public static let parentID = "parentID"

    /// The id of the root session that started this session.
    public static let startedBy = "startedBy"

    /// The time of the pin.
    public static let pinnedAt = "pinnedAt"

    /// The time of the last use.
    public static let lastUsedAt = "lastUsedAt"
  }

  /// The session.
  public let summary: SessionSummary

  /// Wraps a session.
  ///
  /// - Parameter summary: the session.
  public init(_ summary: SessionSummary) {
    self.summary = summary
  }

  /// The session id, as text.
  public var id: String { String(describing: summary.id) }

  /// The title of the session, or its short id when it has no title.
  public func renderBlock() -> String {
    summary.title ?? summary.shortID
  }

  /// The keys of the session. See the table of the type.
  public var searchMetadata: SearchMetadata {
    var values: [String: MetadataValue] = [
      Key.workingDirectory: .text(summary.workingDirectory.path),
      SearchMetadata.Key.tags: .list(summary.tags.sorted().map { .text($0) }),
      Key.kind: .text(summary.kind.rawValue),
      Key.state: .text(summary.state.rawValue),
      Key.origin: .text(summary.origin.rawValue),
      SearchMetadata.Key.created: .date(summary.createdAt),
      SearchMetadata.Key.updated: .date(summary.updatedAt),
      SearchMetadata.Key.trashed: .bool(summary.trashedAt != nil),
    ]
    values.merge(
      SearchMetadata.noun(Self.agentNoun, id: summary.agentID, name: summary.agentName)
    ) { own, _ in own }
    if let title = summary.title {
      values[Key.title] = .text(title)
      values[SearchMetadata.Key.name] = .text(title)
    }
    if let parentID = summary.parentID { values[Key.parentID] = .text(String(describing: parentID)) }
    if let startedBy = summary.startedBy {
      values[Key.startedBy] = .text(String(describing: startedBy))
    }
    if let pinnedAt = summary.pinnedAt { values[Key.pinnedAt] = .date(pinnedAt) }
    if let lastUsedAt = summary.lastUsedAt { values[Key.lastUsedAt] = .date(lastUsedAt) }
    return SearchMetadata(values)
  }

  /// A session has no body here: the host keeps the long texts in its own
  /// search item.
  public func renderBody(from block: String) -> String? { nil }
}
