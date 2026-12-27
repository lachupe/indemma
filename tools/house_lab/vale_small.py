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
from collections import Counter
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.shared import grid, map_seed
from bake.side_pieces import frame_land
from tools.house_lab import log_houses

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
RISE = 3.2
LIFT = 0.04
BED_HALF = 7.5
INNER_HALF = 4.25
RIM_INNER = BED_HALF - 1.95
RIM_OUTER = BED_HALF - 0.1
SLOPE_FADE_IN = BED_HALF - 1.15
SLOPE_FADE_OUT = BED_HALF - 0.05
LAND_GAIN = 1.05
VALE_CELL = (499, -75)
PLOTS = ROOT / "data/house_kit/plots"
LANDMARK_PIECES = {"vale_bear_cage", "vale_fountain_basin", "made_statue_bear", "vale_training_ring",
                   "vale_archery_butts", "vale_washing_line", "vale_flower_bed"}
IRON = np.array([.25, .26, .24])
GRANITE = np.array([.62, .60, .57])
BEAR_STONE = np.array([.33, .34, .36])
WATER = np.array([.22, .42, .46])
ELM = np.array([.35, .29, .22])
FOLIAGE = np.array([.39, .48, .25])
DRY_EARTH = np.array([0.46, 0.41, 0.32], dtype=np.float64)
LANE_DIRT = np.array([0.54, 0.47, 0.37], dtype=np.float64)
PALISADE_WOOD = np.array([0.42, 0.34, 0.24], dtype=np.float64)
WATCH_PLATFORM = np.array([0.52, 0.43, 0.32], dtype=np.float64)
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300
GROUND_STEPS = (24, 14, 6)


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(edge1 - edge0, 1e-9)))
    return t * t * (3.0 - 2.0 * t)


def hash2(x: float, z: float) -> float:
    s = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return s - math.floor(s)


def input_fingerprint() -> str:
    h = hashlib.sha256()
    h.update(b"vale-small-v2\n")
    for rel in ("data/vocab/ground_colours.json",):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    h.update(Path(__file__).read_bytes().replace(b"\r\n", b"\n"))
    h.update(json.dumps(log_houses.table(), sort_keys=True).encode())
    h.update(json.dumps(landmark_sources(), sort_keys=True).encode())
    for path in sorted(PLOTS.glob("*-beorning-*.json")):
        h.update(path.name.encode())
        h.update(path.read_bytes())
    return h.hexdigest()


def landmark_sources() -> dict:
    readings = json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]
    models = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
    fences = json.loads((ROOT / "data/house_kit/street_fences.json").read_text())
    seed = {room.key: room for room in map_seed.read_cached(ROOT / "data/map").rooms}
    landmarks = {}
    for key, entry in readings.items():
        hand = entry.get("hand", [])
        found = [h for h in hand if set(h.get("pieces", ())) & LANDMARK_PIECES]
        if not found or key not in seed:
            continue
        if any("vale_bear_cage" in h["pieces"] for h in found):
            found.extend(h for h in hand if h.get("pieces") == ["rustic_barrel"])
        landmarks[str(seed[key].id)] = found
    watchtower = next(room for room in seed.values() if room.first("name") == "Watchtower"
                      and "camouflaged vantage" in room.first("description", ""))
    relevant_fences = {k: v for k, v in fences.items()
                       if any(face.split(":")[0] in landmarks for face in k.split("|"))}
    dimensions = {piece: {axis: models[piece][axis] for axis in ("width", "depth", "height")}
                  for piece in LANDMARK_PIECES | {"rustic_barrel"}}
    return {"landmarks": landmarks, "fences": relevant_fences, "dimensions": dimensions,
            "watchtower": str(watchtower.id),
            "watchtower_ground": next(exit.to[0] for exit in watchtower.exits if exit.dir == "down")}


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
    entry = hdr["frames"]["space:homestead-road"]
    per = int(hdr["per"])
    wide = int(entry["wide"]) * per
    deep = int(entry["deep"]) * per
    count = int(entry["count"])
    offset = int(entry["offset"])
    heights = np.frombuffer(body, dtype="<i2", count=count, offset=offset).astype(np.float64).reshape(deep, wide) / 100.0
    cover = np.frombuffer(body, dtype=np.uint8, count=count, offset=int(entry["cover_offset"])).reshape(deep, wide)
    return {
        "west": float(entry["west"]),
        "north": float(entry["north"]),
        "wide": wide,
        "deep": deep,
        "per": per,
        "heights": heights,
        "cover": cover,
    }


def load_world_ground(world_dir: Path) -> dict:
    wj = json.loads((world_dir / "world.json").read_text(encoding="utf-8"))
    box = wj["box"]
    g = wj["ground"]
    raw = zlib.decompress((world_dir / g["file"]).read_bytes())
    arr = np.frombuffer(raw, dtype=np.uint8).reshape(int(g["height"]), int(g["width"]), 3).astype(np.float64) / 255.0
    return {
        "west": float(box["west"]),
        "north": float(box["north"]),
        "tpr": float(g["texels_per_room"]),
        "rgb": arr,
    }


