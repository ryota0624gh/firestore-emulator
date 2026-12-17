# Eventarc delivery and retry simulation

[README overview](../README.md) | [Deterministic simulation](deterministic-simulation.md) | [Fault injection](fault-injection.md)

Firestore document mutations enqueue Eventarc-style CloudEvents for
branch-scoped push subscriptions. Delivery is at-least-once: the receiver can
ack or nack an attempt, retry backoff is driven by the branch virtual clock,
and messages that exceed the configured attempts are moved to dead letters.

The Pub/Sub pull model is intentionally out of scope.

## Debug endpoints

The emulator exposes these unary debug paths with opaque binary payloads:

- `/firestore.emulator.Debug/ConfigureDelivery`: payload is a UTF-8 JSON
  subscription object. Multiple subscriptions can be configured per branch;
  `subscriptionId` replaces an existing subscription with the same ID.
- `/firestore.emulator.Debug/GetDeliveryState`: returns UTF-8 JSON containing
  subscriptions, queued messages, delivery attempts, delivered payloads for
  the deterministic `record://` transport, and dead letters.
- `/firestore.emulator.Debug/ProcessDelivery`: processes messages due at the
  current branch virtual time without advancing it and returns the same state
  JSON.

`ConfigureDelivery` is journaled as deterministic branch input, so operation
logs are self-contained for subscriptions. This is intentional instead of a
router-owned per-branch subscription registry: such a registry would be
router-local control-plane state, would need its own replication/persistence
rules, and would not make portable `FSELOG03` logs self-contained. Journaling
reuses the branch shadow journals and mutable-main seed journal that recovery
already owns. `GetDeliveryState` and `ProcessDelivery` are control-plane
observations/triggers and are not journal entries.

## Subscription JSON

Example:

```json
{
  "subscriptionId": "events",
  "endpoint": "http://127.0.0.1:18080/events",
  "orderingKey": "",
  "ackDeadlineMs": 5000,
  "retryInitialBackoffMs": 100,
  "retryMaxBackoffMs": 1000,
  "maxAttempts": 3,
  "duplicateProbability": 0.2,
  "reorderProbability": 0.1,
  "nackProbability": 0.2,
  "ackTimeoutProbability": 0.1,
  "delayMs": 50
}
```

Defaults are `subscriptionId: "default"`, empty `orderingKey`, 10 second ack
deadline, 100 ms initial backoff, 1 second maximum backoff, 3 attempts, zero
failure-injection probabilities, and no delivery delay.

Endpoints support cleartext `http://host[:port][/path]` and deterministic
`record://ack` / `record://nack` test transports. HTTPS endpoints are rejected
because this implementation intentionally avoids local TLS configuration.

## CloudEvent shape

Messages use the CloudEvents 1.0 structured JSON representation and are POSTed
with content type `application/cloudevents+json; charset=utf-8`.

Document creation, update, and deletion map to:

- `google.cloud.firestore.document.v1.created`
- `google.cloud.firestore.document.v1.updated`
- `google.cloud.firestore.document.v1.deleted`

`source` is derived from the Firestore database resource, `subject` is the
full document resource name, and `time` is the mutation's branch virtual time
formatted as UTC RFC3339 with millisecond precision. `orderingkey` is the
configured subscription key, or the document resource name when empty.
`data.value` and `data.oldValue` contain the generated Firestore protobuf JSON
representation of the after and before documents, as applicable. A multi-write
commit emits at most one logical before-to-after event per affected document.

Every push POST also carries the source branch in the `x-emulator-branch` HTTP
header, and the structured CloudEvent carries the same value in the
`emulatorbranch` extension attribute. Retries, duplicate pushes, and recovery
redelivery use the same serialized event and branch-scoped delivery state, so
both representations remain stable across repeated delivery attempts. The
extension is the fallback when an intermediary rewrites or drops HTTP headers.

Receiver implementations should copy the branch into Firestore client metadata
when it is present and omit the metadata when it is absent:

1. prefer the `x-emulator-branch` HTTP header;
2. if the header is absent, use the CloudEvent `emulatorbranch` extension;
3. if neither value is present, do not attach `x-emulator-branch` metadata.

With that implementation shape, the same receiver also works unchanged behind
production Eventarc: production delivery does not include this emulator-local
branch value, so the receiver simply attaches no branch metadata. In emulator
tests it reads and writes the same branch as the mutation producer instead of
accidentally using `main`.

## Virtual-time delivery and retry

Delivery does not consume wall-clock sleeps. Messages become due on the branch
virtual clock and are processed when that clock advances, when an explicit
`ProcessDelivery` debug call runs, or before the next worker RPC executes.
HTTP status 200-299 is an ack; any other status is a nack. Dial, write, read,
and malformed-response failures are transport failures. Both nacks and
transport failures are retried through exponential backoff:

