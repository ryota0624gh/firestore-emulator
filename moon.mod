name = "ryota0624gh/firestore-emulator"

version = "0.1.0"

readme = "README.md"

repository = "https://github.com/ryota0624gh/firestore-emulator"

license = "Apache-2.0"

keywords = [ "firestore", "emulator", "grpc", "moonbit" ]

description = "Firestore emulator with database branches and deterministic failure simulation"

preferred_target = "native"

import {
  "ryota0624gh/firestore_v1_proto@0.1.0",
  "moonbitlang/protobuf@0.2.0",
  "moonbitstack/moonrpc@0.22.11",
  "moonbitlang/async@0.22.11",
  "moonbitstack/moonhttp@0.16.3",
  "moonbitstack/moonnet@0.4.0",
}
