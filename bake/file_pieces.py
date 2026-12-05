"""A bake step's output FILES as pieces of the store (FEAT.517, Fable's concept review, Wave 0): split a file into pieces, join them back
byte for byte. The old writers stay: a step writes its files as today, the wrapper (bake/bake_store_driver.py) splits each into pieces of
the step's own kinds (read-on-write: the journal is the change log), and the file the next step reads is exported from the pieces.

    fmt, pieces = split(name, data)          # pieces {key: bytes}; fmt a small dict (the head piece)
    join(fmt, pieces) == data                # byte for byte (a .gz: the decompressed bytes; the container when the level is known)

Splitters, by file name (TABLE; the first pattern that matches):
    json      a JSON document: a container larger than LIMIT bytes is split into its members (a dict by key, a list of containers by
              index), recursively; anything smaller is one piece, its text exactly as written (spans of the file, never re-encoded:
              no float, order or spacing question). The order and the text between members is the skeleton piece `~skel`.
    gz        gzip: the decompressed bytes split by the inner name's splitter; the head records the gzip header and the deflate level
              that remakes the file (None: no level found, the container is not remade exactly; equality is on the decompressed bytes)
    chunks    any other file: CHUNK-byte pieces keyed by offset `@%012d` (binary tiles without knowing their format: a TODO per file)
Known limits (Wave 2): a list's members are keyed by index (an insertion renames every later member); a bin's chunks are not its tiles.
"""
from __future__ import annotations

import fnmatch
import json
import re
import zlib

LIMIT = 16 * 1024
CHUNK = 256 * 1024
HEAD = "~head"
SKEL = "~skel"
_WS = re.compile(r"[ \t\n\r]*")
_DECODER = json.JSONDecoder()

# (file name pattern, splitter); the first match wins
TABLE = (
    ("*.json.gz", "gz"),
    ("*.gz", "gz"),
    ("*.json", "json"),
    ("*", "chunks"),
)


def splitter_of(name):
    for pattern, kind in TABLE:
        if fnmatch.fnmatch(name, pattern):
            return kind
    return "chunks"


def _quote(part):
    return str(part).replace("%", "%25").replace("/", "%2F")


# ---------------------------------------------------------------------------------------------------------------------------- json
class _NotSplit(Exception):
    pass


def _end_of(text, i):
    try:
        return _DECODER.scan_once(text, i)[1]
    except StopIteration as stop:
        raise _NotSplit("no JSON value at %d" % stop.value)


def _node(text, start, end, path, pieces):
    """The skeleton of text[start:end] (one JSON value): a leaf name (str) or [literal, child, literal, child, ..., literal]."""
    first = text[start]
    big = end - start > LIMIT
    if big and first == "{":
        return _container(text, start, end, path, pieces, True)
    if big and first == "[":
        j = _WS.match(text, start + 1).end()
        if j < end and text[j] in "{[":
            return _container(text, start, end, path, pieces, False)
    key = path or "/"
    if key in pieces:
        raise _NotSplit("two members named %r" % key)
    pieces[key] = text[start:end].encode("utf-8")
    return key


def _container(text, start, end, path, pieces, is_dict):
    out = []
    lit_start = start
    i = _WS.match(text, start + 1).end()
    close = "}" if is_dict else "]"
    n = 0
    if text[i] == close:
        pieces_key = path or "/"
        pieces[pieces_key] = text[start:end].encode("utf-8")
        return pieces_key
    while True:
        if is_dict:
            if text[i] != '"':
                raise _NotSplit("a key expected at %d" % i)
            name, i = json.decoder.scanstring(text, i + 1)
            i = _WS.match(text, i).end()
            if text[i] != ":":
                raise _NotSplit("':' expected at %d" % i)
            i = _WS.match(text, i + 1).end()
            child = "%s/%s" % (path, _quote(name))
        else:
            child = "%s/#%d" % (path, n)
        v_end = _end_of(text, i)
        out.append(text[lit_start:i])
        out.append(_node(text, i, v_end, child, pieces))
        n += 1
        i = _WS.match(text, v_end).end()
        lit_start = v_end
        if text[i] == ",":
            i = _WS.match(text, i + 1).end()
            continue
        if text[i] == close:
            out.append(text[lit_start:end])
            if i + 1 != end:
                raise _NotSplit("container end mismatch at %d" % i)
            return out
        raise _NotSplit("',' or '%s' expected at %d" % (close, i))


