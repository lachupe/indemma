from __future__ import annotations

import argparse
import hashlib
import json
import math
import random
import struct
import sys
from pathlib import Path

import numpy as np

from tools.house_lab import rivendell_halls as halls

ROOT = Path(__file__).resolve().parents[2]
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300

WALL_CREAM = np.array([0.84, 0.82, 0.78], dtype=np.float64)
WALL_SHADE = np.array([0.76, 0.74, 0.70], dtype=np.float64)
STONE_PLINTH = np.array([0.73, 0.71, 0.67], dtype=np.float64)
BRIDGE_STONE = np.array([0.85, 0.84, 0.80], dtype=np.float64)
FAR_WALL = np.array([0.72, 0.68, 0.61], dtype=np.float64)
TIMBER = np.array([0.46, 0.38, 0.30], dtype=np.float64)
GARDEN_GREEN = np.array([0.38, 0.46, 0.30], dtype=np.float64)
IVY_GREEN = np.array([0.31, 0.40, 0.25], dtype=np.float64)
GLASS_PALETTE = tuple(np.array(rgb, dtype=np.float64) for rgb in (
    (0.50, 0.73, 0.76), (0.43, 0.65, 0.70), (0.59, 0.78, 0.80),
))
OBSERVATORY_CENTRE = (-0.35, 0.0)
OBSERVATORY_HALF = 0.8
OBSERVATORY_FLOOR = 2.22
OBSERVATORY_Y_SCALE = 0.19
OBSERVATORY_ROOM = "8058"
OBSERVATORY = {
    "name": "observatory", "box": (-1.15, 2.22, -0.8, 0.45, OBSERVATORY_FLOOR + 4.15 * OBSERVATORY_Y_SCALE, 0.8),
    "storeys": ((2.36, 0.72),), "doors": (), "blind": ("east",),
}
MAIN_BOX = (-1.15, 0.44, -1.65, 2.65, 2.25, 0.95)
VERANDA_FRONT = 1.66
MAIN_ROOFS = (
    {"room": "103727", "rect": (0.45, -1.65, 2.65, VERANDA_FRONT), "out": 0.25, "eave": 2.22, "ridge": 3.85, "along_x": True, "ends": {"east": ("103727", "north")}},
    {"room": "8047", "rect": (-1.15, -1.65, 0.45, -0.8), "out": 0.13, "eave": 2.22, "ridge": 2.72, "along_x": True, "ends": {"west": ("8047", "west")}},
    {"room": "8047", "rect": (-1.15, 0.8, 0.45, VERANDA_FRONT), "out": 0.13, "eave": 2.22, "ridge": 2.72, "along_x": True, "ends": {"west": ("8047", "west")}},
)
HALLS = (
    {
        "name": "main", "box": MAIN_BOX, "storeys": ((0.60, 0.76), (1.42, 0.80)), "bands": ((1.32, 1.44), (2.12, 2.20)), "blind": ("east", "west"), "struts": ("north",),
        "doors": ({"side": "south", "storey": 0, "at": 0.75, "floor": 0.62, "tall": 0.76, "way": ("8012", "south")},),
        "roof": MAIN_ROOFS[0],
    },
    {
        "name": "east wing", "box": (2.50, 0.44, -1.45, 5.00, 1.85, 1.10), "storeys": ((0.44, 0.80), (1.28, 0.68)), "bands": ((1.18, 1.28),), "tone": 0.98,
        "blind": ("west",), "struts": ("north", "south"),
        "doors": ({"side": "east", "storey": 0, "at": 0.16, "floor": 0.60, "tall": 0.72, "way": ("8061", "east")},),
        "roof": {"room": "8061", "rect": (2.50, -1.45, 5.26, 1.10), "out": 0.34, "eave": 1.82, "ridge": 3.05, "along_x": False,
                 "ends": {"south": ("8048", "south"), "north": ("8073", "north")}},
    },
    {
        "name": "west wing", "box": (-2.85, 0.44, -1.40, -1.05, 1.80, 0.92), "storeys": ((0.44, 0.80), (1.25, 0.66)), "bands": ((1.15, 1.25),), "tone": 0.98,
        "blind": ("east",), "struts": ("north", "south", "west"),
        "doors": ({"side": "south", "storey": 0, "at": -1.95, "floor": 0.54, "tall": 0.70, "way": ("8015", "south")},
                  {"side": "west", "storey": 1, "at": -0.24, "floor": 1.26, "tall": 0.60, "way": ("111247", "west")}),
        "roof": {"room": "8057", "rect": (-2.85, -1.40, -1.05, 0.92), "out": 0.34, "eave": 1.78, "ridge": 2.95, "along_x": False,
                 "ends": {"south": ("8057", "south"), "north": ("8059", "north")}},
    },
    {
        "name": "north hall", "box": (-0.35, 1.15, -3.15, 2.15, 2.45, -1.65), "storeys": ((1.15, 1.10),), "bands": ((2.10, 2.18),), "blind": ("south",), "struts": ("north", "west"),
        "doors": ({"side": "west", "storey": 0, "at": -2.40, "tall": 1.0, "way": ("105219", "west")},),
        "roof": {"room": "110154", "rect": (-0.35, -3.15, 2.15, -1.65), "out": 0.32, "eave": 2.42, "ridge": 3.55, "along_x": True,
                 "ends": {"west": ("110154", "west"), "east": ("110154", "east")}},
    },
    {
        "name": "north gallery", "box": (2.25, 1.15, -2.95, 3.15, 2.05, -1.75), "storeys": ((1.15, 0.86),), "bands": ((1.80, 1.86),), "tone": 0.97, "blind": ("west",), "struts": ("north",),
        "doors": (),
        "roof": {"room": "110148", "rect": (2.25, -2.95, 3.15, -1.75), "out": 0.24, "eave": 2.02, "ridge": 2.88, "along_x": True, "ends": {"east": ("110148", "east")}},
    },
)
BASE = (-3.0, 0.0, -2.1, 5.3, 0.36, 2.0)
UPPER_TERRACE = (-0.70, 0.36, -3.35, 3.25, 1.15, -1.55)
VERANDA_DECK = (-1.15, 0.44, 0.95, 2.65, 0.62, 1.68)
BALCONY_DECK = (-1.15, 1.28, 0.95, 2.65, 1.42, VERANDA_FRONT)
WEST_BALCONY = (-3.0, 1.17, -0.62, -2.85, 1.26, 0.14)
EAST_GARDEN = (2.50, 0.36, 1.15, 5.10, 0.54, 1.72)
WEST_GARDEN = (-2.85, 0.36, 0.95, -1.05, 0.52, 1.72)
PARAPETS = ((-2.9, 0.36, 1.72, -2.51, 0.56, 1.98), (-1.49, 0.36, 1.72, 5.2, 0.56, 1.98))
BRIDGE = {"x": -2.0, "half": 0.44, "z0": 1.85, "z1": 11.55, "end": 0.42, "rise": 1.25, "crown_thick": 0.36, "end_thick": 0.92}
TREES = (
    {"kind": "pine", "at": (-2.65, -2.05), "foot": 0.36, "low": 0.44, "reach": 0.48, "top": 1.89},
    {"kind": "broad", "at": (-1.45, -2.85), "foot": 0.0, "low": 0.85, "reach": 0.55, "top": 2.50, "tone": halls.OAK},
    {"kind": "pine", "at": (3.65, -2.45), "foot": 0.0, "low": 0.85, "reach": 0.52, "top": 2.40},
    {"kind": "broad", "at": (4.65, -2.05), "foot": 0.36, "low": 0.55, "reach": 0.48, "top": 1.90, "tone": halls.HEDGE},
    {"kind": "broad", "at": (4.55, 1.45), "foot": 0.54, "low": 0.54, "reach": 0.36, "top": 1.49, "tone": halls.GOLD},
    {"kind": "pine", "at": (-0.85, -3.15), "foot": 0.0, "low": 0.85, "reach": 0.45, "top": 2.20},
)
FAR_TREES = tuple(tree for tree in TREES if tree["kind"] == "pine" and tree["foot"] == 0.0)
HEDGES = ((2.62, 0.54, 1.56, 4.10, 0.66, 1.70), (-2.82, 0.52, 1.58, -2.54, 0.63, 1.70), (-1.46, 0.52, 1.58, -1.18, 0.63, 1.70), (-0.60, 1.15, -3.31, 3.15, 1.26, -3.19))
SHRUBS = ((2.80, 0.54, 1.34), (3.25, 0.54, 1.40), (3.70, 0.54, 1.33), (-2.66, 0.52, 1.20), (-1.28, 0.52, 1.20), (2.98, 1.15, -1.66))


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def input_fingerprint() -> str:
    source = b"".join(Path(path).read_bytes().replace(b"\r\n", b"\n") for path in (__file__, halls.__file__))
    roofs = json.dumps([halls.roof_plans()[room] for room in design_rooms()], sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(b"rivendell-small-v4\n" + source + roofs).hexdigest()


def design_rooms() -> list[str]:
    specs = [*MAIN_ROOFS, *(hall["roof"] for hall in HALLS)]
    return sorted({OBSERVATORY_ROOM, *(spec["room"] for spec in specs), *(end[0] for spec in specs for end in spec["ends"].values())})


def observatory_plan() -> dict:
    return halls.roof_plans()[OBSERVATORY_ROOM]


class MeshBuilder:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.cols: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []

    def add_tri(
        self,
        p0: np.ndarray,
        p1: np.ndarray,
        p2: np.ndarray,
        c0: np.ndarray,
        c1: np.ndarray | None = None,
        c2: np.ndarray | None = None,
        n0: np.ndarray | None = None,
        n1: np.ndarray | None = None,
        n2: np.ndarray | None = None,
    ) -> None:
        e1 = p1 - p0
        e2 = p2 - p0
        cross = np.cross(e1, e2)
        length = float(np.linalg.norm(cross))
        if length < 1e-10:
            return
        flat = cross / length
        base = len(self.verts)
        for p, c, n in (
            (p0, c0, flat if n0 is None else n0),
            (p1, c0 if c1 is None else c1, flat if n1 is None else n1),
            (p2, c0 if c2 is None else c2, flat if n2 is None else n2),
        ):
            self.verts.append((-float(p[0]), float(p[1]), -float(p[2])))
            self.norms.append((-float(n[0]), float(n[1]), -float(n[2])))
            cc = np.clip(c, 0.0, 1.0)
            self.cols.append((float(cc[0]), float(cc[1]), float(cc[2]), 1.0))
        self.indices.extend((base, base + 1, base + 2))

    def add_quad(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, p3: np.ndarray, col: np.ndarray) -> None:
        self.add_tri(p0, p1, p2, col)
        self.add_tri(p0, p2, p3, col)

    def add_box(
        self,
        x0: float,
        y0: float,
        z0: float,
        x1: float,
        y1: float,
        z1: float,
        side_col: np.ndarray,
        top_col: np.ndarray | None = None,
        bottom: bool = False,
    ) -> None:
        if x1 <= x0 + 1e-5 or y1 <= y0 + 1e-5 or z1 <= z0 + 1e-5:
            return
        tc = side_col if top_col is None else top_col
        p000 = np.array([x0, y0, z0])
        p100 = np.array([x1, y0, z0])
        p101 = np.array([x1, y0, z1])
        p001 = np.array([x0, y0, z1])
        p010 = np.array([x0, y1, z0])
        p110 = np.array([x1, y1, z0])
        p111 = np.array([x1, y1, z1])
        p011 = np.array([x0, y1, z1])
        self.add_quad(p011, p111, p110, p010, tc)
        self.add_quad(p001, p101, p111, p011, side_col)
        self.add_quad(p100, p000, p010, p110, side_col)
        self.add_quad(p101, p100, p110, p111, side_col * 0.96)
        self.add_quad(p000, p001, p011, p010, side_col * 0.96)
        if bottom:
            self.add_quad(p000, p100, p101, p001, side_col * 0.85)

    def tri_count(self) -> int:
        return len(self.indices) // 3

    def bounds(self) -> tuple[list[float], list[float]]:
        arr = np.array(self.verts, dtype=np.float64)
        return arr.min(axis=0).tolist(), arr.max(axis=0).tolist()


def add_main_house_roofs(b: MeshBuilder, detail: int) -> None:
    for spec in MAIN_ROOFS:
        if detail == 2:
            halls.add_far_roof(b, spec)
        else:
            halls.add_roof(b, spec, detail)


def add_observatory(b: MeshBuilder, detail: int) -> None:
    plan = observatory_plan()
    centre_x, centre_z = OBSERVATORY_CENTRE
    half = OBSERVATORY_HALF
    cross = 2 * half / (plan["size"][0] * 16)
    rise = OBSERVATORY_Y_SCALE
    scale = np.array([cross, rise, cross])
    at = np.array([centre_x, OBSERVATORY_FLOOR, centre_z])
    wall_top = OBSERVATORY_FLOOR + plan["wall_top"] * rise
    b.add_box(centre_x - half, OBSERVATORY_FLOOR, centre_z - half,
              centre_x + half, wall_top, centre_z + half, WALL_CREAM, WALL_SHADE)
    if detail < 2:
        for row in halls.openings([OBSERVATORY], [OBSERVATORY["box"]]):
            halls.add_opening(b, OBSERVATORY["box"], row["side"], row["along"], row["floor"], row["storey"], False, detail)

    def colour(row: dict) -> np.ndarray:
        if row["material"] == "clear_glass":
            sector = int(row["key"].rsplit("-", 1)[1])
            return GLASS_PALETTE[sector % len(GLASS_PALETTE)]
        return srgb_hex(row.get("colour", "efe2c6"))

    def points_of(row: dict) -> np.ndarray:
        return (np.asarray(row["points"]) + np.asarray(row["origin"])) * scale + at

    def face(points: np.ndarray, indices: list[int], paint: np.ndarray) -> None:
        for i in range(1, len(indices) - 1):
            b.add_tri(points[indices[0]], points[indices[i]], points[indices[i + 1]], paint)

    def outer_face(points: np.ndarray, indices: list[int], paint: np.ndarray) -> None:
        polygon = points[indices]
        middle = polygon.mean(axis=0)
        outward = middle - np.array([centre_x, wall_top, centre_z])
        normal = np.cross(polygon[1] - polygon[0], polygon[2] - polygon[0])
        if float(np.dot(normal, outward)) < 0:
            indices = list(reversed(indices))
        face(points, indices, paint)

    rows = {row["key"]: row for row in plan["placements"]}
    if detail == 2:
        b.add_box(centre_x - half, wall_top, centre_z - half,
                  centre_x + half, wall_top + 0.42 * rise, centre_z + half, srgb_hex("efe2c6"), srgb_hex("c6eaca"))
    for key, row in rows.items():
        paint = colour(row)
        if row["shape"] == "box":
            if detail == 2 and not key.startswith("dome/finial"):
                continue
            if detail == 2 and key == "dome/finial-base":
                continue
            midpoint = np.asarray(row["origin"]) * scale + at
            radius = np.asarray(row["size"]) * scale * 0.5
            if key == "dome/finial-spire":
                radius[[0, 2]] = np.maximum(radius[[0, 2]], 0.025)
            lo, hi = midpoint - radius, midpoint + radius
            if detail == 2 and key == "dome/finial-spire":
                base = rows["dome/finial-base"]
                lo[1] = OBSERVATORY_FLOOR + (base["origin"][1] - base["size"][1] * 0.5) * rise
            b.add_box(lo[0], lo[1], lo[2], hi[0], hi[1], hi[2], paint)
            continue
        if detail == 2:
            if key.startswith(("infill/", "dome/ring-")):
                continue
            sector = int(key.rsplit("-", 1)[1])
            if sector % 2:
                continue
            if key.startswith(("dome/glass-", "dome/crown-", "drum/")):
                next_row = rows[key.rsplit("-", 1)[0] + f"-{sector + 1}"]
                p = points_of(row)
                q = points_of(next_row)
                merged = np.stack((p[0], q[1], q[2], p[3]))
                outer_face(merged, [0, 1, 2, 3], paint)
                continue
        points = points_of(row)
        if key.startswith("dome/rib-"):
            for start in (0, 2, 4, 6):
                midpoint = (points[start] + points[start + 1]) * 0.5
                relative = points[start:start + 2] - midpoint
                distance = float(np.linalg.norm(relative[0]))
                if distance > 0.0:
                    points[start:start + 2] = midpoint + relative * (max(distance, 0.016 if detail < 2 else 0.026) / distance)
        if detail == 0 and row["material"] != "clear_glass":
            for indices in row["faces"]:
                face(points, indices, paint)
        else:
            outer_face(points, row["faces"][0], paint)


def add_painted_arch(b: MeshBuilder, detail: int) -> None:
    centre, z = -2.0, 1.35
    spring, floor = 1.03, 0.52 if detail == 0 else 0.38
    inner, outer = 0.48, 0.58
    inner_rise, outer_rise = 0.43, 0.53
    z0, z1 = z - 0.075, z + 0.075
    for side in (-1, 1):
        x0, x1 = sorted((centre + side * inner, centre + side * outer))
        b.add_box(x0, floor, z0, x1, spring, z1, WALL_CREAM, STONE_PLINTH)
    count = (12, 6, 3)[detail]
    for i in range(count):
        a, c = math.pi * i / count, math.pi * (i + 1) / count
        def point(angle: float, radius: float, height: float, depth: float) -> np.ndarray:
            return np.array([centre + radius * math.cos(angle), spring + height * math.sin(angle), depth])
        a0, c0 = point(a, outer, outer_rise, z0), point(c, outer, outer_rise, z0)
        ai0, ci0 = point(a, inner, inner_rise, z0), point(c, inner, inner_rise, z0)
        a1, c1 = point(a, outer, outer_rise, z1), point(c, outer, outer_rise, z1)
        ai1, ci1 = point(a, inner, inner_rise, z1), point(c, inner, inner_rise, z1)
        paint = WALL_CREAM if i % 2 == 0 else srgb_hex("b8ad8c")
        b.add_quad(a1, c1, ci1, ai1, paint)
        b.add_quad(ai0, ci0, c0, a0, paint)
        b.add_quad(a0, c0, c1, a1, WALL_SHADE)
        b.add_quad(ai1, ci1, ci0, ai0, TIMBER)
    if detail < 2:
        b.add_box(centre - 0.12, spring + outer_rise - 0.08, z1, centre + 0.12, spring + outer_rise + 0.08, z1 + 0.018,
                  srgb_hex("cfd1cd"), srgb_hex("e0e0d9"))


def solids() -> list[tuple]:
    return [hall["box"] for hall in HALLS] + [BASE, UPPER_TERRACE, VERANDA_DECK, BALCONY_DECK, WEST_BALCONY, EAST_GARDEN, WEST_GARDEN, *PARAPETS]


def add_openings(b: MeshBuilder, detail: int) -> None:
    boxes = {hall["name"]: hall["box"] for hall in HALLS}
    for row in halls.openings(list(HALLS), solids()):
        halls.add_opening(b, boxes[row["hall"]], row["side"], row["along"], row["floor"], row["storey"], row["door"], detail)


def add_veranda(b: MeshBuilder, detail: int) -> None:
    halls.add_block(b, VERANDA_DECK, STONE_PLINTH, BRIDGE_STONE, sides=("south", "east", "west"))
    halls.add_block(b, BALCONY_DECK, TIMBER, BRIDGE_STONE * 0.95, sides=("south", "east", "west"), bottom=True)
    x0, x1 = VERANDA_DECK[0], VERANDA_DECK[3]
    ceiling = [np.array([x, 2.19, z]) for x, z in ((x0, MAIN_BOX[5]), (x1, MAIN_BOX[5]), (x1, VERANDA_FRONT), (x0, VERANDA_FRONT))]
    halls.face(b, ceiling, halls.DOWN, TIMBER * 1.15)
    front = 1.57
    for i in range(6):
        x = -1.05 + i * 0.72
        for low, high in ((0.62, 1.28), (1.42, 2.19)):
            halls.add_column(b, x, front, low, high, 0.045 if detail == 0 else 0.06, 8, detail == 0)
    halls.add_railing(b, (-1.05, front), (2.55, front), 1.42, 1.62, detail)
    if detail == 0:
        for x in (-1.05, 2.55):
            halls.add_railing(b, (x, MAIN_BOX[5]), (x, front), 1.42, 1.62, 0)
        halls.add_ring(b, VERANDA_DECK, 0.57, 0.62, 0.02, BRIDGE_STONE, sides=("south",))
        halls.add_ring(b, BALCONY_DECK, 1.38, 1.42, 0.025, BRIDGE_STONE, sides=("south",))


def add_west_balcony(b: MeshBuilder, detail: int) -> None:
    halls.add_block(b, WEST_BALCONY, STONE_PLINTH, BRIDGE_STONE, sides=("south", "north", "west"), bottom=True)
    x, z0, z1 = WEST_BALCONY[0] + 0.03, WEST_BALCONY[2], WEST_BALCONY[5]
    halls.add_railing(b, (x, z0), (x, z1), WEST_BALCONY[4], 1.43, detail)


def add_east_colonnade(b: MeshBuilder, detail: int) -> None:
    halls.add_block(b, (5.0, 0.36, -0.85, 5.30, 0.60, 0.65), STONE_PLINTH, BRIDGE_STONE, sides=("south", "north", "east"))
    for z in (-0.75, -0.10, 0.55):
        halls.add_column(b, 5.2, z, 0.60, 1.68, 0.045 if detail == 0 else 0.06, 8, detail == 0)
    halls.add_block(b, (5.1, 1.68, -0.85, 5.30, 1.79, 0.65), WALL_CREAM, TIMBER, bottom=True)
    ceiling = [np.array([x, 1.795, z]) for x, z in ((5.0, -1.45), (5.26, -1.45), (5.26, 1.10), (5.0, 1.10))]
    halls.face(b, ceiling, halls.DOWN, TIMBER * 1.15)


def add_terraces(b: MeshBuilder, detail: int) -> None:
    x0, y0, z0, x1, y1, z1 = BASE
    halls.add_block(b, BASE, STONE_PLINTH, GARDEN_GREEN)
    halls.add_block(b, (-2.6, 0.36, -1.9, 4.9, 0.44, 1.72), STONE_PLINTH, BRIDGE_STONE * 0.96)
    halls.add_block(b, UPPER_TERRACE, STONE_PLINTH, GARDEN_GREEN)
    for bed in (EAST_GARDEN, WEST_GARDEN):
        halls.add_block(b, bed, STONE_PLINTH, GARDEN_GREEN)
    for wall in PARAPETS:
        halls.add_block(b, wall, STONE_PLINTH, BRIDGE_STONE)
    halls.add_block(b, (-2.48, 0.52, 0.95, -1.52, 0.54, 1.72), STONE_PLINTH, BRIDGE_STONE)
    for step in ((-2.48, 0.36, 1.79, -1.52, 0.46, 1.85), (-2.48, 0.36, 1.72, -1.52, 0.49, 1.79)):
        halls.add_block(b, step, STONE_PLINTH, BRIDGE_STONE)
    halls.add_stair(b, -2.0, -0.70, -2.06, -1.92, 0.36, 1.15, 8 if detail == 0 else 4)
    if detail:
        return
    halls.add_ring(b, BASE, y1 - 0.05, y1, 0.03, BRIDGE_STONE)
    halls.add_ring(b, UPPER_TERRACE, 1.09, 1.15, 0.03, BRIDGE_STONE, sides=("north", "east", "west"))
    halls.add_ring(b, BASE, 0.0, 0.06, 0.03, STONE_PLINTH * 0.92, under=False)
    for wall in PARAPETS:
        halls.add_ring(b, wall, wall[4] - 0.04, wall[4], 0.02, BRIDGE_STONE)
    for i in range(6):
        x = -1.05 + i * 1.22
        halls.add_block(b, (x - 0.07, y0, z1, x + 0.07, y1 - 0.05, z1 + 0.05), STONE_PLINTH * 1.04, BRIDGE_STONE, sides=("south", "east", "west"), lid=False)
        halls.add_block(b, (x - 0.08, 0.56, 1.76, x + 0.08, 0.66, 1.94), STONE_PLINTH * 1.04, BRIDGE_STONE)
    for i in range(4):
        x = -0.25 + i * 1.0
        halls.add_block(b, (x - 0.08, 0.0, UPPER_TERRACE[2] - 0.06, x + 0.08, 1.09, UPPER_TERRACE[2]), STONE_PLINTH * 1.04, sides=("north", "east", "west"), lid=False)
    for x in (UPPER_TERRACE[0] + 0.04, UPPER_TERRACE[3] - 0.04):
        halls.add_railing(b, (x, UPPER_TERRACE[2] + 0.05), (x, -2.10), 1.15, 1.29, 0)


def add_garden(b: MeshBuilder, detail: int) -> None:
    for hedge in HEDGES:
        halls.add_hedge(b, hedge, detail)
    for tree in TREES:
        halls.add_tree(b, tree, detail)
    if detail == 0:
        for i, (x, y, z) in enumerate(SHRUBS):
            rng = random.Random("rivendell-shrub|%d" % i)
            halls.blob(b, np.array([x, y + 0.055, z]), (0.10, 0.09, 0.09), halls.GOLD if i % 3 == 1 else IVY_GREEN * 1.1, rng, 7, 4, 0.12)


def build_near(detail: int) -> MeshBuilder:
    b = MeshBuilder()
    for part in PARTS.values():
        part(b, detail)
    return b


def add_wings(b: MeshBuilder, detail: int) -> None:
    for hall in HALLS:
        halls.add_hall(b, hall, detail)
        if hall["name"] != "main":
            halls.add_roof(b, hall["roof"], detail)


def add_span(b: MeshBuilder, detail: int) -> None:
    halls.add_bridge(b, BRIDGE, (28, 16)[detail], detail)


PARTS = {
    "terraces": add_terraces, "walls and wing roofs": add_wings, "main roofs": add_main_house_roofs, "openings": add_openings, "veranda": add_veranda,
    "west balcony": add_west_balcony, "east colonnade": add_east_colonnade, "observatory": add_observatory, "painted arch": add_painted_arch,
    "bridge": add_span, "garden and trees": add_garden,
}


def build_lod0() -> MeshBuilder:
    return build_near(0)


def build_lod1() -> MeshBuilder:
    return build_near(1)


def build_lod2() -> MeshBuilder:
    b = MeshBuilder()
    halls.add_block(b, BASE, STONE_PLINTH, GARDEN_GREEN)
    halls.add_block(b, UPPER_TERRACE, STONE_PLINTH, GARDEN_GREEN, sides=("north", "east", "west"))
    seen = {"main": ("south", "north", "east", "west"), "east wing": ("south", "north", "east"), "west wing": ("south", "north", "west"), "north hall": ("north", "east", "west")}
    for hall in HALLS:
        if hall["name"] not in seen:
            continue
        x0, _, z0, x1, y1, z1 = hall["box"]
        front = 1.55 if hall["name"] == "main" else z1
        halls.add_block(b, (x0, UPPER_TERRACE[4] if hall["name"] == "north hall" else BASE[4], z0, x1, y1, front), FAR_WALL, sides=seen[hall["name"]], lid=False)
        if hall["name"] != "main":
            halls.add_far_roof(b, hall["roof"])
    add_main_house_roofs(b, 2)
    add_observatory(b, 2)
    halls.add_bridge(b, BRIDGE, 5, 2)
    for tree in FAR_TREES:
        halls.add_far_tree(b, tree)
    add_painted_arch(b, 2)
    return b


def write_glb(path: Path, builder: MeshBuilder, name: str, fingerprint: str) -> None:
    verts = np.array(builder.verts, dtype="<f4")
    norms = np.array(builder.norms, dtype="<f4")
    cols = np.array(builder.cols, dtype="<f4")
    idx_dtype = "<u2" if len(verts) < 65535 else "<u4"
    idx_comp = 5123 if idx_dtype == "<u2" else 5125
    indices = np.array(builder.indices, dtype=idx_dtype)

    v_bytes = verts.tobytes()
    n_bytes = norms.tobytes()
    c_bytes = cols.tobytes()
    i_bytes = indices.tobytes()

    def pad4(b: bytes) -> bytes:
        rem = len(b) % 4
        return b if rem == 0 else b + b"\x00" * (4 - rem)

    off_v = 0
    off_n = off_v + len(v_bytes)
    off_c = off_n + len(n_bytes)
    off_i = off_c + len(c_bytes)
    blob = pad4(v_bytes + n_bytes + c_bytes + i_bytes)

    vmin = verts.min(axis=0).tolist()
    vmax = verts.max(axis=0).tolist()

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "indemma-rivendell-small",
            "extras": {"rivendell_small_fingerprint": fingerprint},
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [
            {
                "name": "rivendell_small_vcol",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.94,
                },
            }
        ],
        "meshes": [
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                        "indices": 3,
                        "material": 0,
                    }
                ],
            }
        ],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": off_v, "byteLength": len(v_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_n, "byteLength": len(n_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_c, "byteLength": len(c_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_i, "byteLength": len(i_bytes), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": vmin, "max": vmax},
            {"bufferView": 1, "componentType": 5126, "count": len(norms), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(cols), "type": "VEC4"},
            {"bufferView": 3, "componentType": idx_comp, "count": len(indices), "type": "SCALAR"},
        ],
    }

    j_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(j_bytes) % 4 != 0:
        j_bytes += b" "

    total = 12 + 8 + len(j_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total)
    j_chunk = struct.pack("<II", len(j_bytes), 0x4E4F534A) + j_bytes
    b_chunk = struct.pack("<II", len(blob), 0x004E4942) + blob
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + j_chunk + b_chunk)


