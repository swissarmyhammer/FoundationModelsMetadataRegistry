/// The metadata of an item that other items are a part of, for example the
/// session of a message. A searcher keeps it one time for all these items.
///
/// The parent itself is not a result of the search, unless the catalog also has
/// it as an item.
public struct MetadataParent: Sendable, Hashable {
  /// The noun and the id of a parent, as the `MetadataReference` with the role
  /// `parent` of its items gives them.
  public struct ID: Sendable, Hashable {
    /// The noun of the parent, for example `session`.
    public let noun: String

    /// The id of the parent.
    public let id: String

    /// Makes the id of a parent.
    ///
    /// - Parameters:
    ///   - noun: the noun of the parent.
    ///   - id: the id of the parent.
    public init(noun: String, id: String) {
      self.noun = noun
      self.id = id
    }
  }

  /// The noun and the id of the parent.
  public let id: ID

  /// The metadata of the parent.
  public let metadata: SearchMetadata

  /// Makes the metadata of a parent.
  ///
  /// - Parameters:
  ///   - noun: the noun of the parent, as in the reference of its items.
  ///   - id: the id of the parent, as in the reference of its items.
  ///   - metadata: the metadata of the parent.
  public init(noun: String, id: String, metadata: SearchMetadata) {
    self.id = ID(noun: noun, id: id)
    self.metadata = metadata
  }
}

/// The parents that a searcher has, and the keys that an item can take from its
/// parent.
struct MetadataParents: Sendable {
  /// The keys that an item takes from its parent, in lower case.
  let keys: Set<String>

  /// The metadata of each parent.
  private(set) var metadata: [MetadataParent.ID: SearchMetadata] = [:]

  /// Makes the parents of a searcher.
  ///
  /// - Parameters:
  ///   - keys: `SearchableMetadata.keysFromParent`.
  ///   - parents: the parents. The last one of two with the same id counts.
  init(keys: Set<String>, parents: [MetadataParent]) {
    self.keys = Set(keys.map { $0.lowercased() })
    update(parents, removing: [])
  }

  /// Adds, replaces and removes parents. A parent in both lists is an update.
  mutating func update(_ parents: [MetadataParent], removing: [MetadataParent.ID]) {
    for id in removing { metadata[id] = nil }
    for parent in parents { metadata[parent.id] = parent.metadata }
  }

  /// What the metadata tests read of an item.
  ///
  /// - Parameters:
  ///   - id: the id of the item.
  ///   - item: the metadata of the item.
  ///   - canSeeTarget: whether the caller can see the target of a reference, or
  ///     `nil`. A hidden reference is removed, also a hidden parent.
  /// - Returns: the facts of the item.
  func facts(id: String, metadata: SearchMetadata, canSeeTarget: TargetVisibility? = nil)
    -> SearchFacts
  {
    let item = metadata.visible(to: canSeeTarget)
    return SearchFacts(id: id, metadata: item, keysFromParent: keys) {
      item.parent.flatMap { self.metadata[MetadataParent.ID(noun: $0.noun, id: $0.id)] }
    }
  }
}

/// What a metadata test reads of one item: its id, its metadata, and the named
/// keys of its parent.
struct SearchFacts {
  /// The id of the item.
  let id: String

  /// The metadata of the item.
  let metadata: SearchMetadata

  /// The keys that the item takes from its parent, in lower case.
  let keysFromParent: Set<String>

  /// Gives the metadata of the parent. It is called only for a key that the item
  /// does not have and takes from its parent.
  let parent: () -> SearchMetadata?

  /// The metadata that has the values of a key: that of the item, or that of its
  /// parent when the item does not have the key and takes it from its parent.
  /// The values of the two are never joined.
  func source(of key: String) -> SearchMetadata {
    guard keysFromParent.contains(key), !metadata.hasKey(key) else { return metadata }
    return parent() ?? metadata
  }

  /// Whether the item has a key, or takes it from its parent.
  func hasKey(_ key: String) -> Bool {
    source(of: key).hasKey(key)
  }
}

extension MetadataSearcher {
  /// Adds, replaces and removes the metadata of parents.
  ///
  /// A parent is the item of the reference with the role `parent`, for example
  /// the session of a message. The items take the keys of
  /// `SearchableMetadata.keysFromParent` from it. So a change of the session is
  /// one change here, and not an update of each message. It renders, embeds and
  /// saves nothing.
  ///
  /// Each search that starts after this call reads the new metadata. When a parent
  /// is removed and items still refer to it, these items have only their own
  /// metadata.
  ///
  /// The parents are not a part of the stored catalog. Give them to the
  /// initializer at each start.
  ///
  /// - Parameters:
  ///   - parents: the parents to add or to replace.
  ///   - removing: the parents to remove. One that is also in `parents` stays. An
  ///     unknown one is ignored. Defaults to none.
  public func update(parents: [MetadataParent], removing: [MetadataParent.ID] = []) {
    self.parents.update(parents, removing: removing)
  }

  /// Reports one time that the items take keys from their parents and that this
  /// searcher has no parent. A term such as `not:archived` then passes for each
  /// item.
  func reportMissingParents() {
    guard !didReportMissingParents, !parents.keys.isEmpty, parents.metadata.isEmpty,
      index.entries.contains(where: { $0?.metadata.parent != nil })
    else { return }
    didReportMissingParents = true
    onDiagnostic(.parentMetadataMissing)
  }
}
