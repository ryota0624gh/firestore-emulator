#!/usr/bin/env python3
"""32-client mixed-operation benchmark for the official Firestore emulator.

This intentionally uses grpc.aio and the generated protobuf message serializers
directly, rather than the high-level Firestore client, to reduce benchmark-client
overhead. Operations are still real Firestore Commit/GetDocument/RunQuery/Delete
RPCs.
"""

import argparse
import asyncio
import json
import socket
import subprocess
import time
from typing import List

import grpc
from google.cloud.firestore_v1.types import document
from google.cloud.firestore_v1.types import firestore
from google.cloud.firestore_v1.types import query as query_pb
from google.cloud.firestore_v1.types import write as write_pb
from google.protobuf import empty_pb2


def percentile(sorted_values: List[int], pct: int) -> int:
    if not sorted_values:
        return 0
    index = (len(sorted_values) * pct + 99) // 100 - 1
    index = max(0, min(index, len(sorted_values) - 1))
    return sorted_values[index]


def wait_port(host: str, port: int, timeout: float = 10.0) -> None:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            with socket.create_connection((host, port), timeout=0.2):
                return
        except OSError:
            time.sleep(0.05)
    raise RuntimeError(f"emulator did not listen on {host}:{port}")


async def run_client(
    index: int,
    hostport: str,
    project: str,
    barrier: asyncio.Barrier,
    warmup: int,
    measured: int,
    payload_size: int,
    output: List[List[int]],
) -> None:
    database = f"projects/{project}/databases/(default)"
    parent = database + "/documents"
    channel = grpc.aio.insecure_channel(hostport)
    commit = channel.unary_unary(
        "/google.firestore.v1.Firestore/Commit",
        request_serializer=firestore.CommitRequest.serialize,
        response_deserializer=firestore.CommitResponse.deserialize,
    )
    get = channel.unary_unary(
        "/google.firestore.v1.Firestore/GetDocument",
        request_serializer=firestore.GetDocumentRequest.serialize,
        response_deserializer=document.Document.deserialize,
    )
    delete = channel.unary_unary(
        "/google.firestore.v1.Firestore/DeleteDocument",
        request_serializer=firestore.DeleteDocumentRequest.serialize,
        response_deserializer=empty_pb2.Empty.FromString,
    )
    run_query = channel.unary_stream(
        "/google.firestore.v1.Firestore/RunQuery",
        request_serializer=firestore.RunQueryRequest.serialize,
        response_deserializer=firestore.RunQueryResponse.deserialize,
    )

    collection = f"branch-{index:02d}"
    payload = "x" * payload_size
    structured_query = query_pb.StructuredQuery(
        **{
            "from": [
                query_pb.StructuredQuery.CollectionSelector(
                    collection_id=collection
                )
            ],
            "limit": 5,
        }
    )
    query_request = firestore.RunQueryRequest(
        parent=parent, structured_query=structured_query
    )

    async def perform(i: int) -> None:
        op = i % 4
        # Read/delete the document written at the start of this four-operation
        # cycle. Reads of existing documents avoid measuring NOT_FOUND instead
        # of the intended read path.
        key_index = i if op == 0 else (i - 1 if op == 1 else i - 3)
        key = f"doc-{key_index % 128:03d}"
        name = f"{database}/documents/{collection}/{key}"
        if op == 0:
            doc = document.Document(
                name=name,
                fields={
                    "payload": document.Value(string_value=payload),
                    "seq": document.Value(integer_value=i),
                    "client": document.Value(integer_value=index),
                },
            )
            await commit(
                firestore.CommitRequest(
                    database=database, writes=[write_pb.Write(update=doc)]
                ),
                timeout=10,
            )
        elif op == 1:
            await get(firestore.GetDocumentRequest(name=name), timeout=10)
        elif op == 2:
            call = run_query(query_request, timeout=10)
            async for _ in call:
                pass
        else:
            await delete(firestore.DeleteDocumentRequest(name=name), timeout=10)

    for i in range(warmup):
        await perform(i)

    await barrier.wait()
    latencies: List[int] = []
    for i in range(measured):
        start = time.perf_counter_ns()
        await perform(warmup + i)
        latencies.append(time.perf_counter_ns() - start)
    output[index] = latencies
    await channel.close()


async def measure(args: argparse.Namespace) -> dict:
    hostport = f"{args.host}:{args.port}"
    barrier = asyncio.Barrier(args.clients + 1)
    results: List[List[int]] = [[] for _ in range(args.clients)]
    tasks = [
        asyncio.create_task(
            run_client(
                i,
                hostport,
                args.project,
                barrier,
                args.warmup,
                args.requests,
                args.payload_size,
                results,
            )
        )
        for i in range(args.clients)
    ]
    start = time.perf_counter_ns()
    await barrier.wait()
    await asyncio.gather(*tasks)
    elapsed_ns = time.perf_counter_ns() - start

    latencies = [latency for per_client in results for latency in per_client]
    latencies.sort()
    total = args.clients * args.requests
    return {
        "implementation": "official-firestore-emulator",
        "clients": args.clients,
        "measured_requests_per_client": args.requests,
        "payload_size": args.payload_size,
        "operation_mix": "25% Commit(write), 25% GetDocument, 25% RunQuery(limit=5), 25% DeleteDocument",
        "total_requests": total,
        "elapsed_ms": elapsed_ns // 1_000_000,
        "throughput_rps": total * 1_000_000_000 / elapsed_ns if elapsed_ns else 0,
        "p50_us": percentile(latencies, 50) / 1000,
        "p99_us": percentile(latencies, 99) / 1000,
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--jar", required=True)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=28600)
    parser.add_argument("--project", default="gate003")
    parser.add_argument("--clients", type=int, default=32)
    parser.add_argument("--warmup", type=int, default=100)
    parser.add_argument("--requests", type=int, default=2000)
    parser.add_argument("--payload-size", type=int, default=512)
    args = parser.parse_args()

    emulator = subprocess.Popen(
        [
            "java",
            "-jar",
            args.jar,
            f"--host={args.host}",
            f"--port={args.port}",
            "--single_project_mode",
            f"--project_id={args.project}",
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        wait_port(args.host, args.port)
        result = asyncio.run(measure(args))
        print(json.dumps(result, separators=(",", ":")))
    finally:
        emulator.terminate()
        try:
            emulator.wait(timeout=5)
        except subprocess.TimeoutExpired:
            emulator.kill()
            emulator.wait()


if __name__ == "__main__":
    main()