def sample_world_ground(wg: dict, cell_x: float, cell_y: float) -> np.ndarray:
    h, w, _ = wg["rgb"].shape
    u = (cell_x - wg["west"]) * wg["tpr"]
    v = (wg["north"] - cell_y) * wg["tpr"]
    i0 = max(0, min(w - 2, int(math.floor(u))))
    j0 = max(0, min(h - 2, int(math.floor(v))))
    fx = max(0.0, min(1.0, u - i0))
    fy = max(0.0, min(1.0, v - j0))
    c00 = wg["rgb"][j0, i0]
    c10 = wg["rgb"][j0, i0 + 1]
    c01 = wg["rgb"][j0 + 1, i0]
    c11 = wg["rgb"][j0 + 1, i0 + 1]
    return (c00 * (1.0 - fx) + c10 * fx) * (1.0 - fy) + (c01 * (1.0 - fx) + c11 * fx) * fy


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

    def add_tri(self, p0: np.ndarray, p1: np.ndarray, p2: np.ndarray, c0: np.ndarray, c1: np.ndarray | None = None, c2: np.ndarray | None = None, n0: np.ndarray | None = None, n1: np.ndarray | None = None, n2: np.ndarray | None = None) -> None:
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

    def add_box(self, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall_col: np.ndarray, top_col: np.ndarray | None = None) -> None:
        tc = wall_col if top_col is None else top_col
        p000 = np.array([x0, y0, z0])
        p100 = np.array([x1, y0, z0])
        p101 = np.array([x1, y0, z1])
        p001 = np.array([x0, y0, z1])
        p010 = np.array([x0, y1, z0])
        p110 = np.array([x1, y1, z0])
        p111 = np.array([x1, y1, z1])
        p011 = np.array([x0, y1, z1])
        self.add_fan([p010, p011, p111, p110], tc)
        self.add_fan([p001, p101, p111, p011], wall_col)
        self.add_fan([p100, p000, p010, p110], wall_col)
        self.add_fan([p000, p001, p011, p010], wall_col)
        self.add_fan([p101, p100, p110, p111], wall_col)

