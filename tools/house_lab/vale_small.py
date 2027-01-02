from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import math
import random
import struct
import subprocess
import sys
import zlib
from dataclasses import asdict
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.shared import grid, map_seed
from bake.side_pieces import frame_land
from tools.house_lab import log_houses, log_parts, small_greenery, small_ground, small_ways
from tools.house_lab.bree_small import mean_tone
from tools.house_lab.small_log_house import SmallLogHouse
from tools.house_lab.small_log_house import mean_tone as mean_of_faces

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
RISE = 3.2
LIFT = 0.04
BED_HALF = 7.5
INNER_HALF = 4.25
YARD, LANE, PLOT = 0.60, 0.24, 0.12
TAPER = 0.22
SLOPE_FADE_IN = BED_HALF - 1.15
SLOPE_FADE_OUT = BED_HALF - 0.05
SPREAD = (1.35, 1.6)
OPENING = 0.45
VALE_CELL = (499, -75)
ROAD_IN = ((-16.9, 1.1, 1.2), (-15.2, 0.5, 1.25), (-12.0, -0.25, 1.15), (-9.4, 0.12, 0.85), (-7.2, 0.0, 0.4), (-6.2, 0.0, 0.3))
GATE_POST, GATE_HIGH = 0.085, 1.02
PLOTS = ROOT / "data/house_kit/plots"
WHOLE = ROOT / "data/house_kit/whole"
WHOLE_HOUSES = ROOT / "data/house_kit/whole_houses.json"
LANDMARK_PIECES = {"vale_bear_cage", "vale_fountain_basin", "made_statue_bear", "vale_training_ring",
                   "vale_archery_butts", "vale_washing_line", "vale_flower_bed"}
STREET_PIECES = {"vale_lane_a", "vale_lane_b", "vale_lane_bear", "vale_square"}
STREET_LIFT = (0.012, 0.012, 0.03)
STONE_STEP, STONE_LIFT = 0.23, 0.009
BEAR_DRAWN = (((-.30, -.02), (.34, .02), (.40, -.16), (.30, -.27), (-.02, -.31), (-.26, -.29)),
              ((-.30, -.02), (-.26, -.29), (-.40, -.40), (-.50, -.33), (-.46, -.20)),
              ((-.33, -.36), (-.30, -.45), (-.25, -.40), (-.26, -.29)),
              ((-.29, -.03), (-.27, .24), (-.16, .24), (-.13, -.02)), ((-.10, -.02), (-.06, .20), (.02, .20), (.03, 0.0)),
              ((.10, 0.0), (.12, .20), (.20, .20), (.21, 0.0)), ((.22, 0.0), (.27, .24), (.38, .24), (.38, -.04)))
STREET_BED = np.array([.24, .225, .185])
STREET_STONES = (np.array([.37, .36, .32]), np.array([.42, .40, .35]), np.array([.33, .325, .30]), np.array([.40, .36, .29]), np.array([.33, .35, .35]), np.array([.41, .33, .28]))
STREET_MEAN = np.array([.291, .275, .235])
BEAR_STONES = np.array([.115, .11, .105])
IRON = np.array([.25, .26, .24])
GRANITE = np.array([.62, .60, .57])
BEAR_STONE = np.array([.33, .34, .36])
WATER = np.array([.22, .42, .46])
ELM = np.array([.35, .29, .22])
FOLIAGE = np.array([.39, .48, .25])
LANE_DIRT = np.array([0.54, 0.47, 0.37], dtype=np.float64)
WATCH_PLATFORM = np.array([0.52, 0.43, 0.32], dtype=np.float64)
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300
GROUND_STEPS = (23, 11, 4)
WALL_HALF = BED_HALF - 0.32
HEDGE_BEND = .24
HEDGE_CREST = 4.75
HEDGE_BUSHES, HEDGE_SIDES, HEDGE_BLOSSOMS = 60, 5, 24
HEDGE_BUSH_LONG = (0.65, 1.03)
HEDGE_CORE_ROWS = ((small_greenery.THORN * .6, 0.0, 1.2), (small_greenery.THORN * .8, 3.6, .7), (small_greenery.VINE * .8, 3.6, -.6), (small_greenery.VINE * .6, 0.0, -1.1))
HEDGE_BUSH = ((0.0, .92, .66), (.45, 1.0, .94), (.84, .76, 1.10))
PARK_ELMS = ((-4.4, -3.6, 0.27), (4.6, -4.2, 0.24), (1.6, 4.4, 0.29))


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
    h.update(b"vale-small-v4\n")
    for rel in ("tools/house_lab/small_ground.py", "tools/house_lab/small_ways.py", "tools/house_lab/small_log_house.py", "tools/house_lab/small_greenery.py", "tools/house_lab/log_houses.py"):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes().replace(b"\r\n", b"\n"))
    h.update(Path(__file__).read_bytes().replace(b"\r\n", b"\n"))
    h.update(json.dumps(log_houses.table(), sort_keys=True).encode())
    h.update(json.dumps(landmark_sources(), sort_keys=True).encode())
    h.update(json.dumps({name: asdict(roof) for name, roof in log_parts.roofs().items()}, sort_keys=True).encode())
    h.update(json.dumps({name: [round(float(v), 6) for v in tone] for name, tone in house_tones({}).items()}, sort_keys=True).encode())
    for path in sorted(PLOTS.glob("*-beorning-*.json")):
        h.update(path.name.encode())
        h.update(path.read_bytes())
    return h.hexdigest()


