// The cost gate of the registry at 100,000 items (D207).
//
// It makes a corpus of 100,000 chunks of 500 to 2,000 characters with
// vectors of 768 dimensions (the dimension of embeddinggemma-300m, from a
// fast stub embedder), builds a persistent searcher over it, and measures:
//
// - a `.retrieval` search with a limit of the catalog size (limit: 300 ms);
// - an update of 20 items with `update(upserting:removing:)`, with no model
//   embed (limit: 100 ms);
// - a start of a new searcher from the stored catalog (limit: 5 s);
// - the resident memory and the size of the stored catalog.
//
// It writes `scale-report.md` and `scale-report.json` to the output folder, and exits
// with a failure when a limit is not met.
//
//     swift run -c release --package-path Benchmarks ScaleBenchmark [output folder]

import Foundation
@_spi(Measurement) import FoundationModelsMetadataRegistry

/// The limits of the cost gate, in milliseconds.
enum Limits {
  static let search = 300.0
  static let update = 100.0
  static let start = 5_000.0
}

/// The resident memory of this process, in bytes.
func residentBytes() -> Int {
  var info = mach_task_basic_info()
  var count = mach_msg_type_number_t(
    MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
  let result = withUnsafeMutablePointer(to: &info) {
    $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
      task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
    }
  }
  return result == KERN_SUCCESS ? Int(info.resident_size) : 0
}

/// The time of `body`, in milliseconds.
func milliseconds(_ body: () async throws -> Void) async rethrows -> Double {
  let start = ContinuousClock.now
  try await body()
  let duration = start.duration(to: .now)
  return Double(duration.components.seconds) * 1_000
    + Double(duration.components.attoseconds) / 1e15
}

/// The size of the files of `folder`, in bytes.
func folderBytes(_ folder: URL) -> Int {
  let files =
    (try? FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: [.fileSizeKey])) ?? []
  return files.reduce(0) {
    $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
  }
}

/// The median of `values`.
func median(_ values: [Double]) -> Double {
  let sorted = values.sorted()
  return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
}

/// Prints `line` at once.
func log(_ line: String) {
  print(line)
  fflush(stdout)
}

// The child mode: start one searcher from the stored catalog in `folder`,
// in a fresh process, and print the time of the start, the resident memory,
// the count of items with a vector, and the count of texts embedded.
if CommandLine.arguments.count == 4, CommandLine.arguments[1] == "--start" {
  let folder = URL(fileURLWithPath: CommandLine.arguments[2])
  let modelID = CommandLine.arguments[3]
  let before = residentBytes()
  let embedder = HashEmbedder()
  var child: MetadataSearcher<ChunkItem>?
  let time = await milliseconds {
    child = await MetadataSearcher<ChunkItem>(
      persistence: CatalogPersistence(folder: folder, embeddingModelID: modelID),
      mode: .retrieval, embedder: embedder, onDiagnostic: { _ in })
  }
  let resident = residentBytes() - before
  guard let child else { preconditionFailure("the block above makes the searcher") }
  var withVector = 0
  let searchTime = try await milliseconds {
    // A query with no word and no trigram ranks each item by cosine only:
    // each item with a vector.
    withVector = try await child.search(
      query: SearchQuery(parsing: "a", timeZone: .gmt), limit: .max, snippetLength: nil
    ).hits.count
  }
  print("\(time) \(resident) \(withVector) \(embedder.catalogTexts.value) \(searchTime)")
  exit(EXIT_SUCCESS)
}

let environment = ProcessInfo.processInfo.environment
let itemCount = Int(environment["SCALE_ITEMS"] ?? "") ?? 100_000
let outputFolder = URL(
  fileURLWithPath: CommandLine.arguments.dropFirst().first
    ?? "Benchmarks/Results/\(ISO8601DateFormatter().string(from: Date()).prefix(10))-scale")
let storeFolder = FileManager.default.temporaryDirectory
  .appendingPathComponent("ScaleBenchmark-\(UUID().uuidString)")
let persistence = CatalogPersistence(
  folder: storeFolder, embeddingModelID: "embeddinggemma-300m (stub)")

log("items: \(itemCount)")
var generator = SplitMix64(state: 42)
let items = ScaleCorpus.items(count: itemCount, seed: 42)
let averageLength = items.reduce(0) { $0 + $1.text.count } / max(1, items.count)
log("average text length: \(averageLength) characters")
let memoryBefore = residentBytes()

// MARK: - Build

