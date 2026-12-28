from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import math
import struct
import subprocess
import sys
import zlib
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import hand_layers, ring_course
from bake.shared import grid
from tools.house_lab import small_ground, small_ways
from tools.house_lab.bree_dome import dome_grid
from tools.house_lab.small_ground import load_world_height_fine, sample_world_height

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
STEEP = 1.4
RISE = 2.8
LIFT = 0.03
EAVES = 1.7
ROOMY = 0.15
BED_HALF = 5.35
TOWN_EDGE = 4.85
NORTH_EDGE = 9.45
TAPER = 2.2
YARD = 0.34
YARD_FADE = 0.4
LEAST_LIFT = 0.012
WEST_ROAD = ((-8.6, -0.35, 1.45), (-7.4, -0.55, 1.4), (-6.2, -0.35, 1.05), (-5.0, 0.0, 0.62), (-3.7, 0.12, 0.5), (-2.9, 0.37, 0.3), (-1.0, 0.37, 0.26))
EAST_ROAD = ((9.0, -0.05, 1.3), (8.35, 0.0, 0.75), (8.05, 0.0, 0.58), (6.9, 0.0, 0.58), (5.75, 0.0, 0.58), (5.0, 0.0, 0.58), (4.1, 0.25, 0.5), (3.65, 1.3, 0.42), (3.3, 2.07, 0.3), (2.0, 2.07, 0.24))
BRIDGE = (5.75, 8.05)
BRIDGE_HALF, BRIDGE_RISE, PARAPET = 0.98, 0.42, 0.17
BRIDGE_DECK = np.array([0.50, 0.47, 0.42], dtype=np.float64)
DIKE = (6.9, 0.62, 3.7)
EAST_GATE, GATE_OPEN, GATE_WALL = 5.0, 0.62, 1.85
GREEN_WALL = (
    ((-5.05, -1.45), (-5.05, -4.7), (-5.2, -8.6), (-4.5, -10.9), (-1.6, -11.6), (1.6, -11.6), (4.5, -10.9), (5.2, -8.6), (5.05, -4.7), (5.05, -2.2)),
    ((5.05, 1.95), (5.05, 4.6), (4.6, 5.1), (-4.6, 5.1), (-5.05, 4.6), (-5.05, 1.45)),
)
HEDGE_LEAF = np.array([0.335, 0.385, 0.17], dtype=np.float64)
DIKE_BED = np.array([0.36, 0.35, 0.25], dtype=np.float64)
SLOPE_FADE_IN = 3.8
SLOPE_FADE_OUT = 5.3
NORTH_JOIN = 10.0
WORN_EARTH = np.array([0.52, 0.46, 0.36], dtype=np.float64)
GRAVEL_TONE = np.array([0.51, 0.48, 0.43], dtype=np.float64)
STONY_TONE = np.array([0.48, 0.47, 0.44], dtype=np.float64)
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300
LOD2_HIDDEN_SLACK = 0.05
GROUND_GRID_STEPS = (32, 20, 4)
LEVEL_SOLE = 0.02


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def to_linear(v: np.ndarray) -> np.ndarray:
    return np.where(v <= 0.04045, v / 12.92, ((np.maximum(v, 0.0) + 0.055) / 1.055) ** 2.4)


def from_linear(v: np.ndarray) -> np.ndarray:
    v = np.maximum(v, 0.0)
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * (v ** (1.0 / 2.4)) - 0.055)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(edge1 - edge0, 1e-9)))
    return t * t * (3.0 - 2.0 * t)


def hash2(x: float, z: float) -> float:
    s = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return s - math.floor(s)


def mean_tone(doc: dict, kind: str, painted: str) -> np.ndarray:
    row = doc["materials"].get(kind, {})
    if "layer" not in row:
        raw = painted or row.get("colour") or row.get("tint") or "8a857c"
        return srgb_hex(raw)
    raw = painted or row.get("tint") or "ffffff"
    tint = to_linear(srgb_hex(raw))
    mean = to_linear(srgb_hex(next(layer["mean"] for layer in doc["layers"] if layer["id"] == row["layer"])))
    if painted:
        luma = mean[0] * 0.299 + mean[1] * 0.587 + mean[2] * 0.114
        even = float(row.get("even", 0.0))
        grain = luma + (0.78 - luma) * (0.5 + 0.5 * even)
        coat = float(row.get("coat", 0.0))
        mean = mean + (grain - mean) * coat
    return from_linear(mean * tint)


def unblued(doc: dict, tone: np.ndarray) -> np.ndarray:
    if tone[2] > tone[0] and tone[2] > tone[1] * 0.95:
        return mean_tone(doc, "plaster", "cbbb9f")
    return tone


def anchor_shade(anchor: str) -> float:
    digest = hashlib.sha256(anchor.encode("utf-8")).digest()
    val = int.from_bytes(digest[:4], "little") / 4294967295.0
    return (val - 0.5) * 0.12


def load_bree_gem() -> dict:
    for row in hand_layers.gems():
        if row.get("id") == "gem.bree":
            return row
    raise ValueError("gem.bree not found in the gem layer")


def input_fingerprint(grow: float) -> str:
    h = hashlib.sha256()
    h.update(f"bree-small-v2|grow={grow:.3f}\n".encode())
    h.update(Path(__file__).read_bytes())
    for rel in (
        "tools/house_lab/bree_dome.py",
        "tools/house_lab/small_greenery.py",
        "tools/house_lab/small_ground.py",
        "tools/house_lab/small_ways.py",
        "data/house_kit/bree_crowns.json",
        "data/house_kit/materials.json",
    ):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    gem = load_bree_gem()
    stable_gem = {k: gem.get(k) for k in ("size", "cells", "enclosure", "ditch", "turn")}
    h.update(json.dumps(stable_gem, sort_keys=True).encode("utf-8"))
    h.update(json.dumps(inner_ring(), sort_keys=True).encode("utf-8"))
    return h.hexdigest()


def world_fingerprint(world_dir: Path) -> str:
    world = json.loads((world_dir / "world.json").read_text(encoding="utf-8"))
    fine = world["height_fine"]
    fields = {"box": {key: world["box"][key] for key in ("west", "north")},
              "height_fine": {key: fine.get(key) for key in ("file", "width", "height", "points_per_cell", "codec")}}
    digest = hashlib.sha256(json.dumps(fields, sort_keys=True).encode())
    digest.update(small_ground.painted_patch(world_dir, load_bree_gem()["cells"][0]).tobytes())
    cuts = world.get("surface", {}).get("cuts")
    for name in ["edges.json.gz", "frame_land.bin", fine["file"]] + ([cuts["file"]] if cuts else []):
        digest.update(name.encode())
        with (world_dir / name).open("rb") as handle:
            digest.update(hashlib.file_digest(handle, "sha256").digest())
    return digest.hexdigest()


