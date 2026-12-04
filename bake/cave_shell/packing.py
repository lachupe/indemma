"""A storey's shell cut into tiles, each packed on its own so that the game can read and unpack only the tiles round the player.

A tile is a run of batches, one a look: u8 batch, u32 points, u32 indices, 3 int32 base (in QUANTUM), then byte planes that zstd packs well:
the low and the high bytes of x, y and z (u16 steps from the point before), the two bytes of each normal (octahedral, steps from the one
before), the three bytes of each tone (TONE_STEPS a 1.0, steps from the one before), the LAYER_BYTES of each point's surfaces (FEAT.453,
tone.layers_at(): the layer that weighs most, the next, how much of the first shows, the overlays' amounts; steps from the one before), the
low and the high bytes of the indices (u16 steps). Positions are whole QUANTUMs of the shell's own space, so that two tiles
meeting at a seam hold exactly the same point. The client's reader is CaveShellFile.load_tile()."""
from __future__ import annotations

import struct

import numpy as np
from compression import zstd

TILE = 128.0           # units a side
QUANTUM = 64           # steps a unit
TONE_STEPS = 128.0     # a tone's byte for 1.0
DEPTH_STEPS, FLOOR_STEPS = 8.0, 64.0   # a room field's steps a unit
SCALE_STEPS = 128.0    # a formation's scale and stretch: steps of 1.0
LEVEL = 12
MAGIC = b"CSH7"        # CSH7: the points carry their surfaces and five overlays (LAYER_BYTES); CSH6 had four, CSH5 no surfaces
LAYER_BYTES = 8        # tone.layers_at(): a, b, share of a, and the five overlays (tone.OVERLAYS)
POINT_BYTES = 6 + 2 + 3 + LAYER_BYTES
POINT_BYTES_OF = {MAGIC: POINT_BYTES, b"CSH6": 6 + 2 + 3 + 7, b"CSH5": 6 + 2 + 3}     # every file still read whole, as the game reads them
FLOOR_BATCHES = (0, 5)  # the floor and the bed under water: they take the rooms' floor surfaces
# Which batch a part is drawn in. 3 and 4 are seen only from inside, the others from the map camera too.
BATCHES = {"floor": 0, "walls": 1, "cap": 2, "rim": 2, "walls_high": 3, "ceiling": 3, "dark": 4, "lid": 4, "bed": 5}     # lid: a way's lining's far end (ways.lining())
# Which part a way's lining joins (ways.lined()): a way down's the walls, seen from the map camera; a way up's walls_high, over the rock's top,
# seen only from inside (FIX.795 B1: a half tube stood over every cave's way up in the map view). The one place a shell part is routed to a
# batch by name (facts.json shell.batches).
LINING_PARTS = {"down": "walls", "up": "walls_high"}
INSIDE_ONLY = (3, 4)    # the batches the map camera does not draw (CaveShellDraw HIGH, DARK): what stands over the rock's top


def octahedral(n):
    """Unit normals as two numbers in -1..1."""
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


def tiles_of(parts):
    """{(tx, tz): {batch: (points, normals, triangles)}}: each triangle goes whole to the tile of its middle."""
    found = {}
    for name, (v, n, tri) in parts.items():
        if not len(tri):
            continue
        tri = np.asarray(tri).reshape(-1, 3)
        middle = v[tri].mean(axis=1)
        cells = np.floor(middle[:, [0, 2]] / TILE).astype(np.int64)
        for cell in np.unique(cells, axis=0):
            own = tri[(cells == cell).all(axis=1)]
            used, local = np.unique(own, return_inverse=True)
            found.setdefault((int(cell[0]), int(cell[1])), {}).setdefault(BATCHES[name], []).append((v[used], n[used], local.reshape(-1, 3)))
    out = {}
    for key, batches in found.items():
        out[key] = {}
        for batch, rows in batches.items():
            at, tris = 0, []
            for v, _, t in rows:
                tris.append(t + at)
                at += len(v)
            out[key][batch] = (np.vstack([r[0] for r in rows]), np.vstack([r[1] for r in rows]), np.vstack(tris))
    return out


def one_block(parts):
    """{batch: (points, normals, triangles)} of `parts`, whole: for a piece that is not cut into tiles."""
    rows = {}
    for name, (v, n, tri) in parts.items():
        if len(tri):
            rows.setdefault(BATCHES[name], []).append((v, n, np.asarray(tri).reshape(-1, 3)))
    out = {}
    for batch, row in rows.items():
        at, tris = 0, []
        for v, _, t in row:
            tris.append(t + at)
            at += len(v)
        out[batch] = (np.vstack([r[0] for r in row]), np.vstack([r[1] for r in row]), np.vstack(tris))
    return out


def _steps(values, mask):
    return np.diff(values, axis=0, prepend=np.zeros((1,) + values.shape[1:], np.int64)) & mask