- attempt 1 failure waits `retryInitialBackoffMs`;
- each later retry doubles the previous backoff, capped by
  `retryMaxBackoffMs`.

Forced ack-deadline expiry waits for both that backoff and the message's ack
deadline before redelivery.

When `maxAttempts` attempts have completed without an ack, the message is
removed from the retry queue and recorded in `deadLetters`.

## Deterministic failure injection

All injection draws use the branch-seeded delivery random generator. Fixed
branch seed plus the same operation sequence therefore reproduces duplicate
delivery, reordering, forced nacks, delayed delivery, and ack-deadline expiry.

- `duplicateProbability`: after an ack, schedules one extra duplicate attempt
  for the same message ID and attempt number. The duplicate attempt records
  `duplicateAck` or `duplicateNack`.
- `reorderProbability`: when multiple messages are due in one batch, swaps a
  deterministically selected adjacent pair with different ordering keys.
  Messages sharing one ordering key keep their enqueue sequence.
- `delayMs`: makes each message due that many virtual milliseconds after the
  mutation.
- `nackProbability`: forces a nack outcome without requiring receiver
  behavior.
- `ackTimeoutProbability`: forces the attempt to remain in-flight until its
  virtual ack deadline, then schedules redelivery.

Portable operation-log replay reconstructs the same subscription, queue, and
attempt history for delivery processing driven by journaled operations because
journaled `ConfigureDelivery` entries are replayed with the mutations. This is
the portable deterministic reconstruction path: it does not use router-local
recovery checkpoints.

## Worker-restart recovery checkpoints

Automatic worker-restart recovery uses the same journal differently. While the
router lives, the primary worker emits a JSON delivery checkpoint after each
RPC that leaves non-empty delivery state. The router keeps the newest checkpoint
per branch. It contains subscriptions, messages with their virtual due times,
ack deadlines, attempt counts, status and duplicate flags, attempt history,
dead letters, deterministic `record://` payloads, the next event sequence, and
the delivery random-generator state.

A post-RPC checkpoint was chosen over a per-attempt incremental journal because
delivery processing is synchronous inside the serialized worker RPC boundary in
this implementation. One checkpoint therefore represents a complete batch of
enqueue, push, retry, duplicate, and dead-letter transitions without requiring
a second replication protocol or additional router round trips inside delivery.
The tradeoff is quadratic checkpoint rewrite cost for very large queues and a
router-memory footprint proportional to retained delivery history. That is
acceptable for the emulator's deterministic-test scope; if large-queue recovery
becomes a goal, the checkpoint format can evolve into incremental attempt
records without changing the recovery semantics. Operation-log journaling alone
was rejected for external HTTP outcomes because receiver status is not a
deterministic input that can be reconstructed after the worker process is gone.

During recovery the worker first replays the operation journal with delivery
side effects suppressed. Subscriptions are still installed and mutations still
reconstruct the deterministic enqueue sequence, so event IDs and ordering are
stable, but no external HTTP push or retry attempt is executed for historical
entries. The router then merges its newest checkpoint into that reconstructed
queue:

- checkpointed `acked` messages are not pushed again;
- checkpointed pending messages retain their original virtual due time rather
  than restarting backoff;
- attempt counts and attempt history are retained, so `maxAttempts` continues
  from the pre-crash count instead of restarting at one;
- checkpointed dead letters remain dead and are not retried;
- duplicate flags and the delivery random-generator state are retained, keeping
  later deterministic injection draws aligned.

Messages reconstructed from the journal but missing from the checkpoint are
crash-boundary/live-tail operations whose post-operation checkpoint did not
reach the router. They remain pending and are delivered after recovery. If such
an operation had already completed an external push before the crash, that push
is inherently indistinguishable from an unsent push; the recovery semantics
choose at-least-once redelivery for this narrow ambiguity. Exactly-once recovery
would require receiver-side idempotency or a transactional external sink, which
is out of scope. Every delivery outcome whose checkpoint reached the router is
authoritative and is not duplicated by automatic recovery.

Mutable-main subscription configuration is replicated to every worker through
the authoritative seed journal, but only the primary worker installs delivery
state or emits checkpoints. Replicas accept the journal entry without creating
delivery state, preventing duplicate external pushes. Recovery applies the same
journal on every replica and restores the checkpoint only on the primary worker.

Delivery checkpoints are router-memory state for automatic worker restart, just
like shadow journals. They are not part of portable `FSELOG03` operation logs
and do not survive a router-process restart.

## Current limitations

HTTP delivery is synchronous inside the worker event loop and does not implement
a wall-clock response timeout; ack-deadline expiry is simulated through
`ackTimeoutProbability` and virtual time rather than by cancelling an
in-progress socket read.
