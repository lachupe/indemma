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

from bake.shared import grid, map_seed
from tools.house_lab import havens_beacons, havens_halls, small_ground, small_ways

ROOT = Path(__file__).resolve().parents[2]
CELL = grid.CELL_UNITS
PAVED_STONE = np.array([0.74, 0.76, 0.75], dtype=np.float64)
QUAY_STONE = np.array([0.79, 0.81, 0.80], dtype=np.float64)
WALL_WHITE = np.array([0.82, 0.84, 0.83], dtype=np.float64)
ROOF_SLATES = (
    np.array([0.42, 0.49, 0.54], dtype=np.float64),
    np.array([0.48, 0.54, 0.58], dtype=np.float64),
    np.array([0.38, 0.45, 0.51], dtype=np.float64),
    np.array([0.52, 0.57, 0.60], dtype=np.float64),
)
WHITE_SHIP = np.array([0.93, 0.92, 0.89], dtype=np.float64)
WHITE_DECK = np.array([0.78, 0.79, 0.77], dtype=np.float64)
SAIL_WHITE = np.array([0.96, 0.95, 0.91], dtype=np.float64)
SAIL_CREAM = np.array([0.91, 0.88, 0.79], dtype=np.float64)
QUAY_WET = np.array([0.45, 0.50, 0.49], dtype=np.float64)
BOAT_WOOD = np.array([0.46, 0.35, 0.24], dtype=np.float64)
BOAT_DECK = np.array([0.60, 0.50, 0.36], dtype=np.float64)
SHIP_GOLD = np.array([0.82, 0.67, 0.30], dtype=np.float64)
SHIP_PATCH = np.array([0.36, 0.26, 0.17], dtype=np.float64)
OAK = np.array([0.50, 0.38, 0.25], dtype=np.float64)
FINE_WOOD = np.array([0.56, 0.42, 0.29], dtype=np.float64)
IRON = np.array([0.30, 0.31, 0.33], dtype=np.float64)
DARK_IRON = np.array([0.20, 0.21, 0.23], dtype=np.float64)
SILVER = np.array([0.82, 0.85, 0.87], dtype=np.float64)
GARDEN = np.array([0.42, 0.47, 0.29], dtype=np.float64)
FLOWERS = np.array([0.74, 0.66, 0.70], dtype=np.float64)
FOUNTAIN_WATER = np.array([0.50, 0.60, 0.64], dtype=np.float64)
BARK = np.array([0.42, 0.37, 0.31], dtype=np.float64)
CROWNS = (
    np.array([0.36, 0.44, 0.25], dtype=np.float64),
    np.array([0.42, 0.49, 0.29], dtype=np.float64),
    np.array([0.47, 0.51, 0.34], dtype=np.float64),
)
ROCK = np.array([0.55, 0.55, 0.52], dtype=np.float64)
LAMP_LIGHT = np.array([0.98, 0.93, 0.76], dtype=np.float64)
STREET_WIDE = 0.40
STREET_TOP = 0.06
ROOTED = -0.15
FRONT_GAP = 0.05
STAIR_RISE = 0.055
STAIR_TREAD = 0.032
STAIR_WIDE = 0.075
LOD0_LIMIT = 19500
LOD1_LIMIT = 4900
LOD2_LIMIT = 300

APPROACHES = {"forlond": ("gem.grey-havens-forlond", ((-0.38, -20.8, 1.45), (-0.3, -19.6, 1.45), (-0.9, -17.5, 1.45), (-1.1, -16.2, 1.45), (-0.5, -14.5, 1.35), (0.7, -12.7, 1.2), (1.2, -11.2, 1.1), (1.2, -9.6, 1.0)))}

LIGHTHOUSE_SPACES = {"harlond": "space:inside-the-lighthouse", "forlond": "space:lighthouse-2"}

HALVES = {
    "harlond": {
        "x_min": 33.5, "x_max": 48.0, "y_min": -92.0, "y_max": -73.0, "gate_side": "east",
        "unit": 1.36, "gate_town": (47.5, -86.0), "gate_bed": (7.6, 0.0), "front": 8.0, "bed": (15.0, 15.0),
        "vessel_unit": 0.7, "vessel_middle": (41.0, -86.0),
        "quay_top": 0.30, "sea": -0.10, "sea_bed": -1.5,
        "wall": {"height": 0.95, "thick": 0.30, "lines": (("east", 7.6, -6.4, 7.75), ("south", 7.75, -5.9, 7.6), ("north", -6.4, 4.95, 7.6))},
        "gate": {"half": 0.75, "height": 1.50, "tower": 0.50, "leaf": FINE_WOOD, "outer": FINE_WOOD, "band": SILVER, "line": SILVER, "post": SILVER,
                 "bands": 0.085, "lines": 0.045},
        "lighthouse": 5.0,
        "far_quays": ((36.5, -89.5, 43.5, -81.5), (43.5, -90.5, 47.5, -80.5), (34.5, -89.5, 36.5, -87.5)),
        "more_quays": ("1662",), "natural": (), "paved": "town", "gardens": (37.5, -91.5, 47.5, -89.5),
    },
    "forlond": {
        "x_min": 20.0, "x_max": 35.0, "y_min": -85.5, "y_max": -73.0, "gate_side": "north",
        "unit": 2.6, "gate_town": (25.0, -73.5), "gate_bed": (1.2, -9.2), "front": 9.5, "bed": (22.0, 18.0),
        "vessel_unit": 9.1 / 11.0, "vessel_middle": (26.0, -78.5),
        "quay_top": 0.20, "sea": -0.35, "sea_bed": -2.2,
        "wall": {"height": 1.35, "thick": 0.42, "lines": (("north", -9.2, -11.15, 11.0), ("west", -11.15, -9.2, 8.9), ("east", 11.0, -9.2, -1.5))},
        "gate": {"half": 1.15, "height": 2.30, "tower": 0.80, "leaf": OAK, "outer": DARK_IRON, "band": IRON, "line": SILVER, "post": IRON,
                 "bands": 0.055, "lines": 0.02},
        "lighthouse": 5.9,
        "far_quays": ((23.5, -82.5, 26.5, -79.5), (26.5, -81.5, 28.5, -79.5), (22.5, -84.5, 23.5, -81.5)),
        "more_quays": ("1723", "1727", "1731", "1732"), "natural": ("1714", "1764", "1770"),
        "paved": ("1730", "1734", "1735", "1739", "104481", "104482", "104483"), "gardens": None,
    },
}
PIER = "1731"
JETTY = "1732"
WOODED = {
    "1614": 1, "1620": 1, "1623": 1, "1624": 4, "1625": 1, "1630": 1, "1631": 1, "1636": 1, "1644": 1, "1645": 1, "1677": 1, "1678": 1,
    "1683": 4, "1684": 1, "1690": 1, "1694": 2, "1699": 1,
    "104478": 1, "1757": 1, "1758": 1, "1759": 1, "1760": 4, "1766": 2, "1767": 1, "1775": 2,
}
LIT = frozenset((
    "104476", "104477", "104479", "104480", "104481", "1608", "1609", "1610", "1611", "1612", "1615", "1616", "1622", "1628", "1629", "1630",
    "1631", "1632", "1637", "1639", "1640", "1641", "1642", "1643", "1644", "1645", "1650", "1651", "1652", "1653", "1654", "1655",
    "1657", "1658", "1660", "1661", "1662", "1663", "1664", "1667", "1668", "1669", "1670", "1679", "1680", "1681", "1682", "1684",
    "1685", "1688", "1707", "1720", "1721", "1723", "1724", "1726", "1727", "1728", "1729", "1730", "1744", "1745", "1746", "1747",
    "1757", "1759", "1767", "1775",
))
PLANTED = {"119419": "flowers", "1698": "rows", "1695": "rows"}
FOUNTAINS = ("17219", "1756")
STATUES = ("108329",)
OPEN_GREEN = frozenset({"119419", "1624", "1683", "1694", "1695", "1698"})


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float64)


def anchor_val(key: str) -> float:
    digest = hashlib.sha256(key.encode("utf-8")).digest()
    return int.from_bytes(digest[:4], "little") / 4294967295.0


def input_fingerprint(half: str) -> str:
    h = hashlib.sha256()
    h.update(f"havens-small-v5|half={half}\n".encode())
    for rel in (
        "data/house_kit/elven_roofs.json",
        "data/house_kit/elven_looks.json",
    ):
        h.update(rel.encode("utf-8"))
        h.update((ROOT / rel).read_bytes())
    for source in (Path(__file__), Path(havens_halls.__file__), Path(small_ways.__file__), Path(small_ground.__file__)):
        h.update(source.read_bytes().replace(b"\r\n", b"\n"))
    h.update(json.dumps(lighthouse_spec(half), sort_keys=True).encode())
    h.update(json.dumps(glass_colour(), sort_keys=True).encode())
    h.update(json.dumps((havens_beacons.BRONZE, havens_beacons.MARBLE, havens_beacons.CRYSTAL)).encode())
    return h.hexdigest()


def lighthouse_spec(half: str) -> dict:
    layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text())
    space = LIGHTHOUSE_SPACES[half]
    return layout["spaces"][space]["portals"]