def load_frame_land(world_dir: Path) -> dict:
    raw = (world_dir / "frame_land.bin").read_bytes()
    if raw[:1] == b"Z":
        raw = subprocess.run(["zstd", "-d", "-c"], input=raw[1:], capture_output=True, check=True).stdout
    elif raw[:1] == b"D":
        raw = zlib.decompress(raw[1:])
    if raw[:4] != b"FLND":
        raise ValueError("unexpected frame_land.bin magic")
    hlen = struct.unpack_from("<I", raw, 4)[0]
    hdr = json.loads(raw[8:8 + hlen].decode("utf-8"))
    body = raw[8 + hlen:]
    entry = hdr["frames"]["space:bree"]
    per = int(hdr["per"])
    wide = int(entry["wide"]) * per
    deep = int(entry["deep"]) * per
    count = int(entry["count"])
    offset = int(entry["offset"])
    heights = np.frombuffer(body, dtype="<i2", count=count, offset=offset).astype(np.float64).reshape(deep, wide) / 100.0
    kinds = np.frombuffer(body, dtype=np.uint8, count=count, offset=offset + 2 * count).reshape(deep, wide)
    cover = np.frombuffer(body, dtype=np.uint8, count=count, offset=int(entry["cover_offset"])).reshape(deep, wide)
    return {
        "west": float(entry["west"]),
        "north": float(entry["north"]),
        "wide": wide,
        "deep": deep,
        "per": per,
        "heights": heights,
        "kinds": kinds,
        "cover": cover,
    }


def sample_frame_land(fl: dict, wx: float, wz: float) -> tuple[float, int]:
    cell_x = wx / CELL
    cell_y = -wz / CELL
    u = (cell_x - fl["west"] + 0.5) * fl["per"] - 0.5
    v = (fl["north"] - cell_y + 0.5) * fl["per"] - 0.5
    i0 = max(0, min(fl["wide"] - 2, int(math.floor(u))))
    j0 = max(0, min(fl["deep"] - 2, int(math.floor(v))))
    fx = max(0.0, min(1.0, u - i0))
    fy = max(0.0, min(1.0, v - j0))
    h00 = fl["heights"][j0, i0]
    h10 = fl["heights"][j0, i0 + 1]
    h01 = fl["heights"][j0 + 1, i0]
    h11 = fl["heights"][j0 + 1, i0 + 1]
    h = (h00 * (1.0 - fx) + h10 * fx) * (1.0 - fy) + (h01 * (1.0 - fx) + h11 * fx) * fy
    ci = max(0, min(fl["wide"] - 1, int(round(u))))
    cj = max(0, min(fl["deep"] - 1, int(round(v))))
    return float(h), int(fl["cover"][cj, ci])


class MeshBuilder:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.cols: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []
        self.ground = (0, 0)

    def close_ground(self) -> None:
        self.ground = (len(self.verts), len(self.indices))

    def add_tri(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, c0: np.ndarray, c1: np.ndarray | None = None, c2: np.ndarray | None = None,
                n0: np.ndarray | None = None, n1: np.ndarray | None = None, n2: np.ndarray | None = None) -> None:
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
            self.cols.append((
                float(max(0.0, min(1.0, c[0]))),
                float(max(0.0, min(1.0, c[1]))),
                float(max(0.0, min(1.0, c[2]))),
                1.0,
            ))
        self.indices.extend((base, base + 1, base + 2))

    def add_fan(self, corners: list[np.ndarray], colour: np.ndarray) -> None:
        if len(corners) < 3:
            return
        for i in range(1, len(corners) - 1):
            self.add_tri(corners[0], corners[i], corners[i + 1], colour)

    def add_box(self, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall_col: np.ndarray, roof_col: np.ndarray | None = None) -> None:
        top_col = wall_col if roof_col is None else roof_col
        p000 = np.array([x0, y0, z0])
        p100 = np.array([x1, y0, z0])
        p101 = np.array([x1, y0, z1])
        p001 = np.array([x0, y0, z1])
        p010 = np.array([x0, y1, z0])
        p110 = np.array([x1, y1, z0])
        p111 = np.array([x1, y1, z1])
        p011 = np.array([x0, y1, z1])
        self.add_fan([p010, p011, p111, p110], top_col)
        self.add_fan([p001, p101, p111, p011], wall_col)
        self.add_fan([p100, p000, p010, p110], wall_col)
        self.add_fan([p000, p001, p011, p010], wall_col)
        self.add_fan([p101, p100, p110, p111], wall_col)

    def add_gable_house(self, x0: float, y0: float, z0: float, x1: float, y_eave: float, y_ridge: float, z1: float, wall_col: np.ndarray, roof_col: np.ndarray) -> None:
        self.add_box(x0, y0, z0, x1, y_eave, z1, wall_col, wall_col)
        w = x1 - x0
        d = z1 - z0
        if w >= d:
            zm = 0.5 * (z0 + z1)
            r0 = np.array([x0, y_ridge, zm])
            r1 = np.array([x1, y_ridge, zm])
            a0 = np.array([x0, y_eave, z0])
            a1 = np.array([x1, y_eave, z0])
            b0 = np.array([x0, y_eave, z1])
            b1 = np.array([x1, y_eave, z1])
            self.add_fan([a0, r0, r1, a1], roof_col)
            self.add_fan([b1, r1, r0, b0], roof_col)
            self.add_fan([a0, b0, r0], wall_col)
            self.add_fan([b1, a1, r1], wall_col)
        else:
            xm = 0.5 * (x0 + x1)
            r0 = np.array([xm, y_ridge, z0])
            r1 = np.array([xm, y_ridge, z1])
            a0 = np.array([x0, y_eave, z0])
            a1 = np.array([x0, y_eave, z1])
            b0 = np.array([x1, y_eave, z0])
            b1 = np.array([x1, y_eave, z1])
            self.add_fan([a1, r1, r0, a0], roof_col)
            self.add_fan([b0, r0, r1, b1], roof_col)
            self.add_fan([a0, r0, b0], wall_col)
            self.add_fan([b1, r1, a1], wall_col)

    def tri_count(self) -> int:
        return len(self.indices) // 3


def glb_bytes(name: str, builder: MeshBuilder, extras: dict) -> tuple[bytes, dict]:
    return small_ground.glb_bytes(name, "BreeSmall", "indemma-bree-small", builder, builder.ground, extras)


def write_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    raw, measurements = glb_bytes(path.stem, builder, extras)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)
    return measurements


def inner_ring() -> dict:
    kinds = {
        "stone": {"thick": 1.6, "height": 5.0, "paint": ["stone", ""]},
        "palisade": {"thick": 0.6, "height": 3.4, "paint": ["plank", ""]},
    }
    runs = []
    for course in ring_course.read(ROOT / "data/overlays").get("space:bree", []):
        for part in ring_course.parts(course):
            kind = part["kind"]
            if kind in kinds:
                runs.append({"points": [[x * CELL, -y * CELL] for x, y in ring_course.points(part)], **kinds[kind]})
    return {"runs": runs}


