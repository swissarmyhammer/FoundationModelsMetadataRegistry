import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The vectors of the parts of each entry.
@Suite struct PartEmbeddingsTests {
  private func part(_ name: String, _ range: Range<Int>, _ vector: [Float]) -> EmbeddedPart {
    EmbeddedPart(digest: Data(name.utf8), range: range, vector: vector)
  }

  @Test func theBestPartGivesTheScoreOfTheEntry() {
    var embeddings = PartEmbeddings()
    embeddings.set([part("a", 0..<5, [1, 0]), part("b", 5..<9, [0, 1])], slot: 0)
    let best = embeddings.bestPart(slot: 0, query: PreparedQueryVectors([[0, 2]]))
    #expect(best == PartEmbeddings.BestPart(score: 1, range: 5..<9))
    #expect(embeddings.count == 1)
  }

  @Test func theFirstOfTwoEqualPartsIsTheBest() {
    var embeddings = PartEmbeddings()
    embeddings.set([part("a", 0..<5, [1, 0]), part("b", 5..<9, [1, 0])], slot: 0)
    #expect(embeddings.bestPart(slot: 0, query: PreparedQueryVectors([[1, 0]]))?.range == 0..<5)
  }

  @Test func anEntryWithNoPartsHasNoScore() {
    var embeddings = PartEmbeddings()
    embeddings.set([part("a", 0..<1, [1, 0])], slot: 2)
    for slot in [0, 1, 3] {
      #expect(!embeddings.hasParts(slot: slot))
      #expect(embeddings.parts(slot: slot).isEmpty)
      #expect(embeddings.bestPart(slot: slot, query: PreparedQueryVectors([[1, 0]])) == nil)
    }
    #expect(embeddings.count == 1)
  }

  @Test func newPartsReplaceTheOldOnesAndLeaveTheOtherEntries() {
    let other = [part("x", 0..<3, [0, 1])]
    let new = [part("c", 0..<2, [1, 1]), part("d", 2..<4, [1, 0]), part("e", 4..<6, [0, 1])]
    var embeddings = PartEmbeddings()
    embeddings.set([part("a", 0..<5, [1, 0]), part("b", 5..<9, [0, 1])], slot: 0)
    embeddings.set(other, slot: 1)
    embeddings.set(new, slot: 0)
    #expect(embeddings.parts(slot: 0) == new)
    #expect(embeddings.parts(slot: 1) == other)
    #expect(embeddings.count == 2)
    embeddings.set([], slot: 0)
    #expect(!embeddings.hasParts(slot: 0))
    #expect(embeddings.parts(slot: 1) == other)
    #expect(embeddings.count == 1)
  }
}