def glass_colour() -> str:
    return json.loads((ROOT / "data/house_kit/materials.json").read_text())["materials"]["clear_glass"]["colour"]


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
    entry = hdr["frames"]["space:the-grey-havens"]
    per = int(hdr["per"])
    wide = int(entry["wide"]) * per
    deep = int(entry["deep"]) * per
    count = int(entry["count"])
    offset = int(entry["offset"])
    heights = np.frombuffer(body, dtype="<i2", count=count, offset=offset).astype(np.float64).reshape(deep, wide) / 100.0
    waters = np.frombuffer(body, dtype=np.uint8, count=count, offset=offset + 4 * count).reshape(deep, wide)
    cover = np.frombuffer(body, dtype=np.uint8, count=count, offset=int(entry["cover_offset"])).reshape(deep, wide)
    fronts = set()
    for b in entry.get("bodies", []):
        fronts.update(str(r) for r in b.get("fronts", []))
    return {
        "west": float(entry["west"]),
        "north": float(entry["north"]),
        "wide": wide,
        "deep": deep,
        "per": per,
        "heights": heights,
        "waters": waters,
        "cover": cover,
        "fronts": fronts,
    }


def sample_frame_land(fl: dict, wx: float, wz: float) -> tuple[float, int, int]:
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
    return float(h), int(fl["cover"][cj, ci]), int(fl["waters"][cj, ci])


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

    def add_elven_hall(self, x0: float, y0: float, z0: float, x1: float, y_eave: float, y_ridge: float, z1: float, wall_col: np.ndarray, roof_col: np.ndarray, spire: bool = False) -> None:
        self.add_box(x0, y0, z0, x1, y_eave, z1, wall_col, wall_col)
        w = x1 - x0
        d = z1 - z0
        over = 0.05
        if w >= d:
            zm = 0.5 * (z0 + z1)
            r0 = np.array([x0 - over, y_ridge, zm])
            r1 = np.array([x1 + over, y_ridge, zm])
            a0 = np.array([x0 - over, y_eave, z0 - over])
            a1 = np.array([x1 + over, y_eave, z0 - over])
            b0 = np.array([x0 - over, y_eave, z1 + over])
            b1 = np.array([x1 + over, y_eave, z1 + over])
            self.add_fan([a0, r0, r1, a1], roof_col)
            self.add_fan([b1, r1, r0, b0], roof_col)
            self.add_fan([np.array([x0, y_eave, z0]), np.array([x0, y_eave, z1]), np.array([x0, y_ridge, zm])], wall_col)
            self.add_fan([np.array([x1, y_eave, z1]), np.array([x1, y_eave, z0]), np.array([x1, y_ridge, zm])], wall_col)
        else:
            xm = 0.5 * (x0 + x1)
            r0 = np.array([xm, y_ridge, z0 - over])
            r1 = np.array([xm, y_ridge, z1 + over])
            a0 = np.array([x0 - over, y_eave, z0 - over])
            a1 = np.array([x0 - over, y_eave, z1 + over])
            b0 = np.array([x1 + over, y_eave, z0 - over])
            b1 = np.array([x1 + over, y_eave, z1 + over])
            self.add_fan([a1, r1, r0, a0], roof_col)
            self.add_fan([b0, r0, r1, b1], roof_col)
            self.add_fan([np.array([x0, y_eave, z0]), np.array([xm, y_ridge, z0]), np.array([x1, y_eave, z0])], wall_col)
            self.add_fan([np.array([x1, y_eave, z1]), np.array([xm, y_ridge, z1]), np.array([x0, y_eave, z1])], wall_col)
        if spire:
            self.add_spire(x0, y_eave, y_ridge, z0, x1, z1, roof_col)

    def add_spire(self, x0: float, y_eave: float, y_ridge: float, z0: float, x1: float, z1: float, roof_col: np.ndarray) -> None:
        xm = 0.5 * (x0 + x1)
        zm = 0.5 * (z0 + z1)
        sr = min(x1 - x0, z1 - z0) * 0.14
        sh = (y_ridge - y_eave) * 0.85
        tip = np.array([xm, y_ridge + sh, zm])
        c0 = np.array([xm - sr, y_ridge - 0.02, zm - sr])
        c1 = np.array([xm + sr, y_ridge - 0.02, zm - sr])
        c2 = np.array([xm + sr, y_ridge - 0.02, zm + sr])
        c3 = np.array([xm - sr, y_ridge - 0.02, zm + sr])
        self.add_fan([c1, c0, tip], roof_col * 1.08)
        self.add_fan([c2, c1, tip], roof_col * 1.08)
        self.add_fan([c3, c2, tip], roof_col * 1.08)
        self.add_fan([c0, c3, tip], roof_col * 1.08)

    def tri_count(self) -> int:
        return len(self.indices) // 3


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
        "asset": {"version": "2.0", "generator": "indemma-havens-small", "extras": extras},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": path.stem}],
        "materials": [{
            "name": "HavensSmall",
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


def approach_of(world_dir: Path, half: str) -> tuple | None:
    if half not in APPROACHES:
        return None
    gem, line = APPROACHES[half]
    return small_ground.land_around(world_dir, gem), small_ground.painted_patch(world_dir, small_ground.socket_centre(world_dir, gem)), line


def load_havens_data(world_dir: Path, half: str) -> dict:
    spec = HALVES[half]
    edges = json.loads(gzip.decompress((world_dir / "edges.json.gz").read_bytes()))
    frame = edges["frames"]["space:the-grey-havens"]
    rows = frame["rooms"]
    kit = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))
    fl = load_frame_land(world_dir)

    def within(r: list) -> bool:
        return spec["x_min"] <= float(r[0]) + 0.5 * float(r[2]) <= spec["x_max"] and spec["y_min"] <= float(r[1]) + 0.5 * float(r[3]) <= spec["y_max"]

    buildings = havens_halls.read_halls(rows, edges, kit, CELL, within)
    housed = {storey["room"] for b in buildings for storey in b["storeys"]}
    quays = []
    grounds = []
    for rid, r in rows.items():
        if r[4] != 0:
            continue
        if not within(r):
            continue
        x0, x1 = float(r[0]) * CELL, float(r[0] + r[2]) * CELL
        z0, z1 = -float(r[1] + r[3]) * CELL, -float(r[1]) * CELL
        if float(r[5]) != 0.0 or rid in spec["natural"]:
            continue
        grounds.append({"id": rid, "rect": (x0, z0, x1, z1), "housed": rid in housed, "wet": sample_frame_land(fl, (x0 + x1) / 2, (z0 + z1) / 2)[2] != 0})
        if (rid in fl["fronts"] or rid in spec["more_quays"]) and rid not in housed:
            quays.append({"id": rid, "x0": x0, "x1": x1, "z0": z0, "z1": z1, "floor": float(r[5])})

    scale = spec["unit"] / CELL
    cx = spec["gate_town"][0] * CELL - spec["gate_bed"][0] / scale
    cz = -spec["gate_town"][1] * CELL - spec["gate_bed"][1] / scale
    portal, site = next(iter(lighthouse_spec(half).items()))
    child = edges["frames"][LIGHTHOUSE_SPACES[half]]
    owner, direction = portal.split()
    mouth = child["front"]
    keys = {room.key: str(room.id) for room in map_seed.read_cached(ROOT / "data/map").rooms}
    if mouth["room"] != keys[owner] or mouth["dir"] != direction or f"{mouth['room']}:{direction}" not in frame["models"]:
        raise ValueError(f"missing lighthouse front {portal}")
    x, y = site["at"]
    width, depth = site["size"]
    x0, x1 = (x - width / 2) * CELL, (x + width / 2) * CELL
    z0, z1 = -(y + depth / 2) * CELL, -(y - depth / 2) * CELL
    lighthouse = {"space": LIGHTHOUSE_SPACES[half], "mouth": mouth["room"], "direction": direction,
                  "rect": (x0, z0, x1, z1)}

    data = {
        "half": half,
        "spec": spec,
        "gate_side": spec["gate_side"],
        "buildings": buildings,
        "lighthouse": lighthouse,
        "quays": quays,
        "grounds": grounds,
        "rooms": {rid: footing_of(r) for rid, r in rows.items() if r[4] == 0 and float(r[5]) == 0.0 and within(r)},
        "streets": street_links(edges, grounds),
        "fl": fl,
        "scale": scale,
        "cx": cx,
        "cz": cz,
        "grow": spec["unit"] / spec["vessel_unit"],
    }
    data["paved"] = paved_rects(data)
    data["approach"] = approach_of(world_dir, half)
    for group in havens_halls.group_of(buildings):
        raised = any(on_paving(data, *middle_of(hall_parts(b, data))) for b in group)
        for b in group:
            head = b["wall_head"].get("colour")
            b["ground"], b["foot"] = spec["quay_top"] if raised else STREET_TOP, spec["sea_bed"]
            b["wall_colour"] = srgb_hex(head) if head else WALL_WHITE
    return data


def bed_to_town(data: dict, bx: float, bz: float) -> tuple[float, float]:
    return data["cx"] + bx / data["scale"], data["cz"] + bz / data["scale"]


def town_to_bed(data: dict, tx: float, tz: float) -> tuple[float, float]:
    return (tx - data["cx"]) * data["scale"], (tz - data["cz"]) * data["scale"]


def footing_of(row: list) -> tuple[float, float, float, float]:
    return havens_halls.footing(row, CELL)