def load_bree_data(world_dir: Path, grow: float) -> dict:
    gem = load_bree_gem()
    with gzip.open(world_dir / "edges.json.gz", "rt", encoding="utf-8") as handle:
        edges = json.load(handle)
    rows = dict(edges["frames"]["space:bree"]["rooms"])
    rows.update(edges["frames"].get("space:bree-taphouse", {}).get("rooms", {}))
    crowns = json.loads((ROOT / "data/house_kit/bree_crowns.json").read_text(encoding="utf-8"))["crowns"]
    ring = inner_ring()
    materials = json.loads((ROOT / "data/house_kit/materials.json").read_text(encoding="utf-8"))
    fl = load_frame_land(world_dir)
    wh = load_world_height_fine(world_dir)

    owned = {room: anchor for anchor, crown in crowns.items() for room in crown["rooms"]}
    found = []
    for rid, r in rows.items():
        if r[4] != 0:
            continue
        kind = "house" if rid in owned else ("open" if r[8] == "open" else "")
        if not kind:
            continue
        x0, x1 = float(r[0]) * CELL, float(r[0] + r[2]) * CELL
        z0, z1 = -float(r[1] + r[3]) * CELL, -float(r[1]) * CELL
        found.append({
            "id": rid,
            "kind": kind,
            "floor": float(r[5]),
            "x0": x0,
            "x1": x1,
            "z0": z0,
            "z1": z1,
            "terrain": str(r[9]),
        })
    found.sort(key=lambda p: (p["floor"], int(p["id"])))
    plots: list[dict] = []
    for p in found:
        if not any(
            min(p["x1"], o["x1"]) - max(p["x0"], o["x0"]) > 0.1
            and min(p["z1"], o["z1"]) - max(p["z0"], o["z0"]) > 0.1
            for o in plots
        ):
            plots.append(p)

    enc = gem["enclosure"]
    thick = float(enc.get("thick", 1.26))
    line = float(enc["lines"]["east"]) if "lines" in enc else 5.0
    inner_half = line - thick * 0.5

    def pad_rect(p: dict) -> tuple[float, float, float, float]:
        g = EAVES if grow > 1.0 and p["kind"] == "house" else 0.0
        return p["x0"] - g, p["z0"] - g, p["x1"] + g, p["z1"] + g

    if grow > 1.0:
        rects = [pad_rect(p) for p in plots]
        bx0 = min(r[0] for r in rects)
        bz0 = min(r[1] for r in rects)
        bx1 = max(r[2] for r in rects)
        bz1 = max(r[3] for r in rects)
        bw, bd = bx1 - bx0, bz1 - bz0
        base_scale = min((2.0 * inner_half) / bw, (2.0 * inner_half) / bd) * grow
        win_w = (2.0 * inner_half) / base_scale
        win_d = (2.0 * inner_half) / base_scale

        def best_start(axis: int, first: float, span: float) -> float:
            cands = [first] + [r[axis] for r in rects]
            best_s, best_sc = first, -1.0
            for s in cands:
                sc = 0.0
                for p, r in zip(plots, rects, strict=True):
                    if r[axis] >= s - 0.01 and r[axis + 2] <= s + span + 0.01:
                        area = (p["x1"] - p["x0"]) * (p["z1"] - p["z0"])
                        sc += area * (ROOMY if p["kind"] == "open" else 1.0)
                if sc > best_sc + 0.001:
                    best_sc, best_s = sc, s
            return best_s

        lx0 = best_start(0, bx0, win_w) if bw > win_w else bx0
        lz0 = best_start(1, bz0, win_d) if bd > win_d else bz0
        lost = set()
        for p, r in zip(plots, rects, strict=True):
            if r[0] < lx0 - 0.01 or r[2] > lx0 + win_w + 0.01 or r[1] < lz0 - 0.01 or r[3] > lz0 + win_d + 0.01:
                lost.add(p["id"])
        for crown in crowns.values():
            if any(room in lost for room in crown["rooms"]):
                lost.update(crown["rooms"])
        kept = [p for p in plots if p["id"] not in lost]
        if kept:
            plots = kept

    by_id = {p["id"]: p for p in plots}
    rects = [pad_rect(p) for p in plots]
    bx0 = min(r[0] for r in rects)
    bz0 = min(r[1] for r in rects)
    bx1 = max(r[2] for r in rects)
    bz1 = max(r[3] for r in rects)
    if grow <= 1.0 and ring:
        for run in ring.get("runs", []):
            reach = float(run.get("thick", 1.6)) * 0.5 + float(run.get("over", 0.35))
            for pt in run.get("points", []):
                bx0 = min(bx0, float(pt[0]) - reach)
                bx1 = max(bx1, float(pt[0]) + reach)
                bz0 = min(bz0, float(pt[1]) - reach)
                bz1 = max(bz1, float(pt[1]) + reach)
    scale = min((2.0 * inner_half) / max(bx1 - bx0, 1.0), (2.0 * inner_half) / max(bz1 - bz0, 1.0))
    cx = 0.5 * (bx0 + bx1)
    cz = 0.5 * (bz0 + bz1) + 1.15 / max(scale, 1e-6)
    base_floor = min(p["floor"] for p in plots)
    standing = {}
    for anchor, crown in crowns.items():
        rooms = crown["rooms"]
        grounded = [r for r in rooms if r in rows and rows[r][4] == 0]
        if grounded and all(r in by_id and by_id[r]["kind"] == "house" for r in grounded):
            standing[anchor] = crown

    data = {
        "gem": gem,
        "plots": plots,
        "by_id": by_id,
        "crowns": standing,
        "ring": ring,
        "materials": materials,
        "fl": fl,
        "patch": small_ground.painted_patch(world_dir, gem["cells"][0]),
        "wh": wh,
        "scale": scale,
        "cx": cx,
        "cz": cz,
        "base_floor": base_floor,
        "bed_level": sample_world_height(wh, *gem["cells"][0]),
        "inner_half": inner_half,
        "line": line,
    }
    data["yards"] = yards(data)
    return data


def bed_to_town(data: dict, bx: float, bz: float) -> tuple[float, float]:
    return data["cx"] + bx / data["scale"], data["cz"] + bz / data["scale"]


def town_to_bed(data: dict, tx: float, tz: float) -> tuple[float, float]:
    return (tx - data["cx"]) * data["scale"], (tz - data["cz"]) * data["scale"]


def hill_height(data: dict, bx: float, bz: float) -> float:
    cell_x = float(data["gem"]["cells"][0][0]) + bx / CELL
    cell_y = float(data["gem"]["cells"][0][1]) - bz / CELL
    return max(0.0, sample_world_height(data["wh"], cell_x, cell_y) - data["bed_level"])


def town_ground(data: dict, bx: float, bz: float) -> float:
    tx, tz = bed_to_town(data, bx, bz)
    fl_h, _ = sample_frame_land(data["fl"], tx, tz)
    return max(0.0, (fl_h - data["base_floor"]) * data["scale"] * RISE + LIFT)


def local_ground(data: dict, bx: float, bz: float) -> float:
    fade = 1.0 - smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, max(abs(bx), bz))
    return town_ground(data, bx, bz) * fade


def town_keep(bx: float, bz: float) -> float:
    return min(TOWN_EDGE - max(abs(bx), bz), NORTH_EDGE + bz) + 0.32 * small_ground.wander(bx, bz)


def ground_height(data: dict, bx: float, bz: float) -> float:
    land = hill_height(data, bx, bz)
    share = smoothstep(0.0, TAPER, town_keep(bx, bz))
    return land + (max(0.0, town_height(data, bx, bz) - land) + LEAST_LIFT) * share


