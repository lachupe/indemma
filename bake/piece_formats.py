"""Every bake output file as pieces and back, byte for byte (FEAT.516 Wave 0; storage bake-model FABLE-CONCEPT-REVIEW.md, Proof 0).

    split(source, name=None) -> {piece key: bytes}     a file (a path, or its bytes with `name`) into pieces
    join(pieces) -> bytes                              the pieces back into the file: join(split(f)) == f
    unit_of(name) -> str                               what one piece of that file is, in words

Pure: no store, no Godot. The pieces carry their own recipe (the "#format" piece, JSON), so join() needs nothing but the dict. The layout
of each file is read from its bytes, never re-encoded: a JSON piece is the file's own text of one member, a binary piece the file's own
bytes of one tile, frame or row band. Only the outer compression is redone, with the settings found at split() (they are kept in
"#format"); a file whose compression this zlib/zstd cannot reproduce is kept whole, one piece ("#whole"), never approximated.

Key shapes (the store worker's kinds/keys; "/" and "%" in a key are written %2F and %25, a key starting with "#" as %23):
    "#format"           the recipe: {"format", "codec": {...}, ...}
    "$"                 a JSON file small enough to stay one piece; else "$/#" its skeleton and "$/<key>" its members, recursively:
    "<path>/#"          a split JSON container: its own text round the members (open, gaps, close) and the members' keys in order,
                        none for a dict whose keys are sorted (the members present are the order: editing, adding or dropping one leaves it)
    "<path>/<key>"      one member's text (a dict's `"key":value`, a list's element): a dict member by its key, a list element by its
                        record's id field (key, id, room, edge, frame, name, space) when unique in the list, else "~" + its text's sha1
    "blk/<n>"           a raster's raw bytes, BLOCK bytes a piece (row bands: a cell edited in place changes one piece)
    "rows/<band>"       water.bin / water_sheet.bin: the runs (and the sheet's points) of ROW_BAND fine rows
    "head" + JSON keys  a container's JSON header (cave_shell, frame_land, side_pieces), split as above under "head"
    "blob/<path>"       cave_shell.bin: one packed tile (or fields, formations) by its place in the header; frame_land.bin: one frame's
                        points; side_pieces.bin "tile/<frame>/<storey>/<tx>/<ty>": one tile's records
A container's header holds byte offsets into its body (cave_shell [at, len, raw], frame_land offset, side_pieces first): a piece whose
size changes moves the offsets of every later one, so those header pieces change too. That is the format's, not the split's.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import struct
import zlib

LIMIT = 64 * 1024           # a JSON container larger than this is split into its members; a member this size or smaller is one piece
BLOCK = 64 * 1024           # a raster's raw bytes a piece
ROW_BAND = 32               # fine rows a piece of water.bin / water_sheet.bin
ID_FIELDS = ("key", "id", "room", "edge", "frame", "name", "space")
FORMAT = "#format"
WHOLE = "#whole"

_WS = re.compile(r"[ \t\n\r]*")
_DECODER = json.JSONDecoder()
_scanstring = json.decoder.scanstring


# =================================================================================================================================
# keys
# =================================================================================================================================
def _seg(text):
    text = str(text).replace("%", "%25").replace("/", "%2F")
    return "%23" + text[1:] if text.startswith("#") else text


def _meta(pieces):
    return json.loads(pieces[FORMAT])


def _dump(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).encode()


# =================================================================================================================================
# JSON: the file's own text, member by member
# =================================================================================================================================
def _members(text, vs):
    """[(key or None, member start, value start, value end, value)] of the container at text[vs], and its end."""
    opener = text[vs]
    closer = "}" if opener == "{" else "]"
    out = []
    i = _WS.match(text, vs + 1).end()
    if text[i] == closer:
        return out, i + 1
    while True:
        start = i
        key = None
        if opener == "{":
            key, i = _scanstring(text, i + 1)
            i = _WS.match(text, i).end()
            if text[i] != ":":
                raise ValueError("json: no ':' at %d" % i)
            i = _WS.match(text, i + 1).end()
        value_start = i
        value, i = _DECODER.raw_decode(text, i)
        out.append((key, start, value_start, i, value))
        i = _WS.match(text, i).end()
        if text[i] == ",":
            i = _WS.match(text, i + 1).end()
            continue
        if text[i] != closer:
            raise ValueError("json: no '%s' at %d" % (closer, i))
        return out, i + 1


def _list_segs(members, text):
    values = [m[4] for m in members]
    if values and all(isinstance(v, dict) for v in values):
        for field in ID_FIELDS:
            ids = [v.get(field) for v in values]
            if all(isinstance(x, (str, int)) and not isinstance(x, bool) for x in ids) and len(set(map(str, ids))) == len(ids):
                return [_seg(x) for x in ids]
    return ["~" + hashlib.sha1(text[m[1]:m[3]].encode()).hexdigest()[:20] for m in members]


def _split_node(text, start, value_start, end, path, out):
    """The member text[start:end] (its value from value_start) as pieces under `path`."""
    if end - start <= LIMIT or text[value_start] not in "{[":
        out[path] = text[start:end].encode()
        return
    members, close_end = _members(text, value_start)
    if close_end != end or not members:
        out[path] = text[start:end].encode()
        return
    if text[value_start] == "{":
        segs = [_seg(m[0]) for m in members]
        if len(set(segs)) != len(segs):     # a key twice: no sensible split
            out[path] = text[start:end].encode()
            return
    else:
        if not all(isinstance(m[4], (dict, list)) for m in members):     # a list of numbers or words stays one piece
            out[path] = text[start:end].encode()
            return
        segs = _list_segs(members, text)
    gaps = [text[members[k][3]:members[k + 1][1]] for k in range(len(members) - 1)]
    skeleton = {"open": text[start:members[0][1]], "close": text[members[-1][3]:end]}
    if gaps and all(g == gaps[0] for g in gaps):
        skeleton["gap"] = gaps[0]
    elif gaps:
        skeleton["gaps"] = gaps
    keys = [m[0] for m in members]
    if text[value_start] == "{" and "gaps" not in skeleton and keys == sorted(keys):
        skeleton["sorted"] = True       # the members' keys are the order: adding, dropping or editing a member leaves the skeleton alone
    else:
        skeleton["keys"] = segs
    out[path + "/#"] = _dump(skeleton)
    for seg, m in zip(segs, members):
        child = path + "/" + seg
        if child in out or child + "/#" in out:     # the same element twice in a list: one piece, its bytes equal
            continue
        _split_node(text, m[1], m[2], m[3], child, out)


def _unseg(seg):
    return re.sub(r"%(25|2F|23)", lambda m: {"25": "%", "2F": "/", "23": "#"}[m.group(1)], seg)


def _children(pieces, root):
    """{node path: [child segments]} of the JSON pieces under `root`."""
    out = {}
    head = root + "/"
    for key in pieces:
        if not key.startswith(head):
            continue
        node = key[:-2] if key.endswith("/#") else key
        if node == root:
            continue
        parent, seg = node.rsplit("/", 1)
        out.setdefault(parent, set()).add(seg)
    return out


def _join_node(pieces, path, parts, children):
    skel = pieces.get(path + "/#")
    if skel is None:
        parts.append(pieces[path])
        return
    s = json.loads(skel)
    segs = s["keys"] if "keys" in s else sorted(children.get(path, ()), key=_unseg)
    gaps = s.get("gaps")
    gap = s.get("gap", "").encode()
    parts.append(s["open"].encode())
    for k, seg in enumerate(segs):
        if k:
            parts.append(gaps[k - 1].encode() if gaps is not None else gap)
        _join_node(pieces, path + "/" + seg, parts, children)
    parts.append(s["close"].encode())


def split_json(data, path="$"):
    """{key: bytes} of a JSON text's bytes (UTF-8) under `path`."""
    text = data.decode("utf-8")
    i = _WS.match(text, 0).end()
    out = {}
    if i >= len(text) or text[i] not in "{[":
        out[path] = data
        return out
    _value, end = _DECODER.raw_decode(text, i)
    # the text before the value and after it (white space, the newline at the end) go into the root's own piece or skeleton
    if len(text) <= LIMIT:
        out[path] = data
        return out
    sub = {}
    _split_node(text, i, i, end, path, sub)
    if path + "/#" in sub and (i or end != len(text)):
        skel = json.loads(sub[path + "/#"])
        skel["open"] = text[:i] + skel["open"]
        skel["close"] = skel["close"] + text[end:]
        sub[path + "/#"] = _dump(skel)
    elif path in sub:
        sub[path] = data
    out.update(sub)
    return out


