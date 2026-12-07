import Foundation
import FoundationModelsExtras

/// The tests of a query that read the id and the metadata of an item.
struct SearchMetadataTester {
  /// The calendar of the days of the query.
  private let calendar: Calendar

  /// Makes the tests of a query.
  ///
  /// - Parameter timeZone: the time zone in which a day starts.
  init(timeZone: TimeZone) {
    calendar = .searchDays(in: timeZone)
  }

  /// The value of a test for one item.
  ///
  /// - Parameters:
  ///   - test: the test.
  ///   - facts: the id and the metadata of the item.
  /// - Returns: the value, or `nil` for a word and a phrase, which read the
  ///   text of the item.
  func value(of test: SearchQuery.Test, for facts: SearchFacts) -> Bool? {
    switch test {
    case .word, .phrase:
      nil
    case .field(let key, let value):
      has(value, under: key, facts)
    case .reference(let name):
      facts.metadata.references.contains { $0.isNamed(name) }
    case .dates(let key, let range):
      facts.source(of: key)[key].contains { date(of: $0).map(range.contains) ?? false }
    case .isTrue(let key):
      has(String(true), under: key, facts)
    case .isNotTrue(let key):
      !has(String(true), under: key, facts)
    }
  }

  /// The newest `updated` date of an item, or `nil` when it has none.
  func updated(_ facts: SearchFacts) -> Date? {
    let key = SearchMetadata.Key.updated
    return facts.source(of: key)[key].compactMap(date(of:)).max()
  }

  /// Whether an item has a value under a key. The id of the item is a value
  /// of `id`, and a cross reference is a value of its noun and of its role.
  /// A tag is compared by the one tag rule of FoundationModelsExtras
  /// (`TagKey`): letter case does not count, and the separators are equal.
  private func has(_ value: String, under key: String, _ facts: SearchFacts) -> Bool {
    let metadata = facts.source(of: key)
    let isTags = key == SearchMetadata.Key.tags
    return metadata[key].contains { scalar in
      guard isTags, case .text(let tag) = scalar else { return equals(scalar, value) }
      return TagKey.isSame(tag, as: value)
    }
      || key == SearchMetadata.Key.id && facts.id.isSameText(as: value)
      || metadata.references.contains { $0.hasKey(key) && $0.isNamed(value) }
  }

  /// Whether a metadata value is the value that a query writes.
  private func equals(_ scalar: MetadataScalar, _ value: String) -> Bool {
    switch scalar {
    case .text(let text): text.isSameText(as: value)
    case .number(let number): Double(value) == number
    case .bool(let bool): String(bool).isSameText(as: value)
    case .date(let date):
      calendar.searchDay(value).map { SearchDateRange(start: $0.start, end: $0.end).contains(date) }
        ?? false
    }
  }

  /// The date of a metadata value: a date, or a text with a day or an ISO
  /// 8601 time.
  private func date(of scalar: MetadataScalar) -> Date? {
    switch scalar {
    case .date(let date):
      date
    case .text(let text):
      calendar.searchDay(text)?.start ?? (try? Date(text, strategy: .iso8601))
        ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
    case .number, .bool:
      nil
    }
  }
}

extension SearchMetadata {
  /// Whether an item with this metadata has a key. Each item has an id, and a
  /// cross reference is a value of its noun and of its role.
  func hasKey(_ key: String) -> Bool {
    key == Key.id || values[key] != nil || references.contains { $0.hasKey(key) }
  }
}

extension MetadataReference {
  /// Whether a query names the other item with its id or its moniker.
  fileprivate func isNamed(_ name: String) -> Bool {
    id == name || moniker.isSameText(as: name)
  }

  /// Whether a key is the noun or the role of this reference.
  fileprivate func hasKey(_ key: String) -> Bool {
    noun.isSameText(as: key) || role?.isSameText(as: key) == true
  }
}

extension String {
  /// Whether two texts are the same when letter case does not count.
  fileprivate func isSameText(as other: String) -> Bool {
    compare(other, options: .caseInsensitive) == .orderedSame
  }
}

extension Calendar {
  /// The calendar of the days of a query.
  ///
  /// - Parameter timeZone: the time zone in which a day starts.
  /// - Returns: the calendar.
  static func searchDays(in timeZone: TimeZone) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar
  }

  /// The day of a text in the form `YYYY-MM-DD`.
  ///
  /// - Parameter text: the text.
  /// - Returns: the first instant of the day and of the next day, or `nil`
  ///   when the text is not a day.
  func searchDay(_ text: String) -> DateInterval? {
    guard let match = text.wholeMatch(of: /([0-9]{4})-([0-9]{2})-([0-9]{2})/) else { return nil }
    let components = DateComponents(year: Int(match.1), month: Int(match.2), day: Int(match.3))
    guard components.isValidDate(in: self), let date = date(from: components) else { return nil }
    return dateInterval(of: .day, for: date)
  }
}
