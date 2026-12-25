#!/usr/bin/env python3
"""Pack a directory into a Source VPK version 1 (single-file, data embedded)."""
import os
import struct
import sys
import zlib

VPK_SIG = 0x55AA1234


def collect(root):
    files = []
    for dirpath, _, names in os.walk(root):
        for name in names:
            if name == "pack_vpk.py":
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, root).replace("\\", "/").lower()
            files.append((rel, full))
    files.sort()
    return files


def split_path(rel):
    path, filename = os.path.split(rel)
    base, ext = os.path.splitext(filename)
    ext = ext[1:] if ext.startswith(".") else ext
    path = path.replace("\\", "/")
    if path == "":
        path = " "
    return ext, path, base


def build_tree(entries):
    # entries: list of (ext, path, name, crc, offset, length) in data order
    tree = {}
    for ext, path, name, crc, offset, length in entries:
        tree.setdefault(ext, {}).setdefault(path, []).append((name, crc, offset, length))

    blob = bytearray()

    def zstr(s):
        blob.extend(s.encode("utf-8"))
        blob.append(0)

    for ext in sorted(tree):
        zstr(ext)
        paths = tree[ext]
        for path in sorted(paths):
            zstr(path)
            for name, crc, offset, length in sorted(paths[path]):
                zstr(name)
                blob.extend(struct.pack("<IHHIIH", crc, 0, 0x7FFF, offset, length, 0xFFFF))
            blob.append(0)
        blob.append(0)
    blob.append(0)
    return bytes(blob)


def pack(root, out_path):
    files = collect(root)
    data = bytearray()
    meta = []
    for rel, full in files:
        raw = open(full, "rb").read()
        crc = zlib.crc32(raw) & 0xFFFFFFFF
        ext, path, name = split_path(rel)
        offset = len(data)
        data.extend(raw)
        meta.append((ext, path, name, crc, offset, len(raw)))
        print(f"add {rel} {len(raw)} crc {crc:08x}")

    tree = build_tree(meta)
    header = struct.pack("<III", VPK_SIG, 1, len(tree))
    out = header + tree + bytes(data)
    with open(out_path, "wb") as f:
        f.write(out)
    print(f"wrote {out_path} ({len(out)} bytes)")
    return out


def verify(blob):
    sig, ver, tree_len = struct.unpack_from("<III", blob, 0)
    assert sig == VPK_SIG, hex(sig)
    assert ver == 1
    tree = blob[12 : 12 + tree_len]
    data = blob[12 + tree_len :]
    pos = 0

    def zread():
        nonlocal pos
        start = pos
        while tree[pos] != 0:
            pos += 1
        s = tree[start:pos].decode("utf-8")
        pos += 1
        return s

    found = []
    while True:
        ext = zread()
        if ext == "":
            break
        while True:
            path = zread()
            if path == "":
                break
            while True:
                name = zread()
                if name == "":
                    break
                crc, preload, archive, offset, length, term = struct.unpack_from("<IHHIIH", tree, pos)
                pos += 18
                assert term == 0xFFFF
                assert preload == 0
                assert archive == 0x7FFF
                chunk = data[offset : offset + length]
                assert (zlib.crc32(chunk) & 0xFFFFFFFF) == crc
                rel = name + "." + ext
                if path != " ":
                    rel = path + "/" + rel
                found.append((rel, length))
    assert pos == len(tree), (pos, len(tree))
    print("verify ok:", found)


if __name__ == "__main__":
    root = sys.argv[1]
    out = sys.argv[2]
    blob = pack(root, out)
    verify(blob)
