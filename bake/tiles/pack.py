from __future__ import annotations

import json
import os
import struct

import numpy as np
from compression import zstd

MAGIC = b"TIL1"
HEAD = 8
TILE = 128.0
QUANTUM = 64
TONE_STEPS = 128.0
UV_STEPS = 4096.0
UV2_STEPS = 1024.0
SCALE_STEPS = 4096.0
ROW_SCALE_STEPS = 16.0
LEVEL = 19
NO_ROOM = 0xFFFF
MOST_LAYERS = 12

GEOMETRY = ord("G")
INSTANCES = ord("I")
PLACEMENTS = ord("P")
KEYS = ord("K")
TAGS = (KEYS, GEOMETRY, INSTANCES, PLACEMENTS)

ROOMS_MAGIC = b"RTL1"
ROOMS_VERSION = 1
ROOMS_HEAD = struct.Struct("<4sIIIIIII")
STAMP_ROW = struct.Struct("<I32s")
TILE_ROW = struct.Struct("<HhiiQII")
ROOM_ROW = struct.Struct("<IIHHIHH8s")
ASK_ROW = struct.Struct("<BBHII")
NO_ROOM_ID = 0xFFFFFFFF
ASK_UNKNOWN = 1
ASK_SHOWN = 2
ASK_SEES = 3

SECTION_HEAD = struct.Struct("<BI")
BATCH_HEAD = struct.Struct("<HHBBIIiii")
UV_BASE = struct.Struct("<ii")
RECORD_HEAD = struct.Struct("<HI")
ROWS_HEAD = struct.Struct("<Iiii")
GROUP_HEAD = struct.Struct("<HHHH")

HAS_UV = 1
HAS_UV2 = 2
TILTED = 1
BEHAVES = 2
PICK = 4
SHADOW = 8


def octahedral(n):
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    total = np.maximum(np.abs(n).sum(axis=1, keepdims=True), 1e-9)
    p = n[:, [0, 2]] / total
    under = n[:, 1] < 0
    flipped = (1.0 - np.abs(p[:, ::-1])) * np.where(p >= 0, 1.0, -1.0)
    p[under] = flipped[under]
    return p


def from_octahedral(p):
    y = 1.0 - np.abs(p).sum(axis=1)
    q = p.copy()
    under = y < 0
    q[under] = ((1.0 - np.abs(p[:, ::-1])) * np.where(p >= 0, 1.0, -1.0))[under]
    n = np.stack([q[:, 0], y, q[:, 1]], axis=1)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def _planes(values, width):
    values = np.asarray(values, np.int64).ravel()
    mask = (1 << (8 * width)) - 1
    steps = np.diff(values, prepend=np.zeros(1, np.int64)) & mask
    return b"".join(((steps >> (8 * k)) & 0xFF).astype(np.uint8).tobytes() for k in range(width))


class _Reader:
    def __init__(self, raw, at=0):
        self.raw = raw
        self.at = at

    def take(self, size):
        if self.at + size > len(self.raw):
            raise ValueError("a tile's planes run past its section's end")
        out = self.raw[self.at:self.at + size]
        self.at += size
        return out

    def head(self, form):
        return form.unpack(self.take(form.size))

    def planes(self, count, width):
        total = np.zeros(count, np.int64)
        for k in range(width):
            total |= np.frombuffer(self.take(count), np.uint8).astype(np.int64) << (8 * k)
        return np.cumsum(total) & ((1 << (8 * width)) - 1)


def _byte(values, steps):
    return np.clip(np.rint(np.asarray(values, float) * steps), 0, 255).astype(np.int64)