var searcher: MetadataSearcher<ChunkItem>? = await MetadataSearcher<ChunkItem>(
  persistence: persistence, mode: .retrieval, embedder: HashEmbedder(), onDiagnostic: { _ in })
let buildMilliseconds = await milliseconds {
  await searcher!.update(items: items)
  await searcher!.waitForEmbeddings()
}
log(String(format: "build, embed and merge of the catalog: %.0f ms", buildMilliseconds))
let firstSaveMilliseconds = await milliseconds { await searcher!.waitForSaves() }
log(String(format: "first snapshot (after the build): %.0f ms more", firstSaveMilliseconds))
let memoryAfterBuild = residentBytes()
log("resident memory after the build: \((memoryAfterBuild - memoryBefore) >> 20) MiB")
log("stored catalog: \(folderBytes(storeFolder) >> 20) MiB")

// MARK: - Search

var searchTimes: [(query: String, milliseconds: Double, matches: Int)] = []
for query in ScaleCorpus.queries(using: &generator) {
  guard let searcher else { preconditionFailure("the searches come before the release") }
  var count = 0
  let time = try await milliseconds {
    count = try await searcher.search(
      query: SearchQuery(parsing: query, timeZone: .gmt), limit: itemCount, snippetLength: nil
    ).hits.count
  }
  searchTimes.append((query, time, count))
  log(String(format: "search %@: %.0f ms, %d matches", query, time, count))
}

// MARK: - Update of 20 items

var updateTimes: [Double] = []
var saveTimes: [Double] = []
for round in 0..<10 {
  // One turn: 19 new chunks of a session, and the changed item of an
  // existing session.
  var upserts = (0..<19).map { index in
    ChunkItem(id: "new-\(round)/\(index)", text: ScaleCorpus.text(using: &generator))
  }
  upserts.append(ChunkItem(id: items[round * 997].id, text: ScaleCorpus.text(using: &generator)))
  let time = await milliseconds { await searcher!.update(upserting: upserts) }
  updateTimes.append(time)
  saveTimes.append(await milliseconds { await searcher!.waitForSaves() })
  log(String(format: "update of 20 items: %.1f ms (save after it: %.0f ms)", time, saveTimes.last!))
}
let removal = (0..<20).map { "new-0/\($0 % 19)" } + [items[1].id]
let removeTime = await milliseconds { await searcher!.update(upserting: [], removing: removal) }
log(String(format: "removal of 20 items: %.1f ms", removeTime))
await searcher!.waitForSaves()
// 10 rounds add 19 new items each; the removal removes 19 of them and one
// item of the corpus.
let expectedCount = itemCount + 10 * 19 - 20
searcher = nil

// MARK: - A key of the parent

/// An item with a reference to its parent. It has `archived` itself, or takes it
/// from its parent.
struct PartItem: SearchableMetadata {
  static let keysFromParent: Set<String> = ["archived"]
  static let itemsPerParent = 1_000

  let number: Int
  let hasOwnKey: Bool

  var id: String { "part-\(number)" }
  var parentID: String { "parent-\(number / Self.itemsPerParent)" }

  func renderBlock() -> String { "text \(number)" }

  var searchMetadata: SearchMetadata {
    SearchMetadata(
      hasOwnKey ? ["archived": false] : [:],
      references: [
        MetadataReference(noun: "parent", id: parentID, role: MetadataReference.Role.parent)
      ])
  }
}

