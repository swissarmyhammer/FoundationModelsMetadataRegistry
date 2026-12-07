import Foundation
import Testing

@_spi(Measurement) @testable import FoundationModelsMetadataRegistry

/// Tests for the persistence option (plan.md decision #10): a searcher keeps
/// its catalog and its vectors in a folder, and a new searcher over the same
/// folder searches with no catalog embed.
struct PersistenceTests {
  // MARK: - Fixtures

  /// A `Codable` catalog item.
  struct StoredItem: SearchableMetadata, Codable, Equatable {
    let id: String
    let block: String

    func renderBlock() -> String {
      block
    }
  }

  /// The catalog of the tests.
  static let catalog = [
    StoredItem(id: "deploy", block: "deploy the service to production"),
    StoredItem(id: "commit", block: "commit the staged changes"),
    StoredItem(id: "search", block: "search the session transcripts"),
    StoredItem(id: "export", block: "export the session as markdown"),
  ]

  /// A distinct vector for each text of the tests.
  static let vectors: [String: [Float]] = [
    "deploy the service to production": [1, 0, 0, 0],
    "commit the staged changes": [0, 1, 0, 0],
    "search the session transcripts": [0, 0, 1, 0],
    "export the session as markdown": [0, 0, 0.5, 1],
    "save my work": [0, 0.9, 0.1, 0],
    "push the branch": [0.2, 0.8, 0, 0],
  ]

  /// The model id of the tests.
  static let modelID = "test-embedder-1"