def write_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    pos = np.asarray(builder.verts, dtype="<f4")
    nrm = np.asarray(builder.norms, dtype="<f4")
    col = np.asarray(builder.cols, dtype="<f4")
    idx = np.asarray(builder.indices, dtype="<u4")
    pmin = pos.min(axis=0).tolist()
    pmax = pos.max(axis=0).tolist()
    chunks = [pos.tobytes(), nrm.tobytes(), col.tobytes(), idx.tobytes()]
    views, offsets = [], []
    cur = 0
    for chunk in chunks:
        pad = (4 - (cur % 4)) % 4
        cur += pad
        offsets.append(cur)
        views.append({"buffer": 0, "byteOffset": cur, "byteLength": len(chunk)})
        cur += len(chunk)
    bin_buf = bytearray(cur)
    for off, chunk in zip(offsets, chunks, strict=True):
        bin_buf[off:off + len(chunk)] = chunk
    while len(bin_buf) % 4:
        bin_buf.append(0)
    gltf = {
        "asset": {"version": "2.0", "generator": "indemma-vale-small", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "materials": [{
            "name": "ValeSmall",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.94,
            },
        }],
        "meshes": [{
            "name": path.stem,
            "primitives": [{
                "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
                "indices": 3,
                "material": 0,
            }],
        }],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": pmin, "max": pmax},
            {"bufferView": 1, "componentType": 5126, "count": len(nrm), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(col), "type": "VEC4"},
            {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
        ],
        "bufferViews": views,
        "buffers": [{"byteLength": len(bin_buf)}],
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "
    total = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total)
    jchunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    bchunk = struct.pack("<II", len(bin_buf), 0x004E4942) + bytes(bin_buf)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + jchunk + bchunk)
    return {"tris": len(idx) // 3, "min": pmin, "max": pmax}


def ground_below_watchtower(fl: dict, rows: dict, tower_id: str, ground_id: str) -> None:
    tower, ground = list(rows[tower_id]), rows[ground_id]
    if ground[4] != 0 or tower[4] <= ground[4] or fl["per"] != frame_land.PER:
        raise ValueError("Ingrove watchtower does not lead down to ground level")
    ground_rows = {rid: row for rid, row in rows.items() if row[4] == 0}
    tower[4], tower[5] = ground[4], ground[5]
    ground_rows[tower_id] = tower
    land = frame_land.make(ground_rows)
    fl["heights"] = land.at_points(int(fl["west"]), int(fl["north"]), fl["heights"].shape).astype(np.float64)


def load_vale_data(world_dir: Path) -> dict:
    edges = json.loads(gzip.decompress((world_dir / "edges.json.gz").read_bytes()))
    rows = edges["frames"]["space:homestead-road"]["rooms"]
    ground_colours = json.loads((ROOT / "data/vocab/ground_colours.json").read_text(encoding="utf-8"))["colours"]
    fl = load_frame_land(world_dir)
    wg = load_world_ground(world_dir)

    s0 = {rid: r for rid, r in rows.items() if r[4] == 0}
    bx0 = min(float(r[0]) * CELL for r in s0.values())
    bx1 = max(float(r[0] + r[2]) * CELL for r in s0.values())
    bz0 = min(-float(r[1] + r[3]) * CELL for r in s0.values())
    bz1 = max(-float(r[1]) * CELL for r in s0.values())
    scale = min((2.0 * INNER_HALF) / max(bx1 - bx0, 1.0), (2.0 * INNER_HALF) / max(bz1 - bz0, 1.0))
    cx = 0.5 * (bx0 + bx1)
    cz = 0.5 * (bz0 + bz1)
    base_floor = min(float(r[5]) for r in s0.values())

    houses = []
    roofed = {rid for rid, row in s0.items() if row[8] == "roofed"}
    authored = {rid.strip(): row for row in log_houses.table()["houses"].values() for rid in row["rooms"].split(",")}
    for plot in edges["plots"]:
        group = [rid for rid in plot["rooms"] if rid in roofed]
        if not group:
            continue
        roof = json.loads((PLOTS / (plot["design"] + ".json")).read_text())
        rows_on_plot = [s0[rid] for rid in group]
        x0, x1 = min(r[0] for r in rows_on_plot), max(r[0] + r[2] for r in rows_on_plot)
        z0, z1 = min(-r[1] - r[3] for r in rows_on_plot), max(-r[1] for r in rows_on_plot)
        if abs((x1 - x0) * (z1 - z0) - sum(r[2] * r[3] for r in rows_on_plot)) > 1e-5:
            raise ValueError(f"nonrectangular miniature house {group}")
        gables = [p for p in roof["placements"] if p["part"] == "gable"]
        thatch = next(p for p in roof["placements"] if p["material"] == "home_thatch" and p["layer"] == "roof")
        colours = Counter(p["colour"] for p in roof["placements"] if p.get("colour") and p.get("role") == "exterior" and p.get("material") == "home_log")
        wall = colours.most_common(1)[0][0] if colours else "d0ab80"
        eave = sum(p["origin"][1] - p["size"][1] / 2 for p in gables) / len(gables)
        ridge = max(p["origin"][1] + p["size"][1] / 2 for p in gables)
        look = authored[group[0]]
        chimney = next((p for p in roof["placements"] if p["part"] == "chimney_cap"), None)
        anchor = s0[group[0]]
        houses.append({"id": group[0], "rooms": group, "design": plot["design"], "name": look["name"],
                       "rect": (x0 * CELL, z0 * CELL, x1 * CELL, z1 * CELL), "eave": eave, "ridge": ridge,
                       "axis": look["axis"], "ends": look["ends"], "wall_colour": wall,
                       "roof_colour": thatch.get("colour") or "d6d2c4", "chimney": chimney,
                       "anchor": ((anchor[0] + anchor[2] / 2) * CELL, -(anchor[1] + anchor[3] / 2) * CELL),
                       "storeys": 1 + max(rows[rid][4] for rid in map(str.strip, look["rooms"].split(",")) if rid in rows)})
    if {rid for h in houses for rid in h["rooms"]} != roofed:
        raise ValueError("a roofed Ingrove room has no fitted miniature house")
    source = landmark_sources()
    landmarks = []
    for rid, hand in source["landmarks"].items():
        if rid not in rows:
            continue
        row = rows[rid]
        centre = ((row[0] + row[2] / 2) * CELL, -(row[1] + row[3] / 2) * CELL)
        rect = (row[0] * CELL, -(row[1] + row[3]) * CELL, (row[0] + row[2]) * CELL, -row[1] * CELL)
        for item in hand:
            piece = item["pieces"][0]
            dimensions = source["dimensions"][piece]
            factor = item["height"] / dimensions["height"]
            east, north = item.get("at", [0.0, 0.0])
            landmarks.append({"room": rid, "piece": piece, "centre": (centre[0] + east, centre[1] - north),
                              "rect": rect, "size": (dimensions["width"] * factor, dimensions["depth"] * factor, item["height"]),
                              "turn": item["facing"], "anchor": item["anchor"]})
    tower = rows[source["watchtower"]]
    ground_below_watchtower(fl, rows, source["watchtower"], source["watchtower_ground"])
    watchtower = {"room": source["watchtower"], "centre": ((tower[0] + tower[2] / 2) * CELL, -(tower[1] + tower[3] / 2) * CELL),
                  "storey": tower[4]}
    cage = next(l for l in landmarks if l["piece"] == "vale_bear_cage")
    open_fence = next(k for k, v in source["fences"].items()
                      if v["height"] == 0 and f"{cage['room']}:east" in k.split("|"))
    cage["closed_sides"] = [edge[f"dir_{face}"] for edge in edges["edges"]
                            if edge["kind"] == "closed" and edge["key"] != open_fence
                            for face in ("a", "b") if edge.get(face) == cage["room"]]

    data = {
        "houses": houses,
        "landmarks": landmarks,
        "watchtower": watchtower,
        "open_fence": open_fence,
        "ground_colours": ground_colours,
        "fl": fl,
        "wg": wg,
        "scale": scale,
        "cx": cx,
        "cz": cz,
        "base_floor": base_floor,
    }
    return with_terrain(data, 0)


def town_to_bed(data: dict, tx: float, tz: float) -> tuple[float, float]:
    return (tx - data["cx"]) * data["scale"], (tz - data["cz"]) * data["scale"]


def source_ground_height(data: dict, bx: float, bz: float) -> float:
    tx = data["cx"] + bx / data["scale"]
    tz = data["cz"] + bz / data["scale"]
    fl_h, _ = sample_frame_land(data["fl"], tx, tz)
    raw = max(0.0, (fl_h - data["base_floor"]) * data["scale"] * RISE + LIFT)
    edge = max(abs(bx), abs(bz))
    fade = 1.0 - smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, edge)
    return max(0.0, raw * fade)