def pack_geometry(batches, records=None):
    out = bytearray(struct.pack("<I", len(records or {})))
    for room, record in sorted((records or {}).items()):
        text = bytes(record) if isinstance(record, (bytes, bytearray)) else json.dumps(record, separators=(",", ":"), sort_keys=True).encode()
        out += RECORD_HEAD.pack(room, len(text)) + text
    for batch in batches:
        v = np.asarray(batch["points"], float)
        q = np.rint(v * QUANTUM).astype(np.int64)
        base = q.min(axis=0)
        q -= base
        indices = np.asarray(batch["triangles"], np.int64).ravel()
        if len(q) == 0 or q.max() > 0xFFFF or len(q) > 0xFFFF:
            raise ValueError("a tile's batch is empty or too large for 16 bits")
        layers = batch.get("layers")
        layers = np.zeros((len(q), 0), np.int64) if layers is None else np.asarray(layers, np.int64).reshape(len(q), -1)
        if layers.shape[1] > MOST_LAYERS:
            raise ValueError("a batch with more than %d layer bytes" % MOST_LAYERS)
        uvs = batch.get("uvs")
        uvs2 = batch.get("uvs2")
        flags = (HAS_UV if uvs is not None else 0) | (HAS_UV2 if uvs2 is not None else 0)
        out += BATCH_HEAD.pack(batch.get("room", NO_ROOM), batch["material"], layers.shape[1], flags, len(q), len(indices), *[int(b) for b in base])
        planes_uv = [_uv_steps(uvs, UV_STEPS, out), _uv_steps(uvs2, UV2_STEPS, out)]
        for axis in range(3):
            out += _planes(q[:, axis], 2)
        o = np.rint(octahedral(np.asarray(batch["normals"], float)) * 127).astype(np.int64)
        out += _planes(o[:, 0], 1) + _planes(o[:, 1], 1)
        tones = batch.get("tones")
        shade = _byte(np.ones((len(q), 3)) if tones is None else tones, TONE_STEPS)
        for channel in range(3):
            out += _planes(shade[:, channel], 1)
        for channel in range(layers.shape[1]):
            out += _planes(np.clip(layers[:, channel], 0, 255), 1)
        for u in planes_uv:
            if u is not None:
                out += _planes(u[:, 0], 2) + _planes(u[:, 1], 2)
        out += _planes(indices, 2)
    return bytes(out)


def _uv_steps(uvs, steps, out):
    if uvs is None:
        return None
    u = np.rint(np.asarray(uvs, float).reshape(-1, 2) * steps).astype(np.int64)
    uv_base = u.min(axis=0)
    u -= uv_base
    if u.max() > 0xFFFF:
        raise ValueError("a batch's uvs span more than 16 bits")
    out += UV_BASE.pack(*[int(b) for b in uv_base])
    return u


def unpack_geometry(body, variant=False):
    read = _Reader(body)
    records = {}
    for _ in range(read.head(struct.Struct("<I"))[0]):
        room, length = read.head(RECORD_HEAD)
        text = read.take(length)
        records[room] = bytes(text) if variant else json.loads(text)
    batches = []
    while read.at < len(body):
        room, material, layer_count, flags, points, count, bx, by, bz = read.head(BATCH_HEAD)
        uv_base = read.head(UV_BASE) if flags & HAS_UV else None
        uv2_base = read.head(UV_BASE) if flags & HAS_UV2 else None
        q = np.stack([read.planes(points, 2) for _ in range(3)], axis=1)
        o = np.stack([read.planes(points, 1), read.planes(points, 1)], axis=1)
        o = np.where(o > 127, o - 256, o) / 127.0
        shade = np.stack([read.planes(points, 1) for _ in range(3)], axis=1) / TONE_STEPS
        layers = np.stack([read.planes(points, 1) for _ in range(layer_count)], axis=1) if layer_count else np.zeros((points, 0), np.int64)
        uvs = None if uv_base is None else (np.stack([read.planes(points, 2), read.planes(points, 2)], axis=1) + uv_base) / UV_STEPS
        uvs2 = None if uv2_base is None else (np.stack([read.planes(points, 2), read.planes(points, 2)], axis=1) + uv2_base) / UV2_STEPS
        indices = read.planes(count, 2)
        if count and int(indices.max()) >= points:
            raise ValueError("a batch's triangles name points it does not have")
        batches.append({"room": room, "material": material, "points": (q + [bx, by, bz]) / QUANTUM, "normals": from_octahedral(o),
                        "triangles": indices.reshape(-1, 3), "tones": shade, "layers": layers, "uvs": uvs, "uvs2": uvs2})
    return records, batches


