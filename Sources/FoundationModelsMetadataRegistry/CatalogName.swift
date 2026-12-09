/// The one rule of the name of a catalog item that a person writes, for
/// example a rule, an agent or a skill. Rules, Agents and each client use it,
/// so a name that a client accepts is a name that the server saves.
///
/// The rule is the name rule of the Agent Skills specification (agentskills.io):
/// 1 to 64 characters of ASCII `a`-`z`, `0`-`9` and `-`, with no `-` at the
/// start or at the end, and no two `-` one after the other.
public enum CatalogName {
  /// The most characters of a name: the limit of the Agent Skills
  /// specification (agentskills.io).
  public static let maxCharacters = 64

  /// The separator of the words of a name.
  private static let separator: Character = "-"

  /// Whether a name obeys the rule.
  ///
  /// - Parameter name: the name.
  /// - Returns: `true` when the name is 1 to ``maxCharacters`` characters of
  ///   ASCII `a`-`z`, `0`-`9` and `-`, with no `-` at the start or at the end,
  ///   and no two `-` one after the other.
  public static func isValid(_ name: String) -> Bool {
    guard !name.isEmpty, name.count <= maxCharacters else { return false }
    guard name.first != separator, name.last != separator, !name.contains("--") else { return false }
    return name.allSatisfy { $0 == separator || ($0.isASCII && ($0.isLowercase || $0.isNumber)) }
  }
}
