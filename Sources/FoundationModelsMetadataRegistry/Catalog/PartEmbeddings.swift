import Foundation

/// One part of an embedded text, with its vector.
struct EmbeddedPart: Sendable, Equatable {
  /// The digest of the text of the part: the key that its vector is used
  /// again by.
  let digest: Data

  /// The place of the part in the embedded text, as UTF-8 offsets.
  let range: Range<Int>

  /// The vector of the part.
  var vector: [Float]
}

/// The vectors of the parts of each entry, by slot.
///
/// An entry with a text in the limit of the embedder has one part. The
/// vectors are the rows of one `EmbeddingMatrix`. A row that an entry leaves
/// is free, and a later part takes it.
struct PartEmbeddings: Sendable {
  /// The cosine score of an entry, and the part that gives it.
  struct BestPart: Sendable, Equatable {
    /// The score of the best part.
    let score: Double

    /// The place of the best part in the embedded text, as UTF-8 offsets.
    let range: Range<Int>
  }

  /// The place of one part in the matrix.
  private struct StoredPart: Sendable {
    let digest: Data
    let range: Range<Int>
    let row: Int
  }

  /// The vectors, by row.
  private var matrix = EmbeddingMatrix()

  /// The parts of each slot, in the order of the text. No parts means that
  /// the entry is not embedded.
  private var partsBySlot: [[StoredPart]] = []

  /// The rows that no part has.
  private var freeRows: [Int] = []

  /// The count of rows that the matrix has, free rows included.
  private var rowCount = 0

  /// The count of entries that have their vectors.
  private(set) var count = 0

  /// Whether the entry of a slot has its vectors.
  func hasParts(slot: Int) -> Bool {
    slot < partsBySlot.count && !partsBySlot[slot].isEmpty
  }

  /// The parts of a slot, in the order of the text, or no parts.
  func parts(slot: Int) -> [EmbeddedPart] {
    guard slot < partsBySlot.count else { return [] }
    return partsBySlot[slot].map { part in
      guard let vector = matrix.vector(slot: part.row) else {
        preconditionFailure("PartEmbeddings: a part names a free row")
      }
      return EmbeddedPart(digest: part.digest, range: part.range, vector: vector)
    }
  }

  /// Stores the parts of a slot in place of the parts that it has.
  ///
  /// - Parameters:
  ///   - parts: the parts, in the order of the text. No parts means that the
  ///     entry is not embedded.
  ///   - slot: the slot of the entry.
  mutating func set(_ parts: [EmbeddedPart], slot: Int) {
    if slot >= partsBySlot.count {
      partsBySlot.append(contentsOf: repeatElement([], count: slot + 1 - partsBySlot.count))
    }
    if !partsBySlot[slot].isEmpty { count -= 1 }
    for part in partsBySlot[slot] {
      matrix.set(nil, slot: part.row)
      freeRows.append(part.row)
    }
    var stored: [StoredPart] = []
    stored.reserveCapacity(parts.count)
    for part in parts {
      let row = takeRow()
      matrix.set(part.vector, slot: row)
      stored.append(StoredPart(digest: part.digest, range: part.range, row: row))
    }
    partsBySlot[slot] = stored
    if !stored.isEmpty { count += 1 }
  }

  /// The best part of an entry for a query: the part of the best pair of a query
  /// part and an entry part. Of two equal parts, the first one in the text is the
  /// best.
  ///
  /// - Parameters:
  ///   - slot: the slot of the entry.
  ///   - query: the vectors of the query.
  /// - Returns: the best part, or `nil` when the entry is not embedded.
  func bestPart(slot: Int, query: PreparedQueryVectors) -> BestPart? {
    guard slot < partsBySlot.count else { return nil }
    var best: BestPart?
    for part in partsBySlot[slot] {
      for queryPart in query.parts {
        guard let score = matrix.cosineScore(slot: part.row, query: queryPart) else { continue }
        if best.map({ score > $0.score }) ?? true {
          best = BestPart(score: score, range: part.range)
        }
      }
    }
    return best
  }

  /// A free row, or a new one.
  private mutating func takeRow() -> Int {
    if let row = freeRows.popLast() { return row }
    defer { rowCount += 1 }
    return rowCount
  }

  /// These parts in other slots. With the same slots, the result shares the
  /// memory of this value.
  ///
  /// - Parameters:
  ///   - old: the slots of the entries here.
  ///   - new: the new slot of each entry, in the order of `old`.
  /// - Returns: the parts in the new slots.
  func moved(from old: [Int], to new: [Int]) -> PartEmbeddings {
    guard old != new else { return self }
    var result = PartEmbeddings()
    for (from, to) in zip(old, new) {
      result.set(parts(slot: from), slot: to)
    }
    return result
  }
}