/// The median time of a search with the term `not:archived`.
func archivedSearchMilliseconds(hasOwnKey: Bool) async throws -> Double {
  let parts = (0..<itemCount).map { PartItem(number: $0, hasOwnKey: hasOwnKey) }
  let parents = Set(parts.map(\.parentID)).map {
    MetadataParent(noun: "parent", id: $0, metadata: SearchMetadata(["archived": false]))
  }
  let searcher = MetadataSearcher(items: parts, mode: .retrieval, parents: parents)
  let query = try SearchQuery(parsing: "text not:archived", timeZone: .gmt)
  var times: [Double] = []
  for _ in 0..<10 {
    times.append(
      try await milliseconds {
        _ = try await searcher.search(query: query, limit: 10, snippetLength: nil)
      })
  }
  return median(times)
}
/// The median time of a search of the parts with `canSeeTarget`: no test, a
/// test that sees each target, and a test that hides the half of the parents.
func targetSearchMilliseconds(query text: String, limit: Int) async throws -> (
  none: Double, all: Double, half: Double
) {
  let parts = (0..<itemCount).map { PartItem(number: $0, hasOwnKey: true) }
  let parents = Set(parts.map(\.parentID)).map {
    MetadataParent(noun: "parent", id: $0, metadata: SearchMetadata(["archived": false]))
  }
  let searcher = MetadataSearcher(items: parts, mode: .retrieval, parents: parents)
  let query = try SearchQuery(parsing: text, timeZone: .gmt)
  let seeAll: TargetVisibility = { _ in true }
  let seeHalf: TargetVisibility = { $0.id.utf8.last.map { $0 % 2 == 0 } ?? true }
  func medianTime(_ canSeeTarget: TargetVisibility?) async throws -> Double {
    var times: [Double] = []
    for _ in 0..<10 {
      times.append(
        try await milliseconds {
          _ = try await searcher.search(
            query: query, limit: limit, snippet: nil, canSeeTarget: canSeeTarget)
        })
    }
    return median(times)
  }
  return (try await medianTime(nil), try await medianTime(seeAll), try await medianTime(seeHalf))
}
let targetText = try await targetSearchMilliseconds(query: "text", limit: 10)
let targetArchived = try await targetSearchMilliseconds(query: "text not:archived", limit: 10)
let targetAll = try await targetSearchMilliseconds(query: "text", limit: itemCount)
for (name, value) in [
  ("`text`, limit 10", targetText), ("`text not:archived`, limit 10", targetArchived),
  ("`text`, limit = catalog size", targetAll),
] {
  log(
    String(
      format: "search %@ with canSeeTarget nil: %.1f ms, sees all: %.1f ms, hides half: %.1f ms",
      name, value.none, value.all, value.half))
}

let ownKeyMilliseconds = try await archivedSearchMilliseconds(hasOwnKey: true)
let parentKeyMilliseconds = try await archivedSearchMilliseconds(hasOwnKey: false)
log(
  String(
    format: "search with a key of the item: %.1f ms, of its parent: %.1f ms", ownKeyMilliseconds,
    parentKeyMilliseconds))

// MARK: - Start

// The start runs in a fresh process, as an app launch does, so that its
// time and its memory do not include the build of this process.
/// The fields that the child mode prints, in order.
enum StartField: Int, CaseIterable {
  case milliseconds, residentBytes, itemsWithVector, textsEmbedded, searchMilliseconds
}

/// Starts a searcher from the stored catalog in `folder` in a fresh process,
/// and returns the fields that it prints, one for each `StartField`.
func startInFreshProcess(folder: URL) throws -> [Substring] {
  let child = Process()
  child.executableURL = Bundle.main.executableURL
  child.arguments = ["--start", folder.path, persistence.embeddingModelID]
  let pipe = Pipe()
  child.standardOutput = pipe
  child.standardError = FileHandle.nullDevice
  try child.run()
  let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
  child.waitUntilExit()
  let fields = output.split(separator: "\n").last.map { $0.split(separator: " ") } ?? []
  guard fields.count == StartField.allCases.count else {
    log("error: the start process printed: \(output)")
    try? FileManager.default.removeItem(at: folder)
    exit(EXIT_FAILURE)
  }
  return fields
}
let fields = try startInFreshProcess(folder: storeFolder)
let startMilliseconds = Double(fields[StartField.milliseconds.rawValue]) ?? .infinity
let restoredResident = Int(fields[StartField.residentBytes.rawValue]) ?? 0
let restoredCount = Int(fields[StartField.itemsWithVector.rawValue]) ?? 0
let restoredPending = Int(fields[StartField.textsEmbedded.rawValue]) ?? -1
let restoredSearch = Double(fields[StartField.searchMilliseconds.rawValue]) ?? 0
log(String(format: "start from the stored catalog: %.0f ms", startMilliseconds))
log("resident memory after the start: \(restoredResident >> 20) MiB")
log(
  "restored items with a vector: \(restoredCount) of \(expectedCount), texts embedded at the start: \(restoredPending)"
)
log(String(format: "first search after the start: %.0f ms", restoredSearch))

// MARK: - Journal

// The time of a start with a journal of 0, 1,000, 4,096 and 16,000 added or
// changed entries, and the bytes of the journal. The store of this section
// has no journal limit and no cut at the size of the snapshot, so that no
// save writes a new snapshot. Each update is
// one turn of a session: 19 new chunks and one changed chunk.
let journalFolder = FileManager.default.temporaryDirectory
  .appendingPathComponent("ScaleBenchmark-journal-\(UUID().uuidString)")
