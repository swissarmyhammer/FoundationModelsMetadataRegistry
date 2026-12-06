import ExamplesSupport
import FoundationModelsMetadataRegistry

// # CatalogSearch: keyword search over a small catalog.
//
// The smallest use of the library. A catalog of git subcommands conforms to
// `SearchableMetadata`, and a `MetadataSearcher` in `.retrieval` mode ranks
// them for one query. The searcher fuses two keyword signals, BM25 and
// character-trigram similarity, with reciprocal rank fusion. There is no
// embedder, no model and no session, so this example needs no GPU and no
// network.
//
// Each printed match shows its rank and its id. A search result is an order
// and has no score.
//
// Run with `swift run --package-path Examples CatalogSearch`.

let query = "commit changes to git"
Report.write("Query: \"\(query)\"\n")

/// The maximum number of hits to print.
let hitLimit = 5

let searcher = MetadataSearcher(items: baseGitCommands, mode: .retrieval)
let matches = try await hits(for: query, in: searcher, limit: hitLimit)
Report.write(formattedHits(matches))