def middle_of(rect: tuple) -> tuple[float, float]:
    return (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2


def rect_to_bed(data: dict, rect: tuple) -> tuple[float, float, float, float]:
    return *town_to_bed(data, rect[0], rect[1]), *town_to_bed(data, rect[2], rect[3])


def street_links(edges: dict, grounds: list[dict]) -> dict[str, set[str]]:
    outdoors = {row["id"] for row in grounds if not row["housed"]}
    links: dict[str, set[str]] = {room: set() for room in outdoors}
    for edge in edges["edges"]:
        if edge["kind"] == "closed" or edge.get("discovery", {}).get("secret"):
            continue
        for own, other, way in (("a", "b", "dir_a"), ("b", "a", "dir_b")):
            if edge.get(own) in outdoors and edge.get(other) and edge.get(way) in havens_halls.SIDES:
                links[edge[own]].add(edge[way])
    return links


def paved_rects(data: dict) -> list[dict]:
    spec = data["spec"]
    quays = {quay["id"] for quay in data["quays"]}
    out = []
    for row in data["grounds"]:
        quay = row["id"] in quays
        if quay or (spec["paved"] == "town" and not row["wet"]) or row["id"] in spec["paved"]:
            out.append({"id": row["id"], "rect": rect_to_bed(data, row["rect"]), "housed": row["housed"], "tone": "quay" if quay else "street"})
    return [*out, {"id": "lighthouse", "rect": rect_to_bed(data, data["lighthouse"]["rect"]), "housed": False, "tone": "rock"}]


def on_paving(data: dict, x: float, z: float) -> bool:
    return any(row["rect"][0] < x < row["rect"][2] and row["rect"][1] < z < row["rect"][3] for row in data["paved"])


def paving_tone(row: dict) -> str:
    if row["id"] == PIER:
        return "wood"
    if row["id"] == JETTY:
        return "rock"
    return "green" if row["id"] in OPEN_GREEN else row["tone"]


PAVING = {"quay": QUAY_STONE, "street": PAVED_STONE, "wood": BOAT_DECK, "rock": ROCK, "green": GARDEN}


def paved_grid(data: dict) -> tuple[list[float], list[float], list[list[str]]]:
    garden = data["spec"]["gardens"]
    if garden:
        west, south, east, north = (v * CELL for v in garden)
        garden = rect_to_bed(data, (west, -north, east, -south))
    rects = [row["rect"] for row in data["paved"]] + ([garden] if garden else [])
    lines = [sorted({round(rect[k], 5) for rect in rects for k in ends}) for ends in ((0, 2), (1, 3))]
    xs, zs = ([v for i, v in enumerate(line) if i == 0 or v - line[i - 1] > 1e-3] for line in lines)
    held = [["" for _ in xs[1:]] for _ in zs[1:]]
    for j in range(len(zs) - 1):
        for i in range(len(xs) - 1):
            x, z = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
            over = [row for row in data["paved"] if row["rect"][0] < x < row["rect"][2] and row["rect"][1] < z < row["rect"][3]]
            if over:
                held[j][i] = "house" if any(row["housed"] for row in over) else paving_tone(over[0])
    for j in range(len(zs) - 1):
        for i in range(len(xs) - 1):
            x, z = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
            if not held[j][i] and garden and garden[0] < x < garden[2] and garden[1] < z < garden[3]:
                held[j][i] = "green"
    outside = {(j, i) for j in range(-1, len(zs)) for i in (-1, len(xs) - 1)} | {(j, i) for i in range(-1, len(xs)) for j in (-1, len(zs) - 1)}
    left = list(outside)
    while left:
        j, i = left.pop()
        for near in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if near not in outside and 0 <= near[0] < len(zs) - 1 and 0 <= near[1] < len(xs) - 1 and not held[near[0]][near[1]]:
                outside.add(near)
                left.append(near)
    for j in range(len(zs) - 1):
        for i in range(len(xs) - 1):
            if not held[j][i] and (j, i) not in outside:
                held[j][i] = "green"
    return xs, zs, held


def add_paving(builder: MeshBuilder, data: dict, lod: int) -> None:
    spec = data["spec"]
    top, low = spec["quay_top"], spec["sea_bed"]
    if lod == 2:
        for x0, y0, x1, y1 in spec["far_quays"]:
            a, b = town_to_bed(data, x0 * CELL, -y1 * CELL)
            c, d = town_to_bed(data, x1 * CELL, -y0 * CELL)
            builder.add_box(a, low, b, c, top, d, QUAY_STONE * 0.92, PAVED_STONE)
        return
    xs, zs, held = paved_grid(data)
    rows, columns = len(held), len(held[0])
    done = [[not tone or tone == "house" for tone in row] for row in held]
    for j in range(rows):
        for i in range(columns):
            if done[j][i]:
                continue
            tone, right, down = held[j][i], i + 1, j + 1
            while right < columns and not done[j][right] and held[j][right] == tone:
                right += 1
            while down < rows and all(not done[down][k] and held[down][k] == tone for k in range(i, right)):
                down += 1
            for a in range(j, down):
                for b in range(i, right):
                    done[a][b] = True
            havens_halls.face(builder, [np.array([x, top, z]) for x, z in ((xs[i], zs[j]), (xs[right], zs[j]), (xs[right], zs[down]), (xs[i], zs[down]))], havens_halls.UP, PAVING[tone])

    def full(j: int, i: int) -> bool:
        return 0 <= j < rows and 0 <= i < columns and bool(held[j][i])

    wet = spec["sea"] + 0.16
    for ox, oz in havens_halls.SIDES.values():
        across = ox == 0.0
        for line in range(rows if across else columns):
            spans = []
            for along in range(columns if across else rows):
                j, i = (line, along) if across else (along, line)
                if full(j, i) and not full(j + int(oz), i + int(ox)):
                    spans.append(((xs if across else zs)[along], (xs if across else zs)[along + 1]))
            at = (zs if across else xs)[line + (1 if ox + oz > 0 else 0)]
            for a, b in havens_halls.merged(spans):
                for y0, y1, colour in ((wet, top, QUAY_STONE * 0.90), (low, wet, QUAY_WET)):
                    corners = [np.array([v, y, at]) if across else np.array([at, y, v]) for v, y in ((a, y0), (b, y0), (b, y1), (a, y1))]
                    havens_halls.face(builder, corners, np.array([ox, 0.0, oz]), colour)


def add_streets(builder: MeshBuilder, data: dict) -> None:
    half = STREET_WIDE * data["spec"]["unit"] / 2
    drawn = {row["id"] for row in data["paved"]}

    def strip(x0: float, z0: float, x1: float, z1: float) -> None:
        builder.add_box(x0, data["spec"]["sea_bed"], z0, x1, STREET_TOP, z1, PAVED_STONE * 0.86, PAVED_STONE)

    for row in data["grounds"]:
        if row["housed"] or row["wet"] or row["id"] in drawn:
            continue
        x0, z0, x1, z1 = rect_to_bed(data, row["rect"])
        x, z = (x0 + x1) / 2, (z0 + z1) / 2
        ways = data["streets"][row["id"]]
        if not ways:
            continue
        low = x0 if "west" in ways else x - half
        high = x1 if "east" in ways else x + half
        strip(low, z - half, high, z + half)
        if "north" in ways:
            strip(x - half, z0, x + half, z - half)
        if "south" in ways:
            strip(x - half, z + half, x + half, z1)
    front = data["spec"]["front"] - FRONT_GAP
    gx, gz = data["spec"]["gate_bed"]
    wide = data["spec"]["gate"]["half"]
    top = data["spec"]["quay_top"] if data["spec"]["paved"] == "town" else STREET_TOP
    if data["gate_side"] == "east":
        builder.add_box(gx - 0.1, data["spec"]["sea_bed"], gz - wide, front, top * 0.5, gz + wide, PAVED_STONE * 0.86, PAVED_STONE)
    else:
        builder.add_box(gx - wide, data["spec"]["sea_bed"], -front, gx + wide, top, gz + 2.0 * data["spec"]["gate"]["tower"], PAVED_STONE * 0.86, PAVED_STONE)


def ground_at(data: dict, room: str) -> float:
    if any(row["id"] == room for row in data["paved"]):
        return data["spec"]["quay_top"]
    return ROOTED if room in data["spec"]["natural"] else 0.0


def room_rect(data: dict, room: str) -> tuple | None:
    if room in data["rooms"]:
        return rect_to_bed(data, data["rooms"][room])
    return None


def corners_of(rect: tuple, room: str, inset: float) -> list[tuple[float, float]]:
    x0, z0, x1, z1 = rect
    spots = [(x0 + inset, z0 + inset), (x1 - inset, z0 + inset), (x1 - inset, z1 - inset), (x0 + inset, z1 - inset)]
    turn = int(anchor_val(f"corner:{room}") * 4) % 4
    return spots[turn:] + spots[:turn]


def add_tree(builder: MeshBuilder, x: float, z: float, ground: float, radius: float, tone: np.ndarray, lod: int) -> None:
    sides = 6 if lod == 0 else 4
    trunk = radius * 0.16
    stem = ground + radius * 1.5
    builder.add_box(x - trunk, ground - 0.2, z - trunk, x + trunk, stem, z + trunk, BARK)
    blobs = [(0.0, 0.0, 1.55, 1.0), (0.22, -0.16, 2.35, 0.72)] if lod == 0 else [(0.0, 0.0, 1.9, 1.05)]
    for dx, dz, up, size in blobs:
        middle = np.array([x + dx * radius, ground + up * radius, z + dz * radius])
        r = radius * size
        rings = [(-0.62, 0.0), (-0.38, 0.72), (0.12, 1.0), (0.62, 0.66), (0.95, 0.0)] if lod == 0 else [(-0.6, 0.0), (0.05, 1.0), (1.05, 0.0)]
        for (y0, r0), (y1, r1) in pairwise(rings):
            for i in range(sides):
                a, b = math.tau * i / sides, math.tau * (i + 1) / sides
                offsets = [np.array([math.cos(t) * w, y, math.sin(t) * w]) for t, w, y in ((a, r0, y0), (b, r0, y0), (b, r1, y1), (a, r1, y1))]
                if r0 == 0.0:
                    offsets.pop(1)
                if r1 == 0.0:
                    offsets.pop()
                normals = [o / max(float(np.linalg.norm(o)), 1e-9) for o in offsets]
                shades = [tone * (0.86 + 0.16 * (o[1] + 0.6)) for o in offsets]
                facing = np.array([math.cos((a + b) / 2), (y0 + y1) / 2 * 0.5, math.sin((a + b) / 2)])
                havens_halls.face(builder, [middle + o * r for o in offsets], facing, None, normals, shades)


def add_green(builder: MeshBuilder, data: dict, lod: int) -> None:
    unit = data["spec"]["unit"]
    for room, count in WOODED.items():
        rect = room_rect(data, room)
        if rect is None:
            continue
        for i, (x, z) in enumerate(corners_of(rect, room, 0.17 * min(unit, rect[2] - rect[0], rect[3] - rect[1]))[:count]):
            share = anchor_val(f"tree:{room}:{i}")
            add_tree(builder, x, z, ground_at(data, room), unit * (0.125 + 0.035 * share), CROWNS[int(share * 97) % 3], lod)
    for room, kind in PLANTED.items():
        rect = room_rect(data, room)
        if rect is None:
            continue
        x0, z0, x1, z1 = rect
        low = ground_at(data, room)
        for i in range(4):
            a = z0 + (z1 - z0) * (0.14 + 0.2 * i)
            builder.add_box(x0 + 0.14 * unit, low - 0.05, a, x1 - 0.14 * unit, low + 0.06 * unit, a + 0.1 * (z1 - z0), CROWNS[1] * 0.92, FLOWERS if kind == "flowers" and i % 2 else CROWNS[2])
    for room in FOUNTAINS + STATUES:
        rect = room_rect(data, room)
        if rect is None:
            continue
        x, z = middle_of(rect)
        low, r = ground_at(data, room), 0.15 * unit
        if room in STATUES:
            r = 0.07 * unit
            builder.add_box(x - r, low - 0.05, z - r, x + r, low + 0.12 * unit, z + r, QUAY_STONE)
            builder.add_box(x - r * 0.5, low + 0.12 * unit, z - r * 0.5, x + r * 0.5, low + 0.36 * unit, z + r * 0.5, WALL_WHITE)
            continue
        builder.add_box(x - r, low - 0.05, z - r, x + r, low + 0.07 * unit, z + r, QUAY_STONE, FOUNTAIN_WATER)
        builder.add_box(x - r * 0.22, low + 0.07 * unit, z - r * 0.22, x + r * 0.22, low + 0.24 * unit, z + r * 0.22, WALL_WHITE)


def add_lamps(builder: MeshBuilder, data: dict) -> None:
    unit = data["spec"]["unit"]
    half, tall = 0.012 * unit, 0.27 * unit
    for room in sorted(LIT):
        rect = room_rect(data, room)
        if rect is None:
            continue
        x, z = corners_of(rect, room, 0.12 * min(unit, rect[2] - rect[0], rect[3] - rect[1]))[-1]
        low = ground_at(data, room)
        builder.add_box(x - half, low - 0.05, z - half, x + half, low + tall, z + half, IRON)
        builder.add_box(x - 2.2 * half, low + tall, z - 2.2 * half, x + 2.2 * half, low + tall + 5.5 * half, z + 2.2 * half, LAMP_LIGHT, IRON)


def quay_rect(data: dict, quay: dict) -> tuple[float, float, float, float]:
    return *town_to_bed(data, quay["x0"], quay["z0"]), *town_to_bed(data, quay["x1"], quay["z1"])


def apart(one: tuple, other: tuple) -> bool:
    return one[2] <= other[0] or other[2] <= one[0] or one[3] <= other[1] or other[3] <= one[1]


def vessel_rects(half: str) -> list[tuple[float, float, float, float]]:
    out = []
    for v in harbour_vessel_specs(half)["water"]:
        hx, hz = (v["half_beam"], v["half_len"]) if v["axis"] == "z" else (v["half_len"], v["half_beam"])
        out.append((v["cx"] - hx - 0.25, v["cz"] - hz, v["cx"] + hx + 0.25, v["cz"] + hz))
    return out


def water_edges(data: dict, rect: tuple) -> list[tuple[str, float, float]]:
    x0, z0, x1, z1 = rect
    count = 4
    reach = 0.09 * data["spec"]["unit"]
    out = []
    for side, (ox, oz) in havens_halls.SIDES.items():
        low, high = (x0, x1) if ox == 0.0 else (z0, z1)
        line = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
        bays = []
        for i in range(count):
            a, b = low + (high - low) * i / count, low + (high - low) * (i + 1) / count
            at = (a + b) / 2
            x, z = (at, line + oz * reach) if ox == 0.0 else (line + ox * reach, at)
            if not on_paving(data, x, z) and sample_frame_land(data["fl"], *bed_to_town(data, x, z))[2] != 0:
                bays.append((a, b))
        out += [(side, a, b) for a, b in havens_halls.merged(bays)]
    return out


def edge_box(builder: MeshBuilder, side: str, line: float, a: float, b: float, back: float, proud: float, y0: float, y1: float, wall: np.ndarray, top: np.ndarray) -> None:
    ox, oz = havens_halls.SIDES[side]
    ends = sorted((line - (ox + oz) * back, line + (ox + oz) * proud))
    if ox == 0.0:
        builder.add_box(a, y0, ends[0], b, y1, ends[1], wall, top)
    else:
        builder.add_box(ends[0], y0, a, ends[1], y1, b, wall, top)


def add_quays(builder: MeshBuilder, data: dict, lod: int) -> None:
    rects = [quay_rect(data, q) for q in data["quays"]]
    halls = [hall_parts(b, data) for b in data["buildings"]]
    vessels = vessel_rects(data["half"])
    top, sea, grow = data["spec"]["quay_top"], data["spec"]["sea"], data["grow"] * 0.8
    for q, rect in zip(data["quays"], rects, strict=True):
        if q["id"] == JETTY:
            add_jetty_rocks(builder, rect, top, sea, data["spec"]["sea_bed"], lod)
            continue
        x0, z0, x1, z1 = rect
        wood = q["id"] == PIER
        stair = False
        for side, a, b in water_edges(data, rect):
            line = {"north": z0, "south": z1, "west": x0, "east": x1}[side]
            edge_box(builder, side, line, a, b, 0.05 * grow, 0.018 * grow, top - 0.035 * grow, top + 0.02 * grow, *((BOAT_WOOD, BOAT_WOOD) if wood else (QUAY_STONE * 0.98, QUAY_STONE * 1.06)))
            if lod:
                continue
            count = max(1, round((b - a) / (0.17 * grow)))
            for i in range(count):
                at = a + (b - a) * (i + 0.5) / count
                edge_box(builder, side, line, at - 0.014 * grow, at + 0.014 * grow, 0.045 * grow, -0.017 * grow, top + 0.02 * grow, top + 0.075 * grow, BOAT_WOOD, SHIP_PATCH)
            drop = top - sea + 0.1
            count = max(2, math.ceil(drop / (STAIR_RISE * grow)))
            tread, wide = STAIR_TREAD * grow, STAIR_WIDE * grow
            length = count * tread
            ox, oz = havens_halls.SIDES[side]
            ends = sorted((line, line + (ox + oz) * wide))
            room = (a + 0.05, ends[0], a + 0.05 + length, ends[1]) if ox == 0.0 else (ends[0], a + 0.05, ends[1], a + 0.05 + length)
            if stair or wood or b - a < length + 0.1 or not all(apart(room, other) for other in (*vessels, *halls, *(r for r in rects if r != rect))):
                continue
            stair = True
            for i in range(count):
                low = a + 0.05 + i * tread
                edge_box(builder, side, line, low, low + tread, 0.0, wide, data["spec"]["sea_bed"], top - drop * (i + 0.5) / count, QUAY_STONE * 0.86, QUAY_STONE * 0.97)
        if lod == 0 and wood is False:
            add_quay_goods(builder, data, q["id"], rect, top)


GOODS_FREE = frozenset({"1728", "1729"})


def add_quay_goods(builder: MeshBuilder, data: dict, room: str, rect: tuple, top: float) -> None:
    if room in GOODS_FREE:
        return
    unit = data["spec"]["unit"]
    x, z = corners_of(rect, room, 0.26 * unit)[1]
    size = 0.055 * unit
    for i, (dx, dz) in enumerate(((0.0, 0.0), (1.25, 0.15), (0.35, 1.2), (0.45, 0.35))):
        wide = size * (0.42 + 0.10 * anchor_val(f"goods:{room}:{i}"))
        low = top if i < 3 else top + size * 0.95
        builder.add_box(x + dx * size - wide, low, z + dz * size - wide, x + dx * size + wide, low + size * 0.95, z + dz * size + wide, BOAT_WOOD, BOAT_DECK)


def add_jetty_rocks(builder: MeshBuilder, rect: tuple, top: float, sea: float, low: float, lod: int) -> None:
    x0, z0, x1, z1 = rect
    count = 5 if lod == 0 else 3
    for line, sign in ((x0, -1.0), (x1, 1.0)):
        for i in range(count):
            z = z0 + (z1 - z0) * (i + 0.5) / count
            share = anchor_val(f"rock:{sign}:{i}")
            r = (z1 - z0) / count * (0.50 + 0.12 * share)
            peak = np.array([line + sign * r * 0.15, top + 0.10 - 0.25 * share, z])
            ring = [np.array([line + sign * r * 0.1 + math.cos(math.tau * k / 6 + share) * r, low, z + math.sin(math.tau * k / 6 + share) * r]) for k in range(6)]
            shoulder = [np.array([p[0] + (peak[0] - p[0]) * 0.35, sea + 0.18 + 0.1 * ((k + i) % 2), p[2] + (z - p[2]) * 0.35]) for k, p in enumerate(ring)]
            for k in range(6):
                n = (k + 1) % 6
                out = ring[k] + ring[n] - 2 * np.array([line + sign * r * 0.1, low, z])
                havens_halls.face(builder, [ring[k], ring[n], shoulder[n]], out, ROCK * 0.80)
                havens_halls.face(builder, [ring[k], shoulder[n], shoulder[k]], out, ROCK * 0.84)
                havens_halls.face(builder, [shoulder[k], shoulder[n], peak], out + havens_halls.UP * 0.5, ROCK * (0.95 + 0.1 * (k % 2)))


def harbour_vessels_meta(half: str) -> list[str]:
    if half == "harlond":
        return ["white_ship_1707"]
    return ["fishing_boat_1725", "shipyard_1728", "shipyard_1729", "small_boats_1721"]


VESSELS = {
    "harlond": {
        "water": [
            {"name": "white_ship_1707", "cx": -4.32, "cz": -0.70, "half_len": 0.98, "half_beam": 0.26, "axis": "z", "line": 0.05},
        ],
        "quay": [],
    },
    "forlond": {
        "water": [
            {"name": "fishing_boat_1725", "cx": 0.82, "cz": 2.86, "half_len": 0.54, "half_beam": 0.18, "axis": "x", "line": -0.30},
            {"name": "small_boat_1721_a", "cx": 1.48, "cz": 1.98, "half_len": 0.17, "half_beam": 0.075, "axis": "z", "line": 0.0},
            {"name": "small_boat_1721_b", "cx": 1.92, "cz": 2.02, "half_len": 0.16, "half_beam": 0.07, "axis": "z", "line": 0.0},
            {"name": "small_boat_1721_c", "cx": 1.82, "cz": 2.58, "half_len": 0.18, "half_beam": 0.08, "axis": "z", "line": -0.05},
            {"name": "shipyard_1729_launched", "cx": -1.62, "cz": 3.68, "half_len": 0.28, "half_beam": 0.12, "axis": "x", "line": -0.75},
        ],
        "quay": [
            {"name": "shipyard_1728_repair", "quay_id": "1728", "cx": -0.83, "cz": 2.84, "half_len": 0.30, "half_beam": 0.14, "axis": "x"},
            {"name": "shipyard_1729_ribcage", "quay_id": "1729", "cx": -1.65, "cz": 2.86, "half_len": 0.32, "half_beam": 0.14, "axis": "x"},
        ],
    },
}
KEEL = -0.25


class Placed:
    def __init__(self, builder: MeshBuilder, half: str, height: float) -> None:
        spec = HALVES[half]
        self.builder, self.grow = builder, spec["unit"] / spec["vessel_unit"]
        (gx, gz), (tx, ty), (mx, my) = spec["gate_bed"], spec["gate_town"], spec["vessel_middle"]
        self.shift = np.array([gx + (mx - tx) * spec["unit"], height, gz - (my - ty) * spec["unit"]])

    def put(self, point: np.ndarray) -> np.ndarray:
        return self.shift + np.asarray(point, dtype=np.float64) * self.grow

    def add_box(self, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, wall_col: np.ndarray, top_col: np.ndarray | None = None) -> None:
        self.builder.add_box(*self.put(np.array([x0, y0, z0])), *self.put(np.array([x1, y1, z1])), wall_col, top_col)

    def add_fan(self, corners: list[np.ndarray], colour: np.ndarray) -> None:
        self.builder.add_fan([self.put(p) for p in corners], colour)


def harbour_vessel_specs(half: str) -> dict:
    frame = Placed(MeshBuilder(), half, 0.0)
    out = {}
    for where, rows in VESSELS[half].items():
        out[where] = []
        for row in rows:
            x, _, z = frame.put(np.array([row["cx"], 0.0, row["cz"]]))
            out[where].append({**row, "cx": float(x), "cz": float(z), "half_len": row["half_len"] * frame.grow, "half_beam": row["half_beam"] * frame.grow})
    return out


def add_boat_hull(
    builder: MeshBuilder,
    cx: float,
    cz: float,
    half_len: float,
    half_beam: float,
    y0: float,
    y1: float,
    hull_col: np.ndarray,
    deck_col: np.ndarray,
    axis: str = "z",
) -> None:
    def ring(hl: float, hb: float, y: float) -> list[np.ndarray]:
        if axis == "z":
            pts = (
                (cx, cz - hl),
                (cx - hb, cz - hl * 0.56),
                (cx - hb, cz + hl * 0.56),
                (cx, cz + hl),
                (cx + hb, cz + hl * 0.56),
                (cx + hb, cz - hl * 0.56),
            )
        else:
            pts = (
                (cx - hl, cz),
                (cx - hl * 0.56, cz + hb),
                (cx + hl * 0.56, cz + hb),
                (cx + hl, cz),
                (cx + hl * 0.56, cz - hb),
                (cx - hl * 0.56, cz - hb),
            )
        return [np.array([px, y, pz], dtype=np.float64) for px, pz in pts]

    bot = ring(half_len * 0.86, half_beam * 0.78, y0)
    top = ring(half_len, half_beam, y1)
    builder.add_fan(top, deck_col)
    for i in range(len(top)):
        j = (i + 1) % len(top)
        builder.add_fan([bot[i], bot[j], top[j], top[i]], hull_col)


def add_mast_sail(
    builder: MeshBuilder,
    mx: float,
    mz: float,
    y0: float,
    top_y: float,
    mast_r: float,
    yard_y: float,
    yard_half: float,
    sail_h: float,
    sail_billow: float,
    mast_col: np.ndarray,
    sail_col: np.ndarray,
    axis: str = "x",
    lateen: bool = False,
) -> None:
    builder.add_box(mx - mast_r, y0, mz - mast_r, mx + mast_r, top_y, mz + mast_r, mast_col)
    yr = max(0.010, mast_r * 0.55)
    thick = max(0.016, sail_billow * 0.5)
    if lateen:
        s0 = mz - yard_half
        s1 = mz + yard_half
        y_lo = yard_y - sail_h
        builder.add_box(mx - yr, yard_y - yr, s0, mx + yr, yard_y + yr * 1.6, s1, mast_col)
        builder.add_box(mx + mast_r, y_lo, s0 + 0.02, mx + mast_r + thick, yard_y - 0.02, s1 - 0.02, sail_col)
        return
    if axis == "x":
        builder.add_box(mx - yard_half, yard_y - yr, mz - yr, mx + yard_half, yard_y + yr, mz + yr, mast_col)
        builder.add_box(
            mx - yard_half * 0.90,
            yard_y - sail_h,
            mz + mast_r,
            mx + yard_half * 0.90,
            yard_y - yr * 0.5,
            mz + mast_r + thick,
            sail_col,
        )
    else:
        builder.add_box(mx - yr, yard_y - yr, mz - yard_half, mx + yr, yard_y + yr, mz + yard_half, mast_col)
        builder.add_box(
            mx + mast_r,
            yard_y - sail_h,
            mz - yard_half * 0.90,
            mx + mast_r + thick,
            yard_y - yr * 0.5,
            mz + yard_half * 0.90,
            sail_col,
        )


def add_harbour_vessels(builder: MeshBuilder, data: dict, lod: int) -> None:
    if data["half"] == "harlond":
        spec = VESSELS["harlond"]["water"][0]
        cx, cz = spec["cx"], spec["cz"]
        builder = Placed(builder, "harlond", spec["line"])
        if lod == 2:
            add_boat_hull(builder, cx, cz, spec["half_len"], spec["half_beam"], KEEL, 0.22, WHITE_SHIP, WHITE_DECK, axis="z")
            builder.add_box(cx - 0.32, 0.36, -0.72, cx + 0.32, 0.86, -0.66, SAIL_WHITE)
            return
        add_boat_hull(builder, cx, cz, spec["half_len"], spec["half_beam"], KEEL, 0.22, WHITE_SHIP, WHITE_DECK, axis="z")
        builder.add_box(cx - 0.19, 0.20, -1.62, cx + 0.19, 0.26, -1.12, WHITE_SHIP, WHITE_DECK)
        builder.add_box(cx - 0.19, 0.20, -0.24, cx + 0.19, 0.26, 0.22, WHITE_SHIP, WHITE_DECK)
        if lod == 0:
            builder.add_box(cx - 0.06, 0.20, 0.18, cx + 0.06, 0.36, 0.32, WHITE_SHIP)
            builder.add_box(cx - 0.05, 0.34, 0.28, cx + 0.05, 0.48, 0.40, WHITE_SHIP)
            builder.add_box(cx - 0.032, 0.42, 0.38, cx + 0.032, 0.48, 0.44, SHIP_GOLD)
            for bz in (-0.82, -0.58):
                builder.add_box(cx + spec["half_beam"], 0.16, bz - 0.04, -3.84, 0.20, bz + 0.04, WHITE_DECK)
        else:
            builder.add_box(cx - 0.055, 0.20, 0.20, cx + 0.055, 0.46, 0.38, WHITE_SHIP)
            builder.add_box(cx - 0.032, 0.41, 0.36, cx + 0.032, 0.47, 0.43, SHIP_GOLD)
        add_mast_sail(builder, cx, -0.70, 0.20, 1.04, 0.024, 0.72, 0.34, 0.34, 0.04, WHITE_SHIP, SAIL_WHITE, axis="x")
        builder.add_box(cx - 0.03, 1.03, -0.73, cx + 0.03, 1.08, -0.67, SHIP_GOLD)
        add_mast_sail(builder, cx, 0.02, 0.20, 0.88, 0.020, 0.62, 0.26, 0.26, 0.036, WHITE_SHIP, SAIL_WHITE, axis="x")
        if lod == 0:
            builder.add_box(cx - 0.18, 0.76, 0.008, cx + 0.18, 0.785, 0.032, WHITE_SHIP)
            builder.add_box(cx - 0.16, 0.66, 0.036, cx + 0.16, 0.76, 0.056, SAIL_WHITE)
        add_mast_sail(builder, cx, -1.36, 0.20, 0.78, 0.018, 0.72, 0.21, 0.36, 0.036, WHITE_SHIP, SAIL_WHITE, lateen=True)
        return

    specs = VESSELS["forlond"]
    fish = specs["water"][0]
    town, builder = builder, Placed(builder, "forlond", fish["line"])
    if lod == 2:
        add_boat_hull(builder, fish["cx"], fish["cz"], fish["half_len"], fish["half_beam"], KEEL, 0.18, BOAT_WOOD, BOAT_DECK, axis="x")
        builder.add_box(0.60, 0.36, fish["cz"] - 0.02, 1.04, 0.62, fish["cz"] + 0.02, SAIL_CREAM)
        return
    add_boat_hull(builder, fish["cx"], fish["cz"], fish["half_len"], fish["half_beam"], KEEL, 0.18, BOAT_WOOD, BOAT_DECK, axis="x")
    for mx, mh, sy, sh in (
        (0.46, 0.64, 0.54, 0.24),
        (0.70, 0.78, 0.66, 0.30),
        (0.94, 0.76, 0.64, 0.28),
        (1.18, 0.62, 0.52, 0.22),
    ):
        add_mast_sail(builder, mx, fish["cz"], 0.16, mh, 0.016, sy, 0.14, sh, 0.032, BOAT_WOOD, SAIL_CREAM, axis="z")
    if lod == 0:
        for sz in (-1.0, 1.0):
            builder.add_box(0.48, 0.12, fish["cz"] + sz * 0.165 - 0.015, 1.16, 0.21, fish["cz"] + sz * 0.165 + 0.015, SHIP_PATCH)

    builder = Placed(town, "forlond", data["spec"]["quay_top"])
    qy28 = qy29 = 0.0
    r28 = specs["quay"][0]
    add_boat_hull(builder, r28["cx"], r28["cz"], r28["half_len"], r28["half_beam"], qy28, qy28 + 0.18, WHITE_SHIP, WHITE_DECK, axis="x")
    builder.add_box(r28["cx"] - 0.11, qy28 + 0.06, r28["cz"] + 0.125, r28["cx"] + 0.09, qy28 + 0.15, r28["cz"] + 0.16, SHIP_PATCH)
    builder.add_box(r28["cx"] - 0.02, qy28 + 0.16, r28["cz"] - 0.02, r28["cx"] + 0.02, qy28 + 0.42, r28["cz"] + 0.02, WHITE_SHIP)
    builder.add_box(-1.06, qy28, 3.02, -0.60, qy28 + 0.06, 3.16, BOAT_DECK)
    for sx in (-1.04, -0.62):
        builder.add_box(sx - 0.02, qy28 + 0.05, 3.04, sx + 0.02, qy28 + 0.26, 3.14, BOAT_DECK)
    builder.add_box(-1.06, qy28 + 0.20, 3.02, -0.60, qy28 + 0.25, 3.16, BOAT_WOOD)

    r29 = specs["quay"][1]
    builder.add_box(r29["cx"] - 0.30, qy29, r29["cz"] - 0.035, r29["cx"] + 0.30, qy29 + 0.08, r29["cz"] + 0.035, BOAT_WOOD)
    builder.add_box(r29["cx"] + 0.26, qy29 + 0.06, r29["cz"] - 0.03, r29["cx"] + 0.33, qy29 + 0.34, r29["cz"] + 0.03, WHITE_SHIP)
    rib_offsets = (-0.22, -0.11, 0.0, 0.11, 0.22) if lod == 0 else (-0.20, 0.0, 0.20)
    for dx in rib_offsets:
        rx = r29["cx"] + dx
        builder.add_box(rx - 0.015, qy29 + 0.04, r29["cz"] - 0.10, rx + 0.015, qy29 + 0.075, r29["cz"] + 0.10, BOAT_WOOD)
        for sz in (-1.0, 1.0):
            builder.add_box(rx - 0.018, qy29 + 0.06, r29["cz"] + sz * 0.10 - 0.022, rx + 0.018, qy29 + 0.22, r29["cz"] + sz * 0.10 + 0.022, BOAT_DECK)

    launched = specs["water"][4]
    builder = Placed(town, "forlond", launched["line"])
    add_boat_hull(builder, launched["cx"], launched["cz"], launched["half_len"], launched["half_beam"], KEEL, 0.15, WHITE_SHIP, WHITE_DECK, axis="x")

    for spec, hull_c, deck_c, sail_c, mh in (
        (specs["water"][1], WHITE_SHIP, WHITE_DECK, SAIL_WHITE, 0.44),
        (specs["water"][2], BOAT_WOOD, BOAT_DECK, SAIL_CREAM, 0.42),
        (specs["water"][3], WHITE_SHIP, WHITE_DECK, SAIL_WHITE, 0.48),
    ):
        builder = Placed(town, "forlond", spec["line"])
        add_boat_hull(builder, spec["cx"], spec["cz"], spec["half_len"], spec["half_beam"], KEEL, 0.11, hull_c, deck_c, axis="z")
        add_mast_sail(builder, spec["cx"], spec["cz"], 0.10, mh, 0.013, mh - 0.08, 0.095, 0.18, 0.026, hull_c, sail_c, axis="x")


def add_tower(builder: MeshBuilder, cx: float, cz: float, radius: float, low: float, top: float, lod: int) -> None:
    grow = radius / 0.15
    sides = (8, 6, 4)[lod]
    turn = 0.5 if lod != 1 else 0.0
    rays = [(math.cos(math.tau * (i + turn) / sides), math.sin(math.tau * (i + turn) / sides)) for i in range(sides)]
    shaft = radius * 0.86
    rings = [(low, radius), (0.10 * grow, radius), (0.13 * grow, shaft), (top - 0.05 * grow, shaft), (top - 0.03 * grow, radius), (top, radius)] if lod == 0 else [(low, shaft), (top, shaft)]
    roof = [(top, radius * 1.12), (top + 0.10 * grow, radius * 0.62), (top + 0.38 * grow, 0.0)] if lod < 2 else [(top, radius * 1.12), (top + 0.38 * grow, 0.0)]
    if lod == 0:
        roof.insert(0, (top - 0.012 * grow, radius * 0.9))
    for course, tone in ((rings, WALL_WHITE), (roof, ROOF_SLATES[0])):
        for (y0, r0), (y1, r1) in pairwise(course):
            for i, (ax, az) in enumerate(rays):
                bx, bz = rays[(i + 1) % sides]
                corners = [np.array([cx + ax * r0, y0, cz + az * r0]), np.array([cx + bx * r0, y0, cz + bz * r0]),
                           np.array([cx + bx * r1, y1, cz + bz * r1]), np.array([cx + ax * r1, y1, cz + az * r1])]
                if r1 == 0.0:
                    corners.pop()
                drop = y1 - y0
                facing = np.array([(ax + bx) * drop, 2.0 * (r0 - r1), (az + bz) * drop])
                havens_halls.face(builder, corners, facing, tone)
    if lod == 0:
        flat = shaft * math.cos(math.pi / sides)
        for ox, oz in havens_halls.SIDES.values():
            at = [np.array([cx + ox * (flat + 0.006 * grow) + oz * a, y, cz + oz * (flat + 0.006 * grow) + ox * a]) for a, y in
                  ((-0.022 * grow, top - 0.24 * grow), (0.022 * grow, top - 0.24 * grow), (0.022 * grow, top - 0.14 * grow), (0.0 * grow, top - 0.10 * grow), (-0.022 * grow, top - 0.14 * grow))]
            havens_halls.face(builder, at, np.array([ox, 0.0, oz]), havens_halls.PANE)


def wall_box(builder: MeshBuilder, side: str, line: float, a: float, b: float, back: float, proud: float, y0: float, y1: float, wall: np.ndarray, top: np.ndarray | None = None) -> None:
    edge_box(builder, side, line, a, b, back, proud, y0, y1, wall, wall if top is None else top)


def add_town_wall(builder: MeshBuilder, data: dict, lod: int) -> None:
    spec = data["spec"]["wall"]
    gate = data["spec"]["gate"]
    high, thick = spec["height"], spec["thick"]
    grow = high / 0.42
    gx, gz = data["spec"]["gate_bed"]
    middle, gap = (gz if data["gate_side"] == "east" else gx), gate["half"] + gate["tower"]
    spots = {}
    for side, line, low, far in spec["lines"]:
        ox, _ = havens_halls.SIDES[side]
        runs = [(low, middle - gap), (middle + gap, far)] if side == data["gate_side"] else [(low, far)]
        inner = line - sum(havens_halls.SIDES[side]) * thick / 2
        for end in (low, far):
            spots[tuple(round(v, 1) for v in ((inner, end) if ox else (end, inner)))] = (side, inner, end)
        for a, b in runs:
            wall_box(builder, side, line, a, b, thick, 0.0, data["spec"]["sea_bed"], high, WALL_WHITE * 0.94, WALL_WHITE)
            if lod == 2:
                continue
            wall_box(builder, side, line, a, b, thick + 0.03 * grow * 0.5, 0.02 * grow, high - 0.10 * grow, high - 0.055 * grow, WALL_WHITE * 1.03, WALL_WHITE * 1.06)
            if lod:
                continue
            wall_box(builder, side, line, a, b, thick + 0.02, 0.018 * grow, data["spec"]["sea_bed"], 0.10 * grow, WALL_WHITE * 0.86, WALL_WHITE * 0.92)
            count = max(1, round((b - a) / (0.17 * grow)))
            for i in range(count):
                at = a + (b - a) * (i + 0.5) / count
                wall_box(builder, side, line, at - 0.045 * grow, at + 0.045 * grow, 0.05 * grow, 0.0, high, high + 0.085 * grow, WALL_WHITE, WALL_WHITE * 1.05)
            count = max(1, round((b - a) / (0.85 * grow)))
            for i in range(1, count):
                at = a + (b - a) * i / count
                wall_box(builder, side, line, at - 0.05 * grow, at + 0.05 * grow, thick, 0.02 * grow, 0.10 * grow, high - 0.10 * grow, WALL_WHITE * 0.99)
    if lod == 2:
        return
    drawn: list[tuple[float, float]] = []
    for side, inner, end in spots.values():
        ox, _ = havens_halls.SIDES[side]
        at = corner_of(spec["lines"], side, inner, end, thick)
        if any(abs(at[0] - x) + abs(at[1] - z) < 2 * thick for x, z in drawn):
            continue
        drawn.append(at)
        add_tower(builder, *at, thick * 0.92, data["spec"]["sea_bed"], high * 1.30, lod)


def corner_of(lines: tuple, side: str, inner: float, end: float, thick: float) -> tuple[float, float]:
    for other, line, *_ in lines:
        if other != side and abs(line - end) < 0.01:
            end = line - sum(havens_halls.SIDES[other]) * thick / 2
    return (inner, end) if havens_halls.SIDES[side][0] else (end, inner)


class GateFrame:
    def __init__(self, data: dict) -> None:
        self.east = data["gate_side"] == "east"
        self.x, self.z = data["spec"]["gate_bed"]

    def at(self, across: float, out: float, y: float) -> np.ndarray:
        return np.array([self.x + out, y, self.z + across]) if self.east else np.array([self.x + across, y, self.z - out])

    def facing(self, sign: float) -> np.ndarray:
        return np.array([sign, 0.0, 0.0]) if self.east else np.array([0.0, 0.0, -sign])

    def box(self, builder: MeshBuilder, a: float, b: float, inner: float, outer: float, y0: float, y1: float, wall: np.ndarray, top: np.ndarray | None = None) -> None:
        one, other = self.at(a, inner, y0), self.at(b, outer, y1)
        low, high = np.minimum(one, other), np.maximum(one, other)
        builder.add_box(*low, *high, wall, top)


GATE_LEAF = -0.30


def panel(builder: MeshBuilder, frame: GateFrame, across: tuple, out: float, tall: tuple, way: float, colour: np.ndarray) -> None:
    havens_halls.face(builder, [frame.at(a, out, y) for a, y in ((across[0], tall[0]), (across[1], tall[0]), (across[1], tall[1]), (across[0], tall[1]))], frame.facing(way), colour)


def add_cart_track(builder: MeshBuilder, line: list[tuple], floor, tone, step: float) -> None:
    across = [(-u, up, look) for u, up, look in small_ways.CART] + [(0.0, 1.0, small_ways.MIDDLE)] + [(u, up, look) for u, up, look in reversed(small_ways.CART)]
    spots = small_ways.curved(line, step)
    rows = []
    for i, spot in enumerate(spots):
        way = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)])[:2]
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        row = []
        for u, up, look in across:
            x, z = spot[:2] + side * u * spot[2]
            row.append((np.array([x, floor(x, z) - small_ways.SUNK + (small_ways.SUNK + small_ways.LIFT) * up, z]), np.clip(tone(x, z) * look, 0.0, 1.0)))
        rows.append(row)
    up = np.array([0.0, 1.0, 0.0])
    for a, b in zip(rows, rows[1:]):
        for k in range(len(across) - 1):
            for one, two, three in ((a[k], a[k + 1], b[k + 1]), (a[k], b[k + 1], b[k])):
                if np.cross(two[0] - one[0], three[0] - one[0])[1] < 0:
                    two, three = three, two
                builder.add_tri(one[0], two[0], three[0], one[1], two[1], three[1], up, up, up)