let journalPersistence = CatalogPersistence(
  folder: journalFolder, embeddingModelID: persistence.embeddingModelID,
  maximumJournalEntries: .max, cutsAJournalLargerThanTheSnapshot: false)
let journalFile = journalFolder.appendingPathComponent("catalog.journal")
/// The size of the file of `url`, in bytes.
func fileBytes(_ url: URL) -> Int {
  (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
}
/// The plan of the journal section.
enum JournalPlan {
  /// The counts of journal entries at which a start is measured: 0, the limit
  /// of 1,000, the old limit of 4,096, and 16,000, the measurement that card
  /// 01M974Y0VE8BHP2YB2YBZZHTEW asks for (approximately 4 times the old limit).
  static let entryCounts = [0, 1_000, 4_096, 16_000]

  /// The entries of one turn of a session: 19 new chunks and one changed chunk,
  /// as in the update section above.
  static let entriesPerTurn = 20

  /// The step between the corpus items that the turns change: a prime, so
  /// that the changed items spread over the corpus.
  static let changedItemStep = 389
}

/// One measured row of the journal section.
struct JournalRow {
  let entries: Int
  let updates: Int
  let bytes: Int
  let startMilliseconds: Double
  let items: Int
}

// The rows are appended in a loop, not made by a map, because each row
// continues the updates of the row before it on the same store.
var journalRows: [JournalRow] = []
var journalSaveTimes: [Double] = []
do {
  let journalSearcher = await MetadataSearcher<ChunkItem>(
    persistence: journalPersistence, mode: .retrieval, embedder: HashEmbedder(),
    onDiagnostic: { _ in })
  await journalSearcher.update(items: items)
  await journalSearcher.waitForEmbeddings()
  await journalSearcher.waitForSaves()
  let snapshotJournalBytes = fileBytes(journalFile)
  var entries = 0
  var updates = 0
  for target in JournalPlan.entryCounts {
    while entries < target {
      let count = min(JournalPlan.entriesPerTurn, target - entries)
      var upserts = (0..<(count - 1)).map { index in
        ChunkItem(id: "turn-\(updates)/\(index)", text: ScaleCorpus.text(using: &generator))
      }
      upserts.append(
        ChunkItem(
          id: items[(updates * JournalPlan.changedItemStep) % items.count].id, text: ScaleCorpus.text(using: &generator)))
      await journalSearcher.update(upserting: upserts)
      await journalSearcher.waitForEmbeddings()
      journalSaveTimes.append(await milliseconds { await journalSearcher.waitForSaves() })
      entries += count
      updates += 1
    }
    let fields = try startInFreshProcess(folder: journalFolder)
    let row = JournalRow(
      entries: entries, updates: updates, bytes: fileBytes(journalFile) - snapshotJournalBytes,
      startMilliseconds: Double(fields[StartField.milliseconds.rawValue]) ?? .infinity,
      items: Int(fields[StartField.itemsWithVector.rawValue]) ?? 0)
    journalRows.append(row)
    log(
      String(
        format: "journal of %d entries (%d updates, %d bytes): start %.0f ms", entries, updates,
        row.bytes, row.startMilliseconds))
  }
}
let journalSnapshotBytes = fileBytes(journalFolder.appendingPathComponent("catalog.snapshot"))
try? FileManager.default.removeItem(at: journalFolder)

// MARK: - Report

let searchMax = searchTimes.map(\.milliseconds).max() ?? 0
let updateMax = updateTimes.max() ?? 0
let checks: [(name: String, value: Double, limit: Double)] = [
  ("search, limit = catalog size (max of \(searchTimes.count) queries)", searchMax, Limits.search),
  ("update of 20 items (max of \(updateTimes.count))", updateMax, Limits.update),
  ("start from the stored catalog", startMilliseconds, Limits.start),
]
let passed =
  checks.allSatisfy { $0.value <= $0.limit } && restoredCount == expectedCount
  && restoredPending == 0

var markdown = """
  # Scale benchmark: \(itemCount) items

  Date: \(ISO8601DateFormatter().string(from: Date()))
  Machine: \(ProcessInfo.processInfo.activeProcessorCount) cores, \
  \(ProcessInfo.processInfo.physicalMemory >> 30) GiB
  Corpus: \(itemCount) chunks of 500 to 2,000 characters (average \(averageLength)), \
  vectors of \(HashEmbedder.dimension) dimensions from a stub embedder.

  | Measurement | Value | Limit | Result |
  |---|---:|---:|---|

  """
for check in checks {
  markdown += String(
    format: "| %@ | %.1f ms | %.0f ms | %@ |\n", check.name, check.value, check.limit,
    check.value <= check.limit ? "pass" : "FAIL")
}
markdown += String(
  format: """
    | search, median | %.1f ms | | |
    | update of 20 items, median | %.1f ms | | |
    | removal of 20 items | %.1f ms | | |
    | search with `not:archived`, a key of the item, median | %.1f ms | | |
    | search with `not:archived`, a key of the parent, median | %.1f ms | | |
    | save after an update of 20 items, median (background) | %.1f ms | | |
    | build, embed and merge of the whole catalog (stub embedder) | %.0f ms | | |
    | first snapshot after the build (background) | %.0f ms | | |
    | first search after the start | %.1f ms | | |
    | resident memory after the start (fresh process) | %d MiB | | |
    | resident memory after the build (build process) | %d MiB | | |
    | stored catalog | %d MiB | | |

    """, median(searchTimes.map(\.milliseconds)), median(updateTimes), removeTime,
  ownKeyMilliseconds, parentKeyMilliseconds,
  median(saveTimes), buildMilliseconds, firstSaveMilliseconds, restoredSearch,
  restoredResident >> 20, (memoryAfterBuild - memoryBefore) >> 20, folderBytes(storeFolder) >> 20)
markdown += """

  ## `canSeeTarget`

  \(itemCount) items, each with a reference to one of \(itemCount / PartItem.itemsPerParent) parents. \
  Median of 10 searches. "Hides half" hides each parent with an even last digit.

  | Search | `canSeeTarget` nil | sees all | hides half |
  |---|---:|---:|---:|

  """
for (name, value) in [
  ("`text`, limit 10", targetText), ("`text not:archived`, limit 10", targetArchived),
  ("`text`, limit = catalog size", targetAll),
] {
  markdown += String(
    format: "| %@ | %.1f ms | %.1f ms | %.1f ms |\n", name, value.none, value.all, value.half)
}
let lastJournalBytes = journalRows.last?.bytes ?? 0
let lastJournalUpdates = journalRows.last?.updates ?? 0
markdown += """

  ## Journal

  The store of this section has no journal limit and no cut at the size of the snapshot. Each update is one turn: 19 new chunks \
  and one changed chunk. The start runs in a fresh process. Snapshot: \
  \(journalSnapshotBytes >> 20) MiB. Save of one update (journal record), median: \
  \(String(format: "%.1f", median(journalSaveTimes))) ms.

  | Journal entries | Updates | Journal bytes | Start | Items with a vector after the start |
  |---:|---:|---:|---:|---:|

  """
for row in journalRows {
  markdown += String(
    format: "| %d | %d | %d | %.0f ms | %d |\n", row.entries, row.updates, row.bytes,
    row.startMilliseconds, row.items)
}
markdown += String(
  format: "\nJournal bytes for each update of %d items: %.0f.\n", JournalPlan.entriesPerTurn,
  Double(lastJournalBytes) / Double(max(1, lastJournalUpdates)))
markdown += "\n## Searches\n\n| Query | Time | Matches |\n|---|---:|---:|\n"
for search in searchTimes {
  markdown += String(
    format: "| `%@` | %.1f ms | %d |\n", search.query, search.milliseconds, search.matches)
}
markdown += "\nResult: \(passed ? "pass" : "FAIL")\n"

let json: [String: Any] = [
  "items": itemCount,
  "averageTextLength": averageLength,
  "dimension": HashEmbedder.dimension,
  "searchMaxMilliseconds": searchMax,
  "searchMedianMilliseconds": median(searchTimes.map(\.milliseconds)),
  "updateMaxMilliseconds": updateMax,
  "updateMedianMilliseconds": median(updateTimes),
  "removeMilliseconds": removeTime,
  "startMilliseconds": startMilliseconds,
  "buildMilliseconds": buildMilliseconds,
  "residentAfterStartMebibytes": restoredResident >> 20,
  "residentAfterBuildMebibytes": (memoryAfterBuild - memoryBefore) >> 20,
  "storedMebibytes": folderBytes(storeFolder) >> 20,
  "passed": passed,
]
try FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
try markdown.write(
  to: outputFolder.appendingPathComponent("scale-report.md"), atomically: true, encoding: .utf8)
try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
  .write(to: outputFolder.appendingPathComponent("scale-report.json"))
log("\n" + markdown)
try? FileManager.default.removeItem(at: storeFolder)
exit(passed ? EXIT_SUCCESS : EXIT_FAILURE)