def house_tones(colours: dict[str, str]) -> dict[str, np.ndarray]:
    materials = json.loads((ROOT / "data/house_kit/materials.json").read_text())
    kinds = {"log": "home_log", "thatch": "home_thatch", "stone_foot": "home_stone", "timber": "home_timber", "shutter": "plank", "sign": "plank",
             "stone": "stone", "pane": "glass"}
    tones = {name: mean_tone(materials, kind, colours.get(name, "")) for name, kind in kinds.items()}
    return {**tones, "pane": tones["pane"] * (.50, .44, .38), "door": mean_tone(materials, "plank", "6b4e36")}


def landmark_sources() -> dict:
    readings = json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]
    models = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
    fences = json.loads((ROOT / "data/house_kit/street_fences.json").read_text())
    seed = {room.key: room for room in map_seed.read_cached(ROOT / "data/map").rooms}
    landmarks, streets = {}, {}
    for key, entry in readings.items():
        hand = entry.get("hand", [])
        found = [h for h in hand if set(h.get("pieces", ())) & LANDMARK_PIECES]
        paved = [h for h in hand if set(h.get("pieces", ())) & STREET_PIECES]
        if paved and key in seed:
            streets[str(seed[key].id)] = {"piece": paved[0]["pieces"][0], "facing": paved[0]["facing"], "at": paved[0].get("at", [0.0, 0.0])}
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
                  for piece in LANDMARK_PIECES | STREET_PIECES | {"rustic_barrel"}}
    park = next(room for room in seed.values() if room.first("name") == "Shady Park" and "mature elms" in room.first("description", ""))
    return {"landmarks": landmarks, "streets": streets, "park": str(park.id), "fences": relevant_fences, "dimensions": dimensions,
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

def glb_bytes(name: str, builder: MeshBuilder, extras: dict) -> tuple[bytes, dict]:
    return small_ground.glb_bytes(name, "ValeSmall", "indemma-vale-small", builder, builder.ground, extras)


def write_glb(path: Path, builder: MeshBuilder, extras: dict) -> dict:
    raw, size = glb_bytes(path.stem, builder, extras)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)
    return size


def ground_below_watchtower(fl: dict, rows: dict, tower_id: str, ground_id: str) -> None:
    tower, ground = list(rows[tower_id]), rows[ground_id]
    if ground[4] != 0 or tower[4] <= ground[4] or fl["per"] != frame_land.PER:
        raise ValueError("Ingrove watchtower does not lead down to ground level")
    ground_rows = {rid: row for rid, row in rows.items() if row[4] == 0}
    tower[4], tower[5] = ground[4], ground[5]
    ground_rows[tower_id] = tower
    land = frame_land.make(ground_rows)
    fl["heights"] = land.at_points(int(fl["west"]), int(fl["north"]), fl["heights"].shape).astype(np.float64)


def houses_standing(plots: list[dict], roofed: set[str]) -> list[tuple[dict, dict]]:
    """Each house of the village with its plan: the fitted plots, and the whole houses on the plots they have taken over."""
    fitted = [(plot, json.loads((PLOTS / (plot["design"] + ".json")).read_text())) for plot in plots if roofed & set(plot["rooms"])]
    held = {rid for plot, _plan in fitted for rid in plot["rooms"]}
    whole = [house for house in json.loads(WHOLE_HOUSES.read_text())["houses"] if set(house["rooms"]) <= roofed - held]
    return fitted + [(house, json.loads((WHOLE / (house["design"] + ".json")).read_text())) for house in whole]


