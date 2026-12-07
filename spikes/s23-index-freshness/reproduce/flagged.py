#!/usr/bin/env python3
"""O-93: count the background-index shards stored with errors (HadErrors).

Read-only.  Patch 0009 reindexes the TU of each at every startup.  Format from
clangd 23.1.7 index/Serialization.cpp: RIFF "CdIx", chunks fourcc + u32le size
(padded to even); stri = u32le uncompressed size + zlib (or raw when 0),
strings NUL-separated; srcs = nodes of u8 flags, varint URI index, 8-byte
digest, varint count, count varint include indices.
Flags: IsTU = 1, HadErrors = 2.  A shard's own node is the one whose URI ends
with the shard's file name stem (stubs for direct includes carry no flags).
Usage: python3 -I flagged.py INDEX_DIR...  (lists up to 10 flagged files each)
"""
import os
import struct
import sys
import zlib


def chunks(data):
    if data[:4] != b"RIFF" or data[8:12] != b"CdIx":
        raise ValueError("not a clangd index shard")
    pos, out = 12, {}
    while pos + 8 <= len(data):
        fourcc = data[pos:pos + 4]
        size = struct.unpack("<I", data[pos + 4:pos + 8])[0]
        out[fourcc] = data[pos + 8:pos + 8 + size]
        pos += 8 + size + (size & 1)
    return out


def strings(stri):
    size = struct.unpack("<I", stri[:4])[0]
    raw = stri[4:] if size == 0 else zlib.decompress(stri[4:])
    return raw.split(b"\0")


def varint(buf, pos):
    val, shift = 0, 0
    while True:
        b = buf[pos]
        pos += 1
        val |= (b & 0x7F) << shift
        if not b & 0x80:
            return val, pos
        shift += 7


def nodes(srcs, table):
    pos = 0
    while pos < len(srcs):
        flags = srcs[pos]
        uri, pos = varint(srcs, pos + 1)
        pos += 8
        count, pos = varint(srcs, pos)
        for _ in range(count):
            _, pos = varint(srcs, pos)
        yield flags, table[uri].decode("utf-8", "replace")


def count(index, max_list=10):
    total = tus = flagged_tus = flagged_headers = unreadable = 0
    listed = []
    for name in sorted(os.listdir(index)):
        if not name.endswith(".idx"):
            continue
        total += 1
        try:
            with open(os.path.join(index, name), "rb") as f:
                c = chunks(f.read())
            table = strings(c[b"stri"])
            stem = name.split(".")[0]
            own = [(fl, u) for fl, u in nodes(c.get(b"srcs", b""), table)
                   if os.path.basename(u).split(".")[0] == stem and fl]
        except Exception as e:  # noqa: BLE001 - counted and reported
            unreadable += 1
            print(f"unreadable {name}: {e}", file=sys.stderr)
            continue
        if not own:
            continue
        flags, uri = own[0]
        if flags & 1:
            tus += 1
        if flags & 2:
            if flags & 1:
                flagged_tus += 1
            else:
                flagged_headers += 1
            if len(listed) < max_list:
                listed.append(("TU " if flags & 1 else "hdr ") + uri)
    print(f"{index}: shards {total}, TUs {tus}, flagged TUs {flagged_tus}, "
          f"flagged headers {flagged_headers}, unreadable {unreadable}")
    for line in listed:
        print("  " + line)


def main():
    if len(sys.argv) < 2:
        sys.exit("usage: flagged.py INDEX_DIR...")
    for index in sys.argv[1:]:
        count(index)


if __name__ == "__main__":
    main()