def join_json(pieces, path="$"):
    parts = []
    _join_node(pieces, path, parts, _children(pieces, path))
    return b"".join(parts)


# =================================================================================================================================
# outer compression: found at split(), redone at join()
# =================================================================================================================================
def _zstd():
    from compression import zstd
    return zstd


ZLIB_LEVELS = (9, 6, 1, 2, 3, 4, 5, 7, 8, 0)
ZSTD_TRIES = ((12, 0), (3, 0), (19, 0), (19, 4), (1, 0), (6, 0), (9, 0), (15, 0), (22, 0))


def _zstd_compress(raw, level, workers):
    zstd = _zstd()
    if workers:
        return zstd.compress(raw, level=level, options={zstd.CompressionParameter.nb_workers: workers})
    return zstd.compress(raw, level=level)


def _deflate_raw(raw, level):
    c = zlib.compressobj(level, zlib.DEFLATED, -15, 8, 0)
    return c.compress(raw) + c.flush()


JSON_DUMPS = ({"separators": [",", ":"], "sort_keys": True}, {"separators": [",", ":"]}, {"sort_keys": True}, {})


def _gzip_text_json(doc, options, level):
    """The deflate stream of gzip.open(path, "wt", encoding="utf-8") + json.dump(doc, handle, **options) at `level`, its header and
    trailer off."""
    import gzip
    import io
    out = io.BytesIO()
    text = io.TextIOWrapper(gzip.GzipFile(filename="", mode="wb", fileobj=out, mtime=0, compresslevel=level), encoding="utf-8")
    json.dump(doc, text, **options)
    text.close()
    data = out.getvalue()
    return data[_gzip_header_end(data):-8]


