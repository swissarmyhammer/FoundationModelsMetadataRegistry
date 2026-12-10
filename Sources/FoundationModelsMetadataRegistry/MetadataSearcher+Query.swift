import Foundation
import FoundationModelsExtras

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
  /// `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)` and `SearchQuery.unknownKeys(in:parents:canSeeTarget:)`.
  ///
  /// With `.auto`, a model tier that fails gives the order of the retrieval
  /// tier, and `SearchPage.tier` says so. A retrieval page is an order only.
  /// It makes no claim that an item is relevant. With `.selection` or
  /// `.decision`, the error goes to the caller.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - filter: a query that is only a test, as in
  ///     `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)`: an item that does not pass
  ///     it is not in the result, and its plain words do not rank. Defaults to
  ///     none.
  ///   - limit: the maximum number of matches of the page. `limit <= 0` gives
  ///     an empty page.
  ///   - snippet: the form of the snippets, or `nil` for no snippets.
  ///     `.sentence` has no count.
  ///   - cursor: `SearchPage.next` of the page before, or `nil` for the first
  ///     page.
  ///   - list: the identity of the list of this search, for example
  ///     `PageList("searchTasks", parts: [boardKey])`, or `nil`. A cursor opens
  ///     only the list that made it. Defaults to none.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  ///   - canSeeTarget: whether the viewer can see the target of a reference
  ///     (`TargetVisibility`), or `nil`, the default, when it can see each one.
  /// - Returns: the page.
  /// - Throws: `SearchCursorMismatch` (`INVALID_CURSOR`) for a cursor of
  ///   another search or another list;
  ///   `SelectionTierUnavailable` or `DecisionTierUnavailable` when the mode
  ///   names a tier that is not configured; the error of a model tier that the
  ///   mode names; `CancellationError`.
  public func search(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    snippet: SearchSnippet.Form?,
    cursor: SearchCursor? = nil,
    list: PageList? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
    canSeeTarget: TargetVisibility? = nil,
  ) async throws -> SearchPage<Item> {
    try await hitPage(
      query: query, filter: filter, limit: limit, snippet: snippet, cursor: cursor, list: list,
      visible: visible, canSeeTarget: canSeeTarget, makesCursors: false
    ).page
  }

  /// Searches the catalog with a query, and gives the page in the one form of
  /// a list of FoundationModelsExtras: the standard `search` field of each noun.
  ///
  /// The order, the tests and the errors are those of
  /// `search(query:filter:limit:snippet:cursor:list:visible:canSeeTarget:)`.
  /// The page has the hits, `nextCursor`, a cursor after each hit (so
  /// `Page.cursor(afterShowing:)` names the last hit that a caller shows),
  /// `unknownKeys` and `total` (`SearchPage.total`: a search counts its matches
  /// before the cut). A caller that shows only the items maps the page:
  /// `page.map(\.item)`.
  ///
  /// The cursors after the hits cost O(p × (g + p)) for a page of p hits of
  /// the retrieval or the listing tier, with g the count of keys of the
  /// `after` cursor (the keys of the pages before this page): the text of each
  /// cursor holds the keys of the pages before and the key of each hit of this
  /// page up to it. For the selection or the decision tier, they cost
  /// O(p × m), with m the count of the matches that remain (the matches of
  /// this page and of the pages after it): the text of each cursor holds the
  /// id of each match after it. A large `first` is thus slow; `search` makes
  /// no such cursor.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - filter: a query that is only a test, or `nil`. Defaults to none.
  ///   - first: the most hits of the page, or `nil` for
  ///     `ListPaging.defaultSize`, as `PageRequest` reads it.
  ///   - after: the `nextCursor` of the page before, or a cursor of
  ///     `Page.cursor(afterShowing:)`, or `nil` for the first page.
  ///   - list: the identity of the list of this search, for example
  ///     `PageList("searchSkills")`. A cursor opens only the list that made it.
  ///   - snippet: the form of the snippets, or `nil` for no snippets. Defaults
  ///     to `.sentence`.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  ///   - canSeeTarget: whether the viewer can see the target of a reference,
  ///     or `nil` when it can see each one.
  /// - Returns: the page.
  /// - Throws: `PageError.pageSizeBelowOne` (`INVALID_PAGE_SIZE`) for `first`
  ///   below 1; `PageError.invalidCursor` (`INVALID_CURSOR`), the error of each
  ///   list, for an `after` that is not a search cursor, or a cursor of another
  ///   query, filter or list; each other error of `search`.
  public func searchPage(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    first: Int?,
    after: String?,
    list: PageList,
    snippet: SearchSnippet.Form? = .sentence,
    visible: (@Sendable (String) -> Bool)? = nil,
    canSeeTarget: TargetVisibility? = nil,
  ) async throws -> Page<SearchHit<Item>> {
    let size = first ?? ListPaging.defaultSize
    guard size >= 1 else { throw PageError.pageSizeBelowOne }
    let cursor = try after.map { text in
      guard let cursor = SearchCursor(text) else { throw PageError.invalidCursor }
      return cursor
    }
    let page: SearchPage<Item>
    let cursors: [SearchCursor]
    do {
      (page, cursors) = try await hitPage(
        query: query, filter: filter, limit: size, snippet: snippet, cursor: cursor, list: list,
        visible: visible, canSeeTarget: canSeeTarget, makesCursors: true)
    } catch is SearchCursorMismatch {
      // The error of each list, so that no package maps the error of a search.
      throw PageError.invalidCursor
    }
    return Page(
      items: page.hits, nextCursor: page.next?.description, cursors: cursors.map(\.description),
      unknownKeys: page.unknownKeys, total: page.total)
  }

  /// One page of hits, for `search` and `searchPage`, and the cursor after
  /// each hit, for `searchPage` only.
  ///
  /// The cursors cost O(p × (g + p)) for a page of p hits of the retrieval or
  /// the listing tier, with g the count of keys of the `cursor` (the keys of
  /// the pages before this page): the cursor after a hit holds these g keys
  /// and the key of each hit of this page up to it
  /// (`SearchCursor.Place.given`). For the selection or the decision tier,
  /// they cost O(p × m), with m the count of the matches that remain (the
  /// matches of this page and of the pages after it): the cursor after a hit
  /// holds the id of each match after it (`SearchCursor.Place.remaining`). The text of each
  /// cursor holds these keys, so no form of the same text costs less. Thus
  /// `search` makes no cursor, and `searchPage` makes them for its page size,
  /// `first`.
  ///
  /// - Parameters:
  ///   - makesCursors: whether to make the cursor after each hit. With
  ///     `false`, `cursors` is empty. Each other parameter is that of
  ///     `search(query:filter:limit:snippet:cursor:list:visible:canSeeTarget:)`.
  /// - Returns: the page, and the cursor after each hit of the page.
  private func hitPage(
    query: SearchQuery, filter: SearchQuery?, limit: Int, snippet: SearchSnippet.Form?,
    cursor: SearchCursor?, list: PageList?, visible: (@Sendable (String) -> Bool)?,
    canSeeTarget: TargetVisibility?, makesCursors: Bool,
  ) async throws -> (page: SearchPage<Item>, cursors: [SearchCursor]) {
    let namesTrash = try refuseTrash(query, filter: filter)
    return try await recordedSearch(limit: limit) {
      let ranked = try await self.ranked(
        query, filter: filter, limit: limit, isGrouped: false, cursor: cursor, list: list,
        visible: visible, canSeeTarget: canSeeTarget)
      let units = ranked.slots.map { Unit(parent: nil, slots: [$0]) }
      let (page, next) = ranked.page(of: units, limit: limit)
      let cursors = makesCursors ? ranked.cursors(after: page, of: units) : nil
      // Each unit of a search has one slot, so the hits have the offsets of
      // the units. A hit and its cursor are kept or dropped together, so the
      // counts agree.
      let made = ranked.hits(page.flatMap(\.slots), snippet: snippet)
      let kept = made.enumerated().compactMap { offset, hit in
        hit.map { (offset: offset, hit: $0) }
      }
      let hits = kept.map(\.hit)
      let value = SearchPage(
        hits: hits, total: ranked.total, tier: ranked.tier, next: next,
        unknownKeys: ranked.unknownKeys, namesTrash: namesTrash)
      return SearchAnswer(
        value: (value, kept.compactMap { cursors?[$0.offset] }), tier: ranked.tier,
        signals: ranked.signals, count: hits.count)
    }
  }

  /// Searches the catalog with a query, with a snippet of at most
  /// `snippetLength` characters. The same as
  /// `search(query:filter:limit:snippet:cursor:visible:canSeeTarget:)` with
  /// `.characters(snippetLength)`.
  public func search(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    snippetLength: Int?,
    cursor: SearchCursor? = nil,
    list: PageList? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> SearchPage<Item> {
    try await search(
      query: query, filter: filter, limit: limit, snippet: snippetLength.map { .characters($0) },
      cursor: cursor, list: list, visible: visible)
  }

  /// Searches the catalog with a query, with a snippet of at most
  /// `snippetLength` characters, and groups the matches. The same as
  /// `searchGroups(query:filter:limit:hitsPerGroup:snippet:cursor:visible:canSeeTarget:)`
  /// with `.characters(snippetLength)`.
  public func searchGroups(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    hitsPerGroup: Int,
    snippetLength: Int?,
    cursor: SearchCursor? = nil,
    list: PageList? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> SearchGroupPage<Item> {
    try await searchGroups(
      query: query, filter: filter, limit: limit, hitsPerGroup: hitsPerGroup,
      snippet: snippetLength.map { .characters($0) }, cursor: cursor, list: list,
      visible: visible)
  }

  /// Searches the catalog with a query, and groups the matches by their
  /// parent (`SearchMetadata.parent`). An item with no parent is a group of
  /// its own, but an item whose id is the id of the parent of other matches is
  /// in their group.
  ///
  /// The search is that of `search(query:filter:limit:snippetLength:cursor:visible:)`.
  /// The group with the best match comes first.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - limit: the maximum number of groups of the page. `limit <= 0` gives
  ///     an empty page.
  ///   - hitsPerGroup: the maximum number of matches to give for a group.
  ///   - snippet: the form of the snippets, or `nil` for no snippets.
  ///   - cursor: `SearchGroupPage.next` of the page before, or `nil` for the
  ///     first page.
  ///   - list: the identity of the list of this search, or `nil`. A cursor
  ///     opens only the list that made it. Defaults to none.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  ///   - canSeeTarget: whether the viewer can see the target of a reference, or
  ///     `nil`. An item with a hidden parent is a group of its own.
  /// - Returns: the page.
  /// - Throws: what `search(query:filter:limit:snippetLength:cursor:visible:)`
  ///   throws.
  public func searchGroups(
    query: SearchQuery,
    filter: SearchQuery? = nil,
    limit: Int,
    hitsPerGroup: Int,
    snippet: SearchSnippet.Form?,
    cursor: SearchCursor? = nil,
    list: PageList? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
    canSeeTarget: TargetVisibility? = nil,
  ) async throws -> SearchGroupPage<Item> {
    let namesTrash = try refuseTrash(query, filter: filter)
    return try await recordedSearch(limit: limit) {
      let ranked = try await self.ranked(
        query, filter: filter, limit: limit, isGrouped: true, cursor: cursor, list: list,
        visible: visible, canSeeTarget: canSeeTarget)
      let (groups, next) = ranked.page(of: ranked.groups, limit: limit)
      let shown = groups.map { Array($0.slots.prefix(max(0, hitsPerGroup))) }
      let made = ranked.hits(shown.flatMap { $0 }, snippet: snippet)
      // The start of the hits of each group in `made`, and the end of the last.
      let starts = shown.reduce(into: [0]) { starts, slots in
        starts.append((starts.last ?? 0) + slots.count)
      }
      let results = zip(groups, starts.indices.dropLast()).map { group, place in
        SearchGroup(
          parent: group.parent,
          hitCount: group.slots.count,
          hits: made[starts[place]..<starts[place + 1]].compactMap { $0 })
      }
      return SearchAnswer(
        value: SearchGroupPage(
          groups: results, total: ranked.total, tier: ranked.tier, next: next,
          unknownKeys: ranked.unknownKeys,
          namesTrash: namesTrash),
        tier: ranked.tier,
        signals: ranked.signals, count: results.count)
    }
  }

  // MARK: - The Trash

  /// Refuses a search that asks for the Trash, when this searcher has a
  /// plural: the Trash is a list, not a search (decision of the user,
  /// 2026-12-07). A plain `not:trashed` does not ask for it.
  ///
  /// - Parameters:
  ///   - query: the query of the search.
  ///   - filter: the filter of the search, or `nil`.
  /// - Returns: whether the query or the filter asks for the Trash, for a
  ///   searcher with no plural.
  /// - Throws: `SearchQueryError` with `.trashIsAList` when this searcher has a
  ///   plural and the query or the filter asks for the Trash. The error has no
  ///   place in the query: `position` is empty.
  private func refuseTrash(_ query: SearchQuery, filter: SearchQuery?) throws -> Bool {
    guard let term = query.trashTerm ?? filter?.trashTerm else { return false }
    guard let nouns else { return true }
    throw SearchQueryError(
      problem: .trashIsAList(corrective: Trash.searchCorrective(nouns: nouns)),
      term: term.text, position: 0..<0)
  }

  // MARK: - The order

  /// One match, or one group of matches with their parent.
  private struct Unit {
    /// The parent of the group, or `nil`.
    let parent: MetadataReference?

    /// The slots of the matches, the best one first.
    var slots: [Int]
  }

  /// The order of one search, before it is cut into a page.
  private struct Ranked: Sendable {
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

    /// Whether the viewer can see the target of a reference, or `nil`.
    let canSeeTarget: TargetVisibility?

    /// The digest for the next cursor.
    let fingerprint: Data

    /// The tokens of the ranking text, for the snippets.
    let queryTokens: Set<String>

    /// The vector of the ranking text, for the part that a snippet shows, or
    /// `nil` when the cosine signal did not rank.
    let queryVectors: PreparedQueryVectors?

    /// The keys of the query that no item has.
    let unknownKeys: [String]

    /// The plan of the query, for the matched keys of a hit.
    let plan: SearchPlan

    /// The count of the matches of this page and of each page after it.
    let total: Int

    /// The groups: the matches of each visible parent, the group with the best
    /// match first. An item whose id is the id of such a parent is in its group.
    var groups: [Unit] {
      let parents = slots.map { slot in
        index.entries[slot].flatMap { $0.metadata.visible(to: canSeeTarget).parent }
      }
      var parentByID: [String: MetadataReference] = [:]
      for parent in parents.compactMap(\.self) where parentByID[parent.id] == nil {
        parentByID[parent.id] = parent
      }
      var places: [String: Int] = [:]
      var groups: [Unit] = []
      for (slot, own) in zip(slots, parents) {
        let id = index.entries[slot]?.item.id
        guard let parent = own ?? id.flatMap({ parentByID[$0] }) else {
          groups.append(Unit(parent: nil, slots: [slot]))
          continue
        }
        let key = Self.groupKey(of: parent)
        if let place = places[key] {
          groups[place].slots.append(slot)
        } else {
          places[key] = groups.count
          groups.append(Unit(parent: parent, slots: [slot]))
        }
      }
      return groups
    }

    /// The key of a group of a parent. The length keeps the noun and the id apart.
    static func groupKey(of parent: MetadataReference) -> String {
      "p\(parent.noun.count) \(parent.noun)\(parent.id)"
    }

    /// The key of a match in a cursor.
    static func itemKey(_ id: String) -> String {
      "i" + id
    }

    /// The keys of a unit in a cursor: each match, and the parent of a group,
    /// as a group and as an item.
    func keys(of unit: Unit) -> [String] {
      unit.slots.compactMap { index.entries[$0].map { Self.itemKey($0.item.id) } }
        + (unit.parent.map { [Self.groupKey(of: $0), Self.itemKey($0.id)] } ?? [])
    }

    /// Cuts one page. The units that the pages before gave are not in `units`.
    ///
    /// - Parameters:
    ///   - units: the matches or the groups, in order.
    ///   - limit: the maximum count of units.
    /// - Returns: the units of the page, and the cursor of the next page.
    func page(of units: [Unit], limit: Int) -> (units: ArraySlice<Unit>, next: SearchCursor?) {
      guard limit > 0 else { return ([], nil) }
      let page = units.prefix(limit)
      guard units.count > limit else { return (page, nil) }
      return (page, cursor(afterFirst: limit, of: units))
    }

    /// The cursor after each unit of a page, so that a caller that shows only
    /// a part of the page can name the next page.
    ///
    /// - Parameters:
    ///   - page: the units of the page, the first ones of `units`.
    ///   - units: the matches or the groups, in order.
    /// - Returns: one cursor for each unit of `page`.
    func cursors(after page: ArraySlice<Unit>, of units: [Unit]) -> [SearchCursor] {
      (0..<page.count).map { cursor(afterFirst: $0 + 1, of: units) }
    }

    /// The cursor of the page that starts after the first `count` units.
    ///
    /// - Parameters:
    ///   - count: the count of units that the caller has.
    ///   - units: the matches or the groups, in order.
    /// - Returns: the cursor.
    private func cursor(afterFirst count: Int, of units: [Unit]) -> SearchCursor {
      let place: SearchCursor.Place =
        switch tier {
        case .listing, .retrieval:
          .given(given + units.prefix(count).flatMap(keys(of:)))
        case .selection, .decision:
          .remaining(
            units.dropFirst(count).flatMap(\.slots).compactMap { index.entries[$0]?.item.id })
        }
      return SearchCursor(tier: tier, place: place, fingerprint: fingerprint)
    }

    /// The hit of each slot, in the order of `slots`, made in parallel
    /// (`ParallelWork`). The matched keys and the snippet of a hit read the
    /// texts of its item, and a page can hold each item of a large catalog, so
    /// one thread made such a page too slowly (card 01M9FZAGF4NW01C7KKCQ9MPT0D).
    ///
    /// - Parameters:
    ///   - slots: the slots of the hits.
    ///   - snippet: the form of the snippets, or `nil` for no snippets.
    /// - Returns: the hit of each slot, or `nil` for a free slot.
    func hits(_ slots: [Int], snippet: SearchSnippet.Form?) -> [SearchHit<Item>?] {
      ParallelWork.map(count: slots.count) { hit(slots[$0], snippet: snippet) }
    }

    /// The hit of a slot.
    private func hit(_ slot: Int, snippet: SearchSnippet.Form?) -> SearchHit<Item>? {
      index.entries[slot].map { entry in
        SearchHit(
          id: entry.item.id, item: entry.item, block: entry.block,
          metadata: entry.metadata.visible(to: canSeeTarget),
          matchedKeys: plan.matchedKeys(of: entry),
          snippet: snippet.map { form in
            let longText = entry.item.textForWords(from: entry.block)
            // An item with only short metadata shows its block.
            let source = longText.isEmpty ? entry.block : longText
            let start = bestPartStart(slot, entry: entry, in: longText)
            return switch form {
            case .sentence:
              SearchSnippet(sentenceOf: queryTokens, in: source, bestPartStart: start)
            case .characters(let length):
              SearchSnippet(
                of: queryTokens, in: source, maximumLength: length, bestPartStart: start)
            }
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
  ///   - list: the identity of the list of the search, or `nil`.
  ///   - visible: whether the viewer can see an item, or `nil`.
  /// - Returns: the order.
  /// - Throws: what `search(query:filter:limit:snippetLength:cursor:visible:)`
  ///   throws.
  private func ranked(
    _ query: SearchQuery, filter: SearchQuery?, limit: Int, isGrouped: Bool,
    cursor: SearchCursor?, list: PageList?, visible: (@Sendable (String) -> Bool)?,
    canSeeTarget: TargetVisibility?,
  ) async throws -> Ranked {
    let fingerprint = try SearchCursor.fingerprint(
      of: query, filter: filter, isGrouped: isGrouped, list: list)
    guard cursor == nil || cursor?.fingerprint == fingerprint else { throw SearchCursorMismatch() }
    reportMissingParents()
    let plan = SearchPlan(
      query, filter: filter, defaultQuery: defaultQuery, parents: parents,
      canSeeTarget: canSeeTarget)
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
        if givenKeys.contains(Ranked.itemKey(entry.item.id)) { return false }
        guard isGrouped, let parent = entry.metadata.visible(to: canSeeTarget).parent else {
          return true
        }
        return !givenKeys.contains(Ranked.groupKey(of: parent))
      }
    }

    func result(
      _ tier: SearchTier, _ signals: [RegistryTelemetry.Signal], _ index: MetadataIndex<Item>,
      _ slots: [Int], total: Int? = nil, queryVectors: PreparedQueryVectors? = nil,
    ) -> Ranked {
      Ranked(
        tier: tier, signals: signals, index: index, slots: slots, given: given,
        isGrouped: isGrouped, canSeeTarget: canSeeTarget,
        fingerprint: fingerprint, queryTokens: queryTokens, queryVectors: queryVectors,
        unknownKeys: plan.unknownKeys(in: index, visible: visible), plan: plan,
        total: total ?? slots.count)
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
    // A retrieval answer that fills the page is cut at its limit: its counts
    // are those before the cut. With `keepsEachItem`, each candidate is a match.
    let total =
      slots.count < needed
      ? nil : answer.retrievalCounts.map { plan.keepsEachItem ? $0.candidates : $0.matches }
    if plan.keepsEachItem, slots.count < needed {
      let found = Set(slots)
      let others = candidates(answer.snapshot).map { answer.snapshot.slotOrder[$0] }
        .filter { !found.contains($0) }
      slots += plan.listed(others, in: answer.snapshot)
    }
    return result(
      answer.tier, answer.signals, answer.snapshot, slots, total: total,
      queryVectors: answer.queryVectors)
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