def town_height(data: dict, bx: float, bz: float) -> float:
    if bz <= -NORTH_JOIN:
        return hill_height(data, bx, bz)
    if bz >= -3.0:
        return local_ground(data, bx, bz)
    start = town_ground(data, bx, -3.0)
    target = hill_height(data, bx, -NORTH_JOIN)
    rise = (-3.0 - bz) / (NORTH_JOIN - 3.0)
    grade = start * (1.0 - rise) + target * rise
    outer = smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, abs(bx))
    return grade * (1.0 - outer) + hill_height(data, bx, bz) * outer


def yards(data: dict) -> list[tuple[float, float, float, float]]:
    found = []
    for crown in data["crowns"].values():
        bx, _, bz = crown_pose(data, crown)
        spots = [(bx + x * data["scale"], bz + z * data["scale"]) for x, _, z in crown_floor_points(crown)]
        found.append((min(x for x, _ in spots), min(z for _, z in spots), max(x for x, _ in spots), max(z for _, z in spots)))
    return found


def ground_colour(data: dict, bx: float, bz: float) -> np.ndarray:
    grass = small_ground.painted(data["patch"], bx, bz)
    _, layer = sample_frame_land(data["fl"], *bed_to_town(data, bx, bz))
    noise = 0.95 + 0.08 * hash2(math.floor(bx * 2.0), math.floor(bz * 2.0))
    worn = {3: WORN_EARTH * 0.78 + grass * 0.22, 7: GRAVEL_TONE, 11: STONY_TONE, 13: STONY_TONE}.get(layer)
    inside = grass if worn is None else worn * noise
    worn_by = max(YARD - small_ground.rect_reach(rect, bx, bz) for rect in data["yards"]) + 0.12 * small_ground.wander(1.7 * bx, 1.7 * bz)
    share = smoothstep(0.0, YARD_FADE, worn_by)
    col = grass * (1.0 - share) + inside * share
    return np.clip(col, 0.0, 1.0)


def add_ground(builder: MeshBuilder, data: dict, steps: int) -> None:
    small_ground.lay(builder, np.linspace(-BED_HALF, BED_HALF, steps + 1), np.linspace(-NORTH_JOIN, BED_HALF, steps + 1),
                     lambda x, z: ground_height(data, x, z), town_keep, lambda x, z: hill_height(data, x, z), lambda x, z: ground_colour(data, x, z))


def bridge_deck(bx: float, bz: float) -> float:
    share = (bx - BRIDGE[0]) / (BRIDGE[1] - BRIDGE[0])
    return BRIDGE_RISE * small_ways.arch(share) if 0.0 < share < 1.0 and abs(bz) < BRIDGE_HALF else 0.0


def road_floor(data: dict, bx: float, bz: float, steps: int) -> float:
    land = hill_height(data, bx, bz)
    if abs(bx) <= BED_HALF and -NORTH_JOIN <= bz <= BED_HALF:
        land = max(land, lod_ground_height(data, bx, bz, steps))
    return land + bridge_deck(bx, bz)


def add_roads(builder: MeshBuilder, data: dict, lod: int) -> None:
    steps = GROUND_GRID_STEPS[lod]
    builder.laid = len(builder.verts)
    for line in (WEST_ROAD, EAST_ROAD):
        small_ways.cart_road(builder, line, lambda x, z: road_floor(data, x, z, steps), lambda x, z: small_ground.painted(data["patch"], x, z),
                             (0.26, 0.55, 4.0)[lod], lod == 2, lambda x, z: BRIDGE_DECK if BRIDGE[0] < x < BRIDGE[1] and lod < 2 else None)


def add_dike(builder: MeshBuilder, data: dict) -> None:
    middle, half, long = DIKE
    rows = []
    for z in np.linspace(-long, long, 13):
        ends = smoothstep(0.0, 0.9, long - abs(float(z)))
        row = []
        for u, up, bed in ((-1.0, -0.03, 0.0), (-0.72, 0.09, 0.15), (-0.3, 0.02, 1.0), (0.3, 0.02, 1.0), (0.72, 0.09, 0.15), (1.0, -0.03, 0.0)):
            x = middle + u * half * (0.35 + 0.65 * ends)
            grass = small_ground.painted(data["patch"], x, float(z))
            row.append((np.array([x, hill_height(data, x, float(z)) + (up if ends > 0 else -0.03), float(z)]), grass * (1.0 - bed * ends) + DIKE_BED * bed * ends))
        rows.append(row)
    for a, b in pairwise(rows):
        for k in range(len(a) - 1):
            builder.add_tri(a[k][0], b[k][0], b[k + 1][0], a[k][1], b[k][1], b[k + 1][1])
            builder.add_tri(a[k][0], b[k + 1][0], a[k + 1][0], a[k][1], b[k + 1][1], a[k + 1][1])


def add_east_gate(builder: MeshBuilder, data: dict, lod: int) -> None:
    stone, coping, slate = srgb_hex("88837a"), srgb_hex("9d978d"), srgb_hex("4e463e")
    iron, band = srgb_hex("5a5a58"), srgb_hex("3b3a38")
    x, low = EAST_GATE, -0.05
    if lod == 2:
        builder.add_box(x - 0.4, low, -1.75, x + 0.4, 2.7, -0.85, stone, slate)
        builder.add_box(x - 0.15, low, GATE_OPEN, x + 0.15, 1.15, GATE_WALL, stone, coping)
        return
    for z0, z1 in ((-GATE_WALL - 0.3, -1.6), (-1.0, -GATE_OPEN), (GATE_OPEN, GATE_WALL)):
        builder.add_box(x - 0.15, low, z0, x + 0.15, 1.05, z1, stone, coping)
        if lod == 0:
            for k in range(max(1, round((z1 - z0) / 0.3))):
                at = z0 + 0.07 + 0.3 * k
                if at + 0.14 < z1:
                    builder.add_box(x + 0.03, 1.05, at, x + 0.15, 1.2, at + 0.14, stone, coping)
    builder.add_box(x - 0.17, 1.22, -GATE_OPEN - 0.12, x + 0.17, 1.42, GATE_OPEN + 0.12, stone, coping)
    for z in (-GATE_OPEN - 0.06, GATE_OPEN + 0.06):
        builder.add_box(x - 0.2, low, z - 0.13, x + 0.2, 1.42, z + 0.13, coping, coping)
    tz = -1.3
    builder.add_box(x - 0.42, low, tz - 0.42, x + 0.42, 2.25, tz + 0.42, stone, coping)
    builder.add_box(x - 0.5, 2.25, tz - 0.5, x + 0.5, 2.42, tz + 0.5, coping, coping)
    tip = np.array([x, 3.15, tz])
    ring = [np.array([x + dx, 2.42, tz + dz]) for dx, dz in ((-0.5, -0.5), (-0.5, 0.5), (0.5, 0.5), (0.5, -0.5))]
    for a, b in pairwise([*ring, ring[0]]):
        builder.add_fan([a, b, tip], slate)
    if lod == 0:
        for y in (0.95, 1.65):
            builder.add_box(x + 0.41, y, tz - 0.06, x + 0.435, y + 0.26, tz + 0.06, band)
            builder.add_box(x - 0.06, y, tz + 0.41, x + 0.06, y + 0.26, tz + 0.435, band)
    for turn in (-1, 1):
        small_ways.open_leaf(builder, (x - 0.1, turn * GATE_OPEN), (x - 0.62, turn * (GATE_OPEN - 0.1)), 0.06, 1.12, 0.05, iron, band, 2 if lod == 0 else 0)


