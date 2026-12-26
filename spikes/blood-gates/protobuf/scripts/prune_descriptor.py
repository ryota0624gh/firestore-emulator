#!/usr/bin/env python3
"""Prune the proto2/google-api option-definition closure from a descriptor set.

This is a small wire-format rewriter, not a general protobuf implementation.
It preserves every kept FileDescriptorProto field except dependency entries for
pruned files. In particular, interpreted custom-option payloads inside the
remaining Firestore descriptors are preserved.
"""

import sys

DROP_FILES = {"google/protobuf/descriptor.proto"}
DROP_PREFIXES = ("google/api/",)


def read_varint(buf, pos):
    value = 0
    shift = 0
    while True:
        if pos >= len(buf):
            raise ValueError("truncated varint")
        byte = buf[pos]
        pos += 1
        value |= (byte & 0x7F) << shift
        if not byte & 0x80:
            return value, pos
        shift += 7
        if shift >= 70:
            raise ValueError("varint overflow")


def write_varint(value):
    out = bytearray()
    while value >= 0x80:
        out.append((value & 0x7F) | 0x80)
        value >>= 7
    out.append(value)
    return bytes(out)


def parse(buf):
    pos = 0
    while pos < len(buf):
        start = pos
        key, pos = read_varint(buf, pos)
        number = key >> 3
        wire = key & 7
        if number == 0:
            raise ValueError("field number zero")
        if wire == 0:
            value, pos = read_varint(buf, pos)
        elif wire == 1:
            if pos + 8 > len(buf):
                raise ValueError("truncated fixed64")
            value = None
            pos += 8
        elif wire == 2:
            size, pos = read_varint(buf, pos)
            if pos + size > len(buf):
                raise ValueError("truncated bytes")
            value = buf[pos:pos + size]
            pos += size
        elif wire == 5:
            if pos + 4 > len(buf):
                raise ValueError("truncated fixed32")
            value = None
            pos += 4
        else:
            raise ValueError(f"unsupported wire type {wire}")
        yield number, wire, value, buf[start:pos]


def encode_field(number, wire, value):
    key = write_varint((number << 3) | wire)
    if wire == 0:
        return key + write_varint(value)
    if wire == 2:
        return key + write_varint(len(value)) + value
    raise ValueError(f"cannot reencode wire type {wire}")


def is_pruned_schema(path):
    return path in DROP_FILES or path.startswith(DROP_PREFIXES)


def prune_file(data):
    out = bytearray()
    dropped_any = False
    has_indexed_dependency = False
    for number, wire, value, raw in parse(data):
        if number == 3 and wire == 2:
            path = value.decode("utf-8")
            if is_pruned_schema(path):
                dropped_any = True
                continue
        elif number in (10, 11, 15):
            has_indexed_dependency = True
        out += raw
    if dropped_any and has_indexed_dependency:
        raise ValueError("public/weak/option dependency indexes are not supported")
    return bytes(out)


def file_name(data):
    for number, wire, value, _raw in parse(data):
        if number == 1 and wire == 2:
            return value.decode("utf-8")
    raise ValueError("FileDescriptorProto is missing name")


def prune(data):
    out = bytearray()
    kept = []
    for number, wire, value, _raw in parse(data):
        if number != 1 or wire != 2:
            raise ValueError("top-level descriptor set field must be file = 1")
        name = file_name(value)
        if is_pruned_schema(name):
            continue
        out += encode_field(1, 2, prune_file(value))
        kept.append(name)
    return bytes(out), kept


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: prune_descriptor.py INPUT OUTPUT")
    data = open(sys.argv[1], "rb").read()
    result, kept = prune(data)
    open(sys.argv[2], "wb").write(result)
    print(f"kept_files={len(kept)} bytes={len(result)}")


if __name__ == "__main__":
    main()
