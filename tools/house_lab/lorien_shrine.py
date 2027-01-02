from __future__ import annotations

import argparse
import json
import math
import os
import struct
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.house_lab.lorien_parts import Fine, pale, paving, railing, silver
from tools.house_lab.ring_parts import BASE, OUTER, glb

REEDS, STONE, GLASS = "vale_thatch", "lorien_stone", "lorien_glass"
COLUMNS, CIRCLE, SPRING, APEX = 12, 6.3, 2.74, 3.9
PAVED_FROM, PAVED_AT, EAST_GAP = 2.2, 0.04, 15.0
WEST_WINDOW = 180.0
TABLE = json.loads((Path(__file__).resolve().parents[2] / "data/house_kit/materials.json").read_text(encoding="utf-8"))["materials"]
CLEAR, LEAD = (tuple(int(TABLE[kind]["colour"][i:i + 2], 16) / 255 for i in (0, 2, 4)) for kind in ("clear_glass", "lead"))
CLEAR_ALPHA, MATTE_ALPHA, PAINTED_ALPHA = TABLE["clear_glass"]["alpha"], 0.55, 0.72
MATTE = (0.86, 0.9, 0.9)
STAINS = ((0.75, 0.16, 0.12), (0.12, 0.3, 0.72), (0.86, 0.62, 0.1), (0.14, 0.52, 0.2))
TWIG = ((0.0, 4.3), (6.0, 4.85), (14.6, 5.0))
PANE_ALONG = 0.6
CURTAIN_Z, CURTAIN_WEST, CURTAIN_EAST, CURTAIN_LOW, CURTAIN_HIGH = -6.8, -3.9, -0.3, 0.55, 3.0
RING_IN, RING_OUT, RING_BOARDS = 1.45, 1.9, 24


def around(degrees, radius, y=0.0):
    turn = math.radians(degrees)
    return np.array((radius * math.cos(turn), y, radius * math.sin(turn)))


def reed_curtain(name):
    made = Fine(name)
    rng = made.rng
    made.curve([(-2.2, 3.75, -2.6), (-3.3, 3.55, -4.4), (-4.45, 3.25, -6.45), (-3.9, 3.12, -6.9), (-1.8, 3.14, -6.93), (0.45, 3.0, -6.9)],
               [0.24, 0.19, 0.13, 0.1, 0.08, 0.04], pale(rng, 0.7, 0.04), OUTER, 0.4, 7)
    count = 58
    for i in range(count):
        y = CURTAIN_LOW + (CURTAIN_HIGH - CURTAIN_LOW) * i / count + rng.uniform(-0.006, 0.006)
        west, east = CURTAIN_WEST + rng.uniform(-0.09, 0.06), CURTAIN_EAST + rng.uniform(-0.06, 0.09)
        deep = CURTAIN_Z + rng.uniform(-0.008, 0.008)
        made.stick((west, y, deep), (east, y + rng.uniform(-0.012, 0.012), deep), 0.016, 0.017, pale(rng, 0.9, 0.1), BASE, 1.0, caps=True)
    for x in np.linspace(CURTAIN_WEST + 0.2, CURTAIN_EAST - 0.2, 5):
        for side in (-0.026, 0.026):
            made.curve([(x + 0.01 * (i % 2), CURTAIN_LOW + i * 0.245, CURTAIN_Z + side * (-1) ** i) for i in range(11)], [0.011] * 11, pale(rng, 0.62, 0.03), OUTER, 0.4, 4)
        made.stick((x, CURTAIN_HIGH - 0.05, CURTAIN_Z), (x + rng.uniform(-0.03, 0.03), 3.14, -6.92), 0.008, 0.008, pale(rng, 0.62, 0.03), OUTER, 0.4)
    made.stick((CURTAIN_WEST - 0.05, CURTAIN_LOW - 0.04, CURTAIN_Z), (CURTAIN_EAST + 0.05, CURTAIN_LOW - 0.04, CURTAIN_Z), 0.035, 0.035, pale(rng, 0.66, 0.03), OUTER, 0.4, caps=True)
    return made


def column_angles():
    return [EAST_GAP + 360.0 / COLUMNS * i for i in range(COLUMNS)]


def span_middle(first):
    return first + 180.0 / COLUMNS


