/// One signal of the retrieval tier (plan.md §5). A searcher uses each signal
/// until its caller removes one.
public enum SearchSignal: Sendable, Hashable, CaseIterable {
  /// The words of the long text.
  case bm25

  /// The character trigrams of each short text.
  case trigram

  /// The embedding of the long text. It needs an embedder. With no `cosine`, a
  /// search does not embed the query, and reports no missing embedding.
  case cosine

  /// Each signal.
  public static var all: Set<SearchSignal> { Set(allCases) }
}