def load_vale_data(world_dir: Path) -> dict:
    edges = json.loads(gzip.decompress((world_dir / "edges.json.gz").read_bytes()))
    rows = edges["frames"]["space:homestead-road"]["rooms"]
    fl = load_frame_land(world_dir)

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
    roofs = log_parts.roofs()
    authored = {rid.strip(): row for row in log_houses.table()["houses"].values() for rid in row["rooms"].split(",")}
    for plot, plan in houses_standing(edges["plots"], roofed):
        group = [rid for rid in plot["rooms"] if rid in roofed]
        rows_on_plot = [s0[rid] for rid in group]
        x0, x1 = min(r[0] for r in rows_on_plot), max(r[0] + r[2] for r in rows_on_plot)
        z0, z1 = min(-r[1] - r[3] for r in rows_on_plot), max(-r[1] for r in rows_on_plot)
        if abs((x1 - x0) * (z1 - z0) - sum(r[2] * r[3] for r in rows_on_plot)) > 1e-5:
            raise ValueError(f"nonrectangular miniature house {group}")
        look = authored[group[0]]
        colours = {name: next((r["colour"] for r in [*plan["miniature_ground"], *plan["placements"]] if r.get("material") == material and part in r["part"] and r.get("colour")), "")
                   for name, material, part in (("log", "home_log", "vale_log"), ("thatch", "home_thatch", "vale_thatch"), ("shutter", "plank", "shutter"), ("sign", "plank", "sign_board"))}
        anchor = s0[group[0]]
        houses.append({"id": group[0], "rooms": group, "design": plot["design"], "name": look["name"],
                       "rect": (x0 * CELL, z0 * CELL, x1 * CELL, z1 * CELL), "plan": plan, "roof": roofs[look["name"]], "tones": house_tones(colours),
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
    streets = []
    for rid, paved in source["streets"].items():
        if rid not in rows:
            continue
        row, dims = rows[rid], source["dimensions"][paved["piece"]]
        turned = round(paved["facing"] / 90.0) % 2 == 1
        wide, deep = (dims["depth"], dims["width"]) if turned else (dims["width"], dims["depth"])
        wide, deep = min(wide, row[2] * CELL), min(deep, row[3] * CELL)
        x, z = (row[0] + row[2] / 2) * CELL + paved["at"][0], -(row[1] + row[3] / 2) * CELL - paved["at"][1]
        streets.append({"room": rid, "piece": paved["piece"], "turned": turned, "rect": (x - wide / 2, z - deep / 2, x + wide / 2, z + deep / 2)})
    park = rows[source["park"]]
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
        "streets": streets,
        "park": ((park[0] + park[2] / 2) * CELL, -(park[1] + park[3] / 2) * CELL),
        "open_fence": open_fence,
        "fl": fl,
        "patch": small_ground.painted_patch(world_dir, VALE_CELL),
        "land": small_ground.land_around(world_dir, "gem.vale-ingrove"),
        "scale": scale,
        "cx": cx,
        "cz": cz,
        "base_floor": base_floor,
    }
    spread_out(data)
    data["yards"] = yards(data)
    return with_terrain(data, 0)


def town_to_bed(data: dict, tx: float, tz: float) -> tuple[float, float]:
    return (tx - data["cx"]) * data["scale"], (tz - data["cz"]) * data["scale"]


def spread_out(data: dict) -> None:
    centre, factor = (data["cx"], data["cz"]), SPREAD

    def shift(point: tuple[float, float]) -> tuple[float, float]:
        return tuple((point[i] - centre[i]) * (factor[i] - 1.0) for i in (0, 1))

    def moved(rect: tuple, by: tuple[float, float]) -> tuple:
        return tuple(v + by[i % 2] for i, v in enumerate(rect))

    def middle(rect: tuple) -> tuple[float, float]:
        return (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2

    for house in data["houses"]:
        by = shift(middle(house["rect"]))
        house["rect"] = moved(house["rect"], by)
        house["anchor"] = moved(house["anchor"], by)
    for item in data["landmarks"]:
        by = shift(middle(item["rect"]))
        item["rect"] = moved(item["rect"], by)
        item["centre"] = moved(item["centre"], by)
    data["watchtower"]["centre"] = moved(data["watchtower"]["centre"], shift(data["watchtower"]["centre"]))
    data["park"] = moved(data["park"], shift(data["park"]))
    for street in data["streets"]:
        x0, z0, x1, z1 = street["rect"]
        x, z = middle(street["rect"])
        by = shift((x, z))
        square = street["piece"] == "vale_square"
        half_x = (x1 - x0) / 2 * (factor[0] if square or not street["turned"] else 1.0)
        half_z = (z1 - z0) / 2 * (factor[1] if square or street["turned"] else 1.0)
        x, z = x + by[0], z + by[1]
        street["rect"] = (x - half_x, z - half_z, x + half_x, z + half_z)
    reach = (WALL_HALF - 0.1) / data["scale"]
    for street in data["streets"]:
        if street["piece"] == "vale_square":
            continue
        x0, z0, x1, z1 = street["rect"]
        flat = x1 - x0 > z1 - z0
        peers = [s["rect"] for s in data["streets"] if s["piece"] != "vale_square" and (s["rect"][2] - s["rect"][0] > s["rect"][3] - s["rect"][1]) == flat]
        if flat and x0 <= min(r[0] for r in peers):
            x0 = data["cx"] - WALL_HALF / data["scale"]
        if not flat and z0 <= min(r[1] for r in peers):
            z0 = data["cz"] - reach
        if not flat and z1 >= max(r[3] for r in peers):
            z1 = data["cz"] + reach
        street["rect"] = (x0, z0, x1, z1)


def yards(data: dict) -> list[tuple[tuple[float, float, float, float], float]]:
    found = []
    for rows, margin in ((data["houses"], YARD), (data["streets"], LANE)):
        for row in rows:
            x0, z0, x1, z1 = row["rect"]
            found.append(((*town_to_bed(data, x0, z0), *town_to_bed(data, x1, z1)), margin))
    for row in data["landmarks"]:
        (x, z), (wide, deep, _) = row["centre"], row["size"]
        half = max(wide, deep) / 2
        found.append(((*town_to_bed(data, x - half, z - half), *town_to_bed(data, x + half, z + half)), PLOT))
    return found


def town_keep(data: dict, bx: float, bz: float) -> float:
    worn = max(margin - small_ground.rect_reach(rect, bx, bz) for rect, margin in data["yards"])
    return min(worn + 0.09 * small_ground.wander(1.9 * bx, 1.9 * bz), WALL_HALF - max(abs(bx), abs(bz)))


def source_ground_height(data: dict, bx: float, bz: float) -> float:
    tx = data["cx"] + bx / (data["scale"] * SPREAD[0])
    tz = data["cz"] + bz / (data["scale"] * SPREAD[1])
    fl_h, _ = sample_frame_land(data["fl"], tx, tz)
    raw = max(0.0, (fl_h - data["base_floor"]) * data["scale"] * RISE + LIFT)
    edge = max(abs(bx), abs(bz))
    fade = 1.0 - smoothstep(SLOPE_FADE_IN, SLOPE_FADE_OUT, edge)
    return max(0.0, raw * fade) * smoothstep(0.0, TAPER, town_keep(data, bx, bz))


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
    grass = small_ground.painted(data["patch"], bx, bz)
    noise = 0.95 + 0.08 * hash2(math.floor(bx * 2.0), math.floor(bz * 2.0))
    share = 0.0 if data["terrain_lod"] == 2 else 0.8 * smoothstep(0.0, 2 * TAPER, town_keep(data, bx, bz))
    return np.clip(grass * (1.0 - share) + LANE_DIRT * noise * share, 0.0, 1.0)


def add_ground(builder: MeshBuilder, data: dict) -> None:
    coords = data["terrain_coords"]
    small_ground.lay(builder, coords, coords, lambda x, z: ground_height(data, x, z), lambda x, z: town_keep(data, x, z), lambda x, z: 0.0,
                     lambda x, z: ground_colour(data, x, z))
    small_ways.cart_road(builder, ROAD_IN, lambda x, z: max(data["land"](x, z), ground_height(data, x, z) if abs(x) < BED_HALF else -1.0),
                         lambda x, z: small_ground.painted(data["patch"], x, z), (0.9, 3.4, 10.0)[data["terrain_lod"]], data["terrain_lod"] == 2)
    builder.close_ground()


def add_brush_gate(builder: MeshBuilder, data: dict, lod: int) -> None:
    x, half = -WALL_HALF, OPENING
    floor = ground_height(data, x, 0.0) - 0.03
    post, brush, frame = ELM * 0.9, small_greenery.VINE, ELM * 1.12
    for turn in (-1, 1):
        z = turn * (half + GATE_POST / 2)
        builder.add_box(x - GATE_POST, floor, z - GATE_POST, x + GATE_POST, floor + GATE_HIGH, z + GATE_POST, post, post)
        hinge, tip = np.array([x - GATE_POST, turn * half]), np.array([x - GATE_POST - 0.36, turn * (half + 0.18)])
        small_ways.open_leaf(builder, hinge, tip, floor + 0.05, floor + 0.80, 0.055, brush, frame, 3 if lod == 0 else 0)
        if lod == 0:
            small_ways.open_leaf(builder, tip - (tip - hinge) * 0.12, tip, floor + 0.04, floor + 0.84, 0.08, frame, frame, 0)
    builder.add_box(x - GATE_POST, floor + GATE_HIGH - 0.02, -half - 0.24, x + GATE_POST, floor + GATE_HIGH + 0.10, half + 0.24, post, frame)
    rng = random.Random("ingrove-gate")
    for k in range(4 if lod == 0 else 1):
        z = -half + (k + 0.5) * 2 * half / (4 if lod == 0 else 1)
        small_greenery.blob(builder, (x, floor + GATE_HIGH + 0.15, z), (0.17, 0.12, 0.2 if lod == 0 else 0.6), brush, rng, 6 if lod == 0 else 4, 3, 0.15)


def flat_cross(a: np.ndarray, b: np.ndarray) -> float:
    return float(a[0] * b[1] - a[1] * b[0])


def clipped(polygon: list[np.ndarray], triangle: np.ndarray) -> list[np.ndarray]:
    turn = math.copysign(1.0, flat_cross(triangle[1] - triangle[0], triangle[2] - triangle[0]))
    for a, b in ((0, 1), (1, 2), (2, 0)):
        start, edge = triangle[a], triangle[b] - triangle[a]
        side = [turn * flat_cross(edge, p - start) for p in polygon]
        kept = []
        for i, (p, s) in enumerate(zip(polygon, side, strict=True)):
            q, t = polygon[(i + 1) % len(polygon)], side[(i + 1) % len(polygon)]
            if s >= -1e-9:
                kept.append(p)
            if (s > 1e-9 and t < -1e-9) or (s < -1e-9 and t > 1e-9):
                kept.append(p + (q - p) * s / (s - t))
        polygon = kept
        if len(polygon) < 3:
            return []
    return polygon


def lay_on_ground(builder: MeshBuilder, data: dict, polygon: list[tuple[float, float]], lift: float, colour: np.ndarray) -> None:
    coords, heights = data["terrain_coords"], data["terrain_heights"]
    polygon = [np.array(p, float) for p in polygon]
    low, high = np.min(polygon, axis=0), np.max(polygon, axis=0)
    for j in range(len(coords) - 1):
        for i in range(len(coords) - 1):
            if coords[i] >= high[0] or coords[i + 1] <= low[0] or coords[j] >= high[1] or coords[j + 1] <= low[1]:
                continue
            for held in (((i, j), (i + 1, j), (i, j + 1)), ((i + 1, j + 1), (i, j + 1), (i + 1, j))):
                ring = clipped(polygon, np.array([(coords[a], coords[b]) for a, b in held]))
                if len(ring) < 3 or abs(sum(flat_cross(p - ring[0], q - ring[0]) for p, q in pairwise(ring[1:]))) < 1e-7:
                    continue
                corner = [np.array([coords[a], heights[b, a], coords[b]]) for a, b in held]
                normal = np.cross(corner[1] - corner[0], corner[2] - corner[0])
                face = [np.array([p[0], corner[0][1] - (normal[0] * (p[0] - corner[0][0]) + normal[2] * (p[1] - corner[0][2])) / normal[1] + lift, p[1]]) for p in ring]
                if np.cross(face[1] - face[0], face[2] - face[0])[1] < 0:
                    face.reverse()
                builder.add_fan(face, colour)


def bear_shapes(data: dict, street: dict) -> list[list[tuple[float, float]]]:
    x0, z0, x1, z1 = street["rect"]
    x, z = town_to_bed(data, (x0 + x1) / 2, (z0 + z1) / 2)
    size = min(x1 - x0, 1.7 * (z1 - z0)) * data["scale"]
    return [[(x + a * size, z + b * size * .82 + .05 * size) for a, b in ring] for ring in BEAR_DRAWN]


def inside(ring: list[tuple[float, float]], x: float, z: float, margin: float) -> bool:
    turns = []
    for (a, b), (c, d) in zip(ring, [*ring[1:], ring[0]], strict=True):
        turns.append(((c - a) * (z - b) - (d - b) * (x - a)) / math.hypot(c - a, d - b))
    return min(turns) > -margin or max(turns) < margin


def add_streets(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 2:
        for turned in (False, True):
            run = [s["rect"] for s in data["streets"] if s["piece"] != "vale_square" and s["turned"] == turned]
            x0, z0 = town_to_bed(data, min(r[0] for r in run), min(r[1] for r in run))
            x1, z1 = town_to_bed(data, max(r[2] for r in run), max(r[3] for r in run))
            corners = [np.array([x, ground_height(data, x, z) + STREET_LIFT[2] + .006 * turned, z]) for x, z in ((x0, z0), (x0, z1), (x1, z1), (x1, z0))]
            builder.add_fan(corners, STREET_MEAN)
        return
    fountain = next(p for p in data["landmarks"] if p["piece"] == "vale_fountain_basin")
    fx, fz, fw, *_ = landmark_geometry(data, fountain)
    for street in sorted(data["streets"], key=lambda s: int(s["room"])):
        a, b, c, d = street["rect"]
        x0, z0 = town_to_bed(data, a, b)
        x1, z1 = town_to_bed(data, c, d)
        lay_on_ground(builder, data, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], STREET_LIFT[lod], STREET_BED if lod == 0 else STREET_MEAN)
        bear = bear_shapes(data, street) if street["piece"] == "vale_lane_bear" else []
        for ring in bear:
            lay_on_ground(builder, data, ring, STREET_LIFT[lod] + STONE_LIFT, BEAR_STONES)
        if lod:
            continue
        columns, rows = round((x1 - x0) / STONE_STEP), round((z1 - z0) / STONE_STEP)
        for i in range(columns):
            for j in range(rows):
                seed = (i + int(street["room"]) * .37, j + int(street["room"]) * .11)
                x = x0 + (x1 - x0) * (i + .5 + .26 * (hash2(*seed) - .5) + (.24 if j % 2 else -.24)) / columns
                z = z0 + (z1 - z0) * (j + .5 + .26 * (hash2(seed[1], seed[0]) - .5)) / rows
                size = STONE_STEP * (.47 + .05 * hash2(seed[0] + 3.1, seed[1]))
                if max(abs(x), abs(z)) > INNER_HALF or not (x0 + size < x < x1 - size and z0 + size * .8 < z < z1 - size * .8) or math.hypot(x - fx, z - fz) < fw / 2 + size or any(inside(ring, x, z, size) for ring in bear):
                    continue
                turn, tone = hash2(seed[0], seed[1] + 7.7) * math.tau, STREET_STONES[int(hash2(seed[0] + 1.9, seed[1] + 4.3) * len(STREET_STONES))]
                ways = [(math.cos(turn + math.tau * k / 5), math.sin(turn + math.tau * k / 5)) for k in reversed(range(5))]
                corners = [np.array([x + size * p, ground_height(data, x + size * p, z + size * q) + STREET_LIFT[0] + STONE_LIFT + .003 * ((i + j) % 2), z + size * q]) for p, q in ways]
                leans = [np.array([p * .5, 1.0, q * .5]) / math.sqrt(1.25) for p, q in ways]
                for k in (1, 2, 3):
                    builder.add_tri(corners[0], corners[k], corners[k + 1], tone, tone, tone, leans[0], leans[k], leans[k + 1])


def hedge_shares() -> tuple[float, float]:
    straight, arc = 2 * (WALL_HALF - HEDGE_BEND), HEDGE_BEND * math.pi / 2
    return straight / (straight + arc) / 4, .25


def hedge_spot(along: float) -> tuple[np.ndarray, np.ndarray]:
    straight, arc = 2 * (WALL_HALF - HEDGE_BEND), HEDGE_BEND * math.pi / 2
    quarter, rest = divmod(along % 1.0 * 4 * (straight + arc), straight + arc)
    turn = quarter * math.pi / 2
    out, ahead = np.array([math.cos(turn), math.sin(turn)]), np.array([-math.sin(turn), math.cos(turn)])
    if rest < straight:
        return out * WALL_HALF + ahead * (rest - straight / 2), out
    tilt = turn + (rest - straight) / HEDGE_BEND
    way = np.array([math.cos(tilt), math.sin(tilt)])
    return (out + ahead) * straight / 2 + way * HEDGE_BEND, way


def gate_marks() -> tuple[float, float]:
    straight, arc = 2 * (WALL_HALF - HEDGE_BEND), HEDGE_BEND * math.pi / 2
    west = 2 + (straight / 2) / (straight + arc)
    half = OPENING / (straight + arc)
    return (west - half) / 4, (west + half) / 4


def add_hedge_core(builder: MeshBuilder, data: dict) -> None:
    across, upright = data["scale"], upright_scale(data)
    points, tones = [], []
    bend, side = hedge_shares()
    gate = gate_marks()
    marks = sorted([*(k * side + part for k in range(4) for part in (bend / 2, bend, (bend + side) / 2, side)), *gate])
    marks = [along for along in marks if not gate[0] < along < gate[1]]
    for along in marks:
        spot, out = hedge_spot(along)
        for tone, tall, reach in HEDGE_CORE_ROWS:
            x, z = spot + out * across * reach
            points.append((x, max(0.0, ground_height(data, x, z) + tall * upright - .03 * (tall == 0)), z))
            tones.append(tone)
    deep = len(HEDGE_CORE_ROWS)
    faces = []
    for i in range(len(marks)):
        if marks[i] == gate[0]:
            continue
        for k in range(deep - 1):
            a, b, c, d = i * deep + k, i * deep + k + 1, (i + 1) % len(marks) * deep + k + 1, (i + 1) % len(marks) * deep + k
            faces += [(a, b, c), (a, c, d)]
    for end, way in ((marks.index(gate[0]), -1), (marks.index(gate[1]), 1)):
        ring = [end * deep + k for k in range(deep)]
        faces += [(ring[0], ring[k + 1], ring[k])[::way] for k in range(1, deep - 1)]
    small_greenery.smooth_mesh(builder, np.array(points), faces, np.array(tones))


def add_hedge_bush(builder: MeshBuilder, data: dict, along: float, long: float, rng: random.Random) -> None:
    across, upright = data["scale"], upright_scale(data)
    spot, out = hedge_spot(along)
    ahead = np.array([-out[1], out[0]])
    swell = small_greenery.growth(math.atan2(spot[1], spot[0]))
    tall = HEDGE_CREST * (1 + .10 * swell + rng.uniform(-.09, .09))
    shade, start = rng.uniform(.86, 1.14), rng.uniform(0.0, math.tau)
    aside = rng.uniform(-.22, .22)
    points, tones = [], []

    def put(ahead_by: float, out_by: float, high: float, bright: float) -> None:
        x, z = spot + ahead * ahead_by + out * across * out_by
        points.append((x, max(0.0, ground_height(data, x, z) + high * upright - .03 * (high == 0)), z))
        blend = min(1.0, max(0.0, .5 + out_by / 2.4))
        tones.append((small_greenery.THORN * blend + small_greenery.VINE * (1 - blend)) * shade * bright * rng.uniform(.90, 1.10))

    for ring, (share, reach, bright) in enumerate(HEDGE_BUSH):
        for k in range(HEDGE_SIDES):
            turn = start + math.tau * (k + .5 * (ring % 2)) / HEDGE_SIDES
            rough = 1.0 + rng.uniform(-.12, .12)
            put(long * reach * rough * math.cos(turn), aside + 1.55 * reach * rough * math.sin(turn), tall * share * (1.0 + rng.uniform(-.08, .08)), bright)
    put(rng.uniform(-.10, .10), aside + rng.uniform(-.3, .3), tall, 1.2)
    points = np.array(points)
    faces = []
    for ring in range(len(HEDGE_BUSH) - 1):
        for k in range(HEDGE_SIDES):
            a, b = ring * HEDGE_SIDES + k, ring * HEDGE_SIDES + (k + 1) % HEDGE_SIDES
            up = (ring + 1) * HEDGE_SIDES
            if ring % 2:
                faces += [(a, up + k, up + (k + 1) % HEDGE_SIDES), (a, up + (k + 1) % HEDGE_SIDES, b)]
            else:
                faces += [(a, up + k, b), (b, up + k, up + (k + 1) % HEDGE_SIDES)]
    last = (len(HEDGE_BUSH) - 1) * HEDGE_SIDES
    faces += [(last + k, len(points) - 1, last + (k + 1) % HEDGE_SIDES) for k in range(HEDGE_SIDES)]
    heart = points.mean(axis=0)
    turned = [(a, b, c) if np.cross(points[b] - points[a], points[c] - points[a]) @ (points[[a, b, c]].mean(axis=0) - heart) > 0 else (a, c, b) for a, b, c in faces]
    small_greenery.smooth_mesh(builder, points, turned, np.array(tones))


def add_bushy_hedge(builder: MeshBuilder, data: dict) -> None:
    rng = random.Random("ingrove-hedge")
    add_hedge_core(builder, data)
    corner = sum(hedge_shares()) / 2
    for i in range(HEDGE_BUSHES):
        turned = i % (HEDGE_BUSHES // 4) == 0
        sway, long = (0.0, .19) if turned else (rng.uniform(-.3, .3), rng.uniform(*HEDGE_BUSH_LONG))
        along = corner + (i + sway) / HEDGE_BUSHES
        spot = hedge_spot(along)[0]
        if spot[0] < 0:
            long = min(long, (abs(float(spot[1])) - OPENING) / 1.2)
        if long >= .19:
            add_hedge_bush(builder, data, along, long, rng)
    for i in range(HEDGE_BLOSSOMS):
        spot, out = hedge_spot((i + rng.uniform(.1, .9)) / HEDGE_BLOSSOMS)
        ahead = np.array([-out[1], out[0]])
        x, z = spot - out * data["scale"] * 1.85
        heart = np.array([x, ground_height(data, x, z) + rng.uniform(1.6, 2.8) * upright_scale(data), z])
        run = np.array([ahead[0], 0.0, ahead[1]]) * .017
        fall = np.array([0.0, -.017, 0.0])
        tone = small_greenery.BLOSSOMS[rng.randrange(4)]
        if not (spot[0] < 0 and abs(spot[1]) < OPENING + .1):
            builder.add_fan([heart - run - fall, heart + fall - run, heart + run + fall, heart + run - fall], tone)


def add_living_wall(builder: MeshBuilder, data: dict, lod: int) -> None:
    if lod == 0:
        add_bushy_hedge(builder, data)
        return
    small_greenery.living_wall(builder, WALL_HALF, data["scale"], upright_scale(data), lambda x, z: ground_height(data, x, z), lod, OPENING if lod == 1 else 0.0)


def add_park_elms(builder: MeshBuilder, data: dict, lod: int) -> None:
    for i, (east, south, radius) in enumerate(PARK_ELMS):
        x, z = town_to_bed(data, data["park"][0] + east, data["park"][1] + south)
        floor = ground_height(data, x, z)
        small_greenery.elm(builder, (x, max(0.0, floor - .02), z), floor + .34, floor + .98 + radius * .3, radius, .030, ELM, FOLIAGE, lod, f"park-{i}", 3)


def upright_scale(data: dict) -> float:
    return data["scale"] * 1.38


def house_form(data: dict, house: dict) -> tuple[SmallLogHouse, tuple[float, float], float, float]:
    origin = town_to_bed(data, *house["anchor"])
    plain = SmallLogHouse(house["plan"], house["roof"], house["tones"], 0.0, house["id"])
    x0, z0, x1, z1 = (origin[i % 2] + v * data["scale"] for i, v in enumerate(plain.core))
    _low, high = ground_range(data, (x0, z0, x1, z1))
    base = 0.0
    form = SmallLogHouse(house["plan"], house["roof"], house["tones"], (base - high) / upright_scale(data), house["id"])
    return form, origin, base, high


def house_geometry(data: dict, house: dict) -> tuple:
    form, origin, base, by = house_form(data, house)
    vertical = upright_scale(data)
    roof = house["roof"]
    ridge = max(roof.at(*form.world(u, sum(roof.cross) / 2)) for u in np.linspace(*form.ridge_ends(), 9))
    x0, z0, x1, z1 = (origin[i % 2] + v * data["scale"] for i, v in enumerate(form.core))
    return x0, z0, x1, z1, base, by + form.top * vertical, by + ridge * vertical, by


def house_faces(data: dict, house: dict, lod: int) -> list:
    form, (ox, oz), _base, by = house_form(data, house)
    others = [row for row in solids(data) if row[0] != house["id"]]
    stretch = np.array([data["scale"], upright_scale(data), data["scale"]])

    def hidden(points: np.ndarray) -> bool:
        placed = points * stretch + (ox, by, oz)
        return any(other.buries((placed - at) / size) for _name, other, at, size in others)

    form.hidden = hidden
    if lod:
        near = house_form(data, house)[0].build(0)
        form.tones = {**form.tones, "log_mean": mean_of_faces(near, "log"), "thatch_mean": mean_of_faces(near, "thatch")}
    faces = form.build(lod)
    if lod == 2:
        return raised(faces, max(float(face.points[:, 1].max()) for face in near))
    return [face for face in faces if not hidden(face.points)]


def raised(faces: list, top: float) -> list:
    lift = max(0.0, top - max(float(face.points[:, 1].max()) for face in faces))
    for face in faces:
        if face.kind == "thatch":
            face.points[face.points[:, 1] > face.points[:, 1].min() + 1e-6, 1] += lift
    return faces


def solids(data: dict) -> list[tuple]:
    stretch = np.array([data["scale"], upright_scale(data), data["scale"]])
    return [(house["id"], form, np.array([ox, by, oz]), stretch) for house in data["houses"] for form, (ox, oz), _base, by in (house_form(data, house),)]


def add_house(builder: MeshBuilder, data: dict, house: dict, lod: int) -> None:
    _form, (ox, oz), _base, by = house_form(data, house)
    stretch = np.array([data["scale"], upright_scale(data), data["scale"]])
    for face in house_faces(data, house, lod):
        points = face.points * stretch + (ox, by, oz)
        points[:, 1] = np.maximum(points[:, 1], 0.0)
        for i in range(1, len(points) - 1):
            pick = [0, i, i + 1]
            normals = (None, None, None)
            if face.normals is not None:
                turned = face.normals[pick] / stretch
                normals = tuple(turned / np.linalg.norm(turned, axis=1)[:, None])
            builder.add_tri(*points[pick], *face.tones[pick], *normals)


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
    foot, by = ground_range(data, (x - .15, z - .15, x + .15, z + .15))
    tower = by + watch["storey"] * grid.LEVEL_HEIGHT * upright_scale(data)
    foot = max(0.0, foot - .03)
    if lod == 2:
        prism(builder, x, z, foot, tower + .25, .11, .065, 4, ELM, False)
        small_greenery.elm(builder, (x, foot, z), tower + .10, tower + .96, .46, .10, ELM, FOLIAGE, 2, "watch")
        builder.add_fan([np.array([x + .32 * math.cos(math.tau * i / 4), tower, z + .32 * math.sin(math.tau * i / 4)]) for i in reversed(range(4))], WATCH_PLATFORM)
        return
    small_greenery.elm(builder, (x, foot, z), tower + .10, tower + .93, .42, .085, ELM, FOLIAGE, lod, "watch")
    sides = 8 if lod == 0 else 6
    prism(builder, x, z, tower - .05, tower, .28, .32, sides, WATCH_PLATFORM)
    builder.add_fan([np.array([x + .28 * math.cos(math.tau * i / sides), tower - .05, z + .28 * math.sin(math.tau * i / sides)]) for i in range(sides)], WATCH_PLATFORM * .6)
    posts = [(x + math.cos(math.tau * i / sides) * .29, z + math.sin(math.tau * i / sides) * .29) for i in range(sides)]
    for a, b in posts:
        builder.add_box(a - .012, tower, b - .012, a + .012, tower + .15, b + .012, ELM)
    if lod == 0:
        for (a, b), (c, d) in zip(posts, [*posts[1:], posts[0]], strict=True):
            for y in (.07, .135):
                rail = [np.array([a, tower + y, b]), np.array([c, tower + y, d]), np.array([c, tower + y + .018, d]), np.array([a, tower + y + .018, b])]
                builder.add_fan(rail, WATCH_PLATFORM)
                builder.add_fan(rail[::-1], WATCH_PLATFORM)
        for k in range(3):
            turn = math.tau * (k + .5) / 3
            small_greenery.limb(builder, [(x + .07 * math.cos(turn), tower - .36, z + .07 * math.sin(turn)), (x + .24 * math.cos(turn), tower - .045, z + .24 * math.sin(turn))], [.022, .018], 4, ELM, random.Random(f"brace-{k}"))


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
        builder.add_box(x + width * .10, by + height * .45, z1 + .004, x + width * .19, by + height * .56, z1 + .016, IRON * .8)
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
    sides = (20, 10, 6)[lod]
    lower = max(0.0, by - .02)
    lip = by + height * .42
    prism(builder, x, z, lower, lip, radius * .96, radius, sides, GRANITE, cap=False)
    if lod == 2:
        builder.add_fan([np.array([x + radius * math.cos(math.tau * i / sides), lip, z + radius * math.sin(math.tau * i / sides)]) for i in reversed(range(sides))], WATER)
    for i in range(sides if lod < 2 else 0):
        a, b = (math.tau * k / sides for k in (i, i + 1))
        points = [np.array([x + r * math.cos(t), lip, z + r * math.sin(t)]) for r, t in ((radius, a), (radius * .80, a), (radius * .80, b), (radius, b))]
        builder.add_fan(points, GRANITE)
    if lod < 2:
        builder.add_fan([np.array([x + radius * .80 * math.cos(math.tau * i / sides), lip - .012,
                                   z + radius * .80 * math.sin(math.tau * i / sides)]) for i in reversed(range(sides))], WATER)
    _, _, bw, bd, _, bh = landmark_geometry(data, bear)
    if lod == 2:
        builder.add_box(x - bw * .38, lip - .012, z - bd * .33, x + bw * .38, by + height * .72 + bh * .96, z + bd * .33, BEAR_STONE)
        return
    pedestal = by + height * .72
    prism(builder, x, z, lip - .012, pedestal, bw * .62, bw * .52, sides // 2, GRANITE)
    rng = random.Random("ingrove-bear")
    around, rows = (8, 5) if lod == 0 else (6, 3)
    shades = (.86, 1.0, 1.0, 1.12)

    def mass(east, up, south, wide, tall, deep, share=1.0):
        small_greenery.blob(builder, (x + east * bw, pedestal + up * bh, z + south * bd), (wide * bw, tall * bh, deep * bd), BEAR_STONE, rng,
                            max(5, round(around * share)), max(3, round(rows * share)), .03, shades)

    mass(0.0, .28, -.02, .36, .30, .34)
    mass(0.0, .54, .02, .31, .24, .29)
    mass(0.0, .82, .08, .19, .14, .20, .8)
    mass(0.0, .79, .27, .09, .07, .13, .6)
    for sign in (-1, 1):
        mass(sign * .15, .93, .04, .065, .06, .05, .5)
        mass(sign * .33, .50, .16, .10, .20, .13, .6)
        mass(sign * .24, .08, .12, .14, .10, .24, .6)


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
        builder.add_fan([np.array([a + .058 * math.cos(math.tau * k / 8), bottom + height * .62 + .058 * math.sin(math.tau * k / 8), z + .021]) for k in reversed(range(8))], ELM)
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


def build_parts(data: dict, lod: int) -> list[tuple[str, MeshBuilder]]:
    data = with_terrain(data, lod)
    parts: list[tuple[str, MeshBuilder]] = []

    def part(name: str) -> MeshBuilder:
        parts.append((name, MeshBuilder()))
        return parts[-1][1]

    add_ground(part("ground"), data)
    add_streets(part("street"), data, lod)
    add_living_wall(part("wall"), data, lod)
    if lod < 2:
        add_brush_gate(part("gate"), data, lod)
    for house in data["houses"]:
        add_house(part("house:" + house["id"]), data, house, lod)
    add_watchtower(part("tree:watch"), data, lod)
    add_park_elms(part("tree:park"), data, lod)
    bear = next(p for p in data["landmarks"] if p["piece"] == "made_statue_bear")
    for item in data["landmarks"]:
        piece = item["piece"]
        if piece == "made_statue_bear" or (lod == 2 and piece not in ("vale_bear_cage", "vale_fountain_basin")):
            continue
        builder = part("landmark:" + piece)
        if piece == "vale_bear_cage":
            add_cage(builder, data, item, lod)
        elif piece == "vale_fountain_basin":
            add_fountain(builder, data, item, bear, lod)
        elif piece == "vale_training_ring":
            add_training_ring(builder, data, item, lod)
        elif piece == "vale_archery_butts":
            add_archery(builder, data, item, lod)
        else:
            add_small_landmark(builder, data, item, lod)
    return parts


def joined(parts: list[tuple[str, MeshBuilder]]) -> MeshBuilder:
    whole = MeshBuilder()
    whole.ground = parts[0][1].ground
    for _name, part in parts:
        start = len(whole.verts)
        whole.verts += part.verts
        whole.norms += part.norms
        whole.cols += part.cols
        whole.indices += [start + at for at in part.indices]
    return whole


def build_lod(data: dict, lod: int) -> MeshBuilder:
    return joined(build_parts(data, lod))


def triangle_split(parts: list[tuple[str, MeshBuilder]]) -> dict[str, int]:
    split: dict[str, int] = {}
    for name, part in parts:
        kind = name.split(":")[0]
        split[kind] = split.get(kind, 0) + len(part.indices) // 3
    return split


def check_existing(out_dir: Path, world_dir: Path = ROOT / "data/world") -> int:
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
    moved = small_ground.land_moved(world_dir, "gem.vale-ingrove", doc["asset"]["extras"].get("road_land", []))
    if moved:
        print(f"FAIL: {target}: {moved}", file=sys.stderr)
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
        return check_existing(out_dir, ROOT / args.world)

    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir

    data = load_vale_data(world_dir)
    fp = input_fingerprint()
    extras = {"vale_small_fingerprint": fp, "road_land": small_ground.land_marks(data["land"], [spot[:2] for spot in small_ways.curved(ROAD_IN, 0.5)]),
              "houses": len(data["houses"]),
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
    for lod in range(3):
        print(f"LOD{lod}: " + ", ".join(f"{kind} {count}" for kind, count in triangle_split(build_parts(data, lod)).items()))
    if r0["tris"] > LOD0_LIMIT or r1["tris"] > LOD1_LIMIT or r2["tris"] > LOD2_LIMIT:
        print("FAIL: triangle budget exceeded", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
