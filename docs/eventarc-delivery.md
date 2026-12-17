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
journaled `ConfigureDelivery` entries are replayed with the mutations.
Automatic worker-restart recovery uses the same journal differently: it resets
volatile delivery state, suppresses delivery side effects for already journaled
historical operations, and then reinstalls the journaled subscriptions. If a
replicated mutable-main operation itself triggers recovery, that newest accepted
journal entry is treated as the live tail so its delivery work is not lost.
These rules avoid duplicate external HTTP pushes for work that may already have
been delivered before the crash while allowing post-recovery mutations to
enqueue and deliver normally. Recovery therefore restores subscriptions but
does not reconstruct the pre-crash in-flight queue or attempt history; portable
replay is the deterministic reconstruction path for journaled scenarios.

## Current limitations

Mutable-main subscription configuration is replicated to every worker through
the authoritative seed journal, but only the primary worker installs the
subscription for delivery. Replicas accept the journal entry without creating
delivery state, preventing duplicate external pushes. After worker-restart
recovery, subscriptions are restored from the journal on the primary worker.
HTTP delivery is synchronous inside the worker event loop and does not implement
a wall-clock response timeout; ack-deadline expiry is simulated through
`ackTimeoutProbability` and virtual time rather than by cancelling an
in-progress socket read. Automatic recovery does not preserve pre-crash
in-flight delivery queues or attempt history; exact recovery of that volatile
state is follow-up issue #111.
