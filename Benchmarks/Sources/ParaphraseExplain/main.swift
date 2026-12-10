// The diagnosis of the paraphrase rank (card 01M9BEG0X2B4M0XHEMN8ADAWV4, step 1).
//
// This run embeds the labeled catalog of `BenchmarkSupport` with the embedder of
// the hosts and no prefix, as the "no prefix" condition of `PrefixBenchmark`. For
// each paraphrase intent whose target is not at place 1 of the full `.retrieval`
// search (BM25, trigram and cosine), it writes the facts of the target and of each
// item before it: the place in each list, the raw values, the value of each kind,
// the rare-word key, the BM25 terms and the short text of the trigram value.
//
// The facts come from `MetadataSearcher.explainRetrieval(query:)`, the
// measurement door of the registry. The run checks that its order is the order of
// the search.
//
//     swift run -c release --package-path Benchmarks ParaphraseExplain --output <file>
//
// The run loads the model from the Hugging Face cache, or with a download.

@_spi(Measurement) import BenchmarkSupport
import Foundation
import FoundationModelsExtras
@_spi(Measurement) import FoundationModelsMetadataRegistry

/// The embedder of the hosts (`BenchmarkEmbedder.hostModelRef`).
let embedderRef = BenchmarkEmbedder.hostModelRef

/// The value after `name` in the command line, or `nil`.
func argument(_ name: String) -> String? {
  let arguments = CommandLine.arguments
  guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else {
    return nil
  }
  return arguments[index + 1]
}

guard let output = argument("--output") else {
  log("usage: ParaphraseExplain --output <file>")
  exit(EXIT_FAILURE)
}

/// A place from 1, or "-" for no place (`ExplanationTable.place`).
func place(_ value: Int?) -> String { ExplanationTable.place(value) }

let startDate = Date()
let loadAtStart = loadAverage()
let items = BenchmarkCatalog.items
let paraphrases = BenchmarkIntents.all.filter { $0.kind == .paraphrase }
let embedder = PooledEmbedder(ref: ModelRef(embedderRef), pool: ModelPool(loader: CoreMLModelLoader()))
log("embedder: \(embedderRef), items: \(items.count), paraphrase intents: \(paraphrases.count)")

let searcher = MetadataSearcher<BenchmarkItem>(
  items: [], mode: .retrieval, signals: SearchSignal.all, embedder: embedder)
await searcher.update(items: items)
await searcher.waitForEmbeddings()

var text = """
  # Paraphrase diagnosis: raw output

  Date: \(ISO8601DateFormatter().string(from: startDate))
  Embedder: `\(embedderRef)`, no prefix. Signals: bm25, trigram, cosine.
  Catalog: \(items.count) items (`BenchmarkSupport`).

  Columns: place in the fused order; id; rare-word key (isFirst); fused value; evidence; value of the
  short kind, of the long kind, of the meaning kind; each raw signal (its place in its own list); the
  BM25 terms that the item has (the BM25 score of each term alone); the short text of the trigram value.

  """
var sameOrder = true
for intent in paraphrases {
  let query = try SearchQuery(parsing: intent.text, timeZone: .gmt)
  let page = try await searcher.search(query: query, limit: items.count, snippetLength: nil)
  let explanation = await searcher.explainRetrieval(query: query)
  let isSame = explanation.rows.map(\.id) == page.hits.map(\.id)
  sameOrder = sameOrder && isSame
  for target in intent.relevantIDs.sorted() {
    guard let targetRow = explanation.rows.first(where: { $0.id == target }) else {
      text += "\n## \(intent.text)\n\nTarget `\(target)`: not ranked.\n"
      continue
    }
    text += """

      ## \(intent.text)

      Ranking text: `\(explanation.rankingText)`. Target: `\(target)`, place \(targetRow.place), \
      cosine place \(place(targetRow.cosinePlace)). The order is the order of the search: \
      \(isSame ? "yes" : "NO").
      BM25 terms of the query: \(ExplanationTable.terms(of: explanation)).
      Rare words (the key): \(ExplanationTable.rareWords(of: explanation)).

      """
    guard targetRow.place > 1 else {
      text += "\nThe target is at place 1.\n"
      continue
    }
    text += "\n" + ExplanationTable.header
    for before in explanation.rows.prefix(targetRow.place) {
      text += ExplanationTable.row(before, isTarget: before.id == target) + "\n"
    }
  }
}
text += """

  Each explanation has the order of the search: \(sameOrder ? "yes" : "NO").
  Load average (1 / 5 / 15 min): start \(loadAtStart.map { String(format: "%.1f", $0) }.joined(separator: " / ")), \
  end \(loadAverage().map { String(format: "%.1f", $0) }.joined(separator: " / ")).

  """
try text.write(to: URL(fileURLWithPath: output), atomically: true, encoding: .utf8)
log(text)