def _position(position):
    q = np.rint(np.asarray(position, float).reshape(-1, 3) * QUANTUM).astype(np.int64)
    base = q.min(axis=0) if len(q) else np.zeros(3, np.int64)
    q -= base
    if len(q) and q.max() > 0xFFFF:
        raise ValueError("a tile's rows span more than 16 bits of position")
    return q, base


def _yaw_of(rotation):
    return np.arctan2(2.0 * rotation[:, 1] * rotation[:, 3], 1.0 - 2.0 * rotation[:, 1] ** 2)


def pack_instances(rows):
    rotation = np.asarray(rows["rotation"], float).reshape(-1, 4)
    count = len(rotation)
    q, base = _position(rows["position"])
    tilted = (np.abs(rotation[:, 0]) > 1e-4) | (np.abs(rotation[:, 2]) > 1e-4)
    flags = np.asarray(rows.get("flags", np.zeros(count)), np.int64) & ~TILTED | np.where(tilted, TILTED, 0)
    yaw = np.rint((_yaw_of(rotation) % (2 * np.pi)) / (2 * np.pi) * 65536).astype(np.int64) & 0xFFFF
    turn = np.zeros((count, 4), np.int64)
    turn[:, 0] = yaw & 0xFF
    turn[:, 1] = yaw >> 8
    sign = np.where(rotation[:, 3:4] < 0, -1.0, 1.0)
    quarter = np.rint(rotation * sign * 127).astype(np.int64) & 0xFF
    turn[tilted] = quarter[tilted]
    scale = np.clip(np.rint(np.log2(np.maximum(np.asarray(rows["scale"], float).reshape(-1, 3), 1e-6)) * SCALE_STEPS) + 32768, 0, 0xFFFF).astype(np.int64)
    colour = _byte(rows.get("colour", np.ones((count, 3))), 255.0).reshape(-1, 3)
    out = bytearray(ROWS_HEAD.pack(count, *[int(b) for b in base]))
    out += _planes(rows["room"], 2) + _planes(rows["model"], 2)
    for axis in range(3):
        out += _planes(q[:, axis], 2)
    for k in range(4):
        out += _planes(turn[:, k], 1)
    for axis in range(3):
        out += _planes(scale[:, axis], 2)
    for channel in range(3):
        out += _planes(colour[:, channel], 1)
    out += _planes(flags, 1)
    return bytes(out)


def unpack_instances(body):
    read = _Reader(body)
    count, bx, by, bz = read.head(ROWS_HEAD)
    room, model = read.planes(count, 2), read.planes(count, 2)
    position = (np.stack([read.planes(count, 2) for _ in range(3)], axis=1) + [bx, by, bz]) / QUANTUM
    turn = np.stack([read.planes(count, 1) for _ in range(4)], axis=1)
    scale = np.exp2((np.stack([read.planes(count, 2) for _ in range(3)], axis=1) - 32768) / SCALE_STEPS)
    colour = np.stack([read.planes(count, 1) for _ in range(3)], axis=1) / 255.0
    flags = read.planes(count, 1)
    yaw = (turn[:, 0] | turn[:, 1] << 8) / 65536.0 * 2 * np.pi
    rotation = np.stack([np.zeros(count), np.sin(yaw / 2), np.zeros(count), np.cos(yaw / 2)], axis=1)
    tilted = (flags & TILTED) != 0
    quarter = np.where(turn > 127, turn - 256, turn) / 127.0
    quarter /= np.maximum(np.linalg.norm(quarter, axis=1, keepdims=True), 1e-9)
    rotation[tilted] = quarter[tilted]
    return {"room": room, "model": model, "position": position, "rotation": rotation, "scale": scale, "colour": colour, "flags": flags}