  /// A new empty folder, removed by the caller.
  static func makeFolder() -> URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("PersistenceTests-\(UUID().uuidString)")
  }

  /// A persistent searcher over `folder`.
  static func searcher(
    in folder: URL,
    modelID: String = modelID,
    embedder: FakeEmbedder = FakeEmbedder(vectorsByText: vectors),
    recorder: DiagnosticRecorder = DiagnosticRecorder(),
  ) async -> MetadataSearcher<StoredItem> {
    await MetadataSearcher<StoredItem>(
      persistence: CatalogPersistence(folder: folder, embeddingModelID: modelID),
      mode: .retrieval,
      embedder: embedder,
      onDiagnostic: { recorder.record($0) },
    )
  }

  /// Saves `items` in `folder` through a searcher, and waits for the save.
  static func store(_ items: [StoredItem], in folder: URL) async {
    let searcher = await searcher(in: folder)
    await searcher.update(items: items)
    await searcher.waitForSaves()
  }

  /// The ids and scores of a search.
  static func ranking(_ searcher: MetadataSearcher<StoredItem>, _ intent: String) async throws
    -> [String]
  {
    try await searcher.matches(intent: intent, limit: 10).map { "\($0.id) \($0.rankScore)" }
  }

  /// Whether each embed call of `embedder` embedded one query only.
  static func embeddedOnlyQueries(_ embedder: FakeEmbedder, queries: Set<String>) -> Bool {
    embedder.embeddedBatches.allSatisfy { $0.count == 1 && queries.contains($0[0]) }
  }

  // MARK: - Save and load

  @Test
  func aNewSearcherOverTheSameFolderGivesTheSameMatchesWithNoCatalogEmbed() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: Self.catalog)
    await first.waitForSaves()
    let expected = try await Self.ranking(first, "save my work")

    let embedder = FakeEmbedder(vectorsByText: Self.vectors)
    let second = await Self.searcher(in: folder, embedder: embedder)

    #expect(await second.index.ids == Self.catalog.map(\.id))
    #expect(try await Self.ranking(second, "save my work") == expected)
    #expect(Self.embeddedOnlyQueries(embedder, queries: ["save my work"]))
    for item in Self.catalog {
      #expect(await second.index.embedding(forID: item.id) == Self.vectors[item.block])
      #expect(await second.index.item(forID: item.id) == item)
    }
  }

  @Test
  func theStoredItemsAreReadableRightAfterTheStart() async {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)

    let searcher = await Self.searcher(
      in: folder, embedder: FakeEmbedder(failure: CancellationError()))

    #expect(await searcher.items() == Self.catalog)
    #expect(await searcher.ids() == Self.catalog.map(\.id))
  }

  @Test
  func theChangesAfterTheSnapshotComeBackFromTheJournal() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: Self.catalog)
    await first.waitForEmbeddings()
    await first.update(
      upserting: [StoredItem(id: "commit", block: "push the branch")], removing: ["search"])
    await first.waitForEmbeddings()
    await first.update(upserting: [StoredItem(id: "late", block: "save my work")])
    await first.waitForSaves()
    let expected = try await Self.ranking(first, "push work")

    let embedder = FakeEmbedder(vectorsByText: Self.vectors)
    let second = await Self.searcher(in: folder, embedder: embedder)

    #expect(await second.index.ids == ["deploy", "commit", "export", "late"])
    #expect(await second.index.block(forID: "commit") == "push the branch")
    #expect(await second.index.embedding(forID: "late") == Self.vectors["save my work"])
    #expect(try await Self.ranking(second, "push work") == expected)
    #expect(Self.embeddedOnlyQueries(embedder, queries: ["push work"]))
  }

  @Test
  func aJournalAboveItsLimitOfEntriesIsCutByANewSnapshot() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let persistence = CatalogPersistence(
      folder: folder, embeddingModelID: Self.modelID, maximumJournalEntries: 2,
      cutsAJournalLargerThanTheSnapshot: true)
    let first = await MetadataSearcher<StoredItem>(
      persistence: persistence, mode: .retrieval,
      embedder: FakeEmbedder(vectorsByText: Self.vectors), onDiagnostic: { _ in })
    await first.update(items: Self.catalog)
    await first.waitForSaves()
    let snapshot = folder.appendingPathComponent(CatalogFileFormat.snapshotFileName)
    let firstSnapshot = try Data(contentsOf: snapshot)
    await first.update(upserting: [StoredItem(id: "late", block: "save my work")])
    await first.waitForEmbeddings()
    await first.waitForSaves()
    // 1 entry is not above the limit of 2: a journal record, the same snapshot.
    #expect(try Data(contentsOf: snapshot) == firstSnapshot)
    // 1 + 2 entries is above the limit of 2: a new snapshot.
    await first.update(upserting: [
      StoredItem(id: "after", block: "push the branch"),
      StoredItem(id: "last", block: "commit the staged changes"),
    ])
    await first.waitForEmbeddings()
    await first.waitForSaves()
    #expect(try Data(contentsOf: snapshot) != firstSnapshot)

    let second = await Self.searcher(in: folder)
    #expect(await second.index.ids == Self.catalog.map(\.id) + ["late", "after", "last"])
  }

  @Test
  func theJournalLimitOfEntriesIsTheMeasuredOne() {
    // Benchmarks/Results/2026-12-07-journal-replay: the largest measured
    // journal with a start below 5 s at 100,000 items, for a replay of
    // approximately 8 ms for each record of 20 entries. A change of this
    // value needs a new measurement.
    #expect(CatalogPersistence.defaultMaximumJournalEntries == 4_096)
    let persistence = CatalogPersistence(folder: Self.makeFolder(), embeddingModelID: Self.modelID)
    #expect(persistence.maximumJournalEntries == 4_096)
  }

  @Test
  func aJournalLargerThanTheSnapshotIsCutByANewSnapshot() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: [Self.catalog[0]])
    await first.waitForEmbeddings()
    await first.waitForSaves()
    let snapshot = folder.appendingPathComponent(CatalogFileFormat.snapshotFileName)
    let journal = folder.appendingPathComponent(CatalogFileFormat.journalFileName)
    let firstSnapshot = try Data(contentsOf: snapshot)
    // Each turn appends a record, until the journal is larger than the
    // snapshot; the save after that writes a new snapshot.
    var turn = 0
    while try Data(contentsOf: snapshot) == firstSnapshot {
      #expect(turn < 100)
      guard turn < 100 else { break }
      await first.update(upserting: [StoredItem(id: "deploy", block: "turn \(turn) of the deploy")])
      await first.waitForEmbeddings()
      await first.waitForSaves()
      turn += 1
    }
    #expect(turn > 1)
    #expect(try Data(contentsOf: journal).count <= firstSnapshot.count + 1_024)
    let second = await Self.searcher(in: folder)
    #expect(await second.index.block(forID: "deploy") == "turn \(turn - 1) of the deploy")
  }

  @Test
  func aNewOrderIsSavedAsANewSnapshot() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: Self.catalog)
    await first.waitForEmbeddings()
    await first.update(items: Self.catalog.reversed())
    await first.waitForSaves()

    let second = await Self.searcher(in: folder)

    #expect(await second.index.ids == Self.catalog.reversed().map(\.id))
  }

  @Test
  func anEmptyFolderGivesAnEmptySearcherWithNoDiagnostic() async {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let recorder = DiagnosticRecorder()

    let searcher = await Self.searcher(in: folder, recorder: recorder)

    #expect(await searcher.index.count == 0)
    #expect(recorder.diagnostics.isEmpty)
  }

  // MARK: - Dropped catalogs

  @Test
  func aDifferentModelIdDropsTheStoredCatalog() async {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    let recorder = DiagnosticRecorder()

    let searcher = await Self.searcher(in: folder, modelID: "another-model", recorder: recorder)

    #expect(await searcher.index.count == 0)
    #expect(recorder.diagnostics == [.storedCatalogDropped(reason: .embeddingModel)])
    let again = await Self.searcher(in: folder, recorder: DiagnosticRecorder())
    #expect(await again.index.count == 0)
  }

  @Test
  func aDamagedSnapshotIsDropped() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    let url = folder.appendingPathComponent(CatalogFileFormat.snapshotFileName)
    var bytes = try Data(contentsOf: url)
    bytes[bytes.count / 2] ^= 0xFF
    try bytes.write(to: url)
    let recorder = DiagnosticRecorder()

    let searcher = await Self.searcher(in: folder, recorder: recorder)

    #expect(await searcher.index.count == 0)
    #expect(recorder.diagnostics == [.storedCatalogDropped(reason: .damaged)])
  }

  @Test
  func aShortSnapshotIsDropped() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    let url = folder.appendingPathComponent(CatalogFileFormat.snapshotFileName)
    try Data(try Data(contentsOf: url).prefix(40)).write(to: url)
    let recorder = DiagnosticRecorder()

    let searcher = await Self.searcher(in: folder, recorder: recorder)

    #expect(await searcher.index.count == 0)
    #expect(recorder.diagnostics == [.storedCatalogDropped(reason: .damaged)])
  }

  @Test
  func anOldFormatIsDropped() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    let url = folder.appendingPathComponent(CatalogFileFormat.snapshotFileName)
    var bytes = try Data(contentsOf: url)
    let versionOffset = CatalogFileFormat.snapshotMagic.count
    bytes.replaceSubrange(
      versionOffset..<(versionOffset + 4),
      with: withUnsafeBytes(of: (CatalogFileFormat.version - 1).littleEndian) { Data($0) })
    try bytes.write(to: url)
    let recorder = DiagnosticRecorder()

    let searcher = await Self.searcher(in: folder, recorder: recorder)

    #expect(await searcher.index.count == 0)
    #expect(recorder.diagnostics == [.storedCatalogDropped(reason: .formatVersion)])
  }

  @Test
  func theNextUpdateAfterADropBuildsTheCatalogAgain() async {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    let dropped = await Self.searcher(in: folder, modelID: "another-model")
    await dropped.update(items: Self.catalog)
    await dropped.waitForSaves()

    let reloaded = await Self.searcher(in: folder, modelID: "another-model")

    #expect(await reloaded.index.ids == Self.catalog.map(\.id))
  }

  // MARK: - The end of a process

  /// The update returned and its embed is not done when the process calls
  /// `waitForSaves()`. The next start must find each vector in the folder.
  @Test(.timeLimit(.minutes(1)))
  func waitForSavesAloneWritesTheVectorsOfTheLastUpdate() async {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let persistence = CatalogPersistence(folder: folder, embeddingModelID: "gated")
    let gate = EmbedGate()
    let first = await MetadataSearcher<StoredItem>(
      persistence: persistence, mode: .retrieval,
      embedder: GatedEmbedder(vectorsByText: [Self.catalog[0].block: [1, 0]], gate: gate))
    await first.update(items: Self.catalog)
    await gate.waitForStart()

    async let saves: Void = first.waitForSaves()
    await gate.release()
    await saves

    let embedder = FakeEmbedder()
    let second = await MetadataSearcher<StoredItem>(
      persistence: persistence, mode: .retrieval, embedder: embedder)
    #expect(await second.index.ids == Self.catalog.map(\.id))
    #expect(await second.index.pendingEmbeddingCount == 0)
    #expect(embedder.embeddedBatches.isEmpty)
  }

  // MARK: - Crash during a save

  @Test
  func aTornJournalRecordLeavesTheLastGoodState() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: Self.catalog)
    await first.waitForEmbeddings()
    await first.update(upserting: [StoredItem(id: "late", block: "save my work")])
    await first.waitForSaves()
    let journal = folder.appendingPathComponent(CatalogFileFormat.journalFileName)
    let goodSize = try Data(contentsOf: journal).count
    await first.update(upserting: [StoredItem(id: "lost", block: "push the branch")])
    await first.waitForSaves()
    // A crash during the append of the last record: only a part of it is
    // on disk.
    let full = try Data(contentsOf: journal)
    try Data(full.prefix(goodSize + 10)).write(to: journal)

    let second = await Self.searcher(in: folder)

    #expect(await second.index.ids == Self.catalog.map(\.id) + ["late"])
    #expect(try Data(contentsOf: journal).count == goodSize)
    // The journal takes new records after the cut.
    await second.update(upserting: [StoredItem(id: "after", block: "push the branch")])
    await second.waitForSaves()
    let third = await Self.searcher(in: folder)
    #expect(await third.index.ids == Self.catalog.map(\.id) + ["late", "after"])
  }

  @Test
  func aRecordWithAnItemThatDoesNotDecodeChangesNothing() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.searcher(in: folder)
    await first.update(items: Self.catalog)
    await first.waitForEmbeddings()
    await first.update(upserting: [StoredItem(id: "late", block: "save my work")])
    await first.waitForEmbeddings()
    await first.waitForSaves()
    let journal = folder.appendingPathComponent(CatalogFileFormat.journalFileName)
    let goodSize = try Data(contentsOf: journal).count
    // A record with a good digest that removes "deploy" and adds an entry whose
    // item does not decode. The removal comes first in the record, so a replay
    // that changes the index before each check would lose "deploy".
    var payload = CatalogByteWriter()
    payload.uint32(1)
    payload.string("deploy")
    payload.uint32(1)
    payload.entry(
      id: "bad", itemJSON: Data("{".utf8), block: "bad", metadata: SearchMetadata([:]),
      digests: RenderedTextDigests(
        blockDigest: Data(), indexedTextDigest: Data(), embeddedTextDigest: Data(),
        metadataDigest: Data()),
      features: nil, parts: [])
    payload.uint32(0)
    var record = CatalogByteWriter()
    record.uint32(UInt32(payload.bytes.count))
    payload.bytes.withUnsafeBytes { record.raw(CatalogFileFormat.digest($0)) }
    record.raw(payload.bytes)
    let handle = try FileHandle(forWritingTo: journal)
    try handle.seekToEnd()
    try handle.write(contentsOf: record.bytes)
    try handle.close()

    let second = await Self.searcher(in: folder)

    #expect(await second.index.ids == Self.catalog.map(\.id) + ["late"])
    #expect(try Data(contentsOf: journal).count == goodSize)
  }

  @Test
  func aLeftTemporarySnapshotDoesNotChangeTheStoredCatalog() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    await Self.store(Self.catalog, in: folder)
    // A crash during the write of a new snapshot leaves a part of it.
    try Data("MDRSNAP1 a part".utf8).write(
      to: folder.appendingPathComponent(CatalogFileFormat.snapshotFileName + ".tmp"))

    let searcher = await Self.searcher(in: folder)

    #expect(await searcher.index.ids == Self.catalog.map(\.id))
  }

  // MARK: - Pending embeds

  @Test
  func anEntryStoredWithNoVectorIsEmbeddedInTheBackground() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let failing = await Self.searcher(
      in: folder, embedder: FakeEmbedder(failure: CancellationError()))
    await failing.update(items: Self.catalog)
    await failing.waitForSaves()

    let embedder = FakeEmbedder(vectorsByText: Self.vectors)
    let searcher = await Self.searcher(in: folder, embedder: embedder)
    while await searcher.index.pendingEmbeddingCount > 0 {
      await Task.yield()
    }

    #expect(embedder.embeddedBatches.first == Self.catalog.map(\.block))
    await searcher.waitForSaves()
    let reloaded = await Self.searcher(in: folder)
    for item in Self.catalog {
      #expect(await reloaded.index.embedding(forID: item.id) == Self.vectors[item.block])
    }
  }

  // MARK: - Shared embed

  @Test
  func searchersThatShareOneEmbedSaveToOneFolder() async throws {
    let folder = Self.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let persistence = CatalogPersistence(folder: folder, embeddingModelID: Self.modelID)
    let shared = await SharedCatalogEmbedding<StoredItem>(
      store: CatalogStore(persistence: persistence, onDiagnostic: { _ in }),
      embedder: FakeEmbedder(vectorsByText: Self.vectors),
      onDiagnostic: { _ in })
    let keyword = MetadataSearcher(sharing: shared, mode: .retrieval, onDiagnostic: { _ in })
    let semantic = MetadataSearcher(sharing: shared, mode: .retrieval, onDiagnostic: { _ in })
    await keyword.update(items: Self.catalog)
    await keyword.waitForEmbeddings()
    await semantic.update(items: Self.catalog)
    await semantic.waitForEmbeddings()
    await keyword.waitForSaves()
    await shared.waitForSaves()

    let embedder = FakeEmbedder(vectorsByText: Self.vectors)
    let reopened = await SharedCatalogEmbedding<StoredItem>(
      store: CatalogStore(persistence: persistence, onDiagnostic: { _ in }), embedder: embedder,
      onDiagnostic: { _ in })
    let searcher = MetadataSearcher(sharing: reopened, mode: .retrieval, onDiagnostic: { _ in })

    #expect(reopened.index.ids == Self.catalog.map(\.id))
    _ = try await searcher.matches(intent: "save my work", limit: 4)
    #expect(Self.embeddedOnlyQueries(embedder, queries: ["save my work"]))
  }
}