def with_terrain(data: dict, lod: int) -> dict:
    if data.get("terrain_lod") == lod:
        return data
    coords = np.linspace(-BED_HALF, BED_HALF, GROUND_STEPS[lod] + 1)
    heights = np.array([[source_ground_height(data, float(x), float(z)) for x in coords] for z in coords])
    return {**data, "terrain_lod": lod, "terrain_coords": coords, "terrain_heights": heights}


def ground_height(data: dict, bx: float, bz: float) -> float:
    coords = data["terrain_coords"]
    heights = data["terrain_heights"]
    steps = len(coords) - 1
    step = (coords[-1] - coords[0]) / steps
    i = max(0, min(steps - 1, math.floor((bx - coords[0]) / step)))
    j = max(0, min(steps - 1, math.floor((bz - coords[0]) / step)))
    u = float(np.clip((bx - coords[i]) / step, 0.0, 1.0))
    v = float(np.clip((bz - coords[j]) / step, 0.0, 1.0))
    if u + v <= 1:
        return float(heights[j, i] * (1 - u - v) + heights[j, i + 1] * u + heights[j + 1, i] * v)
    return float(heights[j + 1, i + 1] * (u + v - 1) + heights[j + 1, i] * (1 - u) + heights[j, i + 1] * (1 - v))


def ground_range(data: dict, rect: tuple[float, float, float, float]) -> tuple[float, float]:
    x0, z0, x1, z1 = rect
    coords = data["terrain_coords"]
    xs = [x0, x1, *(x for x in coords if x0 < x < x1)]
    zs = [z0, z1, *(z for z in coords if z0 < z < z1)]
    samples = [(x, z) for x in xs for z in zs]
    for x in (x0, x1):
        cell = int(np.searchsorted(coords, x, side="right")) - 1
        cell = min(max(cell, 0), len(coords) - 2)
        off = coords[cell + 1] - x
        samples.extend((x, z + off) for z in coords[:-1] if z0 < z + off < z1)
    for z in (z0, z1):
        cell = int(np.searchsorted(coords, z, side="right")) - 1
        cell = min(max(cell, 0), len(coords) - 2)
        off = coords[cell + 1] - z
        samples.extend((x + off, z) for x in coords[:-1] if x0 < x + off < x1)
    heights = [ground_height(data, x, z) for x, z in samples]
    return min(heights), max(heights)


def ground_colour(data: dict, bx: float, bz: float) -> np.ndarray:
    cell_x = float(VALE_CELL[0]) + bx / CELL
    cell_y = float(VALE_CELL[1]) - bz / CELL
    surround = sample_world_ground(data["wg"], cell_x, cell_y) * LAND_GAIN
    tx = data["cx"] + bx / data["scale"]
    tz = data["cz"] + bz / data["scale"]
    _, layer = sample_frame_land(data["fl"], tx, tz)
    noise = hash2(math.floor(bx * 2.0), math.floor(bz * 2.0))
    field_col = srgb_hex(data["ground_colours"]["FIELD"])
    grass = (field_col * 0.72 + DRY_EARTH * 0.28) * (0.94 + 0.10 * noise) * LAND_GAIN
    inside = (LANE_DIRT * 0.75 + grass * 0.25) if layer in (3, 7) else grass
    edge = max(abs(bx), abs(bz))
    rim_t = smoothstep(RIM_INNER, RIM_OUTER, edge)
    return np.clip(inside * (1.0 - rim_t) + surround * rim_t, 0.0, 1.0)


def add_ground_grid(builder: MeshBuilder, data: dict) -> None:
    coords = data["terrain_coords"]
    hs = data["terrain_heights"]
    n = len(coords)
    steps = n - 1
    cols = np.zeros((n, n, 3), dtype=np.float64)
    for j in range(n):
        for i in range(n):
            cols[j, i] = ground_colour(data, float(coords[i]), float(coords[j]))
    norms = np.zeros((n, n, 3), dtype=np.float64)
    step_w = (2.0 * BED_HALF) / steps
    for j in range(n):
        for i in range(n):
            il, ir = max(0, i - 1), min(n - 1, i + 1)
            ju, jd = max(0, j - 1), min(n - 1, j + 1)
            dx = (hs[j, il] - hs[j, ir]) / max((ir - il) * step_w, 1e-6)
            dz = (hs[ju, i] - hs[jd, i]) / max((jd - ju) * step_w, 1e-6)
            nv = np.array([dx, 1.0, dz], dtype=np.float64)
            norms[j, i] = nv / np.linalg.norm(nv)
    for j in range(steps):
        for i in range(steps):
            p00 = np.array([coords[i], hs[j, i], coords[j]])
            p10 = np.array([coords[i + 1], hs[j, i + 1], coords[j]])
            p01 = np.array([coords[i], hs[j + 1, i], coords[j + 1]])
            p11 = np.array([coords[i + 1], hs[j + 1, i + 1], coords[j + 1]])
            builder.add_tri(p01, p11, p10, cols[j + 1, i], cols[j + 1, i + 1], cols[j, i + 1], norms[j + 1, i], norms[j + 1, i + 1], norms[j, i + 1])
            builder.add_tri(p01, p10, p00, cols[j + 1, i], cols[j, i + 1], cols[j, i], norms[j + 1, i], norms[j, i + 1], norms[j, i])