def add_approach(builder: MeshBuilder, data: dict, lod: int) -> None:
    if data["approach"] is None:
        return
    land, patch, line = data["approach"]
    add_cart_track(builder, line, land, lambda x, z: small_ground.painted(patch, x, z), (0.5, 1.0)[lod])


def add_gatehouse(builder: MeshBuilder, data: dict, lod: int) -> None:
    gate, frame = data["spec"]["gate"], GateFrame(data)
    wide, high, radius, low = gate["half"], gate["height"], gate["tower"], data["spec"]["sea_bed"]
    deep = -2.0 * radius + 0.25
    crown = high * 1.42
    if lod == 2:
        frame.box(builder, -wide - radius, wide + radius, deep, 0.0, low, crown, WALL_WHITE, ROOF_SLATES[0])
        for out, way, plate in ((0.03, 1.0, gate["outer"]), (deep - 0.03, -1.0, gate["leaf"])):
            panel(builder, frame, (-wide, wide), out, (0.0, high), way, plate)
        for share in (-0.5, 0.5):
            panel(builder, frame, ((share - 0.05) * wide, (share + 0.05) * wide), 0.06, (high * 0.10, high * 0.86), 1.0, gate["line"])
        return
    for sign in (-1.0, 1.0):
        spot = frame.at(sign * (wide + radius * 0.80), 0.25 - radius, 0.0)
        add_tower(builder, spot[0], spot[2], radius, low, high * 1.48, lod)
        frame.box(builder, *sorted((sign * wide, sign * (wide + radius * 0.6))), deep, -0.05, low, high, WALL_WHITE * 0.96)
        for face_at, way in ((-0.05, 1.0), (deep, -1.0)):
            arch = [frame.at(sign * across * wide, face_at - way * 0.03, y * high) for across, y in ((1.0, 0.58), (0.86, 0.76), (0.55, 0.91), (0.0, 1.0), (0.0, 1.02), (1.0, 1.02))]
            for i in range(3):
                havens_halls.face(builder, [arch[i], arch[i + 1], arch[5]], frame.facing(way), havens_halls.TRIM)
            havens_halls.face(builder, [arch[3], arch[4], arch[5]], frame.facing(way), havens_halls.TRIM)
        leaf = sorted((0.0, sign * wide))
        frame.box(builder, *leaf, GATE_LEAF - 0.12, GATE_LEAF - 0.06, STREET_TOP, high, gate["leaf"])
        frame.box(builder, *leaf, GATE_LEAF - 0.06, GATE_LEAF, STREET_TOP, high, gate["outer"])
        rows = (0.14, 0.34, 0.54, 0.74) if lod == 0 else (0.2, 0.62)
        for y in rows:
            frame.box(builder, *leaf, GATE_LEAF - 0.15, GATE_LEAF + 0.03, high * y, high * (y + gate["bands"]), gate["band"])
        for share in (0.30, 0.72) if lod == 0 else (0.5,):
            at, thin = sign * wide * share, gate["lines"] * (wide if lod == 0 else 1.6 * wide)
            frame.box(builder, at - thin, at + thin, GATE_LEAF - 0.14, GATE_LEAF + 0.045, high * 0.10, high * 0.86, gate["line"])
    frame.box(builder, -wide - radius * 0.6, wide + radius * 0.6, deep, -0.05, high, crown, WALL_WHITE, WALL_WHITE)
    frame.box(builder, -wide - radius * 0.3, wide + radius * 0.3, deep - 0.05, 0.02, crown - 0.10 * high, crown - 0.04 * high, WALL_WHITE * 1.03, WALL_WHITE * 1.06)
    under = [frame.at(a, n, high) for a, n in ((-wide, deep), (wide, deep), (wide, -0.05), (-wide, -0.05))]
    havens_halls.face(builder, under, havens_halls.DOWN, WALL_WHITE * 0.7)
    eave = wide + radius * 0.35
    ring = [frame.at(a, n, crown) for a, n in ((-eave, deep - 0.08), (eave, deep - 0.08), (eave, 0.03), (-eave, 0.03))]
    line = (deep - 0.05) / 2
    ridge = [frame.at(a, line, crown + high * 0.30) for a in (-wide * 0.45, wide * 0.45)]
    for corners, facing in (
        ([ring[0], ring[1], ridge[1], ridge[0]], frame.facing(-1.0) + havens_halls.UP),
        ([ring[2], ring[3], ridge[0], ridge[1]], frame.facing(1.0) + havens_halls.UP),
        ([ring[1], ring[2], ridge[1]], ring[1] - ring[0]),
        ([ring[3], ring[0], ridge[0]], ring[0] - ring[1]),
    ):
        havens_halls.face(builder, corners, facing, ROOF_SLATES[1])
    if lod == 0:
        frame.box(builder, -0.018 * wide, 0.018 * wide, GATE_LEAF - 0.16, GATE_LEAF + 0.05, STREET_TOP, high * 0.97, gate["post"])
        for face_at, way in ((-0.05, 1.0), (deep, -1.0)):
            for across in (-0.5, 0.0, 0.5):
                pane = [frame.at(across * wide + a * wide, face_at + way * 0.02, high * y) for a, y in ((-0.09, 1.10), (0.09, 1.10), (0.09, 1.22), (0.0, 1.29), (-0.09, 1.22))]
                havens_halls.face(builder, pane, frame.facing(way), havens_halls.PANE)


