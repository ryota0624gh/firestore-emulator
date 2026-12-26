# Feasibility gates (before committing to the architecture)

[README overview](../README.md) | [Decisions](decisions.md)

1. moonrpc can push Listen stream messages triggered by other clients'
   writes (custom driver if built-in handler shapes do not fit).
   **Passed** with a custom driver; see
   [spikes/gate-001-moonrpc-listen](../spikes/gate-001-moonrpc-listen/README.md).
2. `google.firestore.v1` protobuf definitions generate usable MoonBit code
   (oneof, map, wrapper types), e.g. via protoc-gen-mbt.
   Result: [protobuf generation spike passed](../spikes/gate-002-protobuf/README.md).
3. Router forwarding + worker pool throughput under 32 parallel branches
   (mixed CRUD/query, p99 latency), compared with the official emulator.
   Result: [router performance spike passed](../spikes/gate-003-router-perf/README.md).
4. A MoonBit client connects over plaintext gRPC and branch selection via
   metadata header works end to end.
   Result: [MoonBit client spike passed](../spikes/gate-004-moonbit-client/README.md).

## Blood migration gates

1. Blood `pkg/grpc` h2c unary/server-streaming/bidi-streaming/metadata spike.
   Result: [basic shapes passed, with an event-driven Listen push limitation](../spikes/blood-gates/grpc-streams/README.md).
2. Event-driven Listen push implementation method.
   Result: [fork `pkg/grpc` with a pending-stream enqueue/wake API](../spikes/blood-gates/listen-push/README.md).