def arch(first, last):
    """The airy arch from one column's head to the next, pointed over the middle of the span."""
    a, b, top = around(first, CIRCLE, SPRING), around(last, CIRCLE, SPRING), around((first + last) / 2, CIRCLE, APEX)
    rise = np.array((0.0, APEX - SPRING, 0.0))
    left = [a, a + rise * 0.55 + (b - a) * 0.06, a + rise * 0.87 + (b - a) * 0.23, top]
    right = [top, b + rise * 0.87 + (a - b) * 0.23, b + rise * 0.55 + (a - b) * 0.06, b]
    return left, right


def twig(start, way):
    """The branch from a column's head toward the middle of a span; the panes hang from it."""
    return [around(start + way * turn, CIRCLE, y) for turn, y in TWIG]


def white(rng):
    return pale(rng, 0.97, 0.015)


def shrine(name):
    """The arches and branches over head, from column head to column head."""
    made = Fine(name)
    rng = made.rng
    angles = column_angles()
    for turn in angles:
        made.curve([around(turn, CIRCLE, SPRING), around(turn, CIRCLE, 3.5), around(turn, CIRCLE + 0.08, 4.35), around(turn, CIRCLE + 0.02, 5.1)], [0.075, 0.05, 0.035, 0.012], white(rng), BASE, 4.0, 6)
    for first in angles:
        last = first + 360.0 / COLUMNS
        for half in arch(first, last):
            made.curve(half, [0.065] * 4, white(rng), BASE, 4.0, 6)
            made.curve([p + np.array((0.0, 0.075, 0.0)) for p in half], [0.012] * 4, silver(rng), OUTER, 0.4, 4)
        for start, way in ((first, 1.0), (last, -1.0)):
            made.curve(twig(start, way), [0.028, 0.02, 0.012], white(rng), BASE, 4.0, 5)
    return made


def column(name):
    """One column, at the angle 0; data/props/aloft_tree.json turns a copy to each place."""
    made = Fine(name)
    x, _, z = around(0.0, CIRCLE)
    made.round([((x, y, z), r, [1.0] * 8) for y, r in ((0.0, 0.25), (0.18, 0.23), (0.3, 0.15), (1.5, 0.13), (2.55, 0.1), (SPRING, 0.15), (2.86, 0.08))], white(made.rng), BASE, 4.0, 8)
    return made


def rail(name):
    """The railing of one span, its middle at the angle 0."""
    made = Fine(name)
    half = 180.0 / COLUMNS
    railing(made, [tuple(around(turn, CIRCLE)[[0, 2]]) for turn in np.arange(-half, half + 1.0, half / 2)], inset=0.0)
    return made


def floor(name):
    made = Fine(name)
    for turn in column_angles():
        last = turn + 360.0 / COLUMNS
        paving(made, [tuple(around(a, r)[[0, 2]]) for a, r in ((turn, PAVED_FROM), (turn, CIRCLE), (last, CIRCLE), (last, PAVED_FROM))], lambda row, x, z: None, level=PAVED_AT)
    return made


def pane(made, turn, outline, tone, alpha):
    """A sheet of glass in the plane that touches the circle at `turn`: `outline` [(along, height)]."""
    out = around(turn, 1.0)
    ids = [made.vertex(on_pane(turn, u, y), out, tone, BASE, 0.0, soil=1.0 - alpha) for u, y in outline]
    made.turned(ids, out)


def on_pane(turn, u, y):
    out = around(turn, 1.0)
    return around(turn, CIRCLE) + np.array((-out[2], 0.0, out[0])) * u + np.array((0.0, y, 0.0))


def leaded(made, turn, loop, half, tone):
    for a, b in pairwise([*loop, loop[0]]):
        made.stick(on_pane(turn, *a), on_pane(turn, *b), half, half, tone, BASE, 0.0, up=around(turn, 1.0))


