import Foundation

/// How one query applies to one catalog: the ranking text, and the tests that
/// an item must pass before a tier ranks it.
struct SearchPlan: Sendable {
  /// The text that ranks the items. Empty for a query with only tests.
  let rankingText: String

  /// Whether each item that passes is a match. A query with no word that only
  /// ranks is such a query: `login || #bug` gives each item with the tag, also
  /// an item that the ranking does not find.
  let keepsEachItem: Bool

  /// The metadata keys that the query names.
  private let keys: [String]

  /// What an item must pass.
  private let filter: SearchQuery.Evaluator

  /// The terms of the filter.
  private let filterTerms: [SearchQuery.Term]

  /// The tests of a key that the query and the filter ask to pass: not below a
  /// "not", and not `not:key`. The default query is not here.
  private let keyTests: [SearchQuery.Test]

  /// The short text match of the ranking text, or `nil` when the query has no
  /// ranking text.
  private let shortMatch: ShortTextMatch?

  /// The time zone of the query.
  private let timeZone: TimeZone

  /// The parents of the items, as they are at the start of the search.
  private let parents: MetadataParents

  /// Whether the caller can see the target of a reference, or `nil`.
  private let canSeeTarget: TargetVisibility?

  /// Counts the work of the search (`SearchWork`), or `nil` for no count.
  private let work: SearchWorkCounter?

  /// Makes the plan of a query.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - filter: a query that is only a test, or `nil`.
  ///   - defaultQuery: the default query of the catalog, or `nil`. A key that the
  ///     query or the filter names stops its part.
  ///   - parents: the parents of the items.
  ///   - canSeeTarget: whether the caller can see the target of a reference, or
  ///     `nil` when it can see each target.
  ///   - work: counts the work of the search, or `nil`, the default, for no
  ///     count.
  init(
    _ query: SearchQuery, filter: SearchQuery? = nil, defaultQuery: SearchQuery?,
    parents: MetadataParents, canSeeTarget: TargetVisibility? = nil,
    work: SearchWorkCounter? = nil,
  ) {
    self.parents = parents
    self.canSeeTarget = canSeeTarget
    self.work = work
    rankingText = query.rankingText
    keepsEachItem = !query.hasRankingOnlyWord
    let both = SearchQuery(
      expression: .and([query.expression] + (filter.map { [$0.expression] } ?? [])),
      timeZone: query.timeZone)
    let expression = SearchQuery.Expression.and(
      both.applicableParts(of: defaultQuery) + query.tests
        + (filter.map { [$0.expression] } ?? []))
    self.filter = SearchQuery.Evaluator(expression)
    filterTerms = expression.terms
    keys = both.metadataKeys
    keyTests = zip(both.expression.terms, both.expression.termsBelowNot).compactMap {
      term, isBelowNot in
      guard !isBelowNot, term.test.key != nil else { return nil }
      if case .isNotTrue = term.test { return nil }
      return term.test
    }
    shortMatch = query.rankingText.isEmpty ? nil : ShortTextMatch(query: query.rankingText)
    timeZone = query.timeZone
  }

  /// What the metadata tests read of an entry.
  private func facts<Item>(of entry: MetadataIndex<Item>.Entry) -> SearchFacts {
    parents.facts(id: entry.item.id, metadata: entry.metadata, canSeeTarget: canSeeTarget)
  }

  /// The metadata keys that made an item a match, for `SearchHit.matchedKeys`:
  /// the key of each test of `keyTests` that the item passes, and the key of
  /// each short text that a word of the ranking text finds (the rule of the
  /// trigram signal). A key from the parent counts.
  ///
  /// - Parameter entry: the entry of the item.
  /// - Returns: the keys, sorted, each one time.
  func matchedKeys<Item>(of entry: MetadataIndex<Item>.Entry) -> [String] {
    let tester = SearchMetadataTester(timeZone: timeZone)
    let facts = facts(of: entry)
    let tested = keyTests.filter { tester.value(of: $0, for: facts) == true }.compactMap(\.key)
    let found =
      shortMatch.map {
        entry.metadata.shortTextKeys(foundBy: $0, idIsFound: isIDFound(of: entry, by: $0))
      } ?? []
    return Set(tested + found).sorted()
  }

