from __future__ import annotations

import struct

import numpy as np

from bake.cave_shell import laid_floors, tone
from bake.tiles import pack
from bake.tiles.pack import TILE

DEPTH_STEPS, FLOOR_STEPS = 8.0, 64.0
SCALE_STEPS = 128.0
LAYER_BYTES = 4 + len(tone.OVERLAYS)
BATCHES = {"floor": 0, "walls": 1, "cap": 2, "rim": 2, "walls_high": 3, "ceiling": 3, "hill": 3, "dark": 4, "lid": 4, "bed": 5, "end": 6, "end_high": 7}
MOST_POINTS = 65535        # of a batch of a tile (bake/tiles/pack.py counts them in 16 bits)
UNDRAWN = ("sky",)
MATERIALS = ["cave|floor", "cave|walls", "cave|top", "cave|high", "cave|dark", "cave|bed", "cave|end", "cave|end_high"]
LAID = {laid_floors.PART + name: len(MATERIALS) + k for k, name in enumerate(laid_floors.LAID)}
BATCHES.update(LAID)
FLOOR_BATCHES = (0, 5, *LAID.values())
LINING_PARTS = {"down": "walls", "up": "walls_high"}
INSIDE_ONLY = (3, 4, 7)


def materials(laid=()):
    """The file's materials in the order of its batches' numbers, those of the laid floors (laid_floors.lay()) only where a storey has one of `laid`."""
    return MATERIALS + (["cave|" + name for name in LAID] if laid else [])


def tiles_of(parts):
    """{(tx, tz): {batch: (points, normals, triangles)}}: each triangle goes whole to the tile of its middle."""
    found = {}
    for name, (v, n, tri) in parts.items():
        if not len(tri) or name in UNDRAWN:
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
        if len(tri) and name not in UNDRAWN:
            rows.setdefault(BATCHES[name], []).append((v, n, np.asarray(tri).reshape(-1, 3)))
    out = {}
    for batch, row in rows.items():
        at, tris = 0, []
        for v, _, t in row:
            tris.append(t + at)
            at += len(v)
        out[batch] = (np.vstack([r[0] for r in row]), np.vstack([r[1] for r in row]), np.vstack(tris))
    return out


def halved(v, n, tri, most=MOST_POINTS):
    """[(points, normals, triangles)] of a batch, parted across its longer side until each part's points can be counted in 16 bits."""
    if len(v) <= most:
        return [(v, n, tri)]
    middle = v[tri].mean(axis=1)[:, [0, 2]]
    along = middle[:, np.ptp(middle, axis=0).argmax()]
    order = np.argsort(along, kind="stable")
    out = []
    for some in (order[:len(order) // 2], order[len(order) // 2:]):
        used, local = np.unique(tri[np.sort(some)], return_inverse=True)
        out += halved(v[used], n[used], local.reshape(-1, 3), most)
    return out


def pack_tile(batches, tones=None, layers=None):
    rows = []
    for batch, v, n, tri in ((batch, *part) for batch in sorted(batches) for part in halved(*batches[batch])):
        v = np.asarray(v, float)
        if layers is not None:
            surfaces = np.asarray(layers(v, batch in FLOOR_BATCHES), np.int64).reshape(len(v), LAYER_BYTES)
        else:
            surfaces = np.zeros((len(v), LAYER_BYTES), np.int64)
            surfaces[:, 2] = 255
        rows.append({"material": batch, "points": v, "normals": n, "triangles": tri, "tones": tones(v) if tones is not None else None,
                     "layers": surfaces})
    return pack.pack_tile({pack.GEOMETRY: pack.pack_geometry(rows)})


def unpack_tile(raw, with_layers=False):
    found = {}
    for b in pack.read_tile(raw).get(pack.GEOMETRY, ({}, []))[1]:
        found.setdefault(b["material"], []).append(b)
    out = {}
    for batch, parts in found.items():
        at = np.cumsum([0] + [len(b["points"]) for b in parts])
        names = ("points", "normals", "triangles", "tones", *(("layers",) if with_layers else ()))
        parts = [{**b, "triangles": np.asarray(b["triangles"]) + k} for b, k in zip(parts, at, strict=False)] if len(parts) > 1 else parts
        out[batch] = tuple(parts[0][name] if len(parts) == 1 or parts[0][name] is None else np.concatenate([b[name] for b in parts]) for name in names)
    return out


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
    `kinds`), u8 yaw (256 a turn), i16 x, z, y (1/FLOOR_STEPS), u8 scale, u8 stretch (1/SCALE_STEPS). The client's reader is CaveRoomField.read_fields()."""
    out = bytearray(struct.pack("<I", len(rows)))
    for room, west, north, depth, floor, *rest in rows:
        pieces = rest[0] if rest else []
        out += struct.pack("<IHHff", int(room), depth.shape[1], depth.shape[0], west, north)
        out += np.clip(np.rint(depth * DEPTH_STEPS), -127, 127).astype(np.int8).tobytes()
        out += np.clip(np.rint(floor * FLOOR_STEPS), -32767, 32767).astype("<i2").tobytes()
        out += struct.pack("<H", len(pieces)) + _pieces(pieces, kinds)
    return bytes(out)
