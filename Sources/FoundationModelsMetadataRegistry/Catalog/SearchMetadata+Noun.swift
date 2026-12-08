import Foundation


extension SearchMetadata {
  /// The keys of a reference to an item of another noun, for example the agent
  /// of a session: the one form for each package.
  ///
  /// The keys are `<noun>.id` with the id, `<noun>.name` with the display name,
  /// and `<noun>` with both. A list matches when one of its values matches, so
  /// `<noun>:<text>` matches the name or the id, `<noun>.id:<text>` matches only
  /// the id, and `<noun>.name:<text>` matches only the name (decision of the
  /// user, 2026-12-08).
  ///
  /// Put the result into the values of `init(_:references:)`, beside the other
  /// keys of the item.
  ///
  /// - Parameters:
  ///   - noun: the noun of the other item, for example `agent`.
  ///   - id: the id of the other item.
  ///   - name: the display name of the other item, or `nil` when it has none.
  ///     A blank name is no name.
  /// - Returns: the keys and their values.
  public static func noun(_ noun: String, id: String, name: String?) -> [String: MetadataValue] {
    let name = name.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
    var values: [String: MetadataValue] = [
      noun: .list([.text(id)] + (name.map { [.text($0)] } ?? [])),
      noun + keyPathSeparator + Key.id: .text(id),
    ]
    if let name { values[noun + keyPathSeparator + Key.name] = .text(name) }
    return values
  }
}
