import Testing

@testable import BenchmarkSupport

/// The column of the tables of the rule of main of `MixedCatalogBenchmark` in which
/// a probe counts.
@Suite("The columns of the rule of main")
struct MixedCatalogColumnTests {
  /// A probe of two words of the text whose target has no long text counts in the
  /// gate column. Before the gate, no column counted it.
  @Test func aTwoWordProbeWhoseTargetHasNoLongTextCountsInTheGateColumn() {
    #expect(
      MixedCatalog.mainRuleColumn(of: MixedCatalog.twoWordsKind, targetHasLongText: false)
        == MixedCatalog.noLongTextColumn)
  }

  /// A probe of one word of the text whose target has no long text counts in no
  /// column: the gate is for two words only.
  @Test func aOneWordProbeWhoseTargetHasNoLongTextCountsInNoColumn() {
    #expect(
      MixedCatalog.mainRuleColumn(of: MixedCatalog.longTextKinds[0], targetHasLongText: false)
        == nil)
  }

  /// A probe of two words of the text whose target has its long text counts in the
  /// column "all words of the text", as before the gate.
  @Test func aTwoWordProbeWhoseTargetHasItsLongTextCountsInAllWordsOfTheText() {
    #expect(
      MixedCatalog.mainRuleColumn(of: MixedCatalog.twoWordsKind, targetHasLongText: true)
        == MixedCatalog.totals[1])
  }
}
