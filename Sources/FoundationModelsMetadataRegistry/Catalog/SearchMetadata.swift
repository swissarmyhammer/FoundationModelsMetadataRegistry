import Foundation
import FoundationModelsExtras

/// One plain value of the metadata of an item.
public enum MetadataScalar: Sendable, Hashable {
  /// A text.
  case text(String)

  /// A number.
  case number(Double)

  /// True or false.
  case bool(Bool)

  /// A date.
  case date(Date)
}

/// One value of the metadata of an item, in the shape that YAML gives it.
///
/// A domain converts its own YAML values to this type, case by case, and
/// makes no other decision. `SearchMetadata` has the one rule that makes a
/// list and a map searchable.
public enum MetadataValue: Sendable, Hashable {
  /// A plain value.
  case scalar(MetadataScalar)

  /// A list of values.
  case list([MetadataValue])

  /// A map from a key to a value.
  case map([String: MetadataValue])

  /// No value.
  case null

  /// A text value.
  ///
  /// - Parameter value: the text.
  /// - Returns: the value.
  public static func text(_ value: String) -> MetadataValue { .scalar(.text(value)) }

  /// A number value.
  ///
  /// - Parameter value: the number.
  /// - Returns: the value.
  public static func number(_ value: Double) -> MetadataValue { .scalar(.number(value)) }

  /// A value that is true or false.
  ///
  /// - Parameter value: true or false.
  /// - Returns: the value.
  public static func bool(_ value: Bool) -> MetadataValue { .scalar(.bool(value)) }

  /// A date value.
  ///
  /// - Parameter value: the date.
  /// - Returns: the value.
  public static func date(_ value: Date) -> MetadataValue { .scalar(.date(value)) }
}

extension MetadataValue: ExpressibleByStringLiteral, ExpressibleByBooleanLiteral,
  ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral, ExpressibleByArrayLiteral
{
  /// Makes a text value from a literal.
  public init(stringLiteral value: String) { self = .text(value) }

  /// Makes a true or false value from a literal.
  public init(booleanLiteral value: Bool) { self = .bool(value) }

  /// Makes a number value from a literal.
  public init(integerLiteral value: Int) { self = .number(Double(value)) }

  /// Makes a number value from a literal.
  public init(floatLiteral value: Double) { self = .number(value) }

  /// Makes a list value from a literal.
  public init(arrayLiteral elements: MetadataValue...) { self = .list(elements) }
}

/// Whether the caller can see the target of a reference: the other item, by its
/// `noun` and its `id`.
///
/// A search, `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)` and
/// `SearchQuery.unknownKeys(in:parents:canSeeTarget:)` remove each reference to a
/// target that the caller cannot see before any test, so the result is the same
/// as if the reference did not exist: for each role, the id and the moniker,
/// `@x`, `key:value`, below a "not", the keys of the parent, `unknownKeys` and the
/// groups.
public typealias TargetVisibility = @Sendable (MetadataReference) -> Bool

/// A cross reference: another item that an item refers to. The other item can
/// be of any noun.
public struct MetadataReference: Sendable, Hashable {
  /// The roles that have one meaning for each noun. A domain can use each
  /// other role, for example `assignee`.
  public enum Role {
    /// The other item is the item that this item is a part of. Example: the
    /// session of a message.
    public static let parent = "parent"
  }

  /// The noun of the other item, for example `session`.
  public let noun: String

  /// The id of the other item.
  public let id: String

  /// The name that a person writes for the other item.
  public let moniker: String

  /// What the other item is for this item, for example `parent`, or `nil`.
  public let role: String?

  /// Makes a cross reference.
  ///
  /// - Parameters:
  ///   - noun: the noun of the other item.
  ///   - id: the id of the other item.
  ///   - moniker: the name that a person writes for the other item. `nil`, the
  ///     default, is for an item that has only an id: its moniker is its id.
  ///   - role: what the other item is for this item. Defaults to `nil`.
  public init(noun: String, id: String, moniker: String? = nil, role: String? = nil) {
    self.noun = noun
    self.id = id
    self.moniker = moniker ?? id
    self.role = role
  }
}

/// The metadata of one item: the structure that the search of this package
/// reads, the same for each noun (plan.md §4).
///
/// A domain gives the YAML metadata of its item as it is, and the facts that
/// it has as data, for example a layer or a folder. The metadata is a map
/// from a key to one or more plain values:
///
/// - A key has no letter case: it is stored in lower case. When two keys of
///   one map differ only in letter case, the item has the values of both.
/// - A list gives one value for each of its elements.
/// - A map gives one key for each of its keys, after the outer key and a
///   dot: `metadata: {author: me}` is the key `metadata.author`.
/// - A null value, an empty list and an empty map give no key.
///
/// The keys of `Key` have one meaning for each noun. A domain maps its own
/// names to them: the title of a session is its `name`. The id of the item is
/// general metadata too. The index has it, so a domain does not give it again.
///
/// The cross references name the other items that the item refers to.
public struct SearchMetadata: Sendable, Hashable {
  /// The keys that have one meaning for each noun.
  public enum Key {
    /// The id of the item. The index has it; a domain can give other ids of
    /// the item under this key, for example a short id.
    public static let id = "id"

    /// The name of the item, a text.
    public static let name = "name"

    /// The description of the item, a text.
    public static let description = "description"

    /// The tags of the item, a list of texts.
    public static let tags = "tags"

    /// The date when the item was created.
    public static let created = "created"

    /// The date of the last change of the item.
    public static let updated = "updated"

