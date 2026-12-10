import Testing

@_spi(Measurement) @testable import FoundationModelsMetadataRegistry

/// Each rule and each exception of the S stemmer of Harman (`SStem`).
@Suite struct SStemTests {
  @Test(arguments: [("cherries", "cherry"), ("queries", "query"), ("ies", "y")])
  func rule1IesBecomesY(word: String, stem: String) {
    #expect(SStem.stem(word) == stem)
  }

  /// A word that ends in "eies" or "aies" has the ending of rule 1, so no other
  /// rule applies, and the word does not change.
  @Test(arguments: ["zeies", "plaies"])
  func rule1ExceptionsDoNotChange(word: String) {
    #expect(SStem.stem(word) == word)
  }

  @Test(arguments: [("changes", "change"), ("branches", "branche"), ("boxes", "boxe")])
  func rule2EsBecomesE(word: String, stem: String) {
    #expect(SStem.stem(word) == stem)
  }

  /// A word that ends in "aes", "ees" or "oes" has the ending of rule 2, so rule
  /// 3 does not apply, and the word does not change.
  @Test(arguments: ["algaes", "trees", "tomatoes"])
  func rule2ExceptionsDoNotChange(word: String) {
    #expect(SStem.stem(word) == word)
  }

  @Test(arguments: [
    ("commits", "commit"), ("pastas", "pasta"), ("weighs", "weigh"), ("permissions", "permission"),
  ])
  func rule3SIsRemoved(word: String, stem: String) {
    #expect(SStem.stem(word) == stem)
  }

  @Test(arguments: ["status", "compress"])
  func rule3ExceptionsDoNotChange(word: String) {
    #expect(SStem.stem(word) == word)
  }

  @Test(arguments: ["commit", "pasta", "query", "y", "is", "as"])
  func aWordWithNoRuleOrOfFewerThanThreeCharactersDoesNotChange(word: String) {
    #expect(SStem.stem(word) == word)
  }
}
