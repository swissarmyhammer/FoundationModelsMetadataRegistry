/// The S stemmer of Harman: it changes an English plural into its singular.
///
/// Source of the rules: Harman, "How effective is suffixing?", JASIS 42(1),
/// 7-15, 1991. Lucene has the same stemmer in
/// `org.apache.lucene.analysis.en.EnglishMinimalStemmer`, and its class doc
/// names this paper.
///
/// 1. A word that ends in "ies", but not "eies" or "aies": "ies" becomes "y".
/// 2. A word that ends in "es", but not "aes", "ees" or "oes": "es" becomes "e".
/// 3. A word that ends in "s", but not "us" or "ss": "s" is removed.
///
/// Only the first rule whose ending the word has is used. Rule 1 changes
/// "cherries" into "cherry". "does" has the ending of rule 2 and its exception
/// "oes". Thus "does" does not change, and rule 3 does not apply to it.
///
/// A word of fewer than three characters does not change. The source of this
/// guard is Lucene `EnglishMinimalStemmer.stem`: `if (len < 3 || ...) return len`.
/// Lucene also uses rule 1 only on a word of more than three characters
/// (`len > 3`). This code does not have that second guard. Thus it changes the
/// word "ies" into "y", and Lucene keeps "ies". Each other word gets the stem
/// that Lucene gives.
///
/// It is `@_spi(Measurement)` so that the copy of the `.retrieval` rule in the
/// benchmarks (`MainRuleCopy`) calls this stemmer and has no copy of it.
@_spi(Measurement)
public enum SStem {
  /// The fewest characters of a word that the rules change (Lucene
  /// `EnglishMinimalStemmer`, the guard `len < 3`).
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
