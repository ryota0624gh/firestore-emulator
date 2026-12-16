# Feasibility gates (before committing to the architecture)

[README overview](../README.md) | [Decisions](decisions.md)

1. moonrpc can push Listen stream messages triggered by other clients'
   writes (custom driver if built-in handler shapes do not fit).
   **Passed** by GATE-001 with a custom driver; see
   [spikes/gate-001-moonrpc-listen](../spikes/gate-001-moonrpc-listen/README.md).
2. `google.firestore.v1` protobuf definitions generate usable MoonBit code
   (oneof, map, wrapper types), e.g. via protoc-gen-mbt.
   Result: [GATE-002 passed](../spikes/gate-002-protobuf/README.md).
3. Router forwarding + worker pool throughput under 32 parallel branches
   (mixed CRUD/query, p99 latency), compared with the official emulator.
4. A MoonBit client connects over plaintext gRPC and branch selection via
   metadata header works end to end.
   Result: [GATE-004 passed](../spikes/gate-004-moonbit-client/README.md).
