# Fault injection

[README overview](../README.md) | [Deterministic simulation](deterministic-simulation.md) | [Branch control API](branch-control-api.md)

## Scenario file

The router accepts `--fault-scenario <file>` and loads the same JSON scenario
in every worker before serving RPCs:

```sh
moon run cmd/firestore-emulator --target native -- \
  router --listen 127.0.0.1:8080 --fault-scenario fault-scenario.json
```

`examples/fault-injection-ci.json` is the scenario used by the CI smoke test.
Scenario shape:

```json
{
  "rules": [
    {
      "branch": "test-create-user",
      "rpc": "Commit",
      "collection": "users",
      "documentPath": "users/alice",
      "first": 4,
      "every": 2,
      "probability": 0.5,
      "action": "failAfterCommit",
      "delayMs": 25,
      "message": "commit response lost"
    }
  ]
}
```

## Rule selectors and ordering

All selectors are optional and empty or `"*"` means wildcard. `branch` is the
`x-emulator-branch` value. `rpc` accepts either a short RPC name such as
`GetDocument` or the full gRPC path. `collection` matches a collection ID;
`documentPath` matches either a full Firestore resource name or its relative
`collection/document` suffix. Scenario-file rules are evaluated in file order,
then rules pre-registered through CreateBranch are evaluated in CreateBranch
order; the first triggered rule wins. Specified conditions are conjunctive:
`first` limits the number of matching invocations, `every` fires on each k-th
matching invocation, and `probability` is a seeded branch-local draw in
`[0, 1]`. Hit counters and probability draws are reset and reproduced by
operation-log replay, using the branch rules currently registered for that
branch. Like scenario files, those rules are deterministic execution input
rather than part of the serialized operation log.

## Actions

Actions are `aborted`, `unavailable`, `deadlineExceeded`, `virtualDelay`,
`disconnect`, `failBeforeCommit`, `failAfterCommit`, and `crashAfterCommit`.
`delayMs` is virtual clock time, not wall-clock latency, and is added after
the normal 1 ms RPC clock tick; it can be combined with another action.
`failBeforeCommit` returns `ABORTED` before mutation, while `failAfterCommit`
applies a successful commit and then returns `UNAVAILABLE`. `disconnect` closes
the client connection without a gRPC status. `crashAfterCommit` applies the
commit and terminates the worker before its outcome journal frame or response
reaches the router; automatic branch recovery must therefore discard that
ambiguous in-flight commit. Like the other commit-boundary actions it must
target `Commit`.