def closed_ridge(builder: MeshBuilder, line: tuple, floor, tall: float, wide: float, leaf: np.ndarray) -> None:
    spots = np.asarray(line, float)
    for n, (a, b) in enumerate(pairwise(spots)):
        out = np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a) * wide
        feet = [[np.array([p[0], floor(*spot) - 0.1, p[1]]) for p in (spot - out, spot + out)] for spot in (a, b)]
        tops = [np.array([spot[0], floor(*spot) + tall, spot[1]]) for spot in (a, b)]
        for k in (0, 1):
            face = [feet[0][k], feet[1][k], tops[1], tops[0]]
            builder.add_fan(face if np.cross(face[1] - face[0], face[2] - face[0])[1] > 0 else face[::-1], leaf)
        sole = [feet[0][0], feet[0][1], feet[1][1], feet[1][0]]
        if abs(feet[1][0][1] - feet[0][0][1]) > LEVEL_SOLE * np.linalg.norm(b - a):
            builder.add_fan(sole if np.cross(sole[1] - sole[0], sole[2] - sole[0])[1] < 0 else sole[::-1], leaf)
        for end, at, away in ((0, 0, a - b), (len(spots) - 2, 1, b - a)):
            if n == end:
                cap = [feet[at][0], feet[at][1], tops[at]]
                way = np.array([away[0], 0.0, away[1]])
                builder.add_fan(cap if np.cross(cap[1] - cap[0], cap[2] - cap[0]) @ way > 0 else cap[::-1], leaf)


def add_outskirts(builder: MeshBuilder, data: dict, lod: int) -> None:
    steps = GROUND_GRID_STEPS[lod]

    def floor(x: float, z: float) -> float:
        inside = abs(x) <= BED_HALF and -NORTH_JOIN <= z <= BED_HALF
        return max(hill_height(data, x, z), lod_ground_height(data, x, z, steps) if inside else 0.0)

    for i, line in enumerate(GREEN_WALL):
        if lod == 2:
            line = (line[0], line[1], line[3], line[6], line[8], line[9]) if i == 0 else (line[0], (5.05, 5.1), (-5.05, 5.1), line[-1])
        if lod == 2:
            closed_ridge(builder, line, floor, 0.98, 0.5, HEDGE_LEAF)
        else:
            small_ways.leafy_hedge(builder, line, floor, 0.98, 0.5, HEDGE_LEAF, f"bree-green-wall-{i}", lod)
    add_east_gate(builder, data, lod)
    if lod < 2:
        stone = srgb_hex("88837a")
        small_ways.arched_bridge(builder, (BRIDGE[0], 0.0), (BRIDGE[1], 0.0), BRIDGE_HALF, (0.0, hill_height(data, BRIDGE[1], 0.0)), BRIDGE_RISE, 0.16, PARAPET,
                                 srgb_hex("7d766a"), stone, srgb_hex("9d978d"), 14 if lod == 0 else 6, 0, False, 0.13)


def hill_place(bx: float, bz: float) -> tuple[float, float]:
    if bz < -2.3:
        return bx, -0.5 + (-2.3 + 0.5) * 1.45 + (bz + 2.3) * 3.2
    if bz < -0.5:
        return bx, -0.5 + (bz + 0.5) * 1.45
    return bx, bz


def crown_floor_points(crown: dict) -> list[tuple]:
    return [tuple(face[i:i + 3]) for face in crown["small"]["faces"] for i in range(1, len(face), 3) if float(face[i + 1]) < 0.3]


def crown_pose(data: dict, crown: dict) -> tuple[float, float, float]:
    anchor = data["by_id"][crown["rooms"][0]]
    tx = 0.5 * (anchor["x0"] + anchor["x1"])
    tz = 0.5 * (anchor["z0"] + anchor["z1"])
    bx, bz = town_to_bed(data, tx, tz)
    bx, bz = hill_place(bx, bz)
    floors = crown_floor_points(crown)
    by = max([ground_height(data, bx, bz)] + [ground_height(data, bx + x * data["scale"], bz + z * data["scale"]) for x, _, z in floors])
    return bx, by + 0.03, bz


def add_ring_wall(builder: MeshBuilder, data: dict, coarse: bool) -> None:
    ring = data["ring"]
    if not ring:
        return
    scale = data["scale"]
    mat_doc = data["materials"]
    lanes = [spot for line in (WEST_ROAD, EAST_ROAD) for spot in small_ways.curved(line, 0.1)]
    for run in ring.get("runs", []):
        pts = run.get("points", [])
        if len(pts) < 2:
            continue
        paint = run.get("paint", ["stone", ""])
        col = unblued(mat_doc, mean_tone(mat_doc, str(paint[0]), str(paint[1])))
        thick = max(float(run.get("thick", 1.6)) * scale * 0.5, 0.04)
        height = float(run.get("height", 5.0)) * scale * STEEP
        for a, b in pairwise(pts):
            ax, az = town_to_bed(data, float(a[0]), float(a[1]))
            bx, bz = town_to_bed(data, float(b[0]), float(b[1]))
            if max(abs(ax), abs(az)) > data["inner_half"] + 0.1 and max(abs(bx), abs(bz)) > data["inner_half"] + 0.1:
                continue
            dx, dz = bx - ax, bz - az
            seg = math.hypot(dx, dz)
            if seg < 1e-4:
                continue
            nx, nz = -dz / seg * thick, dx / seg * thick
            sub = max(1, int(math.ceil(seg / (0.4 if coarse else 0.2))))
            for k in range(sub):
                t0, t1 = k / sub, (k + 1) / sub
                sax, saz = ax + dx * t0, az + dz * t0
                sbx, sbz = ax + dx * t1, az + dz * t1
                if any(math.hypot(x - (sax + sbx) / 2, z - (saz + sbz) / 2) < half + math.hypot(sbx - sax, sbz - saz) / 2 for x, z, half in lanes):
                    continue
                ya = ground_height(data, sax, saz)
                yb = ground_height(data, sbx, sbz)
                y0a = max(0.0, ya - 0.22)
                y0b = max(0.0, yb - 0.22)
                y1a = ya + height
                y1b = yb + height
                p0 = np.array([sax - nx, y0a, saz - nz])
                p1 = np.array([sbx - nx, y0b, sbz - nz])
                p2 = np.array([sbx + nx, y0b, sbz + nz])
                p3 = np.array([sax + nx, y0a, saz + nz])
                q0 = np.array([sax - nx, y1a, saz - nz])
                q1 = np.array([sbx - nx, y1b, sbz - nz])
                q2 = np.array([sbx + nx, y1b, sbz + nz])
                q3 = np.array([sax + nx, y1a, saz + nz])
                builder.add_fan([q0, q3, q2, q1], col)
                builder.add_fan([p1, p0, q0, q1], col)
                builder.add_fan([p3, p2, q2, q3], col)
                if not coarse:
                    if k == 0:
                        builder.add_fan([p0, p3, q3, q0], col)
                    if k == sub - 1:
                        builder.add_fan([p2, p1, q1, q2], col)