def hall_parts(b: dict, data: dict) -> tuple[float, float, float, float]:
    x0, z0, x1, z1 = b["rect"]
    return *town_to_bed(data, x0, z0), *town_to_bed(data, x1, z1)


def add_glazing(builder: MeshBuilder, building: dict, place: havens_halls.HallPlace, data: dict, lod: int) -> None:
    x0, z0, x1, z1 = hall_parts(building, data)
    top = place.height(havens_halls.WALL_TOP)
    frame = next(p for p in building["glazing"] if p["part"] == "glass_frame")
    glass = srgb_hex(glass_colour())
    if lod == 2:
        builder.add_box(x0, place.foot, z0, x1, top, z1, place.wall_colour, glass)
        return

    def sheet(ax: float, az: float, bx: float, bz: float, y: float, colour: np.ndarray) -> None:
        havens_halls.face(builder, [np.array([ax, y, az]), np.array([ax, y, bz]), np.array([bx, y, bz]), np.array([bx, y, az])], havens_halls.UP, colour)

    sheet(x0, z0, x1, z1, top, srgb_hex(frame["colour"]))
    for pane in building["glazing"]:
        if pane["part"] != "glass_pane":
            continue
        x, _, z = pane["origin"]
        width, _, depth = pane["size"]
        near, far = place.at(x - width / 2, 0.0, z - depth / 2), place.at(x + width / 2, 0.0, z + depth / 2)
        sheet(near[0], near[2], far[0], far[2], top + 0.008, glass)