    /// The other names of the item, for example the aliases of a command. The
    /// trigram signal reads each one, as it reads the name.
    public static let aliases = "aliases"

    /// Whether the item is in the Trash, a bool. Each catalog hides an item in
    /// the Trash by default; `is:trashed` lists the Trash. The one key of the
    /// Trash is `Trash.metadataKey` of FoundationModelsExtras.
    public static let trashed = Trash.metadataKey
  }

  /// The character between the keys of nested maps.
  static let keyPathSeparator = "."

  /// The values of each key. Each key is in lower case and has one or more
  /// values.
  public private(set) var values: [String: [MetadataScalar]] = [:]

  /// The cross references of the item, in the order of the domain.
  public let references: [MetadataReference]

  /// The reference to the item that this item is a part of, or `nil`: the
  /// first reference with the role `MetadataReference.Role.parent`.
  public var parent: MetadataReference? {
    references.first { $0.role == MetadataReference.Role.parent }
  }

  /// Makes the metadata of an item.
  ///
  /// - Parameters:
  ///   - values: the keys and the values, in the shape that YAML gives them.
  ///     Defaults to none.
  ///   - references: the cross references of the item. Defaults to none.
  public init(
    _ values: [String: MetadataValue] = [:], references: [MetadataReference] = [],
  ) {
    self.references = references
    add(values, under: nil)
  }

  /// Makes metadata from values that were already made plain, for example
  /// read from a stored catalog.
  ///
  /// - Parameters:
  ///   - plainValues: the values of each key, as `values` has them.
  ///   - references: the cross references.
  init(plainValues: [String: [MetadataScalar]], references: [MetadataReference]) {
    values = plainValues
    self.references = references
  }

  /// This metadata with no reference to a target that the caller cannot see.
  ///
  /// - Parameter canSeeTarget: whether the caller can see the target of a
  ///   reference, or `nil` when it can see each target.
  /// - Returns: the metadata, as if a hidden reference did not exist.
  public func visible(to canSeeTarget: TargetVisibility?) -> SearchMetadata {
    guard let canSeeTarget, !references.isEmpty else { return self }
    let kept = references.filter(canSeeTarget)
    guard kept.count < references.count else { return self }
    return SearchMetadata(plainValues: values, references: kept)
  }

  /// Whether the item has no metadata and no cross reference.
  public var isEmpty: Bool {
    values.isEmpty && references.isEmpty
  }

  /// The values of one key.
  ///
  /// - Parameter key: the key, in any letter case.
  /// - Returns: the values, or an empty list when the item does not have the
  ///   key.
  public subscript(key: String) -> [MetadataScalar] {
    values[key.lowercased()] ?? []
  }

  /// Adds each key of a map, in a fixed order, so that two keys that differ
  /// only in letter case always give their values in the same order.
  ///
  /// - Parameters:
  ///   - map: the map.
  ///   - outerKey: the key of the map in lower case, or `nil` at the top.
  private mutating func add(_ map: [String: MetadataValue], under outerKey: String?) {
    for (key, value) in map.sorted(by: { $0.key < $1.key }) {
      let key = key.lowercased()
      add(value, forKey: outerKey.map { $0 + Self.keyPathSeparator + key } ?? key)
    }
  }

  /// Adds one value.
  ///
  /// - Parameters:
  ///   - value: the value.
  ///   - key: the key of the value, in lower case.
  private mutating func add(_ value: MetadataValue, forKey key: String) {
    switch value {
    case .scalar(let scalar):
      values[key, default: []].append(scalar)
    case .list(let elements):
      for element in elements { add(element, forKey: key) }
    case .map(let map):
      add(map, under: key)
    case .null:
      break
    }
  }
}

extension SearchMetadata {
  /// The text values of a key.
  ///
  /// - Parameter key: the key.
  /// - Returns: the texts, in the order of the item.
  func texts(forKey key: String) -> [String] {
    self[key].compactMap { if case .text(let text) = $0 { text } else { nil } }
  }

  /// The keys whose values are not short texts: the description is long text,
  /// and a date is for the date terms.
  private static let keysWithNoShortText = [Key.description, Key.created, Key.updated]

  /// The short texts of an item, which the trigram signal compares one by one:
  /// the id, and each text value of the metadata.
  ///
  /// - Parameter id: the id of the item.
  /// - Returns: the texts, in the same order each time.
  func shortTexts(id: String) -> [String] {
    [id] + shortTextsWithNoID
  }

  /// The short texts of the metadata, with no id: the name, the aliases, the
  /// tags and each other short text, in the order of `shortTexts(id:)`.
  var shortTextsWithNoID: [String] {
    shortTextKeys.flatMap { texts(forKey: $0) }
  }

  /// The keys of the short texts that a query finds, with the rule of the
  /// trigram signal (`ShortTextMatch`). The id of the item is the key `id`.
  ///
  /// - Parameters:
  ///   - match: the short text match of the query.
  ///   - idIsFound: whether `match` finds the id of the item. The caller
  ///     decides it from the stored hashes of the id (`ShortTextHashes`).
  /// - Returns: the keys, sorted.
  func shortTextKeys(foundBy match: ShortTextMatch, idIsFound: Bool) -> [String] {
    let found = shortTextKeys.filter { key in
      texts(forKey: key).contains { match.score(of: $0) > 0 }
    }
    guard idIsFound, !found.contains(Key.id) else { return found }
    return (found + [Key.id]).sorted()
  }

  /// The keys with short texts, sorted.
  private var shortTextKeys: [String] {
    values.keys.sorted().filter { !Self.keysWithNoShortText.contains($0) }
  }
}