def add_houses_lod0(builder: MeshBuilder, data: dict, min_area: float) -> None:
    scale = data["scale"]
    mat_doc = data["materials"]
    for anchor, crown in data["crowns"].items():
        bx, by, bz = crown_pose(data, crown)
        s = crown_summary(data, anchor, crown)
        foot_y = s["y0"]
        floor_points = crown_floor_points(crown)
        if by - foot_y > 0.04 and floor_points:
            wall_x = [bx + p[0] * scale for p in floor_points]
            wall_z = [bz + p[2] * scale for p in floor_points]
            builder.add_box(min(wall_x), foot_y, min(wall_z), max(wall_x), by, max(wall_z), np.array([0.46, 0.44, 0.40]))
        small = crown["small"]
        shade = 1.0 + anchor_shade(anchor) * 1.6
        tones = []
        for paint in small["paints"]:
            t = unblued(mat_doc, mean_tone(mat_doc, str(paint[0]), str(paint[1])))
            tones.append(from_linear(to_linear(t) * shade))
        for face in small["faces"]:
            tone = tones[int(face[0])]
            corners = []
            for k in range(1, len(face), 3):
                px = bx + float(face[k]) * scale
                py = max(0.0, by + float(face[k + 1]) * scale * STEEP - 0.02)
                pz = bz + float(face[k + 2]) * scale
                corners.append(np.array([px, py, pz], dtype=np.float64))
            if len(corners) < 3:
                continue
            area = 0.0
            for i in range(1, len(corners) - 1):
                area += 0.5 * float(np.linalg.norm(np.cross(corners[i] - corners[0], corners[i + 1] - corners[0])))
            dome = crown.get("dome")
            cap = dome and small["paints"][int(face[0])] == [dome["material"], dome["colour"]]
            if area < min_area and not cap:
                continue
            builder.add_fan(corners, tone)


def crown_summary(data: dict, anchor: str, crown: dict) -> dict:
    scale = data["scale"]
    mat_doc = data["materials"]
    bx, by, bz = crown_pose(data, crown)
    small = crown["small"]
    shade = 1.0 + anchor_shade(anchor) * 1.6
    tones = []
    for paint in small["paints"]:
        t = unblued(mat_doc, mean_tone(mat_doc, str(paint[0]), str(paint[1])))
        tones.append(from_linear(to_linear(t) * shade))
    xs, ys, zs = [], [], []
    wall_cols, roof_cols = [], []
    for face in small["faces"]:
        pidx = int(face[0])
        kind = str(small["paints"][pidx][0])
        tone = tones[pidx]
        for k in range(1, len(face), 3):
            px = bx + float(face[k]) * scale
            py = max(0.0, by + float(face[k + 1]) * scale * STEEP - 0.02)
            pz = bz + float(face[k + 2]) * scale
            xs.append(px)
            ys.append(py)
            zs.append(pz)
        if kind in ("thatch", "thatch_comb", "slate", "shingle", "tile", "roof"):
            roof_cols.append(tone)
        elif kind in ("plaster", "stone", "timber", "oak", "rubble"):
            wall_cols.append(tone)
    wall_col = np.mean(wall_cols, axis=0) if wall_cols else tones[0]
    roof_col = np.mean(roof_cols, axis=0) if roof_cols else wall_col * 0.8
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    min_g = min(
        by,
        ground_height(data, x0, z0),
        ground_height(data, x1, z0),
        ground_height(data, x0, z1),
        ground_height(data, x1, z1),
    )
    pad_sink = 0.10
    y0 = max(0.0, min_g - pad_sink)
    ymax = max(ys) if ys else by + 0.5
    yeave = by + max(ymax - by, 0.2) * 0.55
    summary = {
        "x0": x0,
        "x1": x1,
        "z0": z0,
        "z1": z1,
        "y0": y0,
        "yeave": yeave,
        "yridge": ymax,
        "wall": wall_col,
        "roof": roof_col,
    }
    if spire := crown.get("spire"):
        summary["spire"] = {name: by + height * scale * STEEP - 0.02 for name, height in spire.items()}
    if dome := crown.get("dome"):
        dx0, dz0, dx1, dz1 = dome["bounds"]
        summary["dome"] = {"bounds": [bx + dx0 * scale, bz + dz0 * scale, bx + dx1 * scale, bz + dz1 * scale],
                           "spring": by + dome["spring"] * scale * STEEP - 0.02,
                           "rise": dome["rise"] * scale * STEEP}
        tone = unblued(mat_doc, mean_tone(mat_doc, dome["material"], dome["colour"]))
        summary["roof"] = from_linear(to_linear(tone) * shade)
    return summary


def add_dome_house(builder: MeshBuilder, summary: dict, steps: int) -> None:
    dome = summary["dome"]
    x0, z0, x1, z1 = dome["bounds"]
    spring = dome["spring"]
    builder.add_box(x0, summary["y0"], z0, x1, spring, z1, summary["wall"], summary["roof"])
    points, faces = dome_grid(dome["bounds"], spring, dome["rise"], steps)
    for face in faces:
        builder.add_fan([np.array(points[i]) for i in face], summary["roof"])



def add_spire(builder: MeshBuilder, summary: dict, far: bool) -> None:
    x0, x1, z0, z1 = (summary[k] for k in ("x0", "x1", "z0", "z1"))
    shape = summary["spire"]
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    builder.add_box(x0, summary["y0"], z0, x1, shape["spring"], z1, summary["wall"], summary["roof"])

    def rim(at: str, span: float) -> list:
        return [np.array([cx + dx * (x1 - x0) * span, shape[at], cz + dz * (z1 - z0) * span])
                for dx, dz in [(-1, -1), (-1, 1), (1, 1), (1, -1)]]

    edge = rim("spring", 0.5)
    if not far:
        for at, span, tone in [("shoulder", 0.19, "roof"), ("lantern", 0.19, "wall")]:
            upper = rim(at, span)
            for i in range(4):
                builder.add_fan([edge[i - 1], edge[i], upper[i], upper[i - 1]], summary[tone])
            edge = upper
    for i in range(4):
        builder.add_fan([edge[i - 1], edge[i], np.array([cx, shape["tip"], cz])], summary["roof"])


def add_houses_lod1(builder: MeshBuilder, data: dict) -> None:
    for anchor, crown in data["crowns"].items():
        s = crown_summary(data, anchor, crown)
        if "spire" in s:
            add_spire(builder, s, False)
        elif "dome" in s:
            add_dome_house(builder, s, 4)
        else:
            builder.add_gable_house(s["x0"], s["y0"], s["z0"], s["x1"], s["yeave"], s["yridge"], s["z1"], s["wall"], s["roof"])