def pack_tile(batches, tones=None, layers=None):
    """The tile's raw bytes (before zstd). `tones(points)`: each point's (r, g, b) multipliers, white where not given. `layers(points, floor)`:
    each point's LAYER_BYTES (tone.layers_at()), the land's rock alone where not given."""
    out = bytearray()
    for batch in sorted(batches):
        v, n, tri = batches[batch]
        q = np.rint(np.asarray(v, float) * QUANTUM).astype(np.int64)
        base = q.min(axis=0)
        q -= base
        indices = np.asarray(tri, np.int64).ravel()
        if q.max() > 0xFFFF or len(q) > 0xFFFF:
            raise ValueError("a shell tile's batch is too large for 16 bits")
        steps = _steps(q, 0xFFFF)
        o = np.rint(octahedral(np.asarray(n, float)) * 127).astype(np.int64)
        turns = _steps(o, 0xFF)
        jumps = _steps(indices, 0xFFFF)
        shade = tones(np.asarray(v, float)) if tones is not None else np.ones((len(q), 3))
        shades = _steps(np.clip(np.rint(shade * TONE_STEPS), 0, 255).astype(np.int64), 0xFF)
        if layers is not None:
            surfaces = np.asarray(layers(np.asarray(v, float), batch in FLOOR_BATCHES), np.int64).reshape(len(q), LAYER_BYTES)
        else:
            surfaces = np.zeros((len(q), LAYER_BYTES), np.int64)
            surfaces[:, 2] = 255
        layer_steps = _steps(np.clip(surfaces, 0, 255), 0xFF)
        out += struct.pack("<BIIiii", batch, len(q), len(indices), *[int(b) for b in base])
        for axis in range(3):
            out += (steps[:, axis] & 0xFF).astype(np.uint8).tobytes() + (steps[:, axis] >> 8).astype(np.uint8).tobytes()
        out += turns[:, 0].astype(np.uint8).tobytes() + turns[:, 1].astype(np.uint8).tobytes()
        for channel in range(3):
            out += shades[:, channel].astype(np.uint8).tobytes()
        for channel in range(LAYER_BYTES):
            out += layer_steps[:, channel].astype(np.uint8).tobytes()
        out += (jumps & 0xFF).astype(np.uint8).tobytes() + (jumps >> 8).astype(np.uint8).tobytes()
    return bytes(out)


def unpack_tile(raw, with_layers=False):
    """{batch: (points, normals, triangles, tones)} of pack_tile()'s bytes; with `with_layers`, each point's LAYER_BYTES as a fifth."""
    out, at = {}, 0
    while at < len(raw):
        batch, points, count, bx, by, bz = struct.unpack_from("<BIIiii", raw, at)
        at += 21
        def plane(size):
            nonlocal at
            row = np.frombuffer(raw, np.uint8, size, at).astype(np.int64)
            at += size
            return row
        q = np.zeros((points, 3), np.int64)
        for axis in range(3):
            low, high = plane(points), plane(points)
            q[:, axis] = np.cumsum(low | high << 8) & 0xFFFF
        o = np.stack([np.cumsum(plane(points)) & 0xFF, np.cumsum(plane(points)) & 0xFF], axis=1)
        o = np.where(o > 127, o - 256, o) / 127.0
        shade = np.stack([np.cumsum(plane(points)) & 0xFF for _ in range(3)], axis=1) / TONE_STEPS
        surfaces = np.stack([np.cumsum(plane(points)) & 0xFF for _ in range(LAYER_BYTES)], axis=1)
        low, high = plane(count), plane(count)
        indices = np.cumsum(low | high << 8) & 0xFFFF
        row = ((q + [bx, by, bz]) / QUANTUM, from_octahedral(o), indices.reshape(-1, 3), shade)
        out[batch] = row + (surfaces,) if with_layers else row
    return out


def compress(raw):
    return zstd.compress(raw, level=LEVEL)


def pack_formations(rows, kinds):
    """{(tx, tz): raw} of one storey's formations, a section a tile. `rows`: (room id, x, z of its middle in shell space, its floor, pieces).
    A section: u16 rooms, then each room's u32 id, f32 x, z, floor, u16 pieces and PIECE bytes each (as pack_fields()). The reader is CaveFormationDraw."""
    cells = {}
    for room, x, z, floor, pieces in rows:
        for p in pieces:
            key = (int(np.floor((x + p["x"]) / TILE)), int(np.floor((z + p["z"]) / TILE)))
            cells.setdefault(key, {}).setdefault(room, (x, z, floor, []))[3].append(p)
    out = {}
    for key, rooms in cells.items():
        raw = bytearray(struct.pack("<H", len(rooms)))
        for room, (x, z, floor, pieces) in rooms.items():
            raw += struct.pack("<IfffH", int(room), x, z, floor, len(pieces)) + _pieces(pieces, kinds)
        out[key] = bytes(raw)
    return out


def _pieces(pieces, kinds):
    out = bytearray()
    for p in pieces:
        out += struct.pack("<BBhhhBB", kinds[p["kind"]], int(round(p["yaw"] / (2 * np.pi) * 256)) & 0xFF, *[int(round(p[a] * FLOOR_STEPS)) for a in "xzy"],
                           min(int(round(p["scale"] * SCALE_STEPS)), 255), min(int(round(p["stretch"] * SCALE_STEPS)), 255))
    return bytes(out)


def pack_fields(rows, kinds=None):
    """Every room's map of its hollow and floor, in one block: u32 rooms, then each room's u32 id, u16 columns, u16 rows, f32 west, f32 north,
    the depths (i8, 1/DEPTH_STEPS of a unit), the floors (i16, 1/FLOOR_STEPS), u16 formations and PIECE bytes each: u8 kind (its place in
    `kinds`), u8 yaw (256 a turn), i16 x, z, y (1/FLOOR_STEPS), u8 scale, u8 stretch (1/SCALE_STEPS). The client's reader is CaveShellFile.field_of()."""
    out = bytearray(struct.pack("<I", len(rows)))
    for room, west, north, depth, floor, *rest in rows:
        pieces = rest[0] if rest else []
        out += struct.pack("<IHHff", int(room), depth.shape[1], depth.shape[0], west, north)
        out += np.clip(np.rint(depth * DEPTH_STEPS), -127, 127).astype(np.int8).tobytes()
        out += np.clip(np.rint(floor * FLOOR_STEPS), -32767, 32767).astype("<i2").tobytes()
        out += struct.pack("<H", len(pieces)) + _pieces(pieces, kinds)
    return bytes(out)