def _gzip_header_end(data):
    flags = data[3]
    i = 10
    if flags & 4:
        i += 2 + struct.unpack_from("<H", data, i)[0]
    for bit in (8, 16):
        if flags & bit:
            i = data.index(b"\0", i) + 1
    if flags & 2:
        i += 2
    return i


def decode(data):
    """(codec record or None, raw bytes): the outer compression of a file, with the settings that give its bytes again; None where there is
    no compression or it cannot be redone byte for byte here (the caller keeps the file whole)."""
    if data[:2] == b"\x1f\x8b":
        head_end = _gzip_header_end(data)
        d = zlib.decompressobj(-15)
        raw = d.decompress(data[head_end:]) + d.flush()
        stream = data[head_end:len(data) - len(d.unused_data)]
        trailer = d.unused_data
        if trailer != struct.pack("<II", zlib.crc32(raw), len(raw) & 0xFFFFFFFF):
            return None, None
        xfl = data[8]
        for level in ((9,) if xfl == 2 else (1,) if xfl == 4 else ()) + ZLIB_LEVELS:
            if _deflate_raw(raw, level) == stream:
                return {"codec": "gzip", "header": data[:head_end].hex(), "level": level}, raw
        # gzip.open(path, "wt") + json.dump(): deflate fed in the writer's chunks gives other bytes than one compress() of the text
        # (way_records.write(), room_land, side_ways); the chunks are made again by the same writer stack over the parsed text
        try:
            doc = json.loads(raw)
        except ValueError:
            return None, None
        for options in JSON_DUMPS:
            if json.dumps(doc, **options).encode() != raw:
                continue
            for level in (9,) + ZLIB_LEVELS:
                if _gzip_text_json(doc, options, level) == stream:
                    return {"codec": "gzip-json-text", "header": data[:head_end].hex(), "level": level, "dumps": options}, raw
        return None, None
    prefix = b""
    body = data
    if (data[:1] == b"Z" and data[1:5] == b"\x28\xb5\x2f\xfd") or (data[:1] == b"D" and data[1:2] == b"\x78"):
        prefix, body = data[:1], data[1:]     # frame_land.bin, side_pieces.bin: 'Z' + zstd or 'D' + deflate
    if body[:4] == b"\x28\xb5\x2f\xfd":
        raw = _zstd().decompress(body)
        for level, workers in ZSTD_TRIES:
            if _zstd_compress(raw, level, workers) == body:
                return {"codec": "zstd", "prefix": prefix.decode(), "level": level, "workers": workers}, raw
        return None, None
    if body[:1] == b"\x78":
        try:
            raw = zlib.decompress(body)
        except zlib.error:
            return {"codec": "none"}, data
        for level in ZLIB_LEVELS:
            if zlib.compress(raw, level) == body:
                return {"codec": "zlib", "prefix": prefix.decode(), "level": level}, raw
        return None, None
    return {"codec": "none"}, data