  /// Whether a query finds the id of an entry, with the rule of the trigram
  /// signal. The stored hashes of the id (`MetadataIndex.Entry.idHashes`)
  /// decide first: only when they cannot exclude a find is the id tokenized
  /// and its trigrams made, and `SearchWork.idTrigramSets` counts that
  /// (card 01M9FZAGF4NW01C7KKCQ9MPT0D).
  ///
  /// - Parameters:
  ///   - entry: the entry of the item.
  ///   - match: the short text match of the ranking text.
  /// - Returns: whether `match` finds the id.
  private func isIDFound<Item>(of entry: MetadataIndex<Item>.Entry, by match: ShortTextMatch)
    -> Bool
  {
    guard match.mayFind(entry.idHashes) else { return false }
    work?.add(idTrigramSets: 1)
    return match.score(of: entry.item.id) > 0
  }

  /// The keys of the query that no item has, in the order of the query. An item
  /// has a key that it takes from its parent.
  ///
  /// Only the items that the viewer can see count, so the keys say nothing
  /// about the other items.
  ///
  /// - Parameters:
  ///   - index: the catalog.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  /// - Returns: the keys.
  func unknownKeys<Item>(in index: MetadataIndex<Item>, visible: ((String) -> Bool)?) -> [String] {
    keys.filter { key in
      !index.entries.contains { entry in
        guard let entry, facts(of: entry).hasKey(key) else { return false }
        return visible?(entry.item.id) ?? true
      }
    }
  }

  /// The positions of the items that pass, in catalog order.
  ///
  /// The access test and the metadata tests come first. The text of an item is
  /// read only when its metadata does not decide.
  ///
  /// Each filter has the default `not:trashed`. An item with no key of the
  /// Trash passes it, so only the items of `MetadataIndex.slotsWithTrashKey`
  /// are tested for it (card 01M9FZAGF4NW01C7KKCQ9MPT0D). The exception: when
  /// the items take `trashed` from their parents (`keysFromParent`), an item
  /// with no key of its own can be in the Trash, so each item is tested.
  ///
  /// - Parameters:
  ///   - index: the catalog.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  /// - Returns: the positions in `index.ids`.
  func positions<Item>(in index: MetadataIndex<Item>, visible: ((String) -> Bool)?) -> [Int] {
    // With no test, each item passes.
    guard visible != nil || !filterTerms.isEmpty else { return Array(index.ids.indices) }
    if visible == nil, let positions = positionsOfTrashTestsOnly(in: index) { return positions }
    let tester = SearchMetadataTester(timeZone: timeZone)
    let textTests = Dictionary(
      filterTerms.map { ($0.text, IndexedTextTest($0.text, in: index.lexicon)) },
      uniquingKeysWith: { first, _ in first })
    // The count costs one test of a constant when no measurement asks for it.
    let countsTrashTests = work != nil && filterTerms.contains { $0.test == Self.trashTest }
    let inheritsTrash = parents.keys.contains(SearchMetadata.Key.trashed)
    var trashTests = 0
    let positions = index.ids.indices.filter { position in
      let id = index.ids[position]
      let slot = index.slotOrder[position]
      guard visible?(id) ?? true, let entry = index.entries[slot] else { return false }
      let hasTrashKey = index.slotsWithTrashKey.contains(slot)
      if countsTrashTests, hasTrashKey || inheritsTrash { trashTests += 1 }
      let facts = facts(of: entry)
      let byMetadata = filter.value {
        metadataValue(of: $0.test, hasTrashKey: hasTrashKey, facts: facts, tester: tester)
      }
      return byMetadata
        ?? filter.value {
          metadataValue(of: $0.test, hasTrashKey: hasTrashKey, facts: facts, tester: tester)
            ?? textTests[$0.text]?.passes(entry)
        } ?? false
    }
    work?.add(trashTests: trashTests)
    return positions
  }

  /// The value of a metadata test for one item, or `nil` for a test of the
  /// text. A test `not:trashed` of an item with no key of the Trash needs no
  /// tester (`passesNoTrashKey`).
  ///
  /// - Parameters:
  ///   - test: the test of a term.
  ///   - hasTrashKey: whether the item is in `MetadataIndex.slotsWithTrashKey`.
  ///   - facts: what the metadata tests read of the item.
  ///   - tester: the tester of the query.
  /// - Returns: the value, or `nil` when the text of the item decides.
  private func metadataValue(
    of test: SearchQuery.Test, hasTrashKey: Bool, facts: SearchFacts,
    tester: SearchMetadataTester,
  ) -> Bool? {
    passesNoTrashKey(test, hasTrashKey) ?? tester.value(of: test, for: facts)
  }