def add_houses_lod2(builder: MeshBuilder, data: dict) -> None:
    bins: dict[tuple[int, int], list[dict]] = {}
    for anchor, crown in data["crowns"].items():
        s = crown_summary(data, anchor, crown)
        if "spire" in s:
            add_spire(builder, s, True)
            continue
        if "dome" in s:
            add_dome_house(builder, s, 2)
            continue
        cx = 0.5 * (s["x0"] + s["x1"])
        cz = 0.5 * (s["z0"] + s["z1"])
        key = (int(math.floor((cx + 5.0) / 2.6)), int(math.floor((cz + 5.0) / 2.6)))
        bins.setdefault(key, []).append(s)
    boxes = [{
        "x0": min(s["x0"] for s in items), "x1": max(s["x1"] for s in items),
        "z0": min(s["z0"] for s in items), "z1": max(s["z1"] for s in items),
        "y0": min(s["y0"] for s in items), "yridge": max(s["yridge"] for s in items),
        "wall": np.mean([s["wall"] for s in items], axis=0), "roof": np.mean([s["roof"] for s in items], axis=0),
    } for items in bins.values()]
    for box in shown_boxes(boxes):
        builder.add_box(box["x0"], box["y0"], box["z0"], box["x1"], box["yridge"], box["z1"], box["wall"], box["roof"])


def inside_others(box: dict, others: list[dict]) -> bool:
    bare = [(box["x0"], box["z0"], box["x1"], box["z1"])]
    for other in others:
        if other["yridge"] < box["yridge"] or other["y0"] > box["y0"] + LOD2_HIDDEN_SLACK:
            continue
        x0, z0 = other["x0"] - LOD2_HIDDEN_SLACK, other["z0"] - LOD2_HIDDEN_SLACK
        x1, z1 = other["x1"] + LOD2_HIDDEN_SLACK, other["z1"] + LOD2_HIDDEN_SLACK
        left = []
        for a, b, c, d in bare:
            if x0 >= c or x1 <= a or z0 >= d or z1 <= b:
                left.append((a, b, c, d))
                continue
            left += [piece for piece in ((a, b, x0, d), (x1, b, c, d), (max(a, x0), b, min(c, x1), z0), (max(a, x0), z1, min(c, x1), d))
                     if piece[0] < piece[2] and piece[1] < piece[3]]
        bare = left
    return not bare


def shown_boxes(boxes: list[dict]) -> list[dict]:
    shown = list(boxes)
    for box in sorted(boxes, key=lambda each: (each["x1"] - each["x0"]) * (each["z1"] - each["z0"])):
        rest = [other for other in shown if other is not box]
        if inside_others(box, rest):
            shown = rest
    return shown


def lod_ground_height(data: dict, x: float, z: float, steps: int) -> float:
    x0, x1 = -BED_HALF, BED_HALF
    z0, z1 = -NORTH_JOIN, BED_HALF
    fx = max(0.0, min(steps - 1e-9, (x - x0) / (x1 - x0) * steps))
    fz = max(0.0, min(steps - 1e-9, (z - z0) / (z1 - z0) * steps))
    i, j = int(fx), int(fz)
    u, v = fx - i, fz - j
    dx, dz = (x1 - x0) / steps, (z1 - z0) / steps
    gx0, gx1 = x0 + i * dx, x0 + (i + 1) * dx
    gz0, gz1 = z0 + j * dz, z0 + (j + 1) * dz
    h00 = ground_height(data, gx0, gz0)
    h10 = ground_height(data, gx1, gz0)
    h01 = ground_height(data, gx0, gz1)
    h11 = ground_height(data, gx1, gz1)
    if u + v >= 1.0:
        return h11 + (1.0 - u) * (h01 - h11) + (1.0 - v) * (h10 - h11)
    return h00 + u * (h10 - h00) + v * (h01 - h00)


