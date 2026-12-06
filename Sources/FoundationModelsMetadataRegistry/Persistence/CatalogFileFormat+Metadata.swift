import Foundation

/// The stored form of `SearchMetadata`.
///
/// The count of cross references and each reference in its order (its noun, its
/// id, its moniker, then its role as a list of no or one text), the count of
/// keys, then each key in ascending order with its values. Each value is a tag and its bytes. Equal
/// metadata gives equal bytes, so the digest of the metadata
/// (`RenderedTextDigests.metadata`) is the digest of this form.
extension CatalogFileFormat {
  /// The tag before a stored metadata value.
  enum ScalarTag: UInt32 {
    /// A text: a string follows.
    case text = 0

    /// A number: the 64 bits of a `Double` follow.
    case number = 1

    /// False: nothing follows.
    case no = 2

    /// True: nothing follows.
    case yes = 3

    /// A date: the 64 bits of its seconds since the reference date follow.
    case date = 4
  }
}

extension CatalogByteWriter {
  /// Appends the metadata of one item.
  ///
  /// - Parameter value: the metadata.
  mutating func metadata(_ value: SearchMetadata) {
    uint32(UInt32(value.references.count))
    for reference in value.references { self.reference(reference) }
    uint32(UInt32(value.values.count))
    for (key, scalars) in value.values.sorted(by: { $0.key < $1.key }) {
      string(key)
      uint32(UInt32(scalars.count))
      for scalar in scalars { self.scalar(scalar) }
    }
  }

  /// Appends one cross reference.
  ///
  /// - Parameter value: the reference.
  private mutating func reference(_ value: MetadataReference) {
    string(value.noun)
    string(value.id)
    string(value.moniker)
    uint32(value.role == nil ? 0 : 1)
    if let role = value.role { string(role) }
  }

  /// Appends one metadata value.
  ///
  /// - Parameter value: the value.
  private mutating func scalar(_ value: MetadataScalar) {
    switch value {
    case .text(let text):
      tag(.text)
      string(text)
    case .number(let number):
      tag(.number)
      uint64(number.bitPattern)
    case .bool(let bool):
      tag(bool ? .yes : .no)
    case .date(let date):
      tag(.date)
      uint64(date.timeIntervalSinceReferenceDate.bitPattern)
    }
  }

  /// Appends the tag of a metadata value.
  ///
  /// - Parameter value: the tag.
  private mutating func tag(_ value: CatalogFileFormat.ScalarTag) {
    uint32(value.rawValue)
  }
}

extension CatalogByteReader {
  /// Reads the metadata of one item.
  ///
  /// - Returns: the metadata.
  /// - Throws: `CatalogReadError.damaged` when the bytes are not metadata.
  mutating func metadata() throws -> SearchMetadata {
    let references = try (0..<(uint32())).map { _ in try reference() }
    var values: [String: [MetadataScalar]] = [:]
    for _ in 0..<(try uint32()) {
      let key = try string()
      values[key] = try (0..<(uint32())).map { _ in try scalar() }
    }
    return SearchMetadata(plainValues: values, references: references)
  }

  /// Reads one cross reference.
  ///
  /// - Returns: the reference.
  /// - Throws: `CatalogReadError.damaged` when the bytes are short.
  private mutating func reference() throws -> MetadataReference {
    MetadataReference(
      noun: try string(), id: try string(), moniker: try string(),
      role: try uint32() == 0 ? nil : string())
  }

  /// Reads one metadata value.
  ///
  /// - Returns: the value.
  /// - Throws: `CatalogReadError.damaged` for a tag that is not known.
  private mutating func scalar() throws -> MetadataScalar {
    switch CatalogFileFormat.ScalarTag(rawValue: try uint32()) {
    case .text: .text(try string())
    case .number: .number(Double(bitPattern: try uint64()))
    case .no: .bool(false)
    case .yes: .bool(true)
    case .date:
      .date(Date(timeIntervalSinceReferenceDate: Double(bitPattern: try uint64())))
    case nil: throw CatalogReadError.damaged
    }
  }
}