def lighthouse_geometry(data: dict) -> tuple:
    a, b, c, d = data["lighthouse"]["rect"]
    x0, z0 = town_to_bed(data, a, b)
    x1, z1 = town_to_bed(data, c, d)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    radius = min(x1 - x0, z1 - z0) * .36
    by = data["spec"]["quay_top"]
    height = data["spec"]["lighthouse"]
    return cx, cz, radius, by, height


def add_lighthouse(builder: MeshBuilder, data: dict, lod: int) -> None:
    cx, cz, radius, base, height = lighthouse_geometry(data)
    sides = (12, 8, 4)[lod]
    angles = [math.tau * (i + .5) / sides for i in range(sides)]
    rays = [(math.cos(a), math.sin(a)) for a in angles]
    marble = np.asarray(havens_beacons.MARBLE)
    bronze = np.asarray(havens_beacons.BRONZE)
    crystal = np.asarray(havens_beacons.CRYSTAL)
    slate = ROOF_SLATES[0]

    def loop(y, r):
        return [np.array([cx + rx * r, y, cz + rz * r]) for rx, rz in rays]

    def shell(y0, r0, y1, r1, colour, cap=False):
        low, high = loop(y0, r0), loop(y1, r1)
        for i in range(sides):
            j = (i + 1) % sides
            builder.add_fan([low[i], high[i], high[j], low[j]], colour)
        if cap and r1 > 0:
            builder.add_fan(high[::-1], colour)

    def y(fraction):
        return base + fraction * height

    shell(base - .05, radius, y(.09), radius, marble * .88)
    shell(y(.09), radius, y(.20), radius * .64, marble)
    shell(y(.20), radius * .64, y(.57), radius * .43, marble)
    shell(y(.57), radius * .43, y(.65), radius * .63, marble)
    shell(y(.65), radius * .63, y(.70), radius * .63, slate, cap=True)
    if lod == 2:
        shell(y(.70), radius * .50, y(.84), radius * .50, crystal)
    else:
        for rx, rz in rays:
            x, z = cx + rx * radius * .53, cz + rz * radius * .53
            half = radius * .075
            builder.add_box(x - half, y(.70), z - half, x + half, y(.84), z + half, marble)
        support = bronze if data["half"] == "harlond" else marble
        shell(y(.70), radius * .19, y(.735), radius * .14, support)
        shell(y(.735), 0.0, y(.775), radius * .24, crystal)
        shell(y(.775), radius * .24, y(.815), 0.0, crystal)
    shell(y(.84), radius * .67, y(.89), radius * .67, slate)
    shell(y(.89), radius * .67, y(1.0), 0.0, slate)


