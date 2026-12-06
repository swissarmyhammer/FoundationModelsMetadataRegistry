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

  /// What an item must pass.
  private let filter: SearchQuery.Expression

  /// The time zone of the query.
  private let timeZone: TimeZone

  /// Makes the plan of a query.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - defaultQuery: the default query of the catalog, or `nil`.
  ///   - index: the catalog, which says which terms are plain words.
  init<Item>(_ query: SearchQuery, defaultQuery: SearchQuery?, index: MetadataIndex<Item>) {
    let resolved = query.resolved { !index.hasKey(of: $0.test) }
    rankingText = resolved.rankingText
    keepsEachItem = !resolved.hasRankingOnlyWord
    filter = .and(query.applicableParts(of: defaultQuery) + resolved.tests)
    timeZone = query.timeZone
  }

  /// The positions of the items that pass, in catalog order.
  ///
  /// The access test and the metadata tests come first. The text of an item is
  /// read only when its metadata does not decide.
  ///
  /// - Parameters:
  ///   - index: the catalog.
  ///   - visible: whether the viewer can see the item with an id, or `nil`
  ///     when the viewer can see each item.
  /// - Returns: the positions in `index.ids`.
  func positions<Item>(in index: MetadataIndex<Item>, visible: ((String) -> Bool)?) -> [Int] {
    let tester = SearchMetadataTester(timeZone: timeZone)
    let textTests = Dictionary(
      filter.allTerms.map { ($0.text, IndexedTextTest($0.text, in: index.lexicon)) },
      uniquingKeysWith: { first, _ in first })
    return index.ids.indices.filter { position in
      let id = index.ids[position]
      guard visible?(id) ?? true, let entry = index.entries[index.slotOrder[position]] else {
        return false
      }
      let byMetadata = filter.value {
        tester.value(of: $0.test, id: id, metadata: entry.metadata)
      }
      return byMetadata
        ?? filter.value {
          tester.value(of: $0.test, id: id, metadata: entry.metadata)
            ?? textTests[$0.text]?.passes(entry)
        } ?? false
    }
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
      return (slot, entry.item.id, tester.updated(entry.metadata) ?? .distantPast)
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
        id: entry.item.id, indexedText: entry.item.renderIndexedText(from: entry.block))
  }
}

extension MetadataIndex {
  /// Whether an item of the catalog has a value under the key of a test.
  fileprivate func hasKey(of test: SearchQuery.Test) -> Bool {
    switch test {
    case .field(SearchMetadata.Key.id, _), .word, .phrase, .dates, .isTrue, .isNotTrue: true
    case .field, .reference: entries.contains { $0?.metadata.hasKey(of: test) == true }
    }
  }
}
