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

These are control-plane endpoints and are not entries in the Firestore
operation log. To replay a delivery scenario, configure the same subscriptions
before replaying the log.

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

The operation-log replay path reconstructs the same queue and attempt history
when the same subscriptions are configured before replay.

## Current limitations

Delivery subscriptions are worker-local control-plane input. They are not
restored by automatic worker-restart recovery, so delivery can stop after a
worker restart until the subscription is configured again; recovery semantics
are follow-up issue #99. HTTP delivery is synchronous inside the worker event
loop and does not implement a wall-clock response timeout; ack-deadline expiry
is simulated through `ackTimeoutProbability` and virtual time rather than by
cancelling an in-progress socket read.
