/// The S stemmer of Harman: it changes an English plural into its singular.
///
/// Source: Harman, "How effective is suffixing?", JASIS 42(1), 7-15, 1991. The
/// same rules are in Harman, "Automatic Indexing", NIST IR 4873, 1992, Table 3:
///
/// 1. A word that ends in "ies", but not "eies" or "aies": "ies" becomes "y".
/// 2. A word that ends in "es", but not "aes", "ees" or "oes": "es" becomes "e".
/// 3. A word that ends in "s", but not "us" or "ss": "s" is removed.
///
/// Only the first rule whose ending the word has is used: a word with an
/// exception of that rule does not change ("cherries" becomes "cherry"; "does"
/// ends in "oes" and stays). A word of fewer than three characters does not
/// change (NIST IR 4873, as card 01M9EANVKNS5TMAX3QH43PW642
/// step 1 gives it).
///
/// It is `@_spi(Measurement)` so that the copy of the `.retrieval` rule in the
/// benchmarks (`MainRuleCopy`) calls this stemmer and has no copy of it.
@_spi(Measurement)
public enum SStem {
  /// The fewest characters of a word that the rules change (NIST IR 4873).
  static let shortestWord = 3

  /// The S-stem of a word.
  ///
  /// - Parameter word: a lowercased token.
  /// - Returns: the word with the first rule that applies, or the word.
  public static func stem(_ word: String) -> String {
    guard word.count >= shortestWord else { return word }
    if word.hasSuffix("ies") {
      if !word.hasSuffix("eies"), !word.hasSuffix("aies") { return String(word.dropLast(3)) + "y" }
      return word
    }
    if word.hasSuffix("es") {
      if !word.hasSuffix("aes"), !word.hasSuffix("ees"), !word.hasSuffix("oes") {
        return String(word.dropLast(1))
      }
      return word
    }
    if word.hasSuffix("s"), !word.hasSuffix("us"), !word.hasSuffix("ss") {
      return String(word.dropLast(1))
    }
    return word
  }
}
