import Foundation

/// The one search of a catalog: it applies a `SearchQuery` (see `QUERY.md`).
extension MetadataSearcher {
  /// Searches the catalog with a query.
  ///
  /// The default query of the catalog, `visible` and the tests of the query
  /// apply before a tier ranks and before the limit, so a page is full when
  /// enough items pass. Do not filter the result.
  ///
  /// The order comes from the tier that `SearchMode` selects. The retrieval tier
  /// gives the items that have each rare word of the query first, when `.bm25` and
  /// `.trigram` are both in use. Then the better rank of the short metadata and
  /// the long text counts, and then the catalog order. A query with no
  /// ranking text asks no tier: the newest `updated` comes first, and the
  /// items with no date come last. A query with no plain word outside each
  /// "or" and each "not" gives each item that passes: the items that the tier
  /// does not find come after the others, as a list.
  ///
  /// **This is a ranking, not a filter.** With an embedder, it ranks each item that has
  /// a vector and excludes none of them for a plain word. A list with a filter uses
  /// `SearchQuery.matches(_:defaultQuery:parent:)` and `SearchQuery.unknownKeys(in:parents:)`.
  ///
  /// With `.auto`, a model tier that fails gives the order of the retrieval
  /// tier, and `SearchPage.tier` says so. A retrieval page is an order only.
  /// It makes no claim that an item is relevant. With `.selection` or
  /// `.decision`, the error goes to the caller.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - filter: a query that is only a test, as in
  ///     `SearchQuery.matches(_:defaultQuery:parent:)`: an item that does not pass
  ///     it is not in the result, and its plain words do not rank. Defaults to
  ///     none.
  ///   - limit: the maximum number of matches of the page. `limit <= 0` gives
  ///     an empty page.
  ///   - snippetLength: the maximum number of characters of a snippet, or
  ///     `nil` for no snippets.
  ///   - cursor: `SearchPage.next` of the page before, or `nil` for the first
  ///     page.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  /// - Returns: the page.
  /// - Throws: `SearchCursorMismatch` for a cursor of another search;
  ///   `SelectionTierUnavailable` or `DecisionTierUnavailable` when the mode
  ///   names a tier that is not configured; the error of a model tier that the
  ///   mode names; `CancellationError`.
  public func search(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    snippetLength: Int?,
    cursor: SearchCursor? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> SearchPage<Item> {
    try await recordedSearch(limit: limit) {
      let ranked = try await self.ranked(
        query, filter: filter, limit: limit, isGrouped: false, cursor: cursor, visible: visible)
      let (slots, next) = ranked.page(of: ranked.slots.map { [$0] }, limit: limit)
      let hits = slots.joined().compactMap { ranked.hit($0, snippetLength: snippetLength) }
      return SearchAnswer(
        value: SearchPage(
          hits: hits, tier: ranked.tier, next: next, unknownKeys: ranked.unknownKeys),
        tier: ranked.tier,
        signals: ranked.signals, count: hits.count)
    }
  }

  /// Searches the catalog with a query, and groups the matches by their
  /// parent (`SearchMetadata.parent`). An item with no parent is a group of
  /// its own.
  ///
  /// The search is that of `search(query:filter:limit:snippetLength:cursor:visible:)`.
  /// The group with the best match comes first.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - limit: the maximum number of groups of the page. `limit <= 0` gives
  ///     an empty page.
  ///   - hitsPerGroup: the maximum number of matches to give for a group.
  ///   - snippetLength: the maximum number of characters of a snippet, or
  ///     `nil` for no snippets.
  ///   - cursor: `SearchGroupPage.next` of the page before, or `nil` for the
  ///     first page.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  /// - Returns: the page.
  /// - Throws: what `search(query:filter:limit:snippetLength:cursor:visible:)`
  ///   throws.
  public func searchGroups(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    hitsPerGroup: Int,
    snippetLength: Int?,
    cursor: SearchCursor? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> SearchGroupPage<Item> {
    try await recordedSearch(limit: limit) {
      let ranked = try await self.ranked(
        query, filter: filter, limit: limit, isGrouped: true, cursor: cursor, visible: visible)
      let (groups, next) = ranked.page(of: ranked.groups, limit: limit)
      let results = groups.map { slots in
        SearchGroup(
          parent: ranked.index.entries[slots[0]]?.metadata.parent,
          hitCount: slots.count,
          hits: slots.prefix(max(0, hitsPerGroup)).compactMap {
            ranked.hit($0, snippetLength: snippetLength)
          })
      }
      return SearchAnswer(
        value: SearchGroupPage(
          groups: results, tier: ranked.tier, next: next, unknownKeys: ranked.unknownKeys),
        tier: ranked.tier,
        signals: ranked.signals, count: results.count)
    }
  }

  // MARK: - The order

  /// The order of one search, before it is cut into a page.
  private struct Ranked {
    /// The tier that gave the order.
    let tier: SearchTier

    /// The signals that ranked, for the span.
    let signals: [RegistryTelemetry.Signal]

    /// The index that the slots are of.
    let index: MetadataIndex<Item>

    /// The slots of the matches, the best one first.
    let slots: [Int]

    /// The keys of the matches or the groups that the pages before gave (see
    /// `SearchCursor.Place.given`).
    let given: [String]

    /// Whether the units are groups.
    let isGrouped: Bool

    /// The digest for the next cursor.
    let fingerprint: Data

    /// The tokens of the ranking text, for the snippets.
    let queryTokens: Set<String>

    /// The vector of the ranking text, for the part that a snippet shows, or
    /// `nil` when the cosine signal did not rank.
    let queryVectors: PreparedQueryVectors?

    /// The keys of the query that no item has.
    let unknownKeys: [String]

    /// The slots of each parent, the group with the best match first.
    var groups: [[Int]] {
      var places: [String: Int] = [:]
      var groups: [[Int]] = []
      for slot in slots {
        guard let parent = index.entries[slot]?.metadata.parent else {
          groups.append([slot])
          continue
        }
        let key = Self.groupKey(of: parent)
        if let place = places[key] {
          groups[place].append(slot)
        } else {
          places[key] = groups.count
          groups.append([slot])
        }
      }
      return groups
    }

    /// The key of a group of a parent. The length keeps the noun and the id apart.
    static func groupKey(of parent: MetadataReference) -> String {
      "p\(parent.noun.count) \(parent.noun)\(parent.id)"
    }

    /// The key of a match, or of the group of a match, in a cursor.
    ///
    /// - Parameters:
    ///   - entry: the entry of the match.
    ///   - isGrouped: whether the units are groups.
    /// - Returns: the key: the group key of its parent, or `i` and its id.
    static func unitKey(of entry: MetadataIndex<Item>.Entry, isGrouped: Bool) -> String {
      if isGrouped, let parent = entry.metadata.parent { return groupKey(of: parent) }
      return "i" + entry.item.id
    }

    /// Cuts one page. The units that the pages before gave are not in `units`.
    ///
    /// - Parameters:
    ///   - units: the matches or the groups, in order.
    ///   - limit: the maximum count of units.
    /// - Returns: the units of the page, and the cursor of the next page.
    func page(of units: [[Int]], limit: Int) -> (units: ArraySlice<[Int]>, next: SearchCursor?) {
      guard limit > 0 else { return ([], nil) }
      let page = units.prefix(limit)
      let remaining = units.dropFirst(limit)
      guard !remaining.isEmpty else { return (page, nil) }
      let place: SearchCursor.Place =
        switch tier {
        case .listing, .retrieval:
          .given(
            given
              + page.compactMap { unit in
                index.entries[unit[0]].map { Self.unitKey(of: $0, isGrouped: isGrouped) }
              })
        case .selection, .decision:
          .remaining(remaining.joined().compactMap { index.entries[$0]?.item.id })
        }
      return (page, SearchCursor(tier: tier, place: place, fingerprint: fingerprint))
    }

    /// The hit of a slot.
    func hit(_ slot: Int, snippetLength: Int?) -> SearchHit<Item>? {
      index.entries[slot].map { entry in
        SearchHit(
          id: entry.item.id, item: entry.item, block: entry.block,
          snippet: snippetLength.map { length in
            let longText = entry.item.textForWords(from: entry.block)
            // An item with only short metadata shows its block.
            return SearchSnippet(
              of: queryTokens, in: longText.isEmpty ? entry.block : longText,
              maximumLength: length,
              bestPartStart: bestPartStart(slot, entry: entry, in: longText))
          })
      }
    }

    /// The offset, in characters, of the part of a long text that the embedding
    /// found best. It is 0 when no cosine ranked, and when the embedded text is
    /// not the long text.
    private func bestPartStart(
      _ slot: Int, entry: MetadataIndex<Item>.Entry, in longText: String,
    ) -> Int {
      guard let queryVectors, entry.digests.embeddedText == entry.digests.indexedText,
        let part = index.vectors.bestPart(slot: slot, query: queryVectors),
        part.range.lowerBound > 0
      else { return 0 }
      let start = longText.utf8.index(longText.startIndex, offsetBy: part.range.lowerBound)
      return longText.distance(from: longText.startIndex, to: start)
    }
  }

  /// Filters and ranks the catalog for one page.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - limit: the maximum number of matches or groups of the page.
  ///   - isGrouped: whether the page has groups.
  ///   - cursor: the cursor of the page, or `nil`.
  ///   - visible: whether the viewer can see an item, or `nil`.
  /// - Returns: the order.
  /// - Throws: what `search(query:filter:limit:snippetLength:cursor:visible:)`
  ///   throws.
  private func ranked(
    _ query: SearchQuery, filter: SearchQuery?, limit: Int, isGrouped: Bool,
    cursor: SearchCursor?, visible: (@Sendable (String) -> Bool)?,
  ) async throws -> Ranked {
    let fingerprint = try SearchCursor.fingerprint(
      of: query, filter: filter, isGrouped: isGrouped)
    guard cursor == nil || cursor?.fingerprint == fingerprint else { throw SearchCursorMismatch() }
    reportMissingParents()
    let plan = SearchPlan(query, filter: filter, defaultQuery: defaultQuery, parents: parents)
    let queryTokens = Set(Tokenizer.tokenize(text: plan.rankingText))
    var given: [String] = []
    if case .given(let keys) = cursor?.place { given = keys }
    let givenKeys = Set(given)
    // The matches and the groups that the pages before gave are not ranked again.
    let candidates: CandidateFilter = { index in
      let positions = plan.positions(in: index, visible: visible)
      guard !givenKeys.isEmpty else { return positions }
      return positions.filter { position in
        guard let entry = index.entries[index.slotOrder[position]] else { return false }
        return !givenKeys.contains(Ranked.unitKey(of: entry, isGrouped: isGrouped))
      }
    }

    func result(
      _ tier: SearchTier, _ signals: [RegistryTelemetry.Signal], _ index: MetadataIndex<Item>,
      _ slots: [Int], queryVectors: PreparedQueryVectors? = nil,
    ) -> Ranked {
      Ranked(
        tier: tier, signals: signals, index: index, slots: slots, given: given,
        isGrouped: isGrouped,
        fingerprint: fingerprint, queryTokens: queryTokens, queryVectors: queryVectors,
        unknownKeys: plan.unknownKeys(in: index, visible: visible))
    }

    guard limit > 0 else { return result(.listing, [], index, []) }
    if let cursor, case .remaining(let ids) = cursor.place {
      let passing = Set(candidates(index).map { index.slotOrder[$0] })
      let slots = ids.compactMap { index.slotByID[$0] }.filter(passing.contains)
      return result(cursor.tier, [], index, slots)
    }
    guard !plan.rankingText.isEmpty else {
      let slots = candidates(index).map { index.slotOrder[$0] }
      return result(.listing, [], index, plan.listed(slots, in: index))
    }

    startFirstEmbed()
    // One more match than the page has says whether a next page exists.
    let needed = isGrouped || limit == .max ? Int.max : limit + 1
    // The order of a page after a retrieval page is also a retrieval order.
    let answer = try await answer(
      cursor?.tier == .retrieval ? .retrieval : tierRoute, intent: plan.rankingText,
      retrievalLimit: needed, candidates: candidates)
    try Task.checkCancellation()
    var slots = answer.slots
    if plan.keepsEachItem, slots.count < needed {
      let found = Set(slots)
      let others = candidates(answer.snapshot).map { answer.snapshot.slotOrder[$0] }
        .filter { !found.contains($0) }
      slots += plan.listed(others, in: answer.snapshot)
    }
    return result(
      answer.tier, answer.signals, answer.snapshot, slots, queryVectors: answer.queryVectors)
  }

  /// Ranks the candidates with a tier. With `.auto`, the retrieval tier
  /// answers when a model tier fails.
  ///
  /// - Parameters:
  ///   - route: the tier.
  ///   - intent: the ranking text.
  ///   - retrievalLimit: the count of matches that the page needs from the
  ///     retrieval tier. A model tier gives each of its matches, because the
  ///     cursor keeps those that remain.
  ///   - candidates: the positions to rank.
  /// - Returns: the answer.
  /// - Throws: the error of a tier that the mode names, or
  ///   `CancellationError`.
  private func answer(
    _ route: TierRoute, intent: String, retrievalLimit: Int, candidates: @escaping CandidateFilter,
  ) async throws -> TierAnswer {
    if case .retrieval = route {
      return try await tierAnswer(
        route, intent: intent, limit: retrievalLimit, candidates: candidates)
    }
    do {
      return try await tierAnswer(route, intent: intent, limit: .max, candidates: candidates)
    } catch {
      try Task.checkCancellation()
      guard mode == .auto, !(error is CancellationError) else { throw error }
      RegistryTelemetry.logModelTierFailure(error, tier: route.tier)
      return try await tierAnswer(
        .retrieval, intent: intent, limit: retrievalLimit, candidates: candidates)
    }
  }
}