def pack_placements(groups):
    out = bytearray(struct.pack("<I", len(groups)))
    for group in groups:
        out += GROUP_HEAD.pack(group["room"], group["kind"], group["own"], group["extra"])
    joined = {name: np.concatenate([np.asarray(g[name], float).reshape(g["own"] + g["extra"], -1) for g in groups]) if groups else np.zeros((0, 1))
              for name in ("position", "yaw", "scale", "rise", "colour", "class", "rank", "start")}
    q, base = _position(joined["position"])
    count = len(q)
    out += ROWS_HEAD.pack(count, *[int(b) for b in base])
    for axis in range(3):
        out += _planes(q[:, axis], 2)
    out += _planes(np.rint((joined["yaw"].ravel() % (2 * np.pi)) / (2 * np.pi) * 256).astype(np.int64) & 0xFF, 1)
    for name in ("scale", "rise"):
        out += _planes(np.clip(np.rint(np.log2(np.maximum(joined[name].ravel(), 1e-6)) * ROW_SCALE_STEPS) + 128, 0, 255).astype(np.int64), 1)
    colour = _byte(joined["colour"], 255.0).reshape(-1, 3) if count else np.zeros((0, 3), np.int64)
    for channel in range(3):
        out += _planes(colour[:, channel], 1)
    out += _planes(joined["class"].ravel().astype(np.int64), 1)
    out += _planes(joined["rank"].ravel().astype(np.int64), 2)
    out += _planes(_byte(joined["start"].ravel(), 255.0), 1)
    return bytes(out)


def unpack_placements(body):
    read = _Reader(body)
    heads = [read.head(GROUP_HEAD) for _ in range(read.head(struct.Struct("<I"))[0])]
    count, bx, by, bz = read.head(ROWS_HEAD)
    if count != sum(own + extra for _, _, own, extra in heads):
        raise ValueError("a placements section whose groups do not add up to its rows")
    position = (np.stack([read.planes(count, 2) for _ in range(3)], axis=1) + [bx, by, bz]) / QUANTUM
    yaw = read.planes(count, 1) / 256.0 * 2 * np.pi
    scale = np.exp2((read.planes(count, 1) - 128) / ROW_SCALE_STEPS)
    rise = np.exp2((read.planes(count, 1) - 128) / ROW_SCALE_STEPS)
    colour = np.stack([read.planes(count, 1) for _ in range(3)], axis=1) / 255.0
    kind_class = read.planes(count, 1)
    rank = read.planes(count, 2)
    start = read.planes(count, 1) / 255.0
    groups, at = [], 0
    for room, kind, own, extra in heads:
        end = at + own + extra
        groups.append({"room": room, "kind": kind, "own": own, "extra": extra, "position": position[at:end], "yaw": yaw[at:end],
                       "scale": scale[at:end], "rise": rise[at:end], "colour": colour[at:end], "class": kind_class[at:end], "rank": rank[at:end], "start": start[at:end]})
        at = end
    return groups


def pack_keys(materials, kinds):
    out = bytearray()
    for names in (materials, kinds):
        if len(names) > 0xFFFF:
            raise ValueError("a tile with more than 16 bits of keys")
        out += struct.pack("<H", len(names))
        for name in names:
            text = name.encode("utf-8")
            out += struct.pack("<H", len(text)) + text
    return bytes(out)


def unpack_keys(body):
    read, out = _Reader(body), []
    for _ in range(2):
        names = []
        for _ in range(read.head(struct.Struct("<H"))[0]):
            names.append(read.take(read.head(struct.Struct("<H"))[0]).decode("utf-8"))
        out.append(names)
    return out


def pack_tile(sections):
    out = bytearray()
    for tag in TAGS:
        if tag in sections:
            out += SECTION_HEAD.pack(tag, len(sections[tag])) + sections[tag]
    return bytes(out)