FAR_HOUSES = 8


def add_buildings(builder: MeshBuilder, data: dict, lod: int) -> None:
    places = [havens_halls.HallPlace(b, data["buildings"], data) for b in data["buildings"]]
    for place in places:
        if lod < 2:
            havens_halls.add_hall(builder, place, lod)
        if place.hall["glazing"]:
            add_glazing(builder, place.hall, place, data, lod)
    if lod == 2:
        for house in havens_halls.far_houses(places, FAR_HOUSES):
            havens_halls.add_far_house(builder, house)


def lod_parts(data: dict, lod: int) -> list[tuple[str, object]]:
    parts = [("approach", lambda b: add_approach(b, data, lod))] if lod < 2 else []
    parts += [("paving", lambda b: add_paving(b, data, lod))]
    if lod < 2:
        parts += [("streets", lambda b: add_streets(b, data)), ("quays", lambda b: add_quays(b, data, lod)), ("green", lambda b: add_green(b, data, lod))]
    if lod == 0:
        parts += [("lamps", lambda b: add_lamps(b, data))]
    parts += [("vessels", lambda b: add_harbour_vessels(b, data, lod))]
    return [*parts, ("wall", lambda b: add_town_wall(b, data, lod)), ("gate", lambda b: add_gatehouse(b, data, lod)), ("halls", lambda b: add_buildings(b, data, lod)), ("lighthouse", lambda b: add_lighthouse(b, data, lod))]


