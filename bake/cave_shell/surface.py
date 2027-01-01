"""The colour a shell's rock shows point by point, over its room's tone (tone.py): what makes it read as stone that has a history.

Broad warm and cool patches, beds of paler and darker stone, mineral streaks running down, ledges lit on their lip, and dark creases where
wall meets floor. All of it is a vertex colour, so it costs no draw and no texture. Natural rock shows it whole, dug rock a little."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import aprons, blocks, mesh, pits, tone, trunk_hollow
from bake.cave_shell.field import in_blocks
from bake.shared.noise import value_noise

BED_HEIGHT = 1.35     # units from one bed of stone to the next
STREAK_FROM = 0.62    # how rare a mineral streak is
CREASE_WIDE, CREASE_HIGH = 1.5, 1.0   # how far from the wall and up it the dark of a crease reaches
CREASE_DARK = 0.5
OCHRE, SLATE, CHALK = (1.34, 1.02, 0.62), (0.78, 0.92, 1.14), (1.3, 1.26, 1.16)


GRAIN_WIDE, GRAIN_LONG, RING_WIDE = 1.1, 11.0, 2.8
BARK = (0.5, 0.44, 0.4)


def shades(f, v):
    """(n, 3) multipliers of what the rock itself shows at shell points (x, height, -y), around 1; its ochre stains no ice."""
    px, h, py = v[:, 0], v[:, 1], -v[:, 2]
    if f.trunk:
        return creased(f, px, h, py, wood(f, px, h, py) * bark(f, px, py))
    soft = 0.3 + 0.7 * f.blended(px, py, "soft")
    drift = np.clip((value_noise(px / 13.0 + 3.1, py / 13.0 - 1.7) - 0.5) * 3.2, -1.0, 1.0)
    mottle = value_noise(px / 4.7 + h / 5.0, py / 4.7 - h / 6.0) - 0.5
    fine = value_noise(px / 1.5 + h / 1.3, py / 1.5 - h / 1.2) - 0.5
    beds = np.sin((h + 1.4 * value_noise(px / 12.0, py / 12.0 + 2.2)) * 2.0 * np.pi / BED_HEIGHT)
    streak = np.clip((value_noise(px / 2.3 - 4.0, py / 2.3 + 6.0) - STREAK_FROM) / (1.0 - STREAK_FROM), 0.0, 1.0)
    chalk = np.clip((value_noise(px / 3.4 + 9.0, py / 3.4 - h / 4.0) - 0.7) / 0.3, 0.0, 1.0)
    light = 1.0 + soft * (mottle * 0.75 + fine * 0.4 + beds * 0.13 + mesh.shelf(px, py, h) * 0.17)
    out = np.repeat(light[:, None], 3, axis=1)
    warm, cool = np.maximum(drift, 0.0) * soft * 0.75, np.maximum(-drift, 0.0) * soft * 0.75
    rock = 1.0 - tone.ice_share(f, px, py)
    for amount, colour in ((warm * rock, OCHRE), (cool, SLATE), (streak * soft * 0.8 * rock, OCHRE), (chalk * soft * 0.6, CHALK)):
        out *= 1.0 + amount[:, None] * (np.asarray(colour) - 1.0)
    if any(r.trunk for r in f.members):
        share = in_wood(f, px, py)
        out = out * (1.0 - share) + wood(f, px, h, py) * share
    return creased(f, px, h, py, out) * (1.0 - blocks.recessed(f, px, h, py))[:, None]


def heart_of(f, px, py):
    rooms = [(r, (r.trunk[1] or (1.0, 0.0)) if r.trunk[0] else ()) for r in f.members if r.trunk]
    off = np.stack([np.hypot(np.maximum(np.abs(px - r.centre[0]) - r.half[0], 0.0), np.maximum(np.abs(py - r.centre[1]) - r.half[1], 0.0)) for r, _axis in rooms])
    return rooms, np.argmin(off, axis=0)


def wood(f, px, h, py):
    """(n, 1) multipliers of a trunk's wood: grain along the trunk (upright in a standing one), growth rings round its heart, which show on
    what cuts across it."""
    rooms, own = heart_of(f, px, py)
    grain, off = np.zeros(px.shape), np.zeros(px.shape)
    for i, (r, axis) in enumerate(rooms):
        at = own == i
        x, y, z = px[at] - r.centre[0], py[at] - r.centre[1], h[at] - r.floor
        if axis:
            along, side, rise = x * axis[0] + y * axis[1], y * axis[0] - x * axis[1], z - mesh.room_height(f.place, r) / 2
        else:
            along, side, rise = z, x, y
        grain[at] = (value_noise(side / GRAIN_WIDE + 5.3, along / GRAIN_LONG) + value_noise(rise / GRAIN_WIDE + 9.1, along / GRAIN_LONG)) - 1.0
        off[at] = np.hypot(side, rise) + 0.5 * value_noise(side / 5.0, rise / 5.0)
    return (1.0 + 0.55 * grain + 0.14 * np.sin(off * 2.0 * np.pi / RING_WIDE))[:, None]


def bark(f, px, py):
    """(n, 3) multipliers of a trunk's wall darkening from sapwood at the hollow to bark outside."""
    return 1.0 + np.clip(f(px, py) / trunk_hollow.WALL, 0.0, 1.0)[:, None] * (np.asarray(BARK) - 1.0)


def in_wood(f, px, py):
    """(n, 1) how much of a point belongs to the trunk rooms of a storey they share with others, each room weighed by how near it lies."""
    ours = [bool(r.trunk) for r in f.members]

    def share(x, y):
        weights = 1.0 / (f.apart(x, y) ** 4 + 1.0)
        return weights[ours].sum(axis=0) / weights.sum(axis=0)
    return in_blocks(share, px, py)[:, None]


def creased(f, px, h, py, out):
    floor = mesh.heights(f, px, py)[0]
    near_wall = np.exp(-np.maximum(-f(px, py), 0.0) / CREASE_WIDE)
    low = np.exp(-np.maximum(h - floor, 0.0) / CREASE_HIGH)
    return out * (1.0 - (1.0 - CREASE_DARK) * (near_wall * low)[:, None]) * aprons.crease(f, px, py)[:, None]


def faced(f, v, tri):
    """(n, 1) multipliers of the points of triangles `tri`: the stone of the face each lies on (blocks.mineral()), read in the triangles' middles."""
    middle = v[tri].mean(axis=1)
    own = np.repeat(blocks.mineral(f, middle[:, 0], middle[:, 1], -middle[:, 2]), 3)
    count = np.bincount(tri.ravel(), minlength=len(v))
    return 1.0 + (np.bincount(tri.ravel(), own, minlength=len(v)) / np.maximum(count, 1))[:, None]


def at(f, v, tri=None):
    """(n, 3) multipliers of shell points: the room's tone times the rock's own shades, lost in the dark down a chasm (pits.lit()). `tri`: the
    triangles of walls and roofs, whose cut faces differ in their stone."""
    out = tone.at(f, v[:, 0], -v[:, 2]) * shades(f, v) * pits.lit(f, v[:, 0], -v[:, 2], v[:, 1])[:, None]
    return out if tri is None else out * faced(f, v, tri)