def read_glb_fingerprint(path: Path) -> str:
    raw = path.read_bytes()
    jlen = struct.unpack_from("<I", raw, 12)[0]
    gltf = json.loads(raw[20:20 + jlen].decode("utf-8"))
    return str(gltf.get("asset", {}).get("extras", {}).get("rivendell_small_fingerprint", ""))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "assets/house_parts/small_towns")
    ap.add_argument("--name", default="rivendell")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)

    fp = input_fingerprint()
    p0 = args.out / f"{args.name}.glb"
    p1 = args.out / f"{args.name}_LOD1.glb"
    p2 = args.out / f"{args.name}_LOD2.glb"

    if args.check:
        missing = [str(p) for p in (p0, p1, p2) if not p.exists()]
        if missing:
            print(f"MISSING: {', '.join(missing)}", file=sys.stderr)
            return 1
        bad = [str(p) for p in (p0, p1, p2) if read_glb_fingerprint(p) != fp]
        if bad:
            print(f"STALE: {', '.join(bad)} != {fp[:12]}", file=sys.stderr)
            return 1
        print(f"OK: {p0} (+ LOD1/LOD2) matches current Rivendell inputs ({fp[:12]})")
        return 0

    b0, b1, b2 = build_lod0(), build_lod1(), build_lod2()
    if b0.tri_count() > LOD0_LIMIT or b1.tri_count() > LOD1_LIMIT or b2.tri_count() > LOD2_LIMIT:
        raise RuntimeError(f"triangle budget exceeded: {b0.tri_count()}, {b1.tri_count()}, {b2.tri_count()}")
    write_glb(p0, b0, args.name, fp)
    write_glb(p1, b1, f"{args.name}_LOD1", fp)
    write_glb(p2, b2, f"{args.name}_LOD2", fp)
    mn, mx = b0.bounds()
    sz = [round(mx[i] - mn[i], 3) for i in range(3)]
    print(f"{args.name}: LOD0={b0.tri_count()} tris, LOD1={b1.tri_count()} tris, LOD2={b2.tri_count()} tris, size={sz}, min_y={mn[1]:.4f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