def sections_of(raw):
    out, at = {}, 0
    while at < len(raw):
        if at + SECTION_HEAD.size > len(raw):
            raise ValueError("a section's head runs past its tile's end")
        tag, length = SECTION_HEAD.unpack_from(raw, at)
        at += SECTION_HEAD.size
        if tag not in TAGS:
            raise ValueError("a section of an unknown tag %d" % tag)
        if at + length > len(raw):
            raise ValueError("a section runs past its tile's end")
        out[tag] = bytes(raw[at:at + length])
        at += length
    return out


def read_tile(raw, variant=False):
    sections = sections_of(raw)
    out = {}
    if KEYS in sections:
        out[KEYS] = unpack_keys(sections[KEYS])
    if GEOMETRY in sections:
        out[GEOMETRY] = unpack_geometry(sections[GEOMETRY], variant)
    if INSTANCES in sections:
        out[INSTANCES] = unpack_instances(sections[INSTANCES])
    if PLACEMENTS in sections:
        out[PLACEMENTS] = unpack_placements(sections[PLACEMENTS])
    return out


def tile_fault(raw):
    try:
        read_tile(raw)
    except (ValueError, struct.error) as error:
        return str(error)
    return ""


def compress(raw):
    return zstd.compress(raw, level=LEVEL)


def write_store(path, header, blob):
    text = json.dumps(header, separators=(",", ":")).encode()
    with open(path + ".tmp", "wb") as handle:
        handle.write(MAGIC + struct.pack("<I", len(text)) + text)
        for part in blob:
            handle.write(part)
    os.replace(path + ".tmp", path)
    return len(text)


def read_store(path):
    with open(path, "rb") as handle:
        data = handle.read()
    length = _header_length(path, data)
    return json.loads(data[HEAD:HEAD + length]), HEAD + length, data


def read_header(path):
    with open(path, "rb") as handle:
        length = _header_length(path, handle.read(HEAD))
        text = handle.read(length)
    if len(text) != length:
        raise ValueError("%s: a header past the file's end" % path)
    return text, HEAD + length


def _header_length(path, head):
    if head[:4] != MAGIC:
        raise ValueError("%s is not a tile store" % path)
    return struct.unpack_from("<I", head, 4)[0]


def section(data, start, row):
    offset, packed, size = (int(v) for v in row)
    if start + offset + packed > len(data):
        raise ValueError("a section past the file's end")
    raw = zstd.decompress(data[start + offset:start + offset + packed])
    if len(raw) != size:
        raise ValueError("a section that unpacks to %d bytes, its header says %d" % (len(raw), size))
    return raw


class RoomsFile:
    def __init__(self, stamps, tiles, rooms, asks, strings, body):
        self.stamps, self.tiles, self.rooms, self.asks, self.strings, self.body = stamps, tiles, rooms, asks, strings, body

    def tile(self, row):
        _, _, _, _, offset, packed, size = self.tiles[row]
        raw = zstd.decompress(self.body[offset:offset + packed])
        if len(raw) != size:
            raise ValueError("a tile that unpacks to %d bytes, its row says %d" % (len(raw), size))
        return raw

    def room(self, room_id):
        for row in self.rooms:
            if row[0] == room_id:
                return row
        return None


def stamp_sha(name, value):
    """The 32 sha256 bytes a stamp row holds: `value` a hex sha256, or a view's sum "read:<sha256>" (bake/shared/found_layer.py)."""
    sha = value[len("read:"):] if value.startswith("read:") else value
    if len(sha) != 64 or any(c not in "0123456789abcdef" for c in sha):
        raise ValueError("room tiles: the stamp of %s is no sha256: %r" % (name, value))
    return bytes.fromhex(sha)