def painted(made, turn, outline, stain):
    """A leaded picture: a flower of six petals on a field inside a border, each of its own colour."""
    heart = np.mean(outline, axis=0)
    inner = heart + (np.asarray(outline) - heart) * 0.76
    border, field, flower = [STAINS[(stain + j) % len(STAINS)] for j in range(3)]
    petals = []
    for i, corner in enumerate(inner):
        neighbours = inner[i - 1], inner[(i + 1) % len(inner)]
        sides = [(heart + 0.54 * corner + 0.46 * other) / 2 for other in neighbours]
        petals.append([heart, sides[0], heart + 0.9 * (corner - heart), sides[1]])
    for i, petal in enumerate(petals):
        a, b = inner[i - 1], inner[i]
        _, _, tip_a, left = petals[i - 1]
        _, right, tip_b, _ = petal
        pane(made, turn, [outline[i - 1], outline[i], b, a], border, PAINTED_ALPHA)
        pane(made, turn, petal, flower, PAINTED_ALPHA)
        for piece in ([heart, left, right], [tip_a, a, left], [left, a, b, right], [right, b, tip_b]):
            pane(made, turn, piece, field, MATTE_ALPHA)
        leaded(made, turn, petal, 0.005, LEAD)
    leaded(made, turn, inner, 0.008, LEAD)
    for a, b in zip(outline, inner, strict=True):
        made.stick(on_pane(turn, *a), on_pane(turn, *b), 0.006, 0.006, LEAD, BASE, 0.0, up=around(turn, 1.0))


def hung_from(first, turn, u):
    """The point of the span's branch over the place `u` along its pane."""
    start, way = (first, 1.0) if u < 0 else (first + 360.0 / COLUMNS, -1.0)
    points = twig(start, way)
    out = around(turn, 1.0)
    along = [float(np.dot(p, (-out[2], 0.0, out[0]))) for p in points]
    for (a, x), (b, y) in pairwise(zip(points, along, strict=True)):
        if min(x, y) <= u <= max(x, y):
            return a + (b - a) * ((u - x) / (y - x))
    return points[-1]


def panes(name):
    made = Fine(name)
    rng = made.rng
    stain = 0
    for i, first in enumerate(column_angles()):
        turn = span_middle(first)
        if abs(turn % 360.0 - WEST_WINDOW) < 1.0:
            continue
        for j, along in enumerate((-PANE_ALONG, PANE_ALONG)):
            low, high, half = 4.0 + rng.uniform(-0.04, 0.08), 4.62 + rng.uniform(-0.06, 0.06), rng.uniform(0.34, 0.42)
            outline = [(along - half, low + 0.12), (along, low), (along + half, low + 0.12), (along + half, high - 0.12), (along, high), (along - half, high - 0.12)]
            kind = (i * 2 + j) % 3
            if kind == 0:
                painted(made, turn, outline, stain)
                stain += 1
            else:
                pane(made, turn, outline, *((CLEAR, CLEAR_ALPHA) if kind == 1 else (MATTE, MATTE_ALPHA)))
            leaded(made, turn, outline, 0.011, silver(rng))
            for u in (along - half * 0.5, along + half * 0.5):
                made.stick(on_pane(turn, u, high - 0.06), hung_from(first, turn, u), 0.005, 0.005, silver(rng), BASE, 0.0)
    return made


def ring(name):
    made = Fine(name)
    rng = made.rng
    step = 360.0 / RING_BOARDS
    for i in range(RING_BOARDS):
        a, b = i * step, (i + 1) * step
        near, far = ([tuple(around(t, r)[[0, 2]]) for t, r in side] for side in (((a, RING_IN), (a, RING_OUT)), ((b, RING_OUT), (b, RING_IN))))
        made.board(near, far, pale(rng, 0.92, 0.09), 1.0)
    rim = [around(i * step, RING_OUT, 0.0) for i in range(RING_BOARDS + 1)]
    for a, b in pairwise(rim):
        made.stick(a, b, 0.045, 0.045, silver(rng), OUTER, 0.4)
    return made


def glazed(blob):
    """The part's GLB with its one material made see-through glass, its colour and clearness taken from the corners."""
    length = struct.unpack_from("<I", blob, 12)[0]
    doc = json.loads(blob[20:20 + length])
    doc["materials"] = [{"name": GLASS, "alphaMode": "BLEND", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.12}}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + blob[20 + length:]
    return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks


PARTS = {"reed-curtain": (reed_curtain, REEDS), "shrine": (shrine, STONE), "shrine-column": (column, STONE), "shrine-rail": (rail, STONE), "shrine-floor": (floor, STONE), "shrine-panes": (panes, GLASS), "crown-ring": (ring, "lorien_flet")}


def main():
    parser = argparse.ArgumentParser(description="Models the woodland shrine, the reed curtain and the crown ring of Lorien (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, (make, finish) in PARTS.items():
        rows, order = make(name).arrays()
        blob = glb(name, finish, rows, order)
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(glazed(blob) if finish == GLASS else blob)
        print("lorien_shrine: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 2).tolist(), np.round(rows[:, :3].max(0), 2).tolist()))


if __name__ == "__main__":
    main()
