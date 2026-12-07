import FoundationModelsExtras

@testable import FoundationModelsMetadataRegistry

/// A continuation-based gate `GatedEmbedder` suspends inside, shared by
/// `HotReloadTests` to deterministically observe `MetadataSearcher.update(
/// items:)`'s "interim" window (plan.md §8): the moment between this call's
/// synchronous keyword-index rebuild (already visible to concurrent
/// `matches(intent:limit:)` calls, actor reentrancy across the suspended
/// `await embedder.embed(texts:)` below) and the re-embed actually
/// completing.
///
/// An `actor` rather than a lock-boxed class because `CheckedContinuation`
/// must be resumed from exactly one place with no data race — actor
/// isolation gives that for free, unlike `EmbedCallCounter`, which only
/// ever reads and appends plain values.
actor EmbedGate {
  /// Resumed by `signalStarted()` once `embed(texts:)` has actually been
  /// entered — `nil` once `started` is `true` and there's nothing left to
  /// resume.
  private var startContinuation: CheckedContinuation<Void, Never>?

  /// Whether `signalStarted()` has already fired — lets a late
  /// `waitForStart()` caller return immediately instead of awaiting a
  /// continuation that will never be created.
  private var started = false

  /// Resumed by `release()` once the test is done observing the interim
  /// window — `nil` once `released` is `true` and there's nothing left to
  /// resume.
  private var releaseContinuation: CheckedContinuation<Void, Never>?

  /// Whether `release()` has already fired — lets a late `waitForRelease()`
  /// caller return immediately, and every call after the first `release()`
  /// too (a gate only ever blocks once per test).
  private var released = false

  /// Suspends until `signalStarted()` fires, or returns immediately if it
  /// already has — the test's synchronization point for "the update call's
  /// embed call has actually started" (proving the baseline index
  /// reassignment that precedes it already happened).
  ///
  /// Also returns, with the gate still not started, when the waiting task
  /// is cancelled — a test's `.timeLimit` cancels its task, and a searcher
  /// that never calls the embedder never signals this gate, so the wait
  /// must give up with the cancellation rather than hold the failed test
  /// open forever.
  func waitForStart() async {
    if started {
      return
    }
    await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        if Task.isCancelled {
          continuation.resume()
        } else {
          startContinuation = continuation
        }
      }
    } onCancel: {
      Task { await self.abandonStartWait() }
    }
  }

  /// Resumes a `waitForStart()` waiter whose task was cancelled, so that
  /// wait returns instead of outliving its test.
  private func abandonStartWait() {
    startContinuation?.resume()
    startContinuation = nil
  }

  /// Marks this gate started and resumes any `waitForStart()` waiter —
  /// `GatedEmbedder.embed(texts:)` calls this immediately on entry.
  func signalStarted() {
    started = true
    startContinuation?.resume()
    startContinuation = nil
  }

  /// Suspends until `release()` fires, or returns immediately if it
  /// already has — what `GatedEmbedder.embed(texts:)` blocks on to hold the
  /// interim window open until the test says otherwise.
  func waitForRelease() async {
    if released {
      return
    }
    await withCheckedContinuation { releaseContinuation = $0 }
  }

  /// Releases this gate, resuming any `waitForRelease()` waiter and every
  /// call after — the test's signal that it's done observing the interim
  /// window and the embed call may complete.
  func release() {
    released = true
    releaseContinuation?.resume()
    releaseContinuation = nil
  }
}

/// A `PooledEmbedding` test double that blocks inside `embed(texts:)` until
/// a shared `EmbedGate` is released — `HotReloadTests`' tool for
/// deterministically driving `MetadataSearcher.update(items:)`'s async
/// re-embed into its "interim" window and holding it there, instead of
/// racing a real suspension point against a concurrent `search()`/`update()`
/// call.
///
/// Give this double to the searcher directly. Do not put it in a
/// FoundationModelsExtras `PooledEmbedder`: that queue runs one job at a
/// time, so a held call blocks the next call, and a gated test deadlocks.
struct GatedEmbedder: WholeTextEmbedding {
  /// Exact-text -> vector lookup table, same contract as `FakeEmbedder`'s:
  /// a text absent from this table embeds to an all-zero vector.
  private let table: VectorTable

  /// The gate this embedder signals and blocks on.
  let gate: EmbedGate

  /// Restricts gating to calls whose `texts` include at least one of these
  /// exact strings; every other call resolves immediately without
  /// touching `gate` at all. `nil` (the default) gates every call, same as
  /// this type's original single-round behavior. Lets a test orchestrate
  /// two *overlapping* `update(items:)` calls deterministically: gate only
  /// the first call's text, so the second call's embed resolves
  /// immediately (no continuation to register, no dependency on `gate`
  /// ever being released) while the first stays suspended.
  var gatedTexts: Set<String>?

  /// Records the texts of every `embed(texts:)` call, gated or not, so a test
  /// can assert on how many times — and with which texts — this embedder
  /// was called while the gate held other callers back.
  private let counter: EmbedCallCounter

  /// Creates a gated embedder returning `vectorsByText`'s registered
  /// vectors verbatim once `gate` lets a call through.
  ///
  /// - Parameters:
  ///   - vectorsByText: exact-text -> vector lookup table; a text absent
  ///     from this table embeds to an all-zero vector of the same length.
  ///     Defaults to empty.
  ///   - gate: the gate this embedder signals and blocks on.
  ///   - gatedTexts: the texts whose calls block on `gate`; `nil` (the
  ///     default) gates every call.
  ///   - counter: the call counter to record every `embed(texts:)` call's
  ///     texts into. Defaults to a fresh, unshared counter.
  init(
    vectorsByText: [String: [Float]] = [:],
    gate: EmbedGate,
    gatedTexts: Set<String>? = nil,
    counter: EmbedCallCounter = EmbedCallCounter(),
  ) {
    table = VectorTable(vectorsByText: vectorsByText)
    self.gate = gate
    self.gatedTexts = gatedTexts
    self.counter = counter
  }

  /// The texts of every `embed(texts:)` call so far, in call order.
  var embeddedBatches: [[String]] {
    counter.batches
  }

  /// Records `texts`, holds the call on `gate` when the call is gated, then
  /// gives the table vector of each text.
  ///
  /// - Parameter texts: the texts to embed.
  /// - Returns: one vector for each text, in order.
  func embed(texts: [String]) async throws -> [[Float]] {
    counter.record(texts)
    let shouldGate = gatedTexts.map { !$0.isDisjoint(with: texts) } ?? true
    if shouldGate {
      await gate.signalStarted()
      await gate.waitForRelease()
    }
    return table.vectors(for: texts)
  }
}