def write_rooms_file(path, stamps, tiles, rooms, preload=b""):
    """room_tiles.bin (RTL1): binary sorted tables, then the tiles' zstd blocks. `stamps` {name: hex sha256 or "read:" sum}; `tiles`
    [(frame, storey, tx, ty, packed bytes, raw size)]; `rooms` [(room id int, tile row, index in tile, families mask, overlay 8 bytes,
    [(ask kind, answer, direction, room id, to id)])]."""
    strings = sorted({name for name in stamps} | {t[0] for t in tiles} | {a[2] for r in rooms for a in r[5]})
    at = {name: k for k, name in enumerate(strings)}
    if len(strings) > 0xFFFF:
        raise ValueError("room tiles: more than 16 bits of names")
    text, offsets = bytearray(), []
    for name in strings:
        offsets.append(len(text))
        text += name.encode("utf-8")
    offsets.append(len(text))
    order = sorted(range(len(tiles)), key=lambda k: (at[tiles[k][0]], tiles[k][1], tiles[k][2], tiles[k][3]))
    row_of = {k: n for n, k in enumerate(order)}
    tile_rows, body, place = bytearray(), bytearray(), 0
    for k in order:
        frame, storey, tx, ty, packed, size = tiles[k]
        tile_rows += TILE_ROW.pack(at[frame], storey, tx, ty, place, len(packed), size)
        body += packed
        place += len(packed)
    room_rows, ask_rows, asked = bytearray(), bytearray(), 0
    last = -1
    for room_id, tile, index, families, overlay, asks in sorted(rooms, key=lambda r: r[0]):
        if room_id <= last:
            raise ValueError("room tiles: room %d twice" % room_id)
        last = room_id
        room_rows += ROOM_ROW.pack(room_id, row_of[tile], index, families, asked, len(asks), 0, overlay)
        for kind, answer, direction, room, to in asks:
            ask_rows += ASK_ROW.pack(kind, int(bool(answer)), at[direction], room, to)
        asked += len(asks)
    stamp_rows = b"".join(STAMP_ROW.pack(at[name], stamp_sha(name, stamps[name])) for name in sorted(stamps))
    head = ROOMS_HEAD.pack(ROOMS_MAGIC, ROOMS_VERSION, len(strings), len(stamps), len(tiles), len(rooms), asked, len(text))
    with open(path + ".tmp", "wb") as handle:
        handle.write(head + struct.pack("<%dI" % len(offsets), *offsets) + bytes(text) + stamp_rows + bytes(tile_rows) + bytes(room_rows)
                     + bytes(ask_rows) + bytes(body) + preload)
    os.replace(path + ".tmp", path)


def read_rooms_file(path):
    with open(path, "rb") as handle:
        data = handle.read()
    magic, version, n_strings, n_stamps, n_tiles, n_rooms, n_asks, text_bytes = ROOMS_HEAD.unpack_from(data, 0)
    if magic != ROOMS_MAGIC or version != ROOMS_VERSION:
        raise ValueError("%s is not a room tiles file" % path)
    at = ROOMS_HEAD.size
    offsets = struct.unpack_from("<%dI" % (n_strings + 1), data, at)
    at += 4 * (n_strings + 1)
    strings = [data[at + offsets[k]:at + offsets[k + 1]].decode("utf-8") for k in range(n_strings)]
    at += text_bytes
    stamps = {}
    for _ in range(n_stamps):
        name, sha = STAMP_ROW.unpack_from(data, at)
        stamps[strings[name]] = sha.hex()
        at += STAMP_ROW.size
    tiles = []
    for _ in range(n_tiles):
        frame, storey, tx, ty, offset, packed, size = TILE_ROW.unpack_from(data, at)
        tiles.append((strings[frame], storey, tx, ty, offset, packed, size))
        at += TILE_ROW.size
    rooms = [ROOM_ROW.unpack_from(data, at + k * ROOM_ROW.size) for k in range(n_rooms)]
    at += n_rooms * ROOM_ROW.size
    asks = []
    for _ in range(n_asks):
        kind, answer, direction, room, to = ASK_ROW.unpack_from(data, at)
        asks.append((kind, bool(answer), strings[direction], room, to))
        at += ASK_ROW.size
    return RoomsFile(stamps, tiles, rooms, asks, strings, data[at:])