def split_json(data):
    """(fmt, pieces) of a JSON file; a file that is no strict UTF-8 JSON document falls back to chunks."""
    try:
        text = data.decode("utf-8")
        i = _WS.match(text, 0).end()
        if i >= len(text):
            raise _NotSplit("empty")
        end = _end_of(text, i)
        pieces = {}
        root = _node(text, i, end, "", pieces)
        skel = [text[:i], root, text[end:]]
    except (_NotSplit, UnicodeDecodeError, IndexError) as why:
        fmt, pieces = split_chunks(data)
        fmt["why"] = "json fallback: %s" % why
        return fmt, pieces
    pieces[SKEL] = json.dumps(skel, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    return {"splitter": "json"}, pieces


def _fill(node, pieces, out):
    if isinstance(node, str):
        out.append(pieces[node].decode("utf-8"))
        return
    for n, part in enumerate(node):
        if n % 2 == 0:
            out.append(part)
        else:
            _fill(part, pieces, out)


def join_json(pieces):
    skel = json.loads(pieces[SKEL].decode("utf-8"))
    out = [skel[0]]
    _fill(skel[1], pieces, out)
    out.append(skel[2])
    return "".join(out).encode("utf-8")


# -------------------------------------------------------------------------------------------------------------------------- chunks
def split_chunks(data):
    return {"splitter": "chunks", "size": len(data)}, {"@%012d" % at: bytes(data[at:at + CHUNK]) for at in range(0, len(data), CHUNK)}


def join_chunks(fmt, pieces):
    out = b"".join(pieces["@%012d" % at] for at in range(0, fmt["size"], CHUNK))
    if len(out) != fmt["size"]:
        raise ValueError("chunks join to %d bytes, the head says %d" % (len(out), fmt["size"]))
    return out


# ------------------------------------------------------------------------------------------------------------------------------ gz
def _gz_header(data):
    """The gzip member's header bytes (RFC 1952: 10 bytes, + FEXTRA, FNAME, FCOMMENT, FHCRC) and where the deflate stream starts."""
    if data[:2] != b"\x1f\x8b" or data[2] != 8:
        raise ValueError("no gzip")
    flags, i = data[3], 10
    if flags & 4:
        i += 2 + int.from_bytes(data[i:i + 2], "little")
    for bit in (8, 16):
        if flags & bit:
            i = data.index(b"\x00", i) + 1
    if flags & 2:
        i += 2
    return data[:i], i


def _deflate(raw, level):
    c = zlib.compressobj(level, zlib.DEFLATED, -15)
    return c.compress(raw) + c.flush()


def _remakes(raw, body, level, step=1 << 20):
    """Whether deflating `raw` at `level` gives `body`; stops at the first output byte that differs."""
    c = zlib.compressobj(level, zlib.DEFLATED, -15)
    at = 0
    for i in range(0, len(raw), step):
        part = c.compress(raw[i:i + step])
        if part:
            if body[at:at + len(part)] != part:
                return False
            at += len(part)
    part = c.flush()
    return body[at:] == part


def split_gz(name, data):
    raw = zlib.decompress(data, 31)
    header, at = _gz_header(data)
    tail = data[-8:]
    body = data[at:-8]
    level = None
    for candidate in (-1, 9, 1, 2, 3, 4, 5, 7, 8, 0):
        if _remakes(raw, body, candidate):
            level = candidate
            break
    inner = name[:-3] if name.endswith(".gz") else name + ".raw"
    fmt, pieces = split(inner, raw)
    return {"splitter": "gz", "header": header.hex(), "level": level, "inner": fmt, "tail": tail.hex()}, pieces


def join_gz(fmt, pieces, raw_only=False):
    raw = _join(fmt["inner"], pieces)
    if raw_only:
        return raw
    if fmt["level"] is None:
        return bytes.fromhex(fmt["header"]) + _deflate(raw, -1) + bytes.fromhex(fmt["tail"])
    return bytes.fromhex(fmt["header"]) + _deflate(raw, fmt["level"]) + bytes.fromhex(fmt["tail"])


# ------------------------------------------------------------------------------------------------------------------------------ api
def split(name, data):
    """(fmt, pieces) of the file `name` (a base name or relative path) holding `data`."""
    kind = splitter_of(name.rsplit("/", 1)[-1])
    if kind == "gz":
        try:
            return split_gz(name, data)
        except (ValueError, zlib.error, IndexError) as why:
            fmt, pieces = split_chunks(data)
            fmt["why"] = "gz fallback: %s" % why
            return fmt, pieces
    if kind == "json":
        return split_json(data)
    return split_chunks(data)


def _join(fmt, pieces):
    kind = fmt["splitter"]
    if kind == "json":
        return join_json(pieces)
    if kind == "gz":
        return join_gz(fmt, pieces)
    return join_chunks(fmt, pieces)


def join(fmt, pieces, raw_only=False):
    """The file's bytes from its pieces; `raw_only`: a .gz's decompressed bytes (what equality is judged on, slice 2 D9)."""
    if fmt["splitter"] == "gz":
        return join_gz(fmt, pieces, raw_only)
    return _join(fmt, pieces)


def content(name, data):
    """What equality of a file is judged on: a .gz's decompressed bytes, else the bytes."""
    if splitter_of(name.rsplit("/", 1)[-1]) == "gz":
        try:
            return zlib.decompress(data, 31)
        except zlib.error:
            return data
    return data


def first_difference(name, a, b):
    """Where two versions of a file first differ: the first piece key (in the file's order) whose bytes differ, or a byte offset."""
    fa, pa = split(name, a)
    fb, pb = split(name, b)
    if fa.get("splitter") != fb.get("splitter"):
        return "splitter %s vs %s" % (fa.get("splitter"), fb.get("splitter"))
    ra, rb = content(name, a), content(name, b)
    at = next((i for i, (x, y) in enumerate(zip(ra, rb)) if x != y), min(len(ra), len(rb)))
    keys = [k for k in sorted(set(pa) | set(pb)) if pa.get(k) != pb.get(k)]
    head = "byte %d of %d/%d" % (at, len(ra), len(rb))
    if not keys:
        return head + " (pieces equal: the container)"
    return head + "; %d pieces differ, first keys: %s" % (len(keys), ", ".join(keys[:5]))