def add_palisade(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 2:
        return
    r = BED_HALF - 0.12
    t = 0.14
    h = 0.42
    gate = 1.05
    builder.add_box(-r, 0.0, -r, r, h, -r + t, PALISADE_WOOD, PALISADE_WOOD * 1.06)
    builder.add_box(-r, 0.0, r - t, r, h, r, PALISADE_WOOD, PALISADE_WOOD * 1.06)
    builder.add_box(r - t, 0.0, -r, r, h, r, PALISADE_WOOD, PALISADE_WOOD * 1.06)
    builder.add_box(-r, 0.0, -r, -r + t, h, -gate, PALISADE_WOOD, PALISADE_WOOD * 1.06)
    builder.add_box(-r, 0.0, gate, -r + t, h, r, PALISADE_WOOD, PALISADE_WOOD * 1.06)
    builder.add_box(-r - 0.08, 0.0, -gate - 0.22, -r + t + 0.08, h + 0.28, -gate, PALISADE_WOOD * 0.9, PALISADE_WOOD)
    builder.add_box(-r - 0.08, 0.0, gate, -r + t + 0.08, h + 0.28, gate + 0.22, PALISADE_WOOD * 0.9, PALISADE_WOOD)


def upright_scale(data: dict) -> float:
    return data["scale"] * 1.38


def house_geometry(data: dict, house: dict) -> tuple:
    a, b, c, d = house["rect"]
    x0, z0 = town_to_bed(data, a, b)
    x1, z1 = town_to_bed(data, c, d)
    x0, x1, z0, z1 = x0 + .12, x1 - .12, z0 + .12, z1 - .12
    base, by = ground_range(data, (x0, z0, x1, z1))
    vertical = upright_scale(data)
    return x0, z0, x1, z1, max(0.0, base - .02), by + house["eave"] * vertical, by + house["ridge"] * vertical, by


def add_house(builder: MeshBuilder, data: dict, house: dict, lod: int) -> None:
    x0, z0, x1, z1, base, eave, ridge, by = house_geometry(data, house)
    wall = srgb_hex(house["wall_colour"]) * .76
    thatch = srgb_hex(house["roof_colour"]) * .64
    if lod == 2 and house["storeys"] == 1:
        builder.add_box(x0, base, z0, x1, ridge, z1, wall, thatch)
        return
    builder.add_box(x0, base, z0, x1, eave, z1, wall)
    axis_x = house["axis"] == "x"
    start, end = (x0, x1) if axis_x else (z0, z1)
    lo, hi = (z0, z1) if axis_x else (x0, x1)
    mid = (lo + hi) / 2
    rise = ridge - eave

    def point(a, b, y):
        return np.array([a, y, b] if axis_x else [b, y, a])

    def face(points, colour, upward=None):
        if upward is not None and np.cross(points[1] - points[0], points[-1] - points[0])[1] < 0:
            points.reverse()
        builder.add_fan(points, colour)

    ends = []
    for i, a in enumerate((start, end)):
        half_hip = house["ends"][i] == "half"
        lead = min((hi - lo) * .23, (end - start) * .18) if half_hip else 0.0
        apex = point(a + (lead if i == 0 else -lead), mid, ridge)
        lower, upper = point(a, lo, eave), point(a, hi, eave)
        if half_hip:
            shoulder0 = point(a, lo + (mid - lo) * .47, eave + rise * .47)
            shoulder1 = point(a, hi - (hi - mid) * .47, eave + rise * .47)
            wall_face = [lower, upper, shoulder1, shoulder0]
            cap_face = [shoulder0, shoulder1, apex]
            roof_edges = (shoulder0, shoulder1)
            face(cap_face, thatch, True)
        else:
            wall_face = [lower, upper, apex]
            roof_edges = (None, None)
        if axis_x != (i == 0):
            wall_face.reverse()
        face(wall_face, wall)
        ends.append((apex, roof_edges))
    for i, across in enumerate((lo, hi)):
        corners = [point(start, across, eave), point(end, across, eave)]
        if ends[1][1][i] is not None:
            corners.append(ends[1][1][i])
        corners.extend((ends[1][0], ends[0][0]))
        if ends[0][1][i] is not None:
            corners.append(ends[0][1][i])
        face(corners, thatch, True)
    chimney = house["chimney"]
    if lod < 2 and chimney is not None:
        x, y, z = chimney["origin"]
        centre = town_to_bed(data, house["anchor"][0] + x, house["anchor"][1] + z)
        half = chimney["size"][0] * data["scale"] / 2
        top = by + (y + chimney["size"][1] / 2) * upright_scale(data)
        builder.add_box(centre[0] - half, eave, centre[1] - half, centre[0] + half, top, centre[1] + half, GRANITE * .80, GRANITE)


def prism(builder: MeshBuilder, x: float, z: float, low: float, high: float, r0: float, r1: float, sides: int, colour, cap=True) -> None:
    rings = [[np.array([x + r * math.cos(math.tau * i / sides), y, z + r * math.sin(math.tau * i / sides)])
              for i in range(sides)] for y, r in ((low, r0), (high, r1))]
    for i in range(sides):
        j = (i + 1) % sides
        builder.add_fan([rings[0][j], rings[0][i], rings[1][i], rings[1][j]], colour)
    if cap and r1 > 0:
        builder.add_fan(rings[1][::-1], colour)


def add_watchtower(builder: MeshBuilder, data: dict, lod: int) -> None:
    watch = data["watchtower"]
    x, z = town_to_bed(data, *watch["centre"])
    foot, by = ground_range(data, (x - .11, z - .11, x + .11, z + .11))
    tower = by + watch["storey"] * grid.LEVEL_HEIGHT * upright_scale(data)
    sides = 6 if lod < 2 else 4
    prism(builder, x, z, max(0.0, foot - .03), tower + .25, .11, .065, sides, ELM, False)
    if lod == 2:
        builder.add_fan([np.array([x + .32 * math.cos(math.tau * i / sides), tower, z + .32 * math.sin(math.tau * i / sides)])
                         for i in reversed(range(sides))], WATCH_PLATFORM)
    else:
        prism(builder, x, z, tower - .05, tower, .28, .32, sides, WATCH_PLATFORM)
    prism(builder, x, z, tower + .12, tower + .82, .48, .12, sides, FOLIAGE)
    if lod < 2:
        prism(builder, x, z, tower + .27, tower + .98, .36, 0.0, sides, FOLIAGE * 1.08)
        for angle in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
            a, b = x + math.cos(angle) * .27, z + math.sin(angle) * .27
            builder.add_box(a - .018, tower, b - .018, a + .018, tower + .18, b + .018, ELM)


def landmark_geometry(data: dict, item: dict) -> tuple:
    x, z = town_to_bed(data, *item["centre"])
    width, depth = (item["size"][i] * data["scale"] for i in (0, 1))
    height = item["size"][2] * upright_scale(data)
    return x, z, width, depth, ground_height(data, x, z), height


def add_cage(builder: MeshBuilder, data: dict, item: dict, lod: int) -> None:
    x, z, width, depth, by, height = landmark_geometry(data, item)
    x0, x1, z0, z1 = x - width / 2, x + width / 2, z - depth / 2, z + depth / 2
    by = max(0.0, min(by, *(ground_height(data, a, b) for a in (x0, x1) for b in (z0, z1))) - .012)
    top = by + height
    for axis_x, boundary, positive in ((True, z0, False), (True, z1, True), (False, x0, False), (False, x1, True)):
        low, high = (x0, x1) if axis_x else (z0, z1)

        def panel(a, b, y0, y1, axis_x=axis_x, boundary=boundary, positive=positive):
            points = [np.array([a, y0, boundary]), np.array([b, y0, boundary]), np.array([b, y1, boundary]), np.array([a, y1, boundary])] if axis_x else [np.array([boundary, y0, a]), np.array([boundary, y0, b]), np.array([boundary, y1, b]), np.array([boundary, y1, a])]
            if positive != axis_x:
                points.reverse()
            builder.add_fan(points, IRON)

        rail = .011
        panel(low, high, top - rail, top)
        if lod < 2:
            panel(low, high, by, by + rail)
            panel(low, high, by + height * .48, by + height * .52)
        count = (8, 5, 2)[lod]
        for i in range(count):
            at = low + (high - low) * (i + .5) / count
            half = .008 if lod == 2 else .004
            if lod < 2:
                panel(at - half, at + half, by + rail, by + height * .48)
                panel(at - half, at + half, by + height * .52, top - rail)
            else:
                panel(at - half, at + half, by, top - rail)
    if lod < 2:
        for at in np.linspace(x0 + .02, x1 - .02, 5):
            builder.add_fan([np.array([at - .005, top, z0]), np.array([at - .005, top, z1]),
                             np.array([at + .005, top, z1]), np.array([at + .005, top, z0])], IRON)
        builder.add_box(x0 - .016, by + height * .45, z + depth * .10, x0 - .004, by + height * .56, z + depth * .19, IRON * .8)
        tx0, tz0, tx1, tz1 = item["rect"]
        a, b = town_to_bed(data, tx0, tz0)
        c, d = town_to_bed(data, tx1, tz1)
        for side in item["closed_sides"]:
            if side in ("north", "south"):
                edge = b if side == "north" else d
                floor = ground_height(data, (a + c) / 2, edge)
                builder.add_box(a + .03, max(0.0, floor - .04), edge - .025, c - .03, floor + .12, edge + .025, GRANITE * .84)
            else:
                edge = a if side == "west" else c
                floor = ground_height(data, edge, (b + d) / 2)
                builder.add_box(edge - .025, max(0.0, floor - .04), b + .03, edge + .025, floor + .12, d - .03, GRANITE * .84)


def add_fountain(builder: MeshBuilder, data: dict, item: dict, bear: dict, lod: int) -> None:
    x, z, width, _, by, height = landmark_geometry(data, item)
    radius = width / 2
    sides = 12 if lod == 0 else (8 if lod == 1 else 6)
    lower = max(0.0, by - .02)
    lip = by + height * .42
    prism(builder, x, z, lower, lip, radius * .96, radius, sides, GRANITE, cap=False)
    for i in range(sides):
        a, b = (math.tau * k / sides for k in (i, i + 1))
        points = [np.array([x + r * math.cos(t), lip, z + r * math.sin(t)]) for r, t in ((radius, a), (radius * .80, a), (radius * .80, b), (radius, b))]
        builder.add_fan(points, GRANITE)
    builder.add_fan([np.array([x + radius * .80 * math.cos(math.tau * i / sides), lip - .012,
                               z + radius * .80 * math.sin(math.tau * i / sides)]) for i in reversed(range(sides))], WATER)
    _, _, bw, bd, _, bh = landmark_geometry(data, bear)
    pedestal = by + height * .72
    builder.add_box(x - bw * .5, lip, z - bd * .5, x + bw * .5, pedestal, z + bd * .5, GRANITE)
    builder.add_box(x - bw * .35, pedestal, z - bd * .33, x + bw * .35, pedestal + bh * .66, z + bd * .33, BEAR_STONE)
    builder.add_box(x - bw * .24, pedestal + bh * .66, z - bd * .28, x + bw * .24, pedestal + bh * .90, z + bd * .38, BEAR_STONE)
    if lod < 2:
        for sign in (-1, 1):
            a = x + sign * bw * .21
            builder.add_box(a - bw * .09, pedestal + bh * .89, z - bd * .18, a + bw * .09, pedestal + bh, z + bd * .04, BEAR_STONE)
            a = x + sign * bw * .40
            builder.add_box(a - bw * .09, pedestal + bh * .30, z - bd * .15, a + bw * .09, pedestal + bh * .63, z + bd * .28, BEAR_STONE)


def add_training_ring(builder: MeshBuilder, data: dict, item: dict, lod: int) -> None:
    x, z, width, depth, by, height = landmark_geometry(data, item)
    count = 10 if lod == 0 else 6
    posts = [(x - width / 2 * math.cos(math.tau * (i + .5) / count), z + depth / 2 * math.sin(math.tau * (i + .5) / count)) for i in range(count)]
    for a, b in posts:
        floor = ground_height(data, a, b)
        builder.add_box(a - .012, max(0.0, floor - .02), b - .012, a + .012, floor + height * .75, b + .012, ELM)
    for (a, b), (c, d) in pairwise(posts):
        for fraction in (.34, .68):
            h = by + fraction * height
            panel = [np.array([a, h, b]), np.array([c, h, d]), np.array([c, h + .009, d]), np.array([a, h + .009, b])]
            builder.add_fan(panel, np.array([.73, .65, .49]))
            builder.add_fan(panel[::-1], np.array([.73, .65, .49]))


def add_archery(builder: MeshBuilder, data: dict, item: dict, lod: int) -> None:
    x, z, width, depth, by, height = landmark_geometry(data, item)
    for fraction in (-.31, 0.0, .31):
        a = x + width * fraction
        bottom = ground_height(data, a, z)
        builder.add_box(a - .015, max(0.0, bottom - .02), z - .02, a + .015, bottom + height * .67, z + .02, ELM)
        for r, dz, colour in ((.058, .026, np.array([.72, .62, .42])), (.034, .030, np.array([.53, .22, .15])), (.015, .034, np.array([.20, .17, .14]))):
            face = [np.array([a + r * math.cos(math.tau * k / 8), bottom + height * .62 + r * math.sin(math.tau * k / 8), z + dz]) for k in range(8)]
            builder.add_fan(face, colour)
    if lod == 0:
        for a in np.linspace(x - width / 2, x + width / 2, 7):
            b = z - depth / 2
            floor = ground_height(data, a, b)
            builder.add_box(a - .009, max(0.0, floor - .02), b - .009, a + .009, floor + .10, b + .009, ELM)


def add_small_landmark(builder: MeshBuilder, data: dict, item: dict, lod: int) -> None:
    x, z, width, depth, by, height = landmark_geometry(data, item)
    piece = item["piece"]
    if piece == "rustic_barrel":
        prism(builder, x, z, max(0.0, by - .012), by + height, width * .42, width * .48, 6, ELM)
    elif piece == "vale_flower_bed":
        builder.add_box(x - width * .48, max(0.0, by - .012), z - depth / 2,
                        x + width * .48, by + height * .50, z + depth / 2, FOLIAGE)
        for px in np.linspace(x - width * .35, x + width * .35, 3):
            builder.add_box(px - .013, by + height * .5, z - .013, px + .013, by + height, z + .013,
                            np.array([.76, .60, .40]))
    elif piece == "vale_washing_line":
        for a in (-1, 1):
            pz = z + a * width / 2
            floor = ground_height(data, x, pz)
            builder.add_box(x - .012, max(0.0, floor - .02), pz - .012, x + .012, by + height, pz + .012, ELM)
        points = np.linspace(z - width / 2, z + width / 2, (9, 5)[lod])
        rope_heights = by + height * (.94 - .093 * (1.0 - ((points - z) / (width / 2)) ** 2))
        rope_colour = np.array([.73, .65, .49])
        half = .005
        for i, (a, b) in enumerate(pairwise(points)):
            y0, y1 = rope_heights[i:i + 2]
            for side in (-1, 1):
                face = [np.array([x + side * half, y0 - half, a]), np.array([x + side * half, y0 + half, a]),
                        np.array([x + side * half, y1 + half, b]), np.array([x + side * half, y1 - half, b])]
                builder.add_fan(face if side > 0 else face[::-1], rope_colour)
            builder.add_fan([np.array([x - half, y0 + half, a]), np.array([x - half, y1 + half, b]),
                             np.array([x + half, y1 + half, b]), np.array([x + half, y0 + half, a])], rope_colour)
        for fraction in (-.29, .02, .30):
            centre = z + fraction * width
            lo, hi = centre - width * .09, centre + width * .09
            ends = [lo, *(p for p in points if lo < p < hi), hi]
            for a, b in pairwise(ends):
                y0, y1 = np.interp([a, b], points, rope_heights)
                face = [np.array([x, y0 - height * .29, a]), np.array([x, y0, a]),
                        np.array([x, y1, b]), np.array([x, y1 - height * .29, b])]
                builder.add_fan(face, np.array([.88, .85, .72]))
                builder.add_fan(face[::-1], np.array([.88, .85, .72]))


def build_lod(data: dict, lod: int) -> MeshBuilder:
    b = MeshBuilder()
    data = with_terrain(data, lod)
    add_ground_grid(b, data)
    add_palisade(b, data, lod)
    for house in data["houses"]:
        add_house(b, data, house, lod)
    add_watchtower(b, data, lod)
    bear = next(p for p in data["landmarks"] if p["piece"] == "made_statue_bear")
    for item in data["landmarks"]:
        piece = item["piece"]
        if piece == "vale_bear_cage":
            add_cage(b, data, item, lod)
        elif piece == "vale_fountain_basin":
            add_fountain(b, data, item, bear, lod)
        elif lod < 2 and piece == "vale_training_ring":
            add_training_ring(b, data, item, lod)
        elif lod < 2 and piece == "vale_archery_butts":
            add_archery(b, data, item, lod)
        elif lod < 2:
            add_small_landmark(b, data, item, lod)
    return b


def check_existing(out_dir: Path) -> int:
    expected = input_fingerprint()
    for suffix in ("", "_LOD1", "_LOD2"):
        target = out_dir / f"vale_ingrove{suffix}.glb"
        if not target.exists():
            print(f"FAIL: missing {target}", file=sys.stderr)
            return 1
        raw = target.read_bytes()
        jlen = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
        found = doc.get("asset", {}).get("extras", {}).get("vale_small_fingerprint", "")
        if found != expected:
            print(f"FAIL: {target} fingerprint {found[:12]} != current {expected[:12]}", file=sys.stderr)
            return 1
    print(f"OK: {out_dir / 'vale_ingrove.glb'} (+ LOD1/LOD2) matches current town inputs ({expected[:12]})")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default="data/world")
    ap.add_argument("--out", default="assets/house_parts/small_towns")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    if args.check:
        return check_existing(out_dir)

    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir

    data = load_vale_data(world_dir)
    fp = input_fingerprint()
    extras = {"vale_small_fingerprint": fp, "houses": len(data["houses"]),
              "house_rooms": [h["rooms"] for h in data["houses"]],
              "two_storey_houses": [h["id"] for h in data["houses"] if h["storeys"] > 1],
              "watchtower": data["watchtower"]["room"], "open_fence": data["open_fence"],
              "landmark_pieces": sorted({p["piece"] for p in data["landmarks"]})}
    near = {**extras, "visible_landmarks": extras["landmark_pieces"]}
    far = {**extras, "visible_landmarks": ["made_statue_bear", "vale_bear_cage", "vale_fountain_basin"]}
    r0 = write_glb(out_dir / "vale_ingrove.glb", build_lod(data, 0), near)
    r1 = write_glb(out_dir / "vale_ingrove_LOD1.glb", build_lod(data, 1), near)
    r2 = write_glb(out_dir / "vale_ingrove_LOD2.glb", build_lod(data, 2), far)
    print(
        f"vale_ingrove (houses={len(data['houses'])}): "
        f"LOD0={r0['tris']} tris, LOD1={r1['tris']} tris, LOD2={r2['tris']} tris, "
        f"size={[round(r0['max'][i] - r0['min'][i], 3) for i in range(3)]}, min_y={r0['min'][1]:.4f}"
    )
    if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
        print("FAIL: triangle budget exceeded", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
