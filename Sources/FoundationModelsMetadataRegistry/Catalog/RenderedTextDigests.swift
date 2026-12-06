import CryptoKit
import Foundation

/// The SHA-256 digests of the three texts one catalog entry renders (its
/// verbatim block, its indexed text, and its embedded text) and of its
/// metadata.
///
/// Two jobs read these digests, and they read different ones (plan.md §8):
///
/// - `embeddedText` keys embedding reuse. Two builds' entries for the same
///   `id` with equal `embeddedText` digests were embedded from the same text,
///   so a stored embedding is still valid and re-embedding would be wasted
///   work — and a change to any *other* text never invalidates a vector.
/// - The whole value keys content identity, which is
///   `MetadataIndex.hasIdenticalContent(to:)`'s question and, through it,
///   `MetadataSearcher.update(items:)`'s redundant-update guard. A changed
///   block alone must be a content change: the block is what a `Match`
///   carries back, so serving the old one would be serving stale text. A
///   change of the metadata alone is a content change too, and it keeps the
///   vector.
///
/// Texts that are equal are digested one time. A domain that overrides
/// neither `SearchableMetadata.renderIndexedText(from:)` nor
/// `renderEmbeddedText(from:)` renders one text for all three jobs, and pays
/// exactly the one hash it paid when an entry had a block hash alone.
struct RenderedTextDigests: Sendable, Equatable {
  /// The digest of the entry's verbatim `renderBlock()` text.
  let block: Data

  /// The digest of the entry's `renderIndexedText(from:)` text.
  let indexedText: Data

  /// The digest of the entry's `renderEmbeddedText(from:)` text.
  let embeddedText: Data

  /// The digest of the stored form of the entry's metadata, or no bytes for
  /// an entry with no metadata.
  let metadata: Data

  /// The digest of a text with no characters.
  static let emptyText = digest(of: "")

  /// Digests one entry's three rendered texts and its metadata, hashing each
  /// distinct text exactly once.
  ///
  /// - Parameters:
  ///   - block: the entry's verbatim rendered block.
  ///   - indexedText: the text the entry's keyword signals tokenize.
  ///   - embeddedText: the text the entry's embedding is computed from.
  ///   - metadata: the metadata of the entry. Defaults to none.
  init(
    block: String, indexedText: String, embeddedText: String,
    metadata: SearchMetadata = SearchMetadata(),
  ) {
    let blockDigest = Self.digest(of: block)
    let indexedTextDigest = indexedText == block ? blockDigest : Self.digest(of: indexedText)
    self.block = blockDigest
    self.indexedText = indexedTextDigest
    if embeddedText == block {
      self.embeddedText = blockDigest
    } else if embeddedText == indexedText {
      self.embeddedText = indexedTextDigest
    } else {
      self.embeddedText = Self.digest(of: embeddedText)
    }
    self.metadata = Self.digest(of: metadata)
  }

  /// Makes digests that were computed before, for example read from a
  /// stored catalog.
  ///
  /// - Parameters:
  ///   - blockDigest: the digest of the block.
  ///   - indexedTextDigest: the digest of the indexed text.
  ///   - embeddedTextDigest: the digest of the embedded text.
  ///   - metadataDigest: the digest of the metadata.
  init(
    blockDigest: Data, indexedTextDigest: Data, embeddedTextDigest: Data, metadataDigest: Data,
  ) {
    block = blockDigest
    indexedText = indexedTextDigest
    embeddedText = embeddedTextDigest
    metadata = metadataDigest
  }

  /// The SHA-256 digest of the stored form of `metadata`.
  ///
  /// - Parameter metadata: the metadata to digest.
  /// - Returns: the digest's bytes, or no bytes for empty metadata.
  private static func digest(of metadata: SearchMetadata) -> Data {
    guard !metadata.isEmpty else { return Data() }
    var writer = CatalogByteWriter()
    writer.metadata(metadata)
    return digest(of: writer.bytes)
  }

  /// The SHA-256 digest of `text`'s UTF-8 bytes.
  ///
  /// - Parameter text: the text to digest.
  /// - Returns: the digest's bytes.
  static func digest(of text: String) -> Data {
    digest(of: Array(text.utf8))
  }

  /// The SHA-256 digest of `bytes`.
  ///
  /// - Parameter bytes: the bytes to digest.
  /// - Returns: the digest's bytes.
  private static func digest(of bytes: [UInt8]) -> Data {
    Data(SHA256.hash(data: bytes))
  }
}