def add_landmarks(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 2:
        return
    steps = GROUND_GRID_STEPS[lod]
    by_id = data["by_id"]
    scale = data["scale"]
    vscale = scale * STEEP
    oak = srgb_hex("6b4b30")
    shingle = srgb_hex("4e463e")
    stone = srgb_hex("88837a")
    stone_hi = srgb_hex("9d978d")
    straw = srgb_hex("c9a85c")
    red_t = srgb_hex("b82b24")

    def room_bed(rid: str) -> tuple[float, float] | None:
        p = by_id.get(rid)
        if not p:
            return None
        bx, bz = town_to_bed(data, 0.5 * (p["x0"] + p["x1"]), 0.5 * (p["z0"] + p["z1"]))
        return hill_place(bx, bz)

    def foot_span(x0: float, z0: float, x1: float, z1: float) -> tuple[float, float]:
        xm, zm = 0.5 * (x0 + x1), 0.5 * (z0 + z1)
        pts = ((x0, z0), (x1, z0), (x0, z1), (x1, z1), (xm, zm), (xm, z0), (xm, z1), (x0, zm), (x1, zm))
        hs = [lod_ground_height(data, px, pz, steps) for px, pz in pts]
        return max(0.0, min(hs) - 0.05), max(hs)

    if pos := room_bed("117667"):
        bx, bz = pos
        az = bz + 7.0 * scale
        span = 2.85 * scale
        pw = 0.42 * scale
        pd = 0.55 * scale
        pier_h = 3.6 * vscale
        cap_h = 1.8 * vscale
        _, top_base = foot_span(bx - span - pw, az - pd, bx + span + pw, az + pd)
        header_y0 = top_base + 3.2 * vscale
        for sx in (-span, span):
            px0, px1 = bx + sx - pw, bx + sx + pw
            y0, _ = foot_span(px0, az - pd, px1, az + pd)
            builder.add_box(px0, y0, az - pd, px1, top_base + pier_h, az + pd, oak, shingle)
        builder.add_box(bx - 3.38 * scale, header_y0, az - pd * 1.1, bx + 3.38 * scale, header_y0 + cap_h, az + pd * 1.1, oak, shingle)

    if pos := room_bed("117618"):
        bx, bz = pos
        wz = bz + 2.2 * scale
        t = 0.55 * scale
        ex0, ex1 = bx + 3.3 * scale, bx + 7.1 * scale
        ey0, ey_hi = foot_span(ex0, wz - t, ex1, wz + t)
        builder.add_box(ex0, ey0, wz - t, ex1, ey_hi + 3.45 * vscale, wz + t, stone, stone_hi)
        wx0, wx1 = bx - 7.1 * scale, bx - 3.3 * scale
        wy0, wy_hi = foot_span(wx0, wz - t, wx1, wz + t)
        builder.add_box(wx0, wy0, wz - t, wx1, wy_hi + 2.25 * vscale, wz + t, stone, stone_hi)

    if lod != 0:
        return

    if pos := room_bed("117616"):
        bx, bz = pos
        tx = bx + 6.25 * scale
        for offset in (-4.375, -2.625, -0.875, 0.875, 2.625, 4.375):
            tz = bz + offset * scale
            w = 0.18 * scale
            y0, high = foot_span(tx - w, tz - w, tx + w, tz + w)
            cy = high + 1.16 * vscale
            builder.add_box(tx - w * 0.6, y0, tz - w, tx + w * 0.6, cy, tz + w, oak)
            rings = []
            for x, radius in ((tx - w, 0.34), (tx - w, 0.62), (tx + w, 0.62)):
                rings.append([np.array([x, cy + radius * vscale * math.cos(a), tz - radius * scale * math.sin(a)])
                              for a in (i * math.tau / 8 for i in range(8))])
            centre, front, back = rings
            builder.add_fan(centre, red_t)
            builder.add_fan(back[::-1], straw)
            for i in range(8):
                j = (i + 1) % 8
                builder.add_fan([centre[i], front[i], front[j], centre[j]], straw)
                builder.add_fan([front[i], back[i], back[j], front[j]], straw)


def build_lod0(data: dict) -> MeshBuilder:
    for min_area in (0.0005, 0.001, 0.0015, 0.002, 0.0025, 0.003, 0.0035, 0.004, 0.005, 0.006, 0.008, 0.015):
        b = MeshBuilder()
        add_ground(b, data, GROUND_GRID_STEPS[0])
        add_roads(b, data, 0)
        add_dike(b, data)
        b.close_ground()
        add_outskirts(b, data, 0)
        add_ring_wall(b, data, coarse=False)
        add_houses_lod0(b, data, min_area)
        add_landmarks(b, data, 0)
        if b.tri_count() <= LOD0_LIMIT:
            return b
    return b


def build_lod1(data: dict) -> MeshBuilder:
    b = MeshBuilder()
    add_ground(b, data, GROUND_GRID_STEPS[1])
    add_roads(b, data, 1)
    add_dike(b, data)
    b.close_ground()
    add_outskirts(b, data, 1)
    add_ring_wall(b, data, coarse=True)
    add_houses_lod1(b, data)
    add_landmarks(b, data, 1)
    return b


def build_lod2(data: dict) -> MeshBuilder:
    b = MeshBuilder()
    add_ground(b, data, GROUND_GRID_STEPS[2])
    add_roads(b, data, 2)
    b.close_ground()
    add_outskirts(b, data, 2)
    add_houses_lod2(b, data)
    return b


def model_extras(data: dict, grow: float, world_hash: str) -> dict:
    return {"bree_small_fingerprint": input_fingerprint(grow), "world_fingerprint": world_hash, "grow": grow, "crowns": len(data["crowns"])}


def world_geometry_proof(data: dict, meshes: list[MeshBuilder]) -> str:
    seam_error = 0.0
    for mesh, near in zip(meshes, (0.02, 0.02, 0.03), strict=True):
        spots = np.asarray(mesh.verts[:mesh.laid])
        seam = [(x, y, z) for x, y, z in spots if abs(town_keep(-x, -z)) < near]
        if not any(z > BED_HALF for _, _, z in seam):
            raise ValueError("a terrain LOD is missing Bree's northern join")
        seam_error = max(seam_error, max(abs(y - hill_height(data, -x, -z)) for x, y, z in seam))
    if seam_error > 0.02:
        raise ValueError(f"the town's edge leaves the land by {seam_error:.5f} units")

    north = []
    clearance = 0.0
    for anchor, crown in data["crowns"].items():
        bx, by, bz = crown_pose(data, crown)
        floor_points = crown_floor_points(crown)
        if not floor_points:
            raise ValueError(f"crown {anchor} has no floor samples")
        samples = [ground_height(data, bx, bz)] + [ground_height(data, bx + x * data["scale"], bz + z * data["scale"]) for x, _, z in floor_points]
        summary = crown_summary(data, anchor, crown)
        gap = by - max(samples)
        if gap < -1e-5 or gap > 0.031 or summary["y0"] > min(samples) + 1e-5:
            raise ValueError(f"crown {anchor} misses its sampled footing (upper clearance {gap:.4f}, footing {summary['y0']:.4f}, ground {min(samples):.4f})")
        clearance = max(clearance, gap)
        if bz < -BED_HALF:
            north.append(by)
    if not north:
        raise ValueError("no crowns climb Bree's northern hill")
    return (f"edge max error {seam_error:.5f} units; {len(data['crowns'])} crown footings checked, "
            f"max floor clearance {clearance:.3f}; {len(north)} northern crowns at {min(north):.3f}..{max(north):.3f} above the road")


def check_existing(out_dir: Path, name: str, grow: float, world_dir: Path | None = None) -> int:
    expected = input_fingerprint(grow)
    try:
        source_world = world_fingerprint(world_dir) if world_dir is not None else None
        targets = [out_dir / f"{name}{suffix}.glb" for suffix in ("", "_LOD1", "_LOD2")]
        saved = []
        model_world = None
        for target in targets:
            raw = target.read_bytes()
            jlen = struct.unpack_from("<I", raw, 12)[0]
            doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
            extras = doc.get("asset", {}).get("extras", {})
            found = extras.get("bree_small_fingerprint", "")
            if found != expected:
                raise ValueError(f"{target} fingerprint {found[:12]} != current {expected[:12]}")
            found_world = extras.get("world_fingerprint", "")
            if not found_world:
                raise ValueError(f"{target} is missing the source world fingerprint")
            if model_world is not None and found_world != model_world:
                raise ValueError(f"{target} world fingerprint {found_world[:12]} != other model {model_world[:12]}")
            model_world = found_world
            if source_world is not None and found_world != source_world:
                raise ValueError(f"{target} world fingerprint {found_world[:12]} != supplied world {source_world[:12]}")
            saved.append(raw)
        if source_world is not None:
            data = load_bree_data(world_dir, grow)
            extras = model_extras(data, grow, source_world)
            meshes = [build_lod0(data), build_lod1(data), build_lod2(data)]
            for target, mesh, raw in zip(targets, meshes, saved, strict=True):
                reproduced, _ = glb_bytes(target.stem, mesh, extras)
                if reproduced != raw:
                    raise ValueError(f"{target} does not reproduce from the supplied world")
            print(f"OK: all three models reproduce from the supplied world ({source_world[:12]}); {world_geometry_proof(data, meshes)}")
    except (OSError, ValueError, KeyError, struct.error) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    print(f"OK: {out_dir / name}.glb (+ LOD1/LOD2) matches current town inputs ({expected[:12]})")
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", help="source world directory (optional with --check)")
    ap.add_argument("--out", default="assets/house_parts/small_towns")
    ap.add_argument("--name", default="bree")
    ap.add_argument("--grow", type=float, default=1.5)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    if args.check:
        return check_existing(out_dir, args.name, args.grow, ROOT / args.world if args.world is not None else None)

    world_dir = ROOT / (args.world or "data/world")
    data = load_bree_data(world_dir, args.grow)
    extras = model_extras(data, args.grow, world_fingerprint(world_dir))

    lod0 = build_lod0(data)
    lod1 = build_lod1(data)
    lod2 = build_lod2(data)

    r0 = write_glb(out_dir / f"{args.name}.glb", lod0, extras)
    r1 = write_glb(out_dir / f"{args.name}_LOD1.glb", lod1, extras)
    r2 = write_glb(out_dir / f"{args.name}_LOD2.glb", lod2, extras)

    print(
        f"{args.name} (grow={args.grow}, crowns={len(data['crowns'])}): "
        f"LOD0={r0['tris']} tris, LOD1={r1['tris']} tris, LOD2={r2['tris']} tris, "
        f"size={[round(r0['max'][i] - r0['min'][i], 3) for i in range(3)]}, "
        f"min_y={r0['min'][1]:.4f}"
    )
    if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
        print("FAIL: triangle budget exceeded", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