def encode(codec, raw):
    kind = codec["codec"]
    if kind == "none":
        return raw
    if kind == "gzip":
        return bytes.fromhex(codec["header"]) + _deflate_raw(raw, codec["level"]) + struct.pack("<II", zlib.crc32(raw), len(raw) & 0xFFFFFFFF)
    if kind == "gzip-json-text":
        doc = json.loads(raw)
        if json.dumps(doc, **codec["dumps"]).encode() != raw:
            raise ValueError("piece_formats: the text is not json.dumps(%s) of itself: its writer's chunks cannot be made again" % codec["dumps"])
        return bytes.fromhex(codec["header"]) + _gzip_text_json(doc, codec["dumps"], codec["level"]) \
            + struct.pack("<II", zlib.crc32(raw), len(raw) & 0xFFFFFFFF)
    if kind == "zlib":
        return codec["prefix"].encode() + zlib.compress(raw, codec["level"])
    if kind == "zstd":
        return codec["prefix"].encode() + _zstd_compress(raw, codec["level"], codec["workers"])
    raise ValueError("piece_formats: codec %r" % kind)


# =================================================================================================================================
# bodies
# =================================================================================================================================
def _blocks_split(raw):
    out = {"blk/%d" % (k // BLOCK): raw[k:k + BLOCK] for k in range(0, len(raw), BLOCK)}
    return out, {"blocks": len(out)}


def _blocks_join(pieces, meta):
    return b"".join(pieces["blk/%d" % k] for k in range(meta["blocks"]))


def _bands(rows):
    """[(key, first, end)] of runs sorted by row (any order works: a band met again gets its own key)."""
    out, seen = [], {}
    k = 0
    while k < len(rows):
        band = rows[k] // ROW_BAND
        e = k
        while e < len(rows) and rows[e] // ROW_BAND == band:
            e += 1
        n = seen.get(band, 0)
        seen[band] = n + 1
        out.append(("rows/%d" % band + ("" if not n else ".%d" % n), k, e))
        k = e
    return out


def _runs_split(raw):
    if len(raw) % 16:
        raise ValueError("water.bin: not whole runs")
    rows = [struct.unpack_from("<i", raw, 16 * k)[0] for k in range(len(raw) // 16)]
    bands = _bands(rows)
    return {key: raw[16 * a:16 * b] for key, a, b in bands}, {"order": [key for key, _a, _b in bands]}


def _runs_join(pieces, meta):
    return b"".join(pieces[k] for k in meta["order"])


def _sheet_split(raw):
    """water_sheet.bin: R runs of 4 int32 [row, first column, length, reach], then the sheet's float16 at each point in run order. R is where
    16 R + 2 (sum of the first R lengths) is the size."""
    total, points, count = len(raw), 0, None
    for k in range(total // 16 + 1):
        if 16 * k + 2 * points == total:
            count = k
            break
        if 16 * k + 16 > total:
            break
        points += struct.unpack_from("<i", raw, 16 * k + 8)[0]
    if count is None:
        raise ValueError("water_sheet.bin: no run count fits the size")
    rows = [struct.unpack_from("<i", raw, 16 * k)[0] for k in range(count)]
    lengths = [struct.unpack_from("<i", raw, 16 * k + 8)[0] for k in range(count)]
    starts = [0]
    for n in lengths:
        starts.append(starts[-1] + n)
    base = 16 * count
    out = {}
    bands = _bands(rows)
    for key, a, b in bands:
        out[key] = raw[16 * a:16 * b] + raw[base + 2 * starts[a]:base + 2 * starts[b]]
    return out, {"order": [key for key, _a, _b in bands], "runs": [b - a for _k, a, b in bands]}


def _sheet_join(pieces, meta):
    runs, points = [], []
    for key, n in zip(meta["order"], meta["runs"]):
        piece = pieces[key]
        runs.append(piece[:16 * n])
        points.append(piece[16 * n:])
    return b"".join(runs) + b"".join(points)


def _header(raw):
    size = struct.unpack_from("<I", raw, 4)[0]
    return raw[:4], raw[8:8 + size], raw[8 + size:]


def _walk(value, path, found, test):
    if test(value):
        found.append((path, value))
        return
    if isinstance(value, dict):
        for k, v in value.items():
            _walk(v, path + "/" + _seg(k), found, test)
    elif isinstance(value, list):
        for k, v in enumerate(value):
            _walk(v, path + "/" + str(k), found, test)


def _segments(starts, size):
    """[(path, start, end)]: the body cut at each named start, in byte order; None unless they begin at 0 and part the body."""
    starts = sorted(starts, key=lambda s: s[1])
    if not starts or starts[0][1] != 0 or len({s[1] for s in starts}) != len(starts) or starts[-1][1] > size:
        return None
    return [(p, a, starts[k + 1][1] if k + 1 < len(starts) else size) for k, (p, a) in enumerate(starts)]


def _container_split(raw, kind):
    magic, head, body = _header(raw)
    header = json.loads(head)
    if kind == "csh":       # cave_shell.bin: [at, len, raw size] of every packed part
        found = []
        _walk(header, "", found, lambda v: isinstance(v, list) and len(v) == 3 and all(type(x) is int and x >= 0 for x in v))
        segs = _segments([(p, v[0]) for p, v in found], len(body))
        if segs is None or any(e - a != v[1] for (p, a, e), (_p, v) in zip(segs, sorted(found, key=lambda f: f[1][0]))):
            raise ValueError("cave_shell.bin: the header's parts do not tile the body")
        keyed = [("blob" + p, a, e) for p, a, e in segs]
    elif kind == "flnd":    # frame_land.bin: each frame's and shell's `offset`
        found = []
        _walk(header, "", found, lambda v: isinstance(v, dict) and type(v.get("offset")) is int and type(v.get("count")) is int)
        segs = _segments([(p, v["offset"]) for p, v in found], len(body))
        if segs is None:
            raise ValueError("frame_land.bin: the offsets do not part the body")
        keyed = [("blob" + p, a, e) for p, a, e in segs]
    else:                   # side_pieces.bin: the tiles' rows [tx, ty, first, count, frame, storey] of RECORD bytes each
        record = 21
        rows = header.get("tiles") or []
        keyed, at = [], 0
        for row in rows:
            tx, ty, first, count = row[:4]
            frame, storey = (row[4] if len(row) > 4 else 0), (row[5] if len(row) > 5 else 0)
            if first != at // record:
                raise ValueError("side_pieces.bin: tile rows out of order")
            keyed.append(("tile/%d/%d/%d/%d" % (frame, storey, tx, ty), at, at + record * count))
            at += record * count
        if at < len(body):
            keyed.append(("tail", at, len(body)))
    out = split_json(head, "head")
    order = []
    for key, a, e in keyed:
        if key in out:
            raise ValueError("container: key %s twice" % key)
        out[key] = body[a:e]
        order.append(key)
    return out, {"magic": magic.decode("latin-1"), "order": order}


def _container_join(pieces, meta):
    head = join_json(pieces, "head")
    return meta["magic"].encode("latin-1") + struct.pack("<I", len(head)) + head + b"".join(pieces[k] for k in meta["order"])


BODIES = {
    "json": (lambda raw: (split_json(raw), {}), lambda pieces, meta: join_json(pieces)),
    "blocks": (_blocks_split, _blocks_join),
    "runs": (_runs_split, _runs_join),
    "sheet": (_sheet_split, _sheet_join),
    "csh": (lambda raw: _container_split(raw, "csh"), _container_join),
    "flnd": (lambda raw: _container_split(raw, "flnd"), _container_join),
    "sidp": (lambda raw: _container_split(raw, "sidp"), _container_join),
}
SPECIAL = {"water.bin": "runs", "water_sheet.bin": "sheet", "cave_shell.bin": "csh", "frame_land.bin": "flnd", "side_pieces.bin": "sidp",
           "corridors.bin": "json"}
UNITS = {
    "json": "a member of each JSON container over 64 KiB, by its key (rooms, edges, spaces, sides...); smaller containers whole",
    "blocks": "64 KiB of the raw raster (a band of rows); in-place edits change the blocks they touch",
    "runs": "the runs of a band of 32 fine rows",
    "sheet": "the runs and sheet points of a band of 32 fine rows",
    "csh": "one packed tile / formations / fields part, by its header path (frame, storey, cell); the JSON header as JSON pieces",
    "flnd": "one frame's (or shell's) points; the JSON header as JSON pieces",
    "sidp": "one tile's records (frame, storey, tx, ty); the JSON header as JSON pieces",
    "whole": "the whole file, one piece",
}


def body_of(name):
    """The body format of a bake output by its file name."""
    if name in SPECIAL:
        return SPECIAL[name]
    if name.endswith(".json") or name.endswith(".json.gz"):
        return "json"
    if name.endswith(".bin"):
        return "blocks"
    return "whole"


def unit_of(name):
    return UNITS[body_of(name)]


# =================================================================================================================================
# the two calls
# =================================================================================================================================
def split(source, name=None):
    """{piece key: bytes} of a file: `source` a path (its base name says the format), or its bytes with `name`."""
    if isinstance(source, (bytes, bytearray, memoryview)):
        data = bytes(source)
        if name is None:
            raise ValueError("piece_formats.split: bytes need a name")
    else:
        with open(source, "rb") as handle:
            data = handle.read()
        name = name or os.path.basename(source)
    body = body_of(name)
    whole = {FORMAT: _dump({"format": "whole", "why": "no split for %s" % name}), WHOLE: data}
    if body == "whole":
        return whole
    codec, raw = decode(data)
    if codec is None:
        whole[FORMAT] = _dump({"format": "whole", "why": "compression not reproducible here"})
        return whole
    try:
        pieces, meta = BODIES[body][0](raw)
    except (ValueError, UnicodeDecodeError, IndexError, struct.error) as why:
        whole[FORMAT] = _dump({"format": "whole", "why": "%s: %s" % (body, why)})
        return whole
    meta.update(format=body, codec=codec)
    pieces[FORMAT] = _dump(meta)
    return pieces


def join(pieces):
    """The file's bytes from its pieces (split()'s dict)."""
    meta = _meta(pieces)
    if meta["format"] == "whole":
        return pieces[WHOLE]
    return encode(meta["codec"], BODIES[meta["format"]][1](pieces, meta))
