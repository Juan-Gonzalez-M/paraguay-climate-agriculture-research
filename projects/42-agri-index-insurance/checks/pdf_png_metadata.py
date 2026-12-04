#!/usr/bin/env python3
"""Prints the metadata text fields of PNG and PDF files (standard library only).

Usage: python3 -I checks/pdf_png_metadata.py FILE...
One line per field: "<file>\t<field>\t<value>". PDF literal and hex strings
are decoded (including UTF-16 with byte-order mark); XMP packets are scanned
for dc:creator and other text; PNG tEXt, zTXt and iTXt chunks are decoded.
Used by checks/check_public_safety.sh.
"""
import re, sys, zlib

PDF_KEYS = ("Author", "Creator", "Producer", "Title", "Subject", "Keywords")

def pdf_literal(b):
    out, i = bytearray(), 0
    while i < len(b):
        c = b[i]
        if c == 0x5C and i + 1 < len(b):  # backslash
            n = b[i + 1]
            if 0x30 <= n <= 0x37:
                m = re.match(rb"[0-7]{1,3}", b[i + 1:i + 4]).group(0)
                out.append(int(m, 8) & 0xFF); i += 1 + len(m); continue
            out.append({ord("n"): 10, ord("r"): 13, ord("t"): 9, ord("b"): 8, ord("f"): 12}.get(n, n)); i += 2; continue
        out.append(c); i += 1
    return decode(bytes(out))

def decode(b):
    if b[:2] == b"\xfe\xff": return b[2:].decode("utf-16-be", "replace")
    if b[:3] == b"\xef\xbb\xbf": return b[3:].decode("utf-8", "replace")
    try: return b.decode("utf-8")
    except UnicodeDecodeError: return b.decode("latin-1")

def literal_at(data, start):
    depth, i = 1, start
    while i < len(data) and depth:
        if data[i] == 0x5C: i += 2; continue
        if data[i] == 0x28: depth += 1
        elif data[i] == 0x29: depth -= 1
        i += 1
    return data[start:i - 1]

def pdf_fields(data):
    for key in PDF_KEYS:
        for m in re.finditer(rb"/" + key.encode() + rb"\s*(\(|<(?!<))", data):
            if m.group(1) == b"(":
                yield key, pdf_literal(literal_at(data, m.end()))
            else:
                h = re.match(rb"[0-9A-Fa-f\s]*", data[m.end():]).group(0)
                h = re.sub(rb"\s", b"", h)
                yield key, decode(bytes.fromhex((h + b"0" * (len(h) % 2)).decode()))
    for m in re.finditer(rb"<x:xmpmeta.*?</x:xmpmeta>", data, re.S):
        xmp = decode(m.group(0))
        for c in re.findall(r"<dc:creator>(.*?)</dc:creator>", xmp, re.S):
            yield "xmp:dc:creator", re.sub(r"<[^>]+>|\s+", " ", c).strip()
        yield "xmp", re.sub(r"\s+", " ", xmp)

def png_fields(data):
    i = 8
    while i + 8 <= len(data):
        n = int.from_bytes(data[i:i + 4], "big"); t = data[i + 4:i + 8]; body = data[i + 8:i + 8 + n]
        if t == b"tEXt":
            k, _, v = body.partition(b"\0"); yield k.decode("latin-1"), v.decode("latin-1")
        elif t == b"zTXt":
            k, _, v = body.partition(b"\0"); yield k.decode("latin-1"), zlib.decompress(v[1:]).decode("latin-1", "replace")
        elif t == b"iTXt":
            k, _, rest = body.partition(b"\0"); comp, rest = rest[0], rest[2:]
            _, _, rest = rest.partition(b"\0"); _, _, v = rest.partition(b"\0")
            yield k.decode("latin-1"), (zlib.decompress(v) if comp else v).decode("utf-8", "replace")
        elif t == b"eXIf":
            yield "eXIf", body.decode("latin-1")
        i += 12 + n

for path in sys.argv[1:]:
    with open(path, "rb") as f: data = f.read()
    fields = png_fields(data) if data[:8] == b"\x89PNG\r\n\x1a\n" else pdf_fields(data)
    for k, v in fields:
        print(f"{path}\t{k}\t{v.replace(chr(10), ' ')}")
