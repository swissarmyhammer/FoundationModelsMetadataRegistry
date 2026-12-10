import Testing

@testable import BenchmarkSupport

/// The value of the option `--places` of `MixedCatalogBenchmark`.
@Suite("The places of the mixed catalog")
struct MixedCatalogPlacesTests {
  /// Each pair is `query=target`, and a `;` separates two pairs.
  @Test func eachPairIsAQueryAndItsTarget() throws {
    let pairs = try MixedCatalogCheck.placePairs("list files=fsListDirectory;files=fsCopyFile")
    #expect(
      pairs.map { "\($0.query)|\($0.target)" } == ["list files|fsListDirectory", "files|fsCopyFile"])
  }

  /// A pair with no `=` is an error, not a pair that the run leaves out.
  @Test func aPairWithNoTargetIsAnError() {
    #expect(throws: MixedCatalogCheck.PlacePairError.self) {
      try MixedCatalogCheck.placePairs("list files")
    }
  }
}
