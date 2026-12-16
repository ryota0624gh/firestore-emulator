# RunQuery streaming and buffering design note

Status: deliberate full-response buffering in the current implementation.

## Current execution shape

`RunQuery` is a server-streaming Firestore RPC, and the router/worker IPC
frame format can already carry repeated `ResponseMessage` frames before
`ResponseEnd`. The transport is therefore not the main blocker. The buffering
comes from the execution contract above it:

1. The worker waits for request half-close and requires exactly one protobuf
   request message.
2. `execute_simulation_rpc_async` serializes branch execution with the
   branch RPC lock and returns one `OperationLogEntry` containing the final
   status and the complete `responses` array.
3. `DocumentStore::run_query` snapshots document references, scans and filters
   them, materializes matching entries, applies global stable ordering,
   cursors, offset, and limit, and only then returns the response array.
4. The worker iterates that completed array and writes IPC response messages.
   Scanning/filtering and encoding yield to the worker event loop every 128
   entries, but no response is written before execution is complete.

## Why full buffering is kept for now

### Deterministic operation logging and cancellation semantics

Every Firestore RPC consumes virtual clock and is represented in the branch
operation log as one completed outcome, including its response bytes. Streaming
before the final status is known would require partial operation-log entries,
a definition of what is replayed when the client cancels mid-stream, and a way
to finalize the log after response production. That is a deterministic
simulation format change, not only an IPC change.

### Global query ordering

Firestore ordering and cursor semantics are global over the candidate set. The
emulator currently scans the primary document map and does not maintain query
secondary indexes. For an ordered query, the first result cannot be known
until the scan has found all matching candidates; stable ordering then needs
those candidates as sort input. Incremental streaming cannot materially reduce
time to first result for these queries without index-backed ordering or an
external ordering pipeline.

Unordered queries are not a simple escape hatch either: Firestore still has a
stable ordering with `__name__` as the final tie-breaker, while the current
document map does not provide canonical sorted iteration.

### Memory reduction is related but separable

Stored document values are immutable and shared structurally. Query entries
hold references rather than deep copies of document contents. Current memory
use is still proportional to the branch-wide snapshot reference array, the
number of matching entries, and encoded response bytes; sorting and
response-array construction are the main costs. Reducing that cost requires
collection-aware scan state plus changes to ordering and result production,
even if IPC streaming is added.

## Head-of-line blocking countermeasures

The branch RPC lock serializes operations within one branch intentionally;
that serialization is what makes operation-log order deterministic. The
countermeasure is therefore not to interleave same-branch execution, but to
prevent a large query from starving unrelated work in the same worker:

- scan/filter yields every 128 scanned entries;
- response encoding also yields every 128 responses;
- locks are branch-scoped, so those yields let independent branches and other
  connections make progress;
- documents are immutable shared values, avoiding deep-copy amplification in
  snapshots and query entries.

## Future incremental design

If incremental streaming is implemented later, it should be done in this
order:

1. Split query execution into validation/snapshot creation, result production,
   and final operation-log completion. Define cancellation semantics before
   writing partial responses.
2. Introduce index-backed or external ordering. A bounded external merge or a
   priority queue over index candidates can bound memory; without one, full
   sort input materialization remains required for correctness.
3. Produce response batches (for example 128 responses or a fixed encoded
   byte budget) and write them as IPC `ResponseMessage` frames as soon as the
   global ordering stage can emit them.
4. Propagate client cancellation and backpressure through router/worker IPC so
   a disconnected client does not leave a worker encoding a large result set.
5. Append the complete `OperationLogEntry` only after response production
   finishes, preserving the existing replay format unless a versioned format
   change is explicitly designed.

Until those pieces exist, keeping full buffering is the recommended decision:
it favors deterministic replay and correctness of global ordering over partial
streaming that would still not reduce time to first result for ordered scans.
