# Quickstart

[README overview](../README.md) | [Seed import](seed-import-export.md) | [Branch control API](branch-control-api.md)

This quickstart starts the emulator binary, imports a small seed, writes through
the normal Firestore gRPC endpoint with an `x-emulator-branch` header, and
verifies that another branch does not see that write. The probe uses `grpcurl`
directly; compatibility with any specific client language is intentionally out
of scope.

## 1. Get the binary

Release archives are the intended GitHub Releases distribution for
`linux-x86_64`, `linux-arm64`, and `macos-arm64`. Once the first release is
published, the Linux x86_64 download is:

```sh
version=0.1.0
platform=linux-x86_64
asset="firestore-emulator-v${version}-${platform}"
curl -fLO "https://github.com/ryota0624gh/firestore-emulator/releases/download/v${version}/${asset}.tar.gz"
curl -fLO "https://github.com/ryota0624gh/firestore-emulator/releases/download/v${version}/SHA256SUMS"
grep "  ${asset}.tar.gz\$" SHA256SUMS | sha256sum -c -
tar -xzf "${asset}.tar.gz"
cd "$asset"
```

On macOS, use `shasum -a 256 -c` instead of `sha256sum -c`. The archive contains
the executable as `./firestore-emulator`.

Until the first release asset is available, the same executable can be produced
from a source checkout:

```sh
moon update
moon build --target native
install -m 755 \
  _build/native/debug/build/ryota0624gh/firestore-emulator/cmd/firestore-emulator/firestore-emulator.exe \
  ./firestore-emulator
```

## 2. Create a seed fixture

```sh
cat > quickstart-seed.json <<'EOF'
{
  "version": 1,
  "project": "e2e",
  "database": "(default)",
  "documents": [
    {
      "path": "items/imported",
      "fields": {
        "name": "imported",
        "score": 42
      }
    }
  ]
}
EOF
```

## 3. Start the emulator

Keep this process running in its own terminal:

```sh
./firestore-emulator router \
  --listen 127.0.0.1:8080 \
  --workers 2 \
  --seed-import quickstart-seed.json
```

Wait for a line containing `status=serving`. The router starts worker subprocesses
by re-executing the binary, so do not move or delete `./firestore-emulator` while
the emulator is running. Relative seed paths are resolved from the startup
working directory; use an absolute path when starting from a service manager or
a changing working directory.

Stop the quickstart with Ctrl-C in the terminal running the router.

## 4. Prepare a direct gRPC probe

Install `grpcurl` v1.9 or newer. The server does not currently expose gRPC
reflection, so `grpcurl` needs the Firestore proto files. One pinned source is
the same googleapis commit used for this repository's generated protobuf code:

```sh
curl -fL -o googleapis.tar.gz \
  https://github.com/googleapis/googleapis/archive/b3520728e7fe07c70c489edcafc3d93d3a2fc18a.tar.gz
mkdir -p googleapis
tar -xzf googleapis.tar.gz -C googleapis --strip-components=1

grpcurl_firestore() {
  grpcurl -plaintext \
    -import-path googleapis \
    -proto google/firestore/v1/firestore.proto \
    "$@"
}
```

## 5. Read the imported seed on a branch

The first non-main Firestore access freezes `main` and forks the baseline:

```sh
grpcurl_firestore \
  -H 'x-emulator-branch: quickstart-a' \
  -d '{"name":"projects/e2e/databases/(default)/documents/items/imported"}' \
  127.0.0.1:8080 google.firestore.v1.Firestore/GetDocument
```

The response contains `items/imported` with `score` equal to `42`.

## 6. Write only to `quickstart-a`

```sh
grpcurl_firestore \
  -H 'x-emulator-branch: quickstart-a' \
  -d '{
    "parent":"projects/e2e/databases/(default)/documents",
    "collectionId":"quickstart",
    "documentId":"branch-write",
    "document":{"fields":{"lane":{"stringValue":"a"}}}
  }' \
  127.0.0.1:8080 google.firestore.v1.Firestore/CreateDocument
```

Read it back from the same branch:

```sh
grpcurl_firestore \
  -H 'x-emulator-branch: quickstart-a' \
  -d '{"name":"projects/e2e/databases/(default)/documents/quickstart/branch-write"}' \
  127.0.0.1:8080 google.firestore.v1.Firestore/GetDocument
```

## 7. Confirm branch isolation

The branch write must not exist in another branch, so this command is expected
to fail with `Code: NotFound`:

```sh
grpcurl_firestore \
  -H 'x-emulator-branch: quickstart-b' \
  -d '{"name":"projects/e2e/databases/(default)/documents/quickstart/branch-write"}' \
  127.0.0.1:8080 google.firestore.v1.Firestore/GetDocument
```

The frozen seed baseline is still visible from that other branch:

```sh
grpcurl_firestore \
  -H 'x-emulator-branch: quickstart-b' \
  -d '{"name":"projects/e2e/databases/(default)/documents/items/imported"}' \
  127.0.0.1:8080 google.firestore.v1.Firestore/GetDocument
```

Seeing `NotFound` for `quickstart/branch-write` and `score=42` for
`items/imported` completes the quickstart.

## Troubleshooting

- `server does not support the reflection API`: pass both `-import-path` and
  `-proto` exactly as shown above.
- `connection refused`: check that the router terminal printed `status=serving`
  and that the port in every command is the same.
- worker startup or `UNAVAILABLE` errors after startup: confirm the binary is
  still present at the path used to start the router. Workers are separate
  processes re-executed from that binary.
- writes to `main` returning `FAILED_PRECONDITION` are expected after the first
  non-main access. Use a non-main `x-emulator-branch` for test writes.
