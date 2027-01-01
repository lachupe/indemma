"""The floors laid in the rooms of worked stone (worked.py): what their floor was read to be, drawn with the game's own floor materials
(data/render/floor_tiles.json) or the named pictures of data/culture_floors.json as its built rooms' floors are. The shell's floor keeps its shape,
its openings and its height; the part of it inside such a room goes to the tile as a batch of its own ("cave|floor NAME"), cut along the room's sides.
A floor no material shows is told (held()), and the room keeps the stone of its walls underfoot."""
from __future__ import annotations

import json
import os

import numpy as np

from bake.cave_shell import tone, worked
from bake.shared import code_ran

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FILES = ("data/floor_kinds.json", "data/culture_floors.json", "data/render/floor_tiles.json")
LAID = ("paving", "flags", "setts", "gravel", "sand", "rushes", "broken_flags", "marble", "planks", "earth", "dwarven_tiles", "dwarven_grand",
        "ruby", "homes", "shrine", "market", "temple", "temple_panels")
PAVED = ("flagstones", "carpet")
ROCK = "rock"
PART = "floor "
ON_LINE = 1e-5
EDGES = ((0, 0, 1.0), (0, 2, -1.0), (1, 1, 1.0), (1, 3, -1.0))


@code_ran.memo(1)
def tables():
    """(the floor kinds by name, the peoples' floor looks, the floor materials' table) the game draws its floors by."""
    from bake.floor_pictures import materials
    read = []
    for path in FILES:
        with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
            read.append(json.load(handle))
    return read[0]["kinds"], read[1], materials.Table(read[2])


def look_of(people, variant):
    """(the look of a people's paved floor, 0 for none, its name) as FloorLook.culture_row() picks it."""
    table = tables()[1]
    if variant in table["named"]:
        return table["named"][variant]["look"], variant
    rows = table["looks"].get(people, {})
    name = variant if variant in rows else table["default"]
    return rows.get(name, {}).get("look", 0), "%s %s" % (people, name)


def read_floor(room):
    """(the material laid in `room`, "" for the shell's own surface, the floor that has none here, "" for none)."""
    from bake.floor_pictures import materials
    told = "" if room.bridge else room.laid
    if not worked.is_worked(room) or not told or told == ROCK or room.stone == "ice":
        return "", ""
    if (told in tone.SHELL_FLOORS and tone.read_floor_of(room) != tone.SHELL_FLOORS[told]) or tone.floor_surface_of(room) == "mud":
        return "", ""
    kinds, _looks, table = tables()
    if told not in kinds and told not in PAVED:
        return "", told
    look, name = look_of(*room.paving) if told in PAVED else (0, "")
    if look == materials.CULTURE_PICTURE:
        return (name, "") if name in LAID else ("", "%s (%s)" % (told, name))
    laid = table.own_name(materials.Look({"terrain_type": materials.PAVING, "floor_kind": kinds.get(told, 0), "culture_floor": look}))
    return (laid, "") if laid in LAID else ("", told)


def floor_of(room):
    """read_floor() as the frame's load left it (Room.floor_read), or read now."""
    return read_floor(room) if room.floor_read is None else room.floor_read


def laid_in(room):
    return floor_of(room)[0]


def held(room):
    return floor_of(room)[1]


def parted(v, n, tri, axis, value, sign):
    """(points, normals, the triangles on the side of the plan line `axis` = `value` that `sign` leads to, the others): each triangle across the line
    is cut on it, both sides and every neighbour sharing the cut's points."""
    off = ((v[:, 0] if axis == 0 else -v[:, 2]) - value) * sign
    off = np.where(np.abs(off) <= ON_LINE, 0.0, off)
    at = off[tri]
    inside, outside = (at >= 0.0).all(axis=1), (at <= 0.0).all(axis=1)
    across = ~inside & ~outside
    kept, left = [tri[inside & ~outside]], [tri[outside]]
    if across.any():
        rows = tri[across]
        pairs = np.sort(np.concatenate([rows[:, [0, 1]], rows[:, [1, 2]], rows[:, [2, 0]]]), axis=1)
        pairs = np.unique(pairs[off[pairs[:, 0]] * off[pairs[:, 1]] < 0.0], axis=0)
        share = (off[pairs[:, 0]] / (off[pairs[:, 0]] - off[pairs[:, 1]]))[:, None]
        new = {tuple(pair): len(v) + k for k, pair in enumerate(pairs.tolist())}
        points = v[pairs[:, 0]] * (1.0 - share) + v[pairs[:, 1]] * share
        points[:, 0 if axis == 0 else 2] = value if axis == 0 else -value
        facing = n[pairs[:, 0]] * (1.0 - share) + n[pairs[:, 1]] * share
        v, n = np.concatenate([v, points]), np.concatenate([n, facing / np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-9)])
        for row in rows.tolist():
            for side, out in ((1.0, kept), (-1.0, left)):
                ring = []
                for a, b in zip(row, row[1:] + row[:1], strict=True):
                    if off[a] * side >= 0.0:
                        ring.append(a)
                    if off[a] * off[b] < 0.0:
                        ring.append(new[(min(a, b), max(a, b))])
                out.append(np.array([(ring[0], ring[i], ring[i + 1]) for i in range(1, len(ring) - 1)], dtype=tri.dtype).reshape(-1, 3))
    return v, n, np.concatenate(kept), np.concatenate(left)


def part_of(v, n, tri):
    used, local = np.unique(tri, return_inverse=True)
    return v[used], n[used], local.reshape(-1, 3)


def lay(f, parts):
    """`parts` {name: (points, normals, triangles)} of a storey or a patch with the floors of its worked rooms in parts of their own, PART and the
    material's name; the same `parts` where no room has one."""
    rooms = [(laid_in(r), r) for r in f.worked]
    rooms = [(name, r) for name, r in rooms if name]
    if not rooms or "floor" not in parts:
        return parts
    v, n, tri = parts["floor"]
    v, n, left = np.asarray(v, float), np.asarray(n, float), np.asarray(tri).reshape(-1, 3)
    found = {}
    for name, r in rooms:
        (cx, cy), (hx, hy) = r.centre, r.half
        box, mine = (cx - hx, cy - hy, cx + hx, cy + hy), left
        rest = []
        for axis, edge, sign in EDGES:
            v, n, mine, other = parted(v, n, mine, axis, box[edge], sign)
            rest.append(other)
        found.setdefault(name, []).append(mine)
        left = np.concatenate(rest)
    out = dict(parts, floor=part_of(v, n, left))
    for name, rows in found.items():
        mine = np.concatenate(rows)
        if len(mine):
            out[PART + name] = part_of(v, n, mine)
    return out