  /// The value of a test `not:trashed` for an item whose own metadata has no
  /// key of the Trash: `true`, because no value says that the item is in the
  /// Trash. `nil` for each other test, for an item with the key, and when the
  /// items take the key from their parents.
  ///
  /// - Parameters:
  ///   - test: the test of a term.
  ///   - hasTrashKey: whether the item is in `MetadataIndex.slotsWithTrashKey`.
  /// - Returns: `true`, or `nil` when the tester must decide.
  private func passesNoTrashKey(_ test: SearchQuery.Test, _ hasTrashKey: Bool) -> Bool? {
    guard !hasTrashKey, test == Self.trashTest, !parents.keys.contains(SearchMetadata.Key.trashed)
    else { return nil }
    return true
  }

  /// The test of the default of each catalog, `not:trashed`.
  private static let trashTest = SearchQuery.Test.isNotTrue(key: SearchMetadata.Key.trashed)

  /// The positions that pass a filter whose each test is `not:trashed`, the
  /// usual filter of a search, or `nil` for another filter.
  ///
  /// Each item with no key of the Trash passes each such test, so the filter
  /// has one value for all of them. Only the items of
  /// `MetadataIndex.slotsWithTrashKey` are tested. With no such item, the cost
  /// is that of the array of the positions.
  ///
  /// - Parameter index: the catalog.
  /// - Returns: the positions in `index.ids`, or `nil`.
  private func positionsOfTrashTestsOnly<Item>(in index: MetadataIndex<Item>) -> [Int]? {
    guard filterTerms.allSatisfy({ $0.test == Self.trashTest }),
      !parents.keys.contains(SearchMetadata.Key.trashed)
    else { return nil }
    let passWithNoKey = filter.value { _ in true } ?? false
    let tester = SearchMetadataTester(timeZone: timeZone)
    let passWithKey = Dictionary(
      uniqueKeysWithValues: index.slotsWithTrashKey.compactMap { slot in
        index.entries[slot].map { entry in
          let facts = facts(of: entry)
          return (slot, filter.value { tester.value(of: $0.test, for: facts) } ?? false)
        }
      })
    work?.add(trashTests: passWithKey.count)
    guard !passWithKey.isEmpty else { return passWithNoKey ? Array(index.ids.indices) : [] }
    return index.ids.indices.filter { passWithKey[index.slotOrder[$0]] ?? passWithNoKey }
  }

  /// Puts items in the order of a list: the newest `updated` first, and the
  /// items with no date last. The id decides between equal items.
  ///
  /// - Parameters:
  ///   - slots: the slots of the items.
  ///   - index: the catalog.
  /// - Returns: the slots, in order.
  func listed<Item>(_ slots: [Int], in index: MetadataIndex<Item>) -> [Int] {
    let tester = SearchMetadataTester(timeZone: timeZone)
    let dated: [(slot: Int, id: String, date: Date)] = slots.compactMap { slot in
      guard let entry = index.entries[slot] else { return nil }
      return (slot, entry.item.id, tester.updated(facts(of: entry)) ?? .distantPast)
    }
    let sorted = dated.sorted { left, right in
      left.date == right.date ? left.id < right.id : left.date > right.date
    }
    return sorted.map(\.slot)
  }
}

/// A `SearchTextTest` that asks the indexed terms of an entry first, and reads
/// the text of the entry only for the order of two or more tokens.
private struct IndexedTextTest {
  /// The test of the text.
  private let test: SearchTextTest

  /// The term ids of the tokens, or `nil` when no entry has one of them.
  private let termIDs: [UInt32]?

  /// Makes the test of a term.
  init(_ text: String, in lexicon: Lexicon) {
    test = SearchTextTest(text)
    let ids = test.tokens.compactMap { lexicon.termID($0) }
    termIDs = ids.count == test.tokens.count ? ids : nil
  }

  /// Whether an entry passes.
  func passes<Item>(_ entry: MetadataIndex<Item>.Entry) -> Bool {
    guard let termIDs, termIDs.allSatisfy(entry.features.contains(termID:)) else { return false }
    return termIDs.count == 1
      || test.passes(
        shortTexts: entry.metadata.shortTexts(id: entry.item.id),
        longText: entry.item.textForWords(from: entry.block))
  }
}