def build_lod(data: dict, lod: int) -> MeshBuilder:
    b = MeshBuilder()
    for _, draw in lod_parts(data, lod):
        draw(b)
    return b


def write_town(path: Path, data: dict, lod: int, builder: MeshBuilder, extras: dict) -> dict:
    track = MeshBuilder()
    if lod < 2:
        add_approach(track, data, lod)
    if not track.indices:
        return write_glb(path, builder, extras)
    raw, made = small_ground.glb_bytes(path.stem, "HavensSmall", "indemma-havens-small", builder, (len(track.verts), len(track.indices)), extras)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)
    return made


def triangle_split(data: dict, lod: int) -> dict[str, int]:
    split = {}
    for name, draw in lod_parts(data, lod):
        b = MeshBuilder()
        draw(b)
        split[name] = b.tri_count()
    return split


def check_existing(out_dir: Path, half: str, world_dir: Path = ROOT / "data/world") -> int:
    expected = input_fingerprint(half)
    name = f"havens_{half}"
    for suffix in ("", "_LOD1", "_LOD2"):
        target = out_dir / f"{name}{suffix}.glb"
        if not target.exists():
            print(f"FAIL: missing {target}", file=sys.stderr)
            return 1
        raw = target.read_bytes()
        jlen = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
        found = doc.get("asset", {}).get("extras", {}).get("havens_small_fingerprint", "")
        if found != expected:
            print(f"FAIL: {target} fingerprint {found[:12]} != current {expected[:12]}", file=sys.stderr)
            return 1
    if half in APPROACHES:
        moved = small_ground.land_moved(world_dir, APPROACHES[half][0], doc["asset"]["extras"].get("road_land", []))
        if moved:
            print(f"FAIL: {target}: {moved}", file=sys.stderr)
            return 1
    print(f"OK: {out_dir / name}.glb (+ LOD1/LOD2) matches current town inputs ({expected[:12]})")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default="data/world")
    ap.add_argument("--out", default="assets/house_parts/small_towns")
    ap.add_argument("--half", choices=("harlond", "forlond", "both"), default="both")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()

    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = ROOT / out_dir

    halves = ("harlond", "forlond") if args.half == "both" else (args.half,)
    world_dir = Path(args.world)
    if not world_dir.is_absolute():
        world_dir = ROOT / world_dir
    if args.check:
        rc = 0
        for h in halves:
            rc |= check_existing(out_dir, h, world_dir)
        return rc

    for h in halves:
        data = load_havens_data(world_dir, h)
        fp = input_fingerprint(h)
        extras = {"havens_small_fingerprint": fp, "half": h, "buildings": len(data["buildings"]),
                  "lighthouse": data["lighthouse"]["space"],
                  "glazed_halls": [b["id"] for b in data["buildings"] if b["glazing"]],
                  "vessels": harbour_vessels_meta(h)}
        if data["approach"] is not None:
            extras["road_land"] = small_ground.land_marks(data["approach"][0], [spot[:2] for spot in small_ways.curved(data["approach"][2], 0.5)])
        built = [build_lod(data, lod) for lod in range(3)]
        counts = [b.tri_count() for b in built]
        if any(count > limit for count, limit in zip(counts, (LOD0_LIMIT, LOD1_LIMIT, LOD2_LIMIT), strict=True)):
            print(f"FAIL: triangle budget exceeded: havens_{h} {counts} {[triangle_split(data, lod) for lod in range(3)]}", file=sys.stderr)
            return 1
        made = [write_town(out_dir / f"havens_{h}{suffix}.glb", data, lod, b, extras) for lod, (suffix, b) in enumerate(zip(("", "_LOD1", "_LOD2"), built, strict=True))]
        print(f"havens_{h} (buildings={len(data['buildings'])}, quays={len(data['quays'])}): size={[round(made[0]['max'][i] - made[0]['min'][i], 3) for i in range(3)]}")
        for lod in range(3):
            print(f"  LOD{lod} {counts[lod]}: {triangle_split(data, lod)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
